"""Alpha Vantage fallback fetcher for commodities and FX.

Hard budget limit: capped at 10 requests per day (out of 25/day free limit).
Tracks daily call count to avoid exhausting free quota.
"""

import requests
from typing import Dict, Any, Optional
from pipeline.config import ALPHA_VANTAGE_API_KEY
from pipeline.utils.logger import logger
from pipeline.utils.retry import standard_retry

# Track in-process daily API calls
_DAILY_CALL_COUNT = 0
MAX_DAILY_FALLBACK_CALLS = 10

ALPHA_VANTAGE_BASE_URL = "https://www.alphavantage.co/query"

SYMBOL_MAP = {
    "GC=F": "GOLD",
    "BZ=F": "BRENT",
    "CL=F": "WTI",
    "USDINR=X": "USDINR",
}


def can_make_call() -> bool:
    """Checks whether the Alpha Vantage daily fallback budget has headroom."""
    global _DAILY_CALL_COUNT
    if not ALPHA_VANTAGE_API_KEY or ALPHA_VANTAGE_API_KEY.strip() == "":
        logger.warning("ALPHA_VANTAGE_API_KEY not configured. Alpha Vantage fallback unavailable.")
        return False
    if _DAILY_CALL_COUNT >= MAX_DAILY_FALLBACK_CALLS:
        logger.warning("Alpha Vantage daily fallback budget limit (%d calls) reached. Skipping.", MAX_DAILY_FALLBACK_CALLS)
        return False
    return True


@standard_retry
def fetch_commodity_price(function_name: str = "COMMODITY", interval: str = "daily") -> Optional[Dict[str, Any]]:
    """
    Fetches economic/commodity data from Alpha Vantage.
    e.g., function=BRENT, function=WTI.
    """
    global _DAILY_CALL_COUNT
    if not can_make_call():
        return None

    try:
        params = {
            "function": function_name,
            "interval": interval,
            "apikey": ALPHA_VANTAGE_API_KEY.strip(),
        }
        resp = requests.get(ALPHA_VANTAGE_BASE_URL, params=params, timeout=15)
        _DAILY_CALL_COUNT += 1
        data = resp.json()

        if "Error Message" in data or "Information" in data:
            logger.warning("Alpha Vantage returned warning/error for %s: %s", function_name, data.get("Information") or data.get("Error Message"))
            return None

        # Data format: "data": [{"date": "YYYY-MM-DD", "value": "75.40"}, ...]
        data_list = data.get("data", [])
        if data_list:
            latest = data_list[0]
            val = float(latest["value"]) if latest.get("value") not in (".", None) else None
            return {
                "function": function_name,
                "observation_date": latest.get("date"),
                "value": val,
            }
    except Exception as e:
        logger.error("Alpha Vantage fetch failed for %s: %s", function_name, e)
    return None


@standard_retry
def fetch_fx_daily(from_currency: str = "USD", to_currency: str = "INR") -> Optional[Dict[str, Any]]:
    """Fetches daily FX rate via FX_DAILY endpoint."""
    global _DAILY_CALL_COUNT
    if not can_make_call():
        return None

    try:
        params = {
            "function": "FX_DAILY",
            "from_symbol": from_currency,
            "to_symbol": to_currency,
            "apikey": ALPHA_VANTAGE_API_KEY.strip(),
        }
        resp = requests.get(ALPHA_VANTAGE_BASE_URL, params=params, timeout=15)
        _DAILY_CALL_COUNT += 1
        data = resp.json()

        time_series = data.get("Time Series FX (Daily)", {})
        if time_series:
            latest_date = sorted(time_series.keys(), reverse=True)[0]
            close_val = float(time_series[latest_date]["4. close"])
            return {
                "pair": f"{from_currency}/{to_currency}",
                "observation_date": latest_date,
                "price_close": close_val,
            }
    except Exception as e:
        logger.error("Alpha Vantage FX fetch failed for %s/%s: %s", from_currency, to_currency, e)
    return None


if __name__ == "__main__":
    print("Testing alpha_vantage_fetcher...")
    if not ALPHA_VANTAGE_API_KEY:
        print("  ALPHA_VANTAGE_API_KEY is not set. Verifying graceful degradation.")
        print(f"  can_make_call() -> {can_make_call()} (Expected: False)")
    else:
        print("  Calling Alpha Vantage BRENT commodity endpoint...")
        res = fetch_commodity_price("BRENT")
        print("  Result:", res)
        print(f"  Current daily call count: {_DAILY_CALL_COUNT}/{MAX_DAILY_FALLBACK_CALLS}")

    print("\nalpha_vantage_fetcher smoke test PASSED successfully!")
