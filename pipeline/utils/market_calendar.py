"""Market calendar utilities for exchange trade dates, NSE & US holiday detection, and half-day flags."""

from datetime import date, datetime
import pandas as pd
from typing import Optional, Union


# Standard observed market holidays (updated annually)
NSE_HOLIDAYS = {
    # 2026 NSE Holidays (approximate/standard trading calendar)
    date(2026, 1, 26),  # Republic Day
    date(2026, 3, 6),   # Mahashivratri
    date(2026, 3, 25),  # Holi
    date(2026, 4, 3),   # Good Friday
    date(2026, 4, 14),  # Dr. Baba Saheb Ambedkar Jayanti
    date(2026, 5, 1),   # Maharashtra Day
    date(2026, 5, 27),  # Bakri Id
    date(2026, 6, 26),  # Muharram
    date(2026, 8, 15),  # Independence Day
    date(2026, 10, 2),  # Mahatma Gandhi Jayanti
    date(2026, 10, 20), # Dussehra
    date(2026, 11, 8),  # Diwali Laxmi Pujan (Muhurat trading evening only)
    date(2026, 11, 9),  # Diwali Balipratipada
    date(2026, 11, 24), # Guru Nanak Jayanti
    date(2026, 12, 25), # Christmas
}

US_HOLIDAYS = {
    # 2026 NYSE / NASDAQ Holidays
    date(2026, 1, 1),   # New Year's Day
    date(2026, 1, 19),  # Martin Luther King Jr. Day
    date(2026, 2, 16),  # Presidents' Day
    date(2026, 4, 3),   # Good Friday
    date(2026, 5, 25),  # Memorial Day
    date(2026, 6, 19),  # Juneteenth
    date(2026, 7, 3),   # Independence Day (observed)
    date(2026, 9, 7),   # Labor Day
    date(2026, 11, 26), # Thanksgiving Day
    date(2026, 12, 25), # Christmas Day
}

# Standard early close / half-days (e.g., day after Thanksgiving, Christmas Eve)
US_HALF_DAYS = {
    date(2026, 11, 27), # Black Friday (1:00 PM close)
    date(2026, 12, 24), # Christmas Eve (1:00 PM close)
}

NSE_HALF_DAYS = {
    date(2026, 11, 8),  # Muhurat Trading day
}


def is_weekend(d: date) -> bool:
    """Returns True if the date is a Saturday or Sunday."""
    return d.weekday() >= 5


def is_nse_holiday(d: date) -> bool:
    """Returns True if date is a weekend or listed NSE holiday."""
    return is_weekend(d) or d in NSE_HOLIDAYS


def is_us_holiday(d: date) -> bool:
    """Returns True if date is a weekend or listed US equity market holiday."""
    return is_weekend(d) or d in US_HOLIDAYS


def is_half_day(d: date, market: str = "US") -> bool:
    """Returns True if market has a scheduled early close on this date."""
    if market.upper() == "NSE":
        return d in NSE_HALF_DAYS
    return d in US_HALF_DAYS


def extract_trade_date(val: Optional[Union[datetime, date, pd.Timestamp, str, int, float]]) -> Optional[str]:
    """
    Extracts a canonical YYYY-MM-DD trade date string from various input formats
    (datetime, timestamp, float unix epoch, or string), ensuring we never default to pipeline clock.
    """
    if val is None:
        return None

    if isinstance(val, (int, float)):
        # Treat as unix epoch timestamp (seconds)
        dt = datetime.utcfromtimestamp(val)
        return dt.strftime("%Y-%m-%d")

    if isinstance(val, (pd.Timestamp, datetime)):
        return val.strftime("%Y-%m-%d")

    if isinstance(val, date):
        return val.strftime("%Y-%m-%d")

    if isinstance(val, str):
        # Handle ISO strings or YYYY-MM-DD
        cleaned = val.split("T")[0].split(" ")[0].strip()
        # Validate format
        datetime.strptime(cleaned, "%Y-%m-%d")
        return cleaned

    raise TypeError(f"Unsupported trade date type: {type(val)}")
