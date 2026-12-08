"""Sector Intelligence Pipeline Orchestrator.

Main entrypoint for data ingestion, technical indicators, sentiment scoring,
quantitative ranking, Substance vs. Hype classification, LLM narrative generation,
and Supabase database writing.
"""

import os
import sys
import time
from datetime import date, datetime, timezone
from typing import Any, Dict, List, Optional, Tuple

import pandas as pd
from dotenv import load_dotenv

# Load .env automatically
load_dotenv()

from pipeline.config import (
    BENCHMARK_TICKERS,
    INDIA_GOLD_TAX_MULTIPLIER,
    HypeState,
    Region,
    Sector,
)
from pipeline.db.models import (
    DailySectorSnapshot,
    MacroIndicatorRow,
    NewsArticleRow,
    PriceHistoryRow,
)
from pipeline.db.supabase_writer import SupabaseWriter
from pipeline.fetchers.eia_fetcher import fetch_crude_oil_metrics as fetch_eia_crude_metrics
from pipeline.fetchers.finnhub_fetcher import (
    fetch_company_news,
    fetch_general_news,
    fetch_quote,
    fetch_stock_financials,
)
from pipeline.fetchers.fred_fetcher import fetch_fred_macro_indicators
from pipeline.fetchers.jugaad_fetcher import get_latest_index_pe
from pipeline.fetchers.rss_fetcher import fetch_all_rss_feeds
from pipeline.fetchers.yfinance_fetcher import (
    extract_latest_technicals,
    fetch_india_market_data,
    fetch_global_market_data,
)
from pipeline.llm.groq_client import generate_narratives
from pipeline.scoring.sector_score import compute_sector_scores
from pipeline.scoring.sentiment import process_articles_sentiment
from pipeline.scoring.substance_hype import classify_substance_hype, compute_substance_score
from pipeline.utils.logger import logger
from pipeline.utils.market_calendar import extract_trade_date


def get_run_metadata() -> Tuple[str, str]:
    """Extracts run_type and run_id from environment or generates defaults."""
    run_type = os.getenv("RUN_TYPE", "manual").strip().lower()
    if run_type not in ("india_postmarket", "us_postmarket", "full_refresh", "manual"):
        run_type = "manual"

    github_run_id = os.getenv("GITHUB_RUN_ID")
    if github_run_id and github_run_id.strip():
        run_id = f"gha-{github_run_id.strip()}"
    else:
        timestamp_str = datetime.now(timezone.utc).strftime("%Y%m%d-%H%M%S")
        run_id = f"local-{timestamp_str}"

    return run_id, run_type


def should_process_region(region: Region, run_type: str) -> bool:
    """Determines whether a region should be processed based on run_type."""
    if run_type == "india_postmarket":
        return region == Region.INDIA
    elif run_type == "us_postmarket":
        return region == Region.GLOBAL
    else:  # full_refresh or manual
        return True


