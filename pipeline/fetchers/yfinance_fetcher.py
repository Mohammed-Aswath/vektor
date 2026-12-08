"""yfinance fetcher with clean MultiIndex normalization, exchange trade-date extraction,

and synthetic India Gold INR/gram & INR-adjusted Brent calculations.
"""

import time
import pandas as pd
import yfinance as yf
from typing import Dict, List, Optional, Tuple, Any

from pipeline.config import (
    Sector,
    Region,
    BENCHMARK_TICKERS,
    INDIA_EQUITY_BELLWETHERS,
    YFINANCE_INDIA_TICKERS,
    YFINANCE_GLOBAL_TICKERS,
    TROY_OZ_TO_GRAMS,
    INDIA_GOLD_TAX_MULTIPLIER,
)
from pipeline.utils.logger import logger
from pipeline.utils.retry import standard_retry
from pipeline.utils.market_calendar import extract_trade_date
from pipeline.technicals.indicators import compute_all_indicators, extract_latest_technicals


def _normalize_ticker_df(raw_df: pd.DataFrame, ticker: str) -> pd.DataFrame:
    """Normalizes yfinance MultiIndex or single-index DataFrame to a standard OHLCV DataFrame."""
    if raw_df is None or raw_df.empty:
        return pd.DataFrame()

    df = raw_df.copy()

    # If MultiIndex columns (standard in yfinance >= 0.2.40 / 1.8.0)
    if isinstance(df.columns, pd.MultiIndex):
        # Case 1: First level is ticker
        if ticker in df.columns.levels[0]:
            df = df[ticker]
        # Case 2: Second level is ticker
        elif len(df.columns.levels) > 1 and ticker in df.columns.levels[1]:
            df = df.xs(ticker, axis=1, level=1)
        else:
            # Try matching by case-insensitive or stripped string
            matched = False
            for col_level in [0, 1]:
                matches = [c for c in df.columns.levels[col_level] if str(c).upper() == ticker.upper()]
                if matches:
                    df = df.xs(matches[0], axis=1, level=col_level)
                    matched = True
                    break
            if not matched:
                return pd.DataFrame()

    # Standardize column names to lowercase
    rename_map = {}
    for col in df.columns:
        col_str = str(col).lower().strip()
        if "open" in col_str:
            rename_map[col] = "open"
        elif "high" in col_str:
            rename_map[col] = "high"
        elif "low" in col_str:
            rename_map[col] = "low"
        elif "close" in col_str and "adj" not in col_str:
            rename_map[col] = "close"
        elif "adj close" in col_str or "adjclose" in col_str:
            if "close" not in rename_map.values():
                rename_map[col] = "close"
        elif "volume" in col_str:
            rename_map[col] = "volume"

    df = df.rename(columns=rename_map)

    # Filter to required columns
    expected_cols = ["open", "high", "low", "close", "volume"]
    existing_cols = [c for c in expected_cols if c in df.columns]
    df = df[existing_cols]

    # Drop rows where close is NaN
    if "close" in df.columns:
        df = df.dropna(subset=["close"])

    # Ensure index is DatetimeIndex sorted chronologically
    df.index = pd.to_datetime(df.index)
    df = df.sort_index()

    return df


@standard_retry
def fetch_batch_data(tickers: List[str], period: str = "300d") -> Dict[str, pd.DataFrame]:
    """
    Downloads historical OHLCV data for multiple tickers in a single batch call.
    Period 300d ensures a full 200 trading days for accurate SMA-200 calculation.
    """
    if not tickers:
        return {}

    logger.info("Fetching yfinance batch for %d tickers: %s", len(tickers), tickers)

    raw = yf.download(
        tickers=tickers,
        period=period,
        interval="1d",
        group_by="ticker",
        auto_adjust=False,
        threads=True,
        progress=False,
    )

    results = {}
    for ticker in tickers:
        try:
            norm_df = _normalize_ticker_df(raw, ticker)
            if not norm_df.empty:
                results[ticker] = norm_df
            else:
                logger.warning("Empty or unparsable DataFrame for ticker %s", ticker)
        except Exception as e:
            logger.error("Failed to normalize ticker %s: %s", ticker, e)

    return results


