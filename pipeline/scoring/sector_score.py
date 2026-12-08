"""Deterministic quantitative scoring engine for sectors (0-100 scale).

Formula (Section 5.1):
    SectorScore = 0.40 * S_fundamental + 0.30 * S_technical + 0.30 * S_macro_sentiment
All sub-scores and composite score are strictly bounded to [0.0, 100.0].
"""

import math
from typing import Any, Dict, Optional

from pipeline.config import SECTOR_PE_MEDIANS, Region, Sector
from pipeline.scoring.normalizers import clamp, compute_pe_score, linear_map, safe_div


def compute_technical_sub_score(
    price_close: Optional[float],
    sma_50: Optional[float],
    sma_200: Optional[float],
    rsi_14: Optional[float],
) -> float:
    """
    Computes S_technical in [0.0, 100.0].
    Components (25% each):
      1. Price vs SMA-50
      2. Price vs SMA-200
      3. Golden/Death cross (SMA-50 vs SMA-200)
      4. RSI-14 momentum curve
    """
    # 1. Price vs SMA-50 (25%)
    if price_close is not None and sma_50 is not None and sma_50 > 0:
        pct_diff_50 = (price_close - sma_50) / sma_50
        # +10% diff -> 100, -10% diff -> 0
        w_sma50 = clamp(50.0 + (pct_diff_50 * 500.0), 0.0, 100.0)
    else:
        w_sma50 = 50.0

    # 2. Price vs SMA-200 (25%)
    if price_close is not None and sma_200 is not None and sma_200 > 0:
        pct_diff_200 = (price_close - sma_200) / sma_200
        # +15% diff -> 100, -15% diff -> 0
        w_sma200 = clamp(50.0 + (pct_diff_200 * 333.33), 0.0, 100.0)
    else:
        w_sma200 = 50.0

    # 3. SMA-50 vs SMA-200 Cross Alignment (25%)
    if sma_50 is not None and sma_200 is not None and sma_200 > 0:
        cross_diff = (sma_50 - sma_200) / sma_200
        # Golden Cross (> 0): >50. Death Cross (< 0): <50.
        w_cross = clamp(50.0 + (cross_diff * 500.0), 0.0, 100.0)
    else:
        w_cross = 50.0

    # 4. RSI-14 Curve Mapping (25%)
    if rsi_14 is not None and isinstance(rsi_14, (int, float)) and not math.isnan(rsi_14):
        # Directly bounded RSI-14 (0 to 100)
        w_rsi = clamp(float(rsi_14), 0.0, 100.0)
    else:
        w_rsi = 50.0

    score = 0.25 * w_sma50 + 0.25 * w_sma200 + 0.25 * w_cross + 0.25 * w_rsi
    return round(clamp(score, 0.0, 100.0), 2)


def compute_macro_sentiment_sub_score(
    news_sentiment: Optional[float],
    article_count: int,
    macro_context: Optional[Dict[str, Any]] = None,
) -> float:
    """
    Computes S_macro_sentiment in [0.0, 100.0].
    Components:
      - News Sentiment (45%): -1.0 to +1.0 mapped to 0 to 100.
      - News Volume Intensity (20%): conviction amplifier.
      - Macro Correlator Tailwinds (35%): macro tailwinds/headwinds.
    """
    macro_context = macro_context or {}

    # 1. News Sentiment (45%)
    if news_sentiment is not None and isinstance(news_sentiment, (int, float)) and not math.isnan(news_sentiment):
        s_sentiment = linear_map(news_sentiment, -1.0, 1.0, 0.0, 100.0, default=50.0)
    else:
        s_sentiment = 50.0

    # 2. News Volume Intensity (20%)
    # Higher article count amplifies conviction toward the prevailing sentiment
    count = max(0, int(article_count)) if isinstance(article_count, (int, float)) else 0
    if count == 0:
        s_volume = 50.0
    else:
        # Scale volume from 40 (1 article) to 80 (>=10 articles)
        s_volume = linear_map(min(count, 10), 1, 10, 45.0, 75.0, default=50.0)

    # 3. Macro Tailwinds (35%)
    # Check if a custom macro score was passed, otherwise compute neutral 50.0
    s_macro = float(macro_context.get("macro_tailwind_score", 50.0))
    s_macro = clamp(s_macro, 0.0, 100.0, default=50.0)

    score = 0.45 * s_sentiment + 0.20 * s_volume + 0.35 * s_macro
    return round(clamp(score, 0.0, 100.0), 2)


