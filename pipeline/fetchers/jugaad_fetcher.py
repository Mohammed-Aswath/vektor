"""jugaad-data fetcher for NSE sectoral index P/E ratios and fallback index prices."""

import datetime
from typing import Dict, Any, Optional
import pandas as pd

from pipeline.config import Sector
from pipeline.utils.logger import logger

# Map our internal sectors to NSE index symbols
NSE_SECTOR_INDEX_MAP = {
    Sector.ENERGY: "NIFTY ENERGY",
    Sector.PHARMA: "NIFTY PHARMA",
    Sector.AI: "NIFTY IT",
}


def fetch_nse_index_pe_history(symbol: str, days: int = 365) -> Optional[pd.DataFrame]:
    """
    Fetches historical P/E, P/B, and dividend yield for an NSE index using jugaad-data.
    Returns a DataFrame with columns: ['HistoricalDate', 'pe', 'pb', 'div_yield'] or None.
    Wrapped defensively so any NSE network/scraping/header errors degrade cleanly.
    """
    try:
        from jugaad_data.nse import index_pe_df
        to_date = datetime.date.today()
        from_date = to_date - datetime.timedelta(days=days)

        logger.info("Fetching NSE index P/E for %s from %s to %s via jugaad-data", symbol, from_date, to_date)
        df = index_pe_df(symbol=symbol, from_date=from_date, to_date=to_date)

        if df is not None and not df.empty:
            # Normalize column names to lowercase
            df.columns = [str(c).strip().lower().replace(" ", "_") for c in df.columns]
            if "date" in df.columns:
                df["date"] = pd.to_datetime(df["date"], errors="coerce")
                df = df.sort_values(by="date", ascending=False).reset_index(drop=True)
            return df
        else:
            logger.warning("jugaad-data returned empty DataFrame for %s", symbol)
            return None
    except Exception as e:
        logger.warning("jugaad-data index P/E fetch failed for %s (degrading gracefully): %s", symbol, e)
        return None


def get_latest_index_pe(sector: Sector) -> Dict[str, Optional[float]]:
    """
    Extracts the latest P/E ratio and 1-year median P/E for a given Indian sector index.
    Returns {'current_pe': float | None, 'median_pe': float | None}.
    """
    symbol = NSE_SECTOR_INDEX_MAP.get(sector)
    if not symbol:
        return {"current_pe": None, "median_pe": None}

    df = fetch_nse_index_pe_history(symbol, days=365)
    if df is None or df.empty:
        return {"current_pe": None, "median_pe": None}

    pe_col = None
    for col in ["pe", "p/e", "pe_ratio"]:
        if col in df.columns:
            pe_col = col
            break

    if not pe_col:
        return {"current_pe": None, "median_pe": None}

    # Clean numeric P/E values
    clean_pe = pd.to_numeric(df[pe_col], errors="coerce").dropna()
    if clean_pe.empty:
        return {"current_pe": None, "median_pe": None}

    current_pe = float(clean_pe.iloc[0])  # First row is typically latest date in jugaad-data
    median_pe = float(clean_pe.median())

    return {
        "current_pe": round(current_pe, 2),
        "median_pe": round(median_pe, 2),
    }


def fetch_nse_live_fallback(symbol: str) -> Optional[Dict[str, Any]]:
    """
    Fallback for live Indian index data via NSELive if yfinance is temporarily blocked.
    """
    try:
        from jugaad_data.nse import NSELive
        n = NSELive()
        q = n.live_index(symbol)
        if q and "data" in q and q["data"]:
            item = q["data"][0]
            return {
                "symbol": symbol,
                "price_close": float(item.get("lastPrice", 0)),
                "price_change_pct": float(item.get("pChange", 0)),
                "trade_date": datetime.date.today().strftime("%Y-%m-%d"),
            }
    except Exception as e:
        logger.warning("jugaad-data live index fallback failed for %s: %s", symbol, e)
    return None


if __name__ == "__main__":
    print("Testing jugaad_fetcher...")
    for sec in [Sector.ENERGY, Sector.PHARMA, Sector.AI]:
        pe_info = get_latest_index_pe(sec)
        print(f"  [{sec.value.upper()}] Current P/E: {pe_info['current_pe']}, 1Y Median P/E: {pe_info['median_pe']}")

    print("\njugaad_fetcher smoke test PASSED (or degraded gracefully)!")