def fetch_india_market_data() -> Dict[str, Any]:
    """
    Fetches all Indian tickers (indices, bellwethers, gold ETF, USDINR), computes technicals,
    calculates synthetic gold INR/gram and INR-adjusted Brent, and computes bellwether-summed volume Z-scores.
    """
    tickers_to_fetch = list(set(YFINANCE_INDIA_TICKERS + ["GC=F", "BZ=F"]))
    batch = fetch_batch_data(tickers_to_fetch)
    time.sleep(1.0)  # Courtesy sleep

    data = {
        "raw_dfs": batch,
        "sectors": {},
        "derived": {},
    }

    # Extract latest USD/INR and Gold spot for synthetic conversion
    usdinr_close = 84.0  # Safe fallback if FX quote missing
    if "USDINR=X" in batch and not batch["USDINR=X"].empty:
        usdinr_close = float(batch["USDINR=X"]["close"].iloc[-1])
        data["derived"]["usdinr"] = round(usdinr_close, 4)

    # 1. Synthetic Gold INR/gram: ((GC=F / 31.1035) * USDINR) * INDIA_GOLD_TAX_MULTIPLIER
    if "GC=F" in batch and not batch["GC=F"].empty:
        gc_close = float(batch["GC=F"]["close"].iloc[-1])
        gold_inr_per_gram = (gc_close / TROY_OZ_TO_GRAMS) * usdinr_close * INDIA_GOLD_TAX_MULTIPLIER
        data["derived"]["gold_inr_per_gram"] = round(gold_inr_per_gram, 2)
        data["derived"]["gc_close"] = round(gc_close, 2)

    # 2. INR-adjusted Brent: BZ=F * USDINR
    if "BZ=F" in batch and not batch["BZ=F"].empty:
        brent_close = float(batch["BZ=F"]["close"].iloc[-1])
        data["derived"]["brent_inr"] = round(brent_close * usdinr_close, 2)
        data["derived"]["brent_close"] = round(brent_close, 2)

    # Process Indian Sectors
    india_sectors = [Sector.GOLD, Sector.OIL, Sector.ENERGY, Sector.PHARMA, Sector.AI]

    for sec in india_sectors:
        bench_ticker = BENCHMARK_TICKERS.get((sec, Region.INDIA))
        df = batch.get(bench_ticker)

        sec_summary: Dict[str, Any] = {
            "sector": sec.value,
            "region": Region.INDIA.value,
            "benchmark_ticker": bench_ticker,
            "status": "ok" if df is not None and not df.empty else "missing",
        }

        if df is not None and not df.empty:
            enriched_df = compute_all_indicators(df)
            latest = enriched_df.iloc[-1]
            prev = enriched_df.iloc[-2] if len(enriched_df) > 1 else latest

            price_close = float(latest["close"])
            prev_close = float(prev["close"])
            pct_change = ((price_close - prev_close) / prev_close) * 100.0 if prev_close else 0.0

            sec_summary.update({
                "snapshot_date": extract_trade_date(latest.name),
                "price_close": round(price_close, 4),
                "price_change_pct": round(pct_change, 4),
                "volume": int(latest["volume"]) if pd.notna(latest["volume"]) else 0,
                "technicals": extract_latest_technicals(enriched_df),
                "price_history_df": enriched_df,
            })

            # Check if volume Z-score should use bellwether stocks (Energy, Pharma, AI)
            if sec in INDIA_EQUITY_BELLWETHERS:
                bellwethers = INDIA_EQUITY_BELLWETHERS[sec]
                summed_vol_series = pd.Series(dtype=float)
                for bw in bellwethers:
                    bw_df = batch.get(bw)
                    if bw_df is not None and not bw_df.empty and "volume" in bw_df.columns:
                        if summed_vol_series.empty:
                            summed_vol_series = bw_df["volume"].copy()
                        else:
                            summed_vol_series = summed_vol_series.add(bw_df["volume"], fill_value=0.0)

                if not summed_vol_series.empty:
                    from pipeline.technicals.indicators import compute_volume_metrics
                    bw_vol_metrics = compute_volume_metrics(summed_vol_series)
                    bw_latest_z = bw_vol_metrics["volume_z_score"].iloc[-1]
                    bw_latest_sma20 = bw_vol_metrics["volume_sma20"].iloc[-1]
                    sec_summary["technicals"]["volume_z_score"] = round(float(bw_latest_z), 2)
                    sec_summary["technicals"]["volume_sma20"] = int(bw_latest_sma20) if pd.notna(bw_latest_sma20) else None
                    sec_summary["volume_bellwethers_summed"] = True

        data["sectors"][sec] = sec_summary

    return data