def compute_commodity_fundamental_score(
    sector: Sector,
    sector_specific_json: Dict[str, Any],
) -> float:
    """
    Computes S_fundamental for commodity sectors (Gold and Oil).
    """
    data = sector_specific_json or {}

    if sector == Sector.GOLD:
        # Gold Drivers: real_yield (40%), DXY (35%), CPI YoY (25%)
        # Lower real yield is bullish for gold
        us_10y = data.get("us_10y_yield")
        cpi = data.get("cpi_yoy")
        real_yield = data.get("real_yield")
        if real_yield is None and us_10y is not None and cpi is not None:
            real_yield = float(us_10y) - float(cpi)

        if real_yield is not None:
            # Baseline: 2% real yield -> 50. 0% -> 75. 4% -> 25.
            s_yield = clamp(50.0 - (float(real_yield) - 2.0) * 12.5, 0.0, 100.0)
        else:
            s_yield = 50.0

        # Weaker Dollar (DXY) is bullish for gold
        dxy = data.get("dxy")
        if dxy is not None and dxy > 0:
            # Baseline: DXY 100 -> 50. 95 -> 70. 105 -> 30.
            s_dxy = clamp(50.0 - (float(dxy) - 100.0) * 4.0, 0.0, 100.0)
        else:
            s_dxy = 50.0

        # Higher CPI YoY inflation is bullish for gold
        if cpi is not None:
            # Baseline: 3% -> 50. 5% -> 70. 1% -> 30.
            s_cpi = clamp(50.0 + (float(cpi) - 3.0) * 10.0, 0.0, 100.0)
        else:
            s_cpi = 50.0

        score = 0.40 * s_yield + 0.35 * s_dxy + 0.25 * s_cpi
        return round(clamp(score, 0.0, 100.0), 2)

    elif sector == Sector.OIL:
        # Oil Drivers: inventory delta (50%), production (25%), Brent-WTI spread (25%)
        # Inventory draw (negative delta) is bullish. Build is bearish.
        inv_delta = data.get("eia_inventory_change_mb")
        if inv_delta is not None and not math.isnan(float(inv_delta)):
            # -4 MB draw -> 70. +4 MB build -> 30.
            s_inv = clamp(50.0 - (float(inv_delta) * 5.0), 10.0, 90.0)
        else:
            s_inv = 50.0

        # Production trend: higher production increases supply pressure
        prod = data.get("eia_production_mbpd")
        if prod is not None and prod > 0:
            # Baseline: 13.0 mbpd -> 50. 14.5 mbpd -> 35. 11.5 mbpd -> 65.
            s_prod = clamp(50.0 - (float(prod) - 13.0) * 10.0, 20.0, 80.0)
        else:
            s_prod = 50.0

        # Brent-WTI Spread
        spread = data.get("brent_wti_spread")
        if spread is not None:
            # Baseline: $4.00 spread -> 50. $7 spread -> 65. $1 spread -> 35.
            s_spread = clamp(50.0 + (float(spread) - 4.0) * 5.0, 20.0, 80.0)
        else:
            s_spread = 50.0

        score = 0.50 * s_inv + 0.25 * s_prod + 0.25 * s_spread
        return round(clamp(score, 0.0, 100.0), 2)

    return 50.0