def run_pipeline(run_type_override: Optional[str] = None) -> Dict[str, Any]:
    """Executes the full sector intelligence pipeline according to run_type."""
    run_id, default_run_type = get_run_metadata()
    run_type = run_type_override or default_run_type

    logger.info("=" * 70)
    logger.info("STARTING SECTOR INTELLIGENCE PIPELINE [run_id=%s, run_type=%s]", run_id, run_type)
    logger.info("=" * 70)

    db_writer = SupabaseWriter()
    db_writer.record_run_start(run_id, run_type)

    errors: List[str] = []
    fetcher_stats: Dict[str, Any] = {}

    # Accumulators for database upserts
    all_snapshots: List[DailySectorSnapshot] = []
    all_price_history_rows: List[PriceHistoryRow] = []
    all_news_rows: List[NewsArticleRow] = []
    all_macro_rows: List[MacroIndicatorRow] = []

    # Intermediate storage for LLM narrative payload
    llm_payload: List[Dict[str, Any]] = []

    try:
        # ----------------------------------------------------------------------
        # 1. Fetch Global Macro & Commodities Data (if global or full_refresh)
        # ----------------------------------------------------------------------
        fred_data: Dict[str, Any] = {}
        eia_data: Dict[str, Any] = {}

        if should_process_region(Region.GLOBAL, run_type) or run_type in ("full_refresh", "manual"):
            logger.info("--- Ingesting Macro Indicators (FRED & EIA) ---")
            try:
                fred_data = fetch_fred_macro_indicators()
                fetcher_stats["fred"] = "ok"

                # Add FRED indicators to macro_rows
                if fred_data.get("us_10y_yield") is not None:
                    all_macro_rows.append(MacroIndicatorRow(
                        indicator_code="US_10Y_YIELD",
                        observation_date=fred_data.get("us_10y_date") or date.today(),
                        value=fred_data["us_10y_yield"],
                    ))
                if fred_data.get("fed_funds_rate") is not None:
                    all_macro_rows.append(MacroIndicatorRow(
                        indicator_code="FED_RATE",
                        observation_date=fred_data.get("fed_funds_date") or date.today(),
                        value=fred_data["fed_funds_rate"],
                    ))
                if fred_data.get("cpi_yoy") is not None:
                    all_macro_rows.append(MacroIndicatorRow(
                        indicator_code="US_CPI_YOY",
                        observation_date=fred_data.get("cpi_date") or date.today(),
                        value=fred_data["cpi_yoy"],
                    ))
            except Exception as e:
                msg = f"FRED fetch failed: {e}"
                logger.error(msg)
                errors.append(msg)
                fetcher_stats["fred"] = "failed"

            try:
                eia_data = fetch_eia_crude_metrics()
                fetcher_stats["eia"] = "ok"

                if eia_data.get("eia_inventory_change_mb") is not None:
                    all_macro_rows.append(MacroIndicatorRow(
                        indicator_code="EIA_CRUDE_INV_DELTA",
                        observation_date=eia_data.get("inventory_date") or date.today(),
                        value=eia_data["eia_inventory_change_mb"],
                    ))
                if eia_data.get("eia_production_mbpd") is not None:
                    all_macro_rows.append(MacroIndicatorRow(
                        indicator_code="EIA_CRUDE_PROD",
                        observation_date=eia_data.get("production_date") or date.today(),
                        value=eia_data["eia_production_mbpd"],
                    ))
            except Exception as e:
                msg = f"EIA fetch failed: {e}"
                logger.error(msg)
                errors.append(msg)
                fetcher_stats["eia"] = "failed"

        # ----------------------------------------------------------------------
        # 2. Fetch News Headlines & Score Sentiment Uniformly
        # ----------------------------------------------------------------------
        logger.info("--- Ingesting and Scoring News Headlines ---")
        rss_articles: List[Dict[str, Any]] = []
        try:
            rss_res = fetch_all_rss_feeds()
            rss_articles = rss_res.get("articles", []) if isinstance(rss_res, dict) else (rss_res or [])
            fetcher_stats["rss_articles_count"] = len(rss_articles)
        except Exception as e:
            msg = f"RSS fetch failed: {e}"
            logger.error(msg)
            errors.append(msg)
            fetcher_stats["rss_articles_count"] = 0

        # Also ingest Finnhub news if processing Global
        finnhub_articles: List[Dict[str, Any]] = []
        if should_process_region(Region.GLOBAL, run_type):
            try:
                for symbol in ["NVDA", "MSFT", "GOOGL", "LLY", "PFE"]:
                    c_news = fetch_company_news(symbol)
                    for item in c_news:
                        finnhub_articles.append({
                            "title": item.get("title", ""),
                            "url": item.get("url", ""),
                            "published_date": item.get("published_date") or date.today(),
                            "source_name": item.get("source_name", "finnhub"),
                            "summary_snippet": item.get("summary_snippet", "")[:200],
                            "region": Region.GLOBAL,
                            "sector": Sector.PHARMA if symbol in ("LLY", "PFE") else Sector.AI,
                        })
                fetcher_stats["finnhub_articles_count"] = len(finnhub_articles)
            except Exception as e:
                msg = f"Finnhub news fetch failed: {e}"
                logger.error(msg)
                errors.append(msg)
                fetcher_stats["finnhub_articles_count"] = 0

        # Combine all articles and run uniform sentiment scoring
        raw_combined_articles = rss_articles + finnhub_articles
        scored_articles, _, _ = process_articles_sentiment(raw_combined_articles)

        # Map scored articles by (sector, region)
        sector_articles_map: Dict[Tuple[Sector, Region], List[Dict[str, Any]]] = {}
        for art in scored_articles:
            s_val = art.get("sector")
            r_val = art.get("region")
            if s_val and r_val:
                s_enum = Sector(s_val) if not isinstance(s_val, Sector) else s_val
                r_enum = Region(r_val) if not isinstance(r_val, Region) else r_val
                sector_articles_map.setdefault((s_enum, r_enum), []).append(art)

                # Prepare NewsArticleRow
                url = art.get("url")
                if url:
                    all_news_rows.append(NewsArticleRow(
                        sector=s_enum,
                        region=r_enum,
                        published_date=art.get("published_date") or date.today(),
                        source_name=art.get("source_name", "rss"),
                        title=art.get("title", ""),
                        url=url,
                        sentiment=art.get("sentiment", 0.0),
                        summary_snippet=art.get("summary_snippet"),
                    ))

        # ----------------------------------------------------------------------
        # 3. Process India Market Data
        # ----------------------------------------------------------------------
        if should_process_region(Region.INDIA, run_type):
            logger.info("--- Processing India Market Data ---")
            india_data = fetch_india_market_data()
            fetcher_stats["india_yfinance"] = "ok"

            derived_india = india_data.get("derived", {})
            usdinr_val = derived_india.get("usdinr", 83.5)
            gold_inr_gram = derived_india.get("gold_inr_per_gram", 7500.0)
            brent_inr_bbl = derived_india.get("brent_inr", 6500.0)

            # Record FX in macro_indicators
            all_macro_rows.append(MacroIndicatorRow(
                indicator_code="INR_USD",
                observation_date=date.today(),
                value=usdinr_val,
            ))

            india_sectors = [Sector.GOLD, Sector.OIL, Sector.ENERGY, Sector.PHARMA, Sector.AI]

            for sec in india_sectors:
                sec_data = india_data["sectors"].get(sec, {})
                bench_ticker = BENCHMARK_TICKERS.get((sec, Region.INDIA), "")
                technicals = sec_data.get("technicals", {})

                # Sector-specific JSON
                sec_json: Dict[str, Any] = {}
                if sec == Sector.GOLD:
                    sec_json = {
                        "usd_inr": usdinr_val,
                        "gold_inr_per_gram": gold_inr_gram,
                        "duty_gst_factor": INDIA_GOLD_TAX_MULTIPLIER,
                    }
                elif sec == Sector.OIL:
                    sec_json = {
                        "brent_inr": brent_inr_bbl,
                        "usd_inr": usdinr_val,
                    }
                elif sec in (Sector.ENERGY, Sector.PHARMA, Sector.AI):
                    pe_info = get_latest_index_pe(sec)
                    sec_json = {
                        "pe_ratio": pe_info.get("current_pe"),
                        "median_pe": pe_info.get("median_pe"),
                    }

                # News sentiment for sector
                matched_articles = sector_articles_map.get((sec, Region.INDIA), [])
                sec_sentiments = [a.get("sentiment", 0.0) for a in matched_articles]
                avg_sent = round(sum(sec_sentiments) / len(sec_sentiments), 2) if sec_sentiments else 0.0
                art_count = len(matched_articles)

                # Trailing 5-day price change
                price_df = sec_data.get("price_history_df")
                price_close = sec_data.get("price_close")
                price_change_pct = sec_data.get("price_change_pct", 0.0)
                price_change_5d = price_change_pct

                if price_df is not None and len(price_df) >= 6:
                    p5 = float(price_df.iloc[-6]["close"])
                    if p5 > 0 and price_close:
                        price_change_5d = round(((price_close - p5) / p5) * 100.0, 2)

                # Compute quantitative scores
                scores = compute_sector_scores(
                    sector=sec,
                    region=Region.INDIA,
                    price_close=price_close,
                    sma_50=technicals.get("sma_50"),
                    sma_200=technicals.get("sma_200"),
                    rsi_14=technicals.get("rsi_14"),
                    current_pe=sec_json.get("pe_ratio"),
                    median_pe=sec_json.get("median_pe"),
                    news_sentiment=avg_sent,
                    news_article_count=art_count,
                    sector_specific_json=sec_json,
                )

                # Substance vs. Hype classification
                vol_z = technicals.get("volume_z_score", 0.0)
                hype_state, _ = classify_substance_hype(
                    price_change_5d=price_change_5d,
                    volume_z_score=vol_z,
                    score_fundamental=scores["score_fundamental"],
                    news_sentiment=avg_sent,
                )
                substance_score = compute_substance_score(
                    volume_z_score=vol_z,
                    score_fundamental=scores["score_fundamental"],
                    score_technical=scores["score_technical"],
                    news_sentiment=avg_sent,
                )

                snap_date_str = sec_data.get("snapshot_date")
                snap_date = date.fromisoformat(snap_date_str) if snap_date_str else date.today()

                snapshot = DailySectorSnapshot(
                    sector=sec,
                    region=Region.INDIA,
                    snapshot_date=snap_date,
                    benchmark_ticker=bench_ticker,
                    price_close=price_close,
                    price_change_pct=price_change_pct,
                    volume=sec_data.get("volume", 0),
                    volume_sma20=technicals.get("volume_sma20"),
                    sma_50=technicals.get("sma_50"),
                    sma_200=technicals.get("sma_200"),
                    rsi_14=technicals.get("rsi_14"),
                    pe_ratio=sec_json.get("pe_ratio"),
                    sector_specific_json=sec_json,
                    news_sentiment=avg_sent,
                    news_article_count=art_count,
                    score_fundamental=scores["score_fundamental"],
                    score_technical=scores["score_technical"],
                    score_macro_sentiment=scores["score_macro_sentiment"],
                    score_total=scores["score_total"],
                    hype_state=hype_state,
                    substance_score=substance_score,
                    pipeline_run_id=run_id,
                )
                all_snapshots.append(snapshot)

                # Add to LLM payload
                llm_payload.append({
                    "sector": sec.value,
                    "region": Region.INDIA.value,
                    "benchmark_ticker": bench_ticker,
                    "price_close": price_close,
                    "price_change_pct": price_change_pct,
                    "score_total": scores["score_total"],
                    "score_fundamental": scores["score_fundamental"],
                    "score_technical": scores["score_technical"],
                    "score_macro_sentiment": scores["score_macro_sentiment"],
                    "hype_state": hype_state.value,
                    "substance_score": substance_score,
                    "news_sentiment": avg_sent,
                    "top_news": matched_articles[:3],
                    "sector_specific_json": sec_json,
                })

                # Prepare price history rows from enriched_df
                if price_df is not None and not price_df.empty:
                    # On full_refresh or initial backfill take all ~250-300 rows; on daily runs take last 5
                    rows_to_take = price_df if run_type in ("full_refresh", "manual") else price_df.tail(5)
                    for idx_val, p_row in rows_to_take.iterrows():
                        t_date = extract_trade_date(idx_val)
                        if t_date and pd.notna(p_row.get("close")):
                            all_price_history_rows.append(PriceHistoryRow(
                                sector=sec,
                                region=Region.INDIA,
                                trade_date=date.fromisoformat(t_date) if isinstance(t_date, str) else t_date,
                                ticker=bench_ticker,
                                open=float(p_row["open"]) if pd.notna(p_row.get("open")) else None,
                                high=float(p_row["high"]) if pd.notna(p_row.get("high")) else None,
                                low=float(p_row["low"]) if pd.notna(p_row.get("low")) else None,
                                close=float(p_row["close"]),
                                volume=int(p_row["volume"]) if pd.notna(p_row.get("volume")) else 0,
                                sma_50=float(p_row["sma_50"]) if pd.notna(p_row.get("sma_50")) else None,
                                sma_200=float(p_row["sma_200"]) if pd.notna(p_row.get("sma_200")) else None,
                                rsi_14=float(p_row["rsi_14"]) if pd.notna(p_row.get("rsi_14")) else None,
                            ))

        # ----------------------------------------------------------------------
        # 4. Process Global Market Data
        # ----------------------------------------------------------------------
        if should_process_region(Region.GLOBAL, run_type):
            logger.info("--- Processing Global Market Data ---")
            global_data = fetch_global_market_data()
            fetcher_stats["global_yfinance"] = "ok"

            global_sectors = [Sector.GOLD, Sector.OIL, Sector.ENERGY, Sector.PHARMA, Sector.AI]

            for sec in global_sectors:
                sec_data = global_data["sectors"].get(sec, {})
                bench_ticker = BENCHMARK_TICKERS.get((sec, Region.GLOBAL), "")
                technicals = sec_data.get("technicals", {})

                # Sector-specific JSON
                sec_json: Dict[str, Any] = {}
                if sec == Sector.GOLD:
                    sec_json = {
                        "dxy": 104.5,  # fallback if not fetched
                        "us_10y_yield": fred_data.get("us_10y_yield"),
                        "cpi_yoy": fred_data.get("cpi_yoy"),
                        "real_yield": (
                            round(fred_data["us_10y_yield"] - fred_data["cpi_yoy"], 2)
                            if fred_data.get("us_10y_yield") is not None and fred_data.get("cpi_yoy") is not None
                            else None
                        ),
                    }
                elif sec == Sector.OIL:
                    sec_json = {
                        "brent_wti_spread": 4.5,
                        "eia_inventory_change_mb": eia_data.get("eia_inventory_change_mb"),
                        "eia_production_mbpd": eia_data.get("eia_production_mbpd"),
                    }
                elif sec in (Sector.ENERGY, Sector.PHARMA, Sector.AI):
                    # Finnhub bellwether fundamentals
                    bellwether = "NVDA" if sec == Sector.AI else ("LLY" if sec == Sector.PHARMA else None)
                    fin = fetch_stock_financials(bellwether) if bellwether else {}
                    sec_json = {
                        "pe_ratio": fin.get("pe_ttm"),
                        "market_cap_m": fin.get("market_cap_m"),
                    }

                # News sentiment
                matched_articles = sector_articles_map.get((sec, Region.GLOBAL), [])
                sec_sentiments = [a.get("sentiment", 0.0) for a in matched_articles]
                avg_sent = round(sum(sec_sentiments) / len(sec_sentiments), 2) if sec_sentiments else 0.0
                art_count = len(matched_articles)

                # Trailing 5-day change
                price_df = sec_data.get("price_history_df")
                price_close = sec_data.get("price_close")
                price_change_pct = sec_data.get("price_change_pct", 0.0)
                price_change_5d = price_change_pct

                if price_df is not None and len(price_df) >= 6:
                    p5 = float(price_df.iloc[-6]["close"])
                    if p5 > 0 and price_close:
                        price_change_5d = round(((price_close - p5) / p5) * 100.0, 2)

                # Compute quantitative scores
                scores = compute_sector_scores(
                    sector=sec,
                    region=Region.GLOBAL,
                    price_close=price_close,
                    sma_50=technicals.get("sma_50"),
                    sma_200=technicals.get("sma_200"),
                    rsi_14=technicals.get("rsi_14"),
                    current_pe=sec_json.get("pe_ratio"),
                    news_sentiment=avg_sent,
                    news_article_count=art_count,
                    sector_specific_json=sec_json,
                )

                # Substance vs. Hype
                vol_z = technicals.get("volume_z_score", 0.0)
                hype_state, _ = classify_substance_hype(
                    price_change_5d=price_change_5d,
                    volume_z_score=vol_z,
                    score_fundamental=scores["score_fundamental"],
                    news_sentiment=avg_sent,
                )
                substance_score = compute_substance_score(
                    volume_z_score=vol_z,
                    score_fundamental=scores["score_fundamental"],
                    score_technical=scores["score_technical"],
                    news_sentiment=avg_sent,
                )

                snap_date_str = sec_data.get("snapshot_date")
                snap_date = date.fromisoformat(snap_date_str) if snap_date_str else date.today()

                snapshot = DailySectorSnapshot(
                    sector=sec,
                    region=Region.GLOBAL,
                    snapshot_date=snap_date,
                    benchmark_ticker=bench_ticker,
                    price_close=price_close,
                    price_change_pct=price_change_pct,
                    volume=sec_data.get("volume", 0),
                    volume_sma20=technicals.get("volume_sma20"),
                    sma_50=technicals.get("sma_50"),
                    sma_200=technicals.get("sma_200"),
                    rsi_14=technicals.get("rsi_14"),
                    pe_ratio=sec_json.get("pe_ratio"),
                    sector_specific_json=sec_json,
                    news_sentiment=avg_sent,
                    news_article_count=art_count,
                    score_fundamental=scores["score_fundamental"],
                    score_technical=scores["score_technical"],
                    score_macro_sentiment=scores["score_macro_sentiment"],
                    score_total=scores["score_total"],
                    hype_state=hype_state,
                    substance_score=substance_score,
                    pipeline_run_id=run_id,
                )
                all_snapshots.append(snapshot)

                # Add to LLM payload
                llm_payload.append({
                    "sector": sec.value,
                    "region": Region.GLOBAL.value,
                    "benchmark_ticker": bench_ticker,
                    "price_close": price_close,
                    "price_change_pct": price_change_pct,
                    "score_total": scores["score_total"],
                    "score_fundamental": scores["score_fundamental"],
                    "score_technical": scores["score_technical"],
                    "score_macro_sentiment": scores["score_macro_sentiment"],
                    "hype_state": hype_state.value,
                    "substance_score": substance_score,
                    "news_sentiment": avg_sent,
                    "top_news": matched_articles[:3],
                    "sector_specific_json": sec_json,
                })

                # Price history rows
                if price_df is not None and not price_df.empty:
                    rows_to_take = price_df if run_type in ("full_refresh", "manual") else price_df.tail(5)
                    for idx_val, p_row in rows_to_take.iterrows():
                        t_date = extract_trade_date(idx_val)
                        if t_date and pd.notna(p_row.get("close")):
                            all_price_history_rows.append(PriceHistoryRow(
                                sector=sec,
                                region=Region.GLOBAL,
                                trade_date=date.fromisoformat(t_date) if isinstance(t_date, str) else t_date,
                                ticker=bench_ticker,
                                open=float(p_row["open"]) if pd.notna(p_row.get("open")) else None,
                                high=float(p_row["high"]) if pd.notna(p_row.get("high")) else None,
                                low=float(p_row["low"]) if pd.notna(p_row.get("low")) else None,
                                close=float(p_row["close"]),
                                volume=int(p_row["volume"]) if pd.notna(p_row.get("volume")) else 0,
                                sma_50=float(p_row["sma_50"]) if pd.notna(p_row.get("sma_50")) else None,
                                sma_200=float(p_row["sma_200"]) if pd.notna(p_row.get("sma_200")) else None,
                                rsi_14=float(p_row["rsi_14"]) if pd.notna(p_row.get("rsi_14")) else None,
                            ))

        # ----------------------------------------------------------------------
        # 5. Batched LLM Narrative Generation (Gemini -> Groq -> None)
        # ----------------------------------------------------------------------
        logger.info("--- Generating Batched LLM Narratives for %d sector-region pairs ---", len(llm_payload))
        narratives, provider = generate_narratives(llm_payload)
        fetcher_stats["llm_provider"] = provider
        fetcher_stats["llm_items_count"] = len(narratives)

        # Merge LLM narratives back into snapshots
        narrative_map = {(n["sector"], n["region"]): n for n in narratives}
        for snap in all_snapshots:
            s_val = snap.sector.value if hasattr(snap.sector, "value") else str(snap.sector)
            r_val = snap.region.value if hasattr(snap.region, "value") else str(snap.region)
            key = (s_val, r_val)
            n_data = narrative_map.get(key)
            if n_data:
                snap.llm_summary = n_data.get("score_summary")
                snap.llm_hype_rationale = n_data.get("hype_rationale")
                snap.llm_provider = provider
            else:
                snap.llm_summary = "AI summary temporarily unavailable."
                snap.llm_hype_rationale = "Classification based on quantitative signals only."
                snap.llm_provider = "none"

        # ----------------------------------------------------------------------
        # 6. Database Upserts & Retention Pruning
        # ----------------------------------------------------------------------
        logger.info("--- Persisting Data to Supabase ---")
        if all_macro_rows:
            db_writer.upsert_macro_indicators(all_macro_rows)

        if all_news_rows:
            db_writer.upsert_news_articles(all_news_rows)

        if all_price_history_rows:
            db_writer.upsert_price_history(all_price_history_rows)

        if all_snapshots:
            db_writer.upsert_snapshots(all_snapshots)

        # Retention pruning
        prune_res = db_writer.run_retention_pruning()
        fetcher_stats["retention_prune"] = prune_res

        # ----------------------------------------------------------------------
        # 7. Final Status Update
        # ----------------------------------------------------------------------
        final_status = "partial_failure" if errors else "success"
        db_writer.update_run_status(run_id, final_status, errors, fetcher_stats)

        logger.info("=" * 70)
        logger.info("PIPELINE COMPLETED SUCCESSFULLY [%s]", final_status)
        logger.info("  Snapshots upserted: %d", len(all_snapshots))
        logger.info("  Price history rows upserted: %d", len(all_price_history_rows))
        logger.info("  News articles upserted: %d", len(all_news_rows))
        logger.info("  Macro indicators upserted: %d", len(all_macro_rows))
        logger.info("=" * 70)

        return {
            "status": final_status,
            "run_id": run_id,
            "snapshots_count": len(all_snapshots),
            "price_history_count": len(all_price_history_rows),
            "news_count": len(all_news_rows),
            "macro_count": len(all_macro_rows),
            "llm_provider": provider,
            "errors": errors,
        }

    except Exception as e:
        logger.critical("Fatal error in pipeline execution: %s", e, exc_info=True)
        errors.append(str(e))
        db_writer.update_run_status(run_id, "failed", errors, fetcher_stats)
        raise


if __name__ == "__main__":
    cli_arg = sys.argv[1] if len(sys.argv) > 1 else None
    run_pipeline(run_type_override=cli_arg)
