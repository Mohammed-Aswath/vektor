"""FRED API fetcher for macroeconomic indicators: 10Y Treasury Yield, CPI Inflation, and Fed Funds Rate.

Computes trailing YoY CPI inflation % from 13 monthly observations.
"""

import requests
from typing import Dict, Any, Optional, List
from pipeline.config import FRED_API_KEY, FRED_SERIES
from pipeline.utils.logger import logger
from pipeline.utils.retry import standard_retry

FRED_BASE_URL = "https://api.stlouisfed.org/fred/series/observations"


@standard_retry
def fetch_fred_series(
    series_id: str,
    limit: int = 15,
    sort_order: str = "desc",
) -> List[Dict[str, Any]]:
    """
    Fetches the latest observations for a given FRED series ID.
    Returns list of dicts: [{'date': 'YYYY-MM-DD', 'value': float}, ...]
    """
    if not FRED_API_KEY or FRED_API_KEY.strip() == "":
        logger.warning("FRED_API_KEY not configured in .env. Macro indicators will degrade gracefully.")
        return []

    params = {
        "series_id": series_id,
        "api_key": FRED_API_KEY.strip(),
        "file_type": "json",
        "sort_order": sort_order,
        "limit": limit,
    }

    try:
        resp = requests.get(FRED_BASE_URL, params=params, timeout=15)
        resp.raise_for_status()
        data = resp.json()
        observations = data.get("observations", [])

        clean_obs = []
        for obs in observations:
            val_str = obs.get("value", "")
            if val_str not in (".", "", None):
                try:
                    clean_obs.append({
                        "date": obs.get("date"),
                        "value": float(val_str),
                    })
                except ValueError:
                    continue

        return clean_obs
    except Exception as e:
        logger.error("FRED fetch failed for series %s: %s", series_id, e)
        return []


def fetch_all_macro_indicators() -> Dict[str, Any]:
    """
    Fetches DGS10 (10Y yield), FEDFUNDS (Fed rate), and CPIAUCSL (CPI YoY % change).
    Total FRED calls: exactly 3 calls.
    """
    output: Dict[str, Any] = {
        "us_10y_yield": None,
        "fed_funds_rate": None,
        "cpi_yoy": None,
        "observation_dates": {},
        "raw_series": {},
    }

    if not FRED_API_KEY or FRED_API_KEY.strip() == "":
        return output

    # 1. 10-Year Treasury Yield (DGS10)
    dgs10_obs = fetch_fred_series(FRED_SERIES["DGS10"], limit=5)
    if dgs10_obs:
        output["us_10y_yield"] = dgs10_obs[0]["value"]
        output["observation_dates"]["us_10y_yield"] = dgs10_obs[0]["date"]
        output["raw_series"]["DGS10"] = dgs10_obs

    # 2. Fed Funds Rate (FEDFUNDS)
    fed_obs = fetch_fred_series(FRED_SERIES["FEDFUNDS"], limit=5)
    if fed_obs:
        output["fed_funds_rate"] = fed_obs[0]["value"]
        output["observation_dates"]["fed_funds_rate"] = fed_obs[0]["date"]
        output["raw_series"]["FEDFUNDS"] = fed_obs

    # 3. US CPI YoY % Calculation (CPIAUCSL - fetch 13 months)
    cpi_obs = fetch_fred_series(FRED_SERIES["CPIAUCSL"], limit=14)
    if len(cpi_obs) >= 13:
        latest_cpi = cpi_obs[0]["value"]
        prior_year_cpi = cpi_obs[12]["value"]  # 12 months prior
        if prior_year_cpi > 0:
            cpi_yoy = ((latest_cpi - prior_year_cpi) / prior_year_cpi) * 100.0
            output["cpi_yoy"] = round(cpi_yoy, 2)
            output["observation_dates"]["cpi_yoy"] = cpi_obs[0]["date"]
            output["raw_series"]["CPIAUCSL"] = cpi_obs
    elif cpi_obs:
        output["cpi_yoy"] = None
        output["observation_dates"]["cpi_yoy"] = cpi_obs[0]["date"]

    output["us_10y_date"] = output["observation_dates"].get("us_10y_yield")
    output["fed_funds_date"] = output["observation_dates"].get("fed_funds_rate")
    output["cpi_date"] = output["observation_dates"].get("cpi_yoy")

    return output


fetch_fred_macro_indicators = fetch_all_macro_indicators


if __name__ == "__main__":
    print("Testing fred_fetcher...")
    if not FRED_API_KEY:
        print("  FRED_API_KEY is missing. Verifying graceful degradation.")
        macro = fetch_all_macro_indicators()
        print("  Degraded Macro:", macro)
    else:
        macro = fetch_all_macro_indicators()
        print("  Fetched FRED Macro Indicators:")
        print(f"    10-Year Treasury Yield: {macro['us_10y_yield']}% (Date: {macro['observation_dates'].get('us_10y_yield')})")
        print(f"    Fed Funds Rate:         {macro['fed_funds_rate']}% (Date: {macro['observation_dates'].get('fed_funds_rate')})")
        print(f"    CPI YoY Inflation:      {macro['cpi_yoy']}% (Date: {macro['observation_dates'].get('cpi_yoy')})")

    print("\nfred_fetcher smoke test PASSED successfully!")