def compute_equity_fundamental_score(
    sector: Sector,
    region: Region,
    current_pe: Optional[float],
    historical_median_pe: Optional[float] = None,
    sector_specific_json: Optional[Dict[str, Any]] = None,
) -> float:
    """
    Computes S_fundamental for equity sectors (Energy, Pharma, AI).
    - India: current index P/E vs jugaad-data 1Y median.
    - Global: current P/E vs SECTOR_PE_MEDIANS baseline from config.py.
    - Handles partial/missing fields gracefully (defaults missing sub-signals to 50.0).
    """
    sector_specific_json = sector_specific_json or {}

    # Determine reference median P/E
    ref_median = historical_median_pe
    if ref_median is None or ref_median <= 0:
        key = f"{sector.value}_{region.value}"
        ref_median = SECTOR_PE_MEDIANS.get(key)

    # 1. Valuation Component (60%)
    s_pe = compute_pe_score(current_pe, ref_median, default=50.0)

    # 2. Financial Quality / Earnings Quality Component (40%)
    # Checks debt-to-equity, free cash flow, margin or revenue growth if available
    quality_signals = []

    # Debt-to-equity: lower is better (baseline 1.0 -> 50)
    de_ratio = sector_specific_json.get("avg_de_ratio") or sector_specific_json.get("de_ratio")
    if de_ratio is not None and isinstance(de_ratio, (int, float)) and de_ratio >= 0:
        s_de = clamp(50.0 - (float(de_ratio) - 1.0) * 20.0, 10.0, 90.0)
        quality_signals.append(s_de)

    # Revenue growth YoY: higher is better (baseline 10% -> 50)
    rev_growth = (
        sector_specific_json.get("avg_revenue_growth_yoy")
        or sector_specific_json.get("revenue_growth_yoy")
        or sector_specific_json.get("nvda_revenue_growth_yoy")
    )
    if rev_growth is not None and isinstance(rev_growth, (int, float)):
        s_growth = clamp(50.0 + (float(rev_growth) - 10.0) * 1.5, 10.0, 90.0)
        quality_signals.append(s_growth)

    # Dividend yield / FCF yield
    div_yield = sector_specific_json.get("avg_dividend_yield") or sector_specific_json.get("dividend_yield")
    if div_yield is not None and isinstance(div_yield, (int, float)) and div_yield >= 0:
        s_div = clamp(40.0 + (float(div_yield) * 10.0), 20.0, 80.0)
        quality_signals.append(s_div)

    if quality_signals:
        s_quality = sum(quality_signals) / float(len(quality_signals))
    else:
        # Default missing financial quality sub-signals to 50.0
        s_quality = 50.0

    score = 0.60 * s_pe + 0.40 * s_quality
    return round(clamp(score, 0.0, 100.0), 2)


def compute_sector_scores(
    sector: Sector,
    region: Region,
    price_close: Optional[float],
    sma_50: Optional[float],
    sma_200: Optional[float],
    rsi_14: Optional[float],
    current_pe: Optional[float] = None,
    median_pe: Optional[float] = None,
    news_sentiment: Optional[float] = None,
    news_article_count: int = 0,
    sector_specific_json: Optional[Dict[str, Any]] = None,
    macro_context: Optional[Dict[str, Any]] = None,
) -> Dict[str, float]:
    """
    Computes all 3 sub-scores and the composite SectorScore (0 to 100).
    Guaranteed to return bounded floats with zero NaN or Inf.
    """
    sector_specific_json = sector_specific_json or {}
    macro_context = macro_context or {}

    # Technical sub-score
    s_tech = compute_technical_sub_score(price_close, sma_50, sma_200, rsi_14)

    # Macro/sentiment sub-score
    s_macro_sent = compute_macro_sentiment_sub_score(news_sentiment, news_article_count, macro_context)

    # Fundamental sub-score
    if sector in (Sector.GOLD, Sector.OIL):
        s_fund = compute_commodity_fundamental_score(sector, sector_specific_json)
    else:
        s_fund = compute_equity_fundamental_score(sector, region, current_pe, median_pe, sector_specific_json)

    # Composite: 40% Fundamental + 30% Technical + 30% Macro/Sentiment
    total = 0.40 * s_fund + 0.30 * s_tech + 0.30 * s_macro_sent
    s_total = round(clamp(total, 0.0, 100.0), 2)

    return {
        "score_fundamental": s_fund,
        "score_technical": s_tech,
        "score_macro_sentiment": s_macro_sent,
        "score_total": s_total,
    }