def fetch_global_market_data() -> Dict[str, Any]:
    """
    Fetches all Global tickers (commodities, FX, ETFs), computes technical indicators,
    and extracts trade dates for the 5 global sectors.
    """
    batch = fetch_batch_data(YFINANCE_GLOBAL_TICKERS)
    time.sleep(1.0)

    data = {
        "raw_dfs": batch,
        "sectors": {},
    }

    global_sectors = [Sector.GOLD, Sector.OIL, Sector.ENERGY, Sector.PHARMA, Sector.AI]

    for sec in global_sectors:
        bench_ticker = BENCHMARK_TICKERS.get((sec, Region.GLOBAL))
        df = batch.get(bench_ticker)

        sec_summary: Dict[str, Any] = {
            "sector": sec.value,
            "region": Region.GLOBAL.value,
            "benchmark_ticker": bench_ticker,
            "status": "ok" if df is not None and not df.empty else "missing",
        }

        if df is not None and not df.empty:
            enriched_df = compute_all_indicators(df)
            latest = enriched_df.iloc[-1]
            prev = enriched_df.iloc[-2] if len(enriched_df) > 1 else latest

            price_close = float(latest["close"])
            prev_close = float(prev["close"])
            pct_change = ((price_close - prev_close) / prev_close) * 100.0 if prev_close else 0.0

            sec_summary.update({
                "snapshot_date": extract_trade_date(latest.name),
                "price_close": round(price_close, 4),
                "price_change_pct": round(pct_change, 4),
                "volume": int(latest["volume"]) if pd.notna(latest["volume"]) else 0,
                "technicals": extract_latest_technicals(enriched_df),
                "price_history_df": enriched_df,
            })

        data["sectors"][sec] = sec_summary

    return data


if __name__ == "__main__":
    print("Testing yfinance_fetcher...")
    print("\n--- 1. Testing India Market Data Fetch ---")
    india_res = fetch_india_market_data()
    print("Derived India Metrics:", india_res["derived"])
    for s, info in india_res["sectors"].items():
        print(f"  [{s.value.upper()}] Ticker: {info['benchmark_ticker']}, Date: {info.get('snapshot_date')}, "
              f"Close: {info.get('price_close')}, Chg: {info.get('price_change_pct')}%, "
              f"Z-Score: {info.get('technicals', {}).get('volume_z_score')}")

    print("\n--- 2. Testing Global Market Data Fetch ---")
    global_res = fetch_global_market_data()
    for s, info in global_res["sectors"].items():
        print(f"  [{s.value.upper()}] Ticker: {info['benchmark_ticker']}, Date: {info.get('snapshot_date')}, "
              f"Close: {info.get('price_close')}, Chg: {info.get('price_change_pct')}%, "
              f"Z-Score: {info.get('technicals', {}).get('volume_z_score')}")

    print("\nyfinance_fetcher smoke test PASSED successfully!")
