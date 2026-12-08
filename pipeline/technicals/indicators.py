"""Pure pandas implementation of technical indicators: SMA-50, SMA-200, Wilder RSI-14, Volume Z-Score.

Zero external TA library dependency (no pandas-ta). All calculations handle missing data,
safeguard against division-by-zero, and convert NaN/Inf values to None for clean database insertion.
"""

import numpy as np
import pandas as pd
from typing import Dict, Any, Optional


def compute_sma(series: pd.Series, window: int) -> pd.Series:
    """Computes Simple Moving Average over specified window."""
    if series is None or len(series) < window:
        return pd.Series(index=series.index if series is not None else [], dtype=float)
    return series.rolling(window=window, min_periods=window).mean()


def compute_rsi(close: pd.Series, period: int = 14) -> pd.Series:
    """
    Computes Wilder's smoothed Relative Strength Index (RSI-14).
    Uses standard Wilder exponential moving average smoothing:
    alpha = 1 / period.
    """
    if close is None or len(close) < period + 1:
        return pd.Series(index=close.index if close is not None else [], dtype=float)

    delta = close.diff()
    gain = delta.clip(lower=0.0)
    loss = -delta.clip(upper=0.0)

    # Wilder's smoothing: ewm with alpha = 1 / period
    avg_gain = gain.ewm(alpha=1.0 / period, min_periods=period, adjust=False).mean()
    avg_loss = loss.ewm(alpha=1.0 / period, min_periods=period, adjust=False).mean()

    # Avoid div by zero
    rs = np.where(avg_loss == 0.0, 100.0, avg_gain / avg_loss)
    rsi = 100.0 - (100.0 / (1.0 + rs))

    return pd.Series(rsi, index=close.index)


def compute_volume_metrics(volume: pd.Series, window: int = 20) -> pd.DataFrame:
    """
    Computes 20-day Volume SMA, 20-day Volume StdDev, and Volume Z-Score.
    Guards against std == 0 returning 0.0 to prevent division by zero.
    """
    if volume is None or len(volume) == 0:
        return pd.DataFrame(columns=["volume_sma20", "volume_std20", "volume_z_score"])

    vol_clean = volume.fillna(0.0).astype(float)
    sma20 = vol_clean.rolling(window=window, min_periods=max(1, window // 2)).mean()
    std20 = vol_clean.rolling(window=window, min_periods=max(1, window // 2)).std(ddof=0)

    # Safe Z-score calculation
    diff = vol_clean - sma20
    z_score = np.where(
        (std20 > 0.0) & (~std20.isna()),
        diff / std20,
        0.0,
    )

    return pd.DataFrame(
        {
            "volume_sma20": sma20,
            "volume_std20": std20,
            "volume_z_score": z_score,
        },
        index=volume.index,
    )


def compute_all_indicators(df: pd.DataFrame) -> pd.DataFrame:
    """
    Enriches an OHLCV DataFrame with technical indicators:
    - sma_50
    - sma_200
    - rsi_14
    - volume_sma20
    - volume_std20
    - volume_z_score
    """
    if df is None or df.empty or "close" not in df.columns:
        return pd.DataFrame()

    out = df.copy()

    # Ensure close and volume are numeric
    out["close"] = pd.to_numeric(out["close"], errors="coerce")
    if "volume" in out.columns:
        out["volume"] = pd.to_numeric(out["volume"], errors="coerce")
    else:
        out["volume"] = 0.0

    out["sma_50"] = compute_sma(out["close"], 50)
    out["sma_200"] = compute_sma(out["close"], 200)
    out["rsi_14"] = compute_rsi(out["close"], 14)

    vol_metrics = compute_volume_metrics(out["volume"], 20)
    out["volume_sma20"] = vol_metrics["volume_sma20"]
    out["volume_std20"] = vol_metrics["volume_std20"]
    out["volume_z_score"] = vol_metrics["volume_z_score"]

    return out


def extract_latest_technicals(df: pd.DataFrame) -> Dict[str, Optional[float]]:
    """
    Extracts the latest row's technical indicators, converting any NaN/Inf to None
    for direct database serialization.
    """
    if df is None or df.empty:
        return {
            "sma_50": None,
            "sma_200": None,
            "rsi_14": None,
            "volume_sma20": None,
            "volume_z_score": 0.0,
        }

    latest = df.iloc[-1]

    def _clean(val: Any) -> Optional[float]:
        if val is None or pd.isna(val) or np.isinf(val):
            return None
        return round(float(val), 4)

    z = _clean(latest.get("volume_z_score"))
    if z is None:
        z = 0.0

    return {
        "sma_50": _clean(latest.get("sma_50")),
        "sma_200": _clean(latest.get("sma_200")),
        "rsi_14": _clean(latest.get("rsi_14")),
        "volume_sma20": int(_clean(latest.get("volume_sma20"))) if _clean(latest.get("volume_sma20")) is not None else None,
        "volume_z_score": round(float(z), 2),
    }


if __name__ == "__main__":
    print("Testing pure pandas indicators on synthetic 300-day OHLCV data...")
    np.random.seed(42)
    dates = pd.date_range("2025-01-01", periods=300, freq="B")
    prices = 100.0 + np.cumsum(np.random.randn(300) * 1.5)
    volumes = np.random.randint(100000, 5000000, size=300)

    sample_df = pd.DataFrame(
        {
            "open": prices - 0.5,
            "high": prices + 1.0,
            "low": prices - 1.0,
            "close": prices,
            "volume": volumes,
        },
        index=dates,
    )

    enriched = compute_all_indicators(sample_df)
    latest = extract_latest_technicals(enriched)

    print("Computed latest technical indicators:")
    for k, v in latest.items():
        print(f"  {k}: {v}")

    # Edge case: zero volume
    zero_vol_df = sample_df.copy()
    zero_vol_df["volume"] = 0
    zero_enriched = compute_all_indicators(zero_vol_df)
    zero_latest = extract_latest_technicals(zero_enriched)
    print(f"\nZero volume edge case Z-score: {zero_latest['volume_z_score']} (Expected: 0.0)")

    assert latest["sma_50"] is not None, "SMA-50 should not be None after 300 bars"
    assert latest["sma_200"] is not None, "SMA-200 should not be None after 300 bars"
    assert latest["rsi_14"] is not None, "RSI-14 should not be None after 300 bars"
    assert zero_latest["volume_z_score"] == 0.0, "Z-score on zero volume should be 0.0"
    print("\nTechnicals smoke test PASSED successfully!")
