"""Configuration constants, sector/region enums, ticker mappings, and API endpoints."""

import os
from enum import Enum
from pathlib import Path
from dotenv import load_dotenv

# Load .env file automatically from workspace root
_env_path = Path(__file__).resolve().parent.parent / ".env"
load_dotenv(dotenv_path=_env_path)


class Sector(str, Enum):
    GOLD = "gold"
    OIL = "oil"
    ENERGY = "energy"
    PHARMA = "pharma"
    AI = "ai"


class Region(str, Enum):
    INDIA = "india"
    GLOBAL = "global"


class HypeState(str, Enum):
    TRUE_VALUE = "true_value"
    HYPE_BUBBLE = "hype_bubble"
    TEMPORARY_SETBACK = "temporary_setback"
    STRUCTURAL_DECLINE = "structural_decline"


# Constants
TROY_OZ_TO_GRAMS = 31.1035
INDIA_GOLD_TAX_MULTIPLIER = 1.0918  # 6% basic customs duty + 3% GST: 1.06 * 1.03

# Static historical median P/E baselines for global sectors (Section 5.1.1)
SECTOR_PE_MEDIANS = {
    "energy_global": 14.0,
    "pharma_global": 22.0,
    "ai_global": 30.0,
}

# ------------------------------------------------------------------------------
# Ticker & Asset Mappings
# ------------------------------------------------------------------------------

# Benchmark ticker per (Sector, Region)
BENCHMARK_TICKERS = {
    (Sector.GOLD, Region.INDIA): "GOLDBEES.NS",
    (Sector.GOLD, Region.GLOBAL): "GC=F",
    (Sector.OIL, Region.INDIA): "BZ=F",          # Brent crude proxy for India OMC costs
    (Sector.OIL, Region.GLOBAL): "BZ=F",
    (Sector.ENERGY, Region.INDIA): "^CNXENERGY",
    (Sector.ENERGY, Region.GLOBAL): "XLE",
    (Sector.PHARMA, Region.INDIA): "^CNXPHARMA",
    (Sector.PHARMA, Region.GLOBAL): "XLV",
    (Sector.AI, Region.INDIA): "^CNXIT",
    (Sector.AI, Region.GLOBAL): "SMH",
}

# Indian Equity Sector Bellwether Stocks (for summed volume Z-score computation)
INDIA_EQUITY_BELLWETHERS = {
    Sector.ENERGY: ["NTPC.NS", "TATAPOWER.NS", "ADANIGREEN.NS"],
    Sector.PHARMA: ["SUNPHARMA.NS", "CIPLA.NS", "DRREDDY.NS"],
    Sector.AI: ["TCS.NS", "INFY.NS"],
    Sector.OIL: ["IOC.NS", "BPCL.NS"],  # OMC proxies
}

# All Indian equities & ETFs to fetch via yfinance in the India run
YFINANCE_INDIA_TICKERS = [
    "GOLDBEES.NS",
    "USDINR=X",
    "^CNXENERGY",
    "^CNXPHARMA",
    "^CNXIT",
    "NTPC.NS",
    "TATAPOWER.NS",
    "ADANIGREEN.NS",
    "SUNPHARMA.NS",
    "CIPLA.NS",
    "DRREDDY.NS",
    "TCS.NS",
    "INFY.NS",
    "IOC.NS",
    "BPCL.NS",
]

# All Global commodities, FX, ETFs & bellwethers for the Global run
YFINANCE_GLOBAL_TICKERS = [
    "GC=F",       # COMEX Gold Futures
    "BZ=F",       # Brent Crude Futures
    "CL=F",       # WTI Crude Futures
    "DX-Y.NYB",   # US Dollar Index
    "USDINR=X",   # FX Rate
    "XLE",        # Energy Select Sector SPDR ETF
    "ICLN",       # iShares Global Clean Energy ETF
    "XLV",        # Health Care Select Sector SPDR ETF
    "IBB",        # iShares Biotechnology ETF
    "SMH",        # VanEck Semiconductor ETF
    "BOTZ",       # Global X Robotics & AI ETF
]

# Finnhub Global Bellwether Tickers (Quotes, Fundamentals, Company News)
FINNHUB_GLOBAL_TICKERS = ["NVDA", "MSFT", "GOOGL", "LLY", "PFE"]

# FRED Series IDs
FRED_SERIES = {
    "DGS10": "DGS10",          # 10-Year Treasury Constant Maturity Rate
    "CPIAUCSL": "CPIAUCSL",    # Consumer Price Index for All Urban Consumers
    "FEDFUNDS": "FEDFUNDS",    # Federal Funds Effective Rate
}

# EIA API v2 Endpoints & Parameters
EIA_V2_BASE_URL = "https://api.eia.gov/v2"
EIA_CRUDE_STOCKS_ROUTE = (
    "/petroleum/stoc/wstk/data/?frequency=weekly&data[0]=value"
    "&facets[series][]=WCESTUS1&sort[0][column]=period&sort[0][direction]=desc&length=2"
)
EIA_CRUDE_PROD_ROUTE = (
    "/petroleum/sum/sndw/data/?frequency=weekly&data[0]=value"
    "&facets[series][]=WCRFPUS2&sort[0][column]=period&sort[0][direction]=desc&length=2"
)

# RSS Feeds
RSS_FEEDS = {
    # Indian Financial RSS Feeds
    "moneycontrol_markets": {
        "url": "https://www.moneycontrol.com/rss/marketreports.xml",
        "region": Region.INDIA,
        "default_sector": None,  # Will be classified by content keywords
    },
    "economic_times_markets": {
        "url": "https://economictimes.indiatimes.com/markets/rssfeeds/1977021501.cms",
        "region": Region.INDIA,
        "default_sector": None,
    },
    "livemint_markets": {
        "url": "https://www.livemint.com/rss/markets",
        "region": Region.INDIA,
        "default_sector": None,
    },
    # Global Financial & Sector RSS Feeds
    "yahoo_finance_commodities": {
        "url": "https://finance.yahoo.com/news/rssindex",
        "region": Region.GLOBAL,
        "default_sector": None,
    },
    "fda_press_releases": {
        "url": "https://www.fda.gov/about-fda/contact-fda/stay-informed/rss-feeds/press-releases/rss.xml",
        "region": Region.GLOBAL,
        "default_sector": Sector.PHARMA,
    },
    "fda_drug_safety": {
        "url": "https://www.fda.gov/about-fda/contact-fda/stay-informed/rss-feeds/drug-safety-and-availability/rss.xml",
        "region": Region.GLOBAL,
        "default_sector": Sector.PHARMA,
    },
}

# API Keys from Environment
SUPABASE_URL = os.getenv("SUPABASE_URL", "")
SUPABASE_SERVICE_KEY = os.getenv("SUPABASE_SERVICE_KEY", "")
SUPABASE_ANON_KEY = os.getenv("SUPABASE_ANON_KEY", "")

FINNHUB_API_KEY = os.getenv("FINNHUB_API_KEY", "")
FRED_API_KEY = os.getenv("FRED_API_KEY", "")
EIA_API_KEY = os.getenv("EIA_API_KEY", "")
ALPHA_VANTAGE_API_KEY = os.getenv("ALPHA_VANTAGE_API_KEY", "")

GEMINI_API_KEY = os.getenv("GEMINI_API_KEY", "")
GROQ_API_KEY = os.getenv("GROQ_API_KEY", "")
