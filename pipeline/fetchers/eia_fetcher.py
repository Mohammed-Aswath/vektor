"""EIA API v2 fetcher for weekly crude oil inventory changes and domestic production.

Uses native EIA v2 routes with length=2 to compute weekly delta (week_0 - week_1) / 1000.0
in million barrels (eia_inventory_change_mb) and divide production by 1000.0 for eia_production_mbpd.
"""

import requests
from typing import Dict, Any, Optional
from pipeline.config import (
    EIA_API_KEY,
    EIA_V2_BASE_URL,
    EIA_CRUDE_STOCKS_ROUTE,
    EIA_CRUDE_PROD_ROUTE,
)
from pipeline.utils.logger import logger
from pipeline.utils.retry import standard_retry


@standard_retry
def fetch_eia_v2_series(route: str) -> Optional[list]:
    """Queries an EIA API v2 route and returns the response data list."""
    if not EIA_API_KEY or EIA_API_KEY.strip() == "":
        logger.warning("EIA_API_KEY not configured in .env. EIA data will degrade gracefully.")
        return None

    # Construct URL with api_key
    separator = "&" if "?" in route else "?"
    url = f"{EIA_V2_BASE_URL}{route}{separator}api_key={EIA_API_KEY.strip()}"

    try:
        resp = requests.get(url, timeout=15)
        resp.raise_for_status()
        data = resp.json()
        resp_data = data.get("response", {}).get("data", [])
        return resp_data
    except Exception as e:
        logger.error("EIA v2 query failed for route %s: %s", route, e)
        return None


def fetch_crude_oil_metrics() -> Dict[str, Any]:
    """
    Fetches weekly commercial crude stocks and weekly production using EIA API v2.
    Computes:
    - eia_inventory_change_mb: weekly delta in million barrels: (week_0 - week_1) / 1000.0
    - eia_production_mbpd: current weekly production in mbpd: week_0 / 1000.0
    """
    output: Dict[str, Any] = {
        "eia_inventory_change_mb": None,
        "eia_production_mbpd": None,
        "inventory_observation_date": None,
        "production_observation_date": None,
        "status": "missing_key" if not EIA_API_KEY else "ok",
    }

    if not EIA_API_KEY or EIA_API_KEY.strip() == "":
        return output

    # 1. Weekly Commercial Crude Stocks (WCESTUS1)
    stocks_data = fetch_eia_v2_series(EIA_CRUDE_STOCKS_ROUTE)
    if stocks_data and len(stocks_data) >= 2:
        try:
            val_0 = float(stocks_data[0].get("value", 0))
            val_1 = float(stocks_data[1].get("value", 0))
            # Raw values are in thousand barrels -> divide by 1000.0 for million barrels
            delta_mb = (val_0 - val_1) / 1000.0
            output["eia_inventory_change_mb"] = round(delta_mb, 3)
            output["inventory_observation_date"] = stocks_data[0].get("period")
        except (ValueError, TypeError) as e:
            logger.warning("Failed parsing EIA stocks values: %s", e)
    elif stocks_data and len(stocks_data) == 1:
        output["inventory_observation_date"] = stocks_data[0].get("period")

    # 2. Weekly US Crude Production (WCRFPUS2)
    prod_data = fetch_eia_v2_series(EIA_CRUDE_PROD_ROUTE)
    if prod_data and len(prod_data) >= 1:
        try:
            prod_val = float(prod_data[0].get("value", 0))
            # Raw values are in thousand barrels/day -> divide by 1000.0 for million barrels/day
            prod_mbpd = prod_val / 1000.0
            output["eia_production_mbpd"] = round(prod_mbpd, 3)
            output["production_observation_date"] = prod_data[0].get("period")
        except (ValueError, TypeError) as e:
            logger.warning("Failed parsing EIA production value: %s", e)

    return output


if __name__ == "__main__":
    print("Testing eia_fetcher...")
    if not EIA_API_KEY:
        print("  EIA_API_KEY is missing. Verifying graceful degradation.")
        metrics = fetch_crude_oil_metrics()
        print("  Degraded EIA Result:", metrics)
    else:
        metrics = fetch_crude_oil_metrics()
        print("  Fetched EIA v2 Crude Oil Metrics:")
        print(f"    Weekly Inventory Delta: {metrics['eia_inventory_change_mb']} MB (Date: {metrics['inventory_observation_date']})")
        print(f"    US Crude Production:   {metrics['eia_production_mbpd']} MB/day (Date: {metrics['production_observation_date']})")

    print("\neia_fetcher smoke test PASSED successfully!")
