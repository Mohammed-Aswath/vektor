"""Finnhub API fetcher for global equities (/quote, /stock/metric, /company-news, /news).

Extracts trade dates from quote timestamps ('t'). Does NOT expect sentiment scores from Finnhub.
"""

import datetime
from typing import Dict, List, Any, Optional

import finnhub
from pipeline.config import FINNHUB_API_KEY, FINNHUB_GLOBAL_TICKERS, Sector
from pipeline.utils.logger import logger
from pipeline.utils.retry import standard_retry
from pipeline.utils.market_calendar import extract_trade_date


def get_finnhub_client() -> Optional[finnhub.Client]:
    """Initializes and returns Finnhub client if API key is present."""
    if not FINNHUB_API_KEY or FINNHUB_API_KEY.strip() == "":
        logger.warning("FINNHUB_API_KEY not configured in .env. Finnhub calls will degrade gracefully.")
        return None
    try:
        return finnhub.Client(api_key=FINNHUB_API_KEY.strip())
    except Exception as e:
        logger.error("Failed to initialize Finnhub client: %s", e)
        return None


@standard_retry
def fetch_quote(symbol: str, client: Optional[finnhub.Client] = None) -> Optional[Dict[str, Any]]:
    """Fetches real-time quote (/quote) for a US equity symbol."""
    client = client or get_finnhub_client()
    if not client:
        return None
    try:
        q = client.quote(symbol)
        # q contains: 'c' (current price), 'd' (change), 'dp' (percent change), 'h', 'l', 'o', 'pc', 't' (timestamp)
        if q and q.get("c", 0) > 0:
            trade_date = extract_trade_date(q.get("t"))
            return {
                "symbol": symbol,
                "price_close": round(float(q["c"]), 4),
                "price_change": round(float(q["d"]), 4) if q.get("d") is not None else 0.0,
                "price_change_pct": round(float(q["dp"]), 4) if q.get("dp") is not None else 0.0,
                "trade_date": trade_date,
                "raw_quote": q,
            }
    except Exception as e:
        logger.error("Finnhub quote fetch failed for %s: %s", symbol, e)
    return None


@standard_retry
def fetch_basic_financials(symbol: str, client: Optional[finnhub.Client] = None) -> Dict[str, Any]:
    """Fetches basic valuation and profitability metrics (/stock/metric) for a symbol."""
    client = client or get_finnhub_client()
    if not client:
        return {}
    try:
        res = client.company_basic_financials(symbol, "all")
        metrics = res.get("metric", {}) if res else {}
        return {
            "pe_ttm": metrics.get("peTTM"),
            "pe_annual": metrics.get("peAnnual"),
            "market_cap_m": metrics.get("marketCapitalization"),  # in millions
            "fcf_ttm": metrics.get("freeCashFlowTTM"),
            "roe_ttm": metrics.get("roeTTM"),
            "gross_margin_ttm": metrics.get("grossMarginTTM"),
            "debt_to_equity_annual": metrics.get("totalDebt/totalEquityAnnual"),
            "revenue_growth_yoy": metrics.get("revenueGrowthYoY"),
        }
    except Exception as e:
        logger.warning("Finnhub basic financials fetch failed for %s: %s", symbol, e)
        return {}


# Alias for backward compatibility
fetch_stock_financials = fetch_basic_financials


@standard_retry
def fetch_company_news(
    symbol: str,
    days_back: int = 3,
    client: Optional[finnhub.Client] = None,
) -> List[Dict[str, Any]]:
    """Fetches recent news articles for a company (/company-news)."""
    client = client or get_finnhub_client()
    if not client:
        return []
    try:
        to_date = datetime.date.today().strftime("%Y-%m-%d")
        from_date = (datetime.date.today() - datetime.timedelta(days=days_back)).strftime("%Y-%m-%d")

        articles = client.company_news(symbol, _from=from_date, to=to_date)
        results = []
        if articles and isinstance(articles, list):
            for art in articles[:10]:  # limit to top 10 articles
                results.append({
                    "title": art.get("headline", "").strip(),
                    "url": art.get("url", "").strip(),
                    "source_name": art.get("source", "Finnhub"),
                    "published_date": extract_trade_date(art.get("datetime")),
                    "summary_snippet": (art.get("summary", "") or "")[:200].strip(),
                    "symbol": symbol,
                })
        return results
    except Exception as e:
        logger.warning("Finnhub company news fetch failed for %s: %s", symbol, e)
        return []


@standard_retry
def fetch_market_news(category: str = "general", client: Optional[finnhub.Client] = None) -> List[Dict[str, Any]]:
    """Fetches general market news (/news)."""
    client = client or get_finnhub_client()
    if not client:
        return []
    try:
        articles = client.general_news(category, min_id=0)
        results = []
        if articles and isinstance(articles, list):
            for art in articles[:20]:
                results.append({
                    "title": art.get("headline", "").strip(),
                    "url": art.get("url", "").strip(),
                    "source_name": art.get("source", "Finnhub"),
                    "published_date": extract_trade_date(art.get("datetime")),
                    "summary_snippet": (art.get("summary", "") or "")[:200].strip(),
                    "category": category,
                })
        return results
    except Exception as e:
        logger.warning("Finnhub market news fetch failed: %s", e)
        return []


fetch_general_news = fetch_market_news


def fetch_all_global_bellwethers() -> Dict[str, Any]:
    """
    Orchestrates fetching quotes, fundamentals, and recent company news for all
    global bellwethers (NVDA, MSFT, GOOGL, LLY, PFE).
    Total API calls: 5 quotes + 5 financials + 5 company news + 2 general news = 17 calls.
    """
    client = get_finnhub_client()
    if not client:
        return {"status": "degraded_missing_key", "tickers": {}, "general_news": []}

    output: Dict[str, Any] = {"status": "ok", "tickers": {}, "general_news": []}

    for ticker in FINNHUB_GLOBAL_TICKERS:
        quote = fetch_quote(client, ticker)
        financials = fetch_basic_financials(client, ticker)
        news = fetch_company_news(client, ticker, days_back=2)

        output["tickers"][ticker] = {
            "quote": quote,
            "financials": financials,
            "news": news,
        }

    output["general_news"] = fetch_market_news(client, category="general")
    return output


if __name__ == "__main__":
    print("Testing finnhub_fetcher...")
    client = get_finnhub_client()
    if not client:
        print("  WARNING: FINNHUB_API_KEY is missing or invalid. Verifying graceful degradation.")
        res = fetch_all_global_bellwethers()
        print("  Degraded result status:", res["status"])
    else:
        print("  Testing live quote for NVDA...")
        q = fetch_quote(client, "NVDA")
        print("  NVDA Quote:", q)
        print("  Testing NVDA Financials...")
        fin = fetch_basic_financials(client, "NVDA")
        print("  NVDA Financials (sample):", {k: fin[k] for k in list(fin.keys())[:4]})
        print("  Testing NVDA News...")
        news = fetch_company_news(client, "NVDA", days_back=2)
        print(f"  Fetched {len(news)} NVDA news items.")
        if news:
            print(f"  Top Headline: {news[0]['title']} ({news[0]['published_date']})")

    print("\nfinnhub_fetcher smoke test finished successfully!")
