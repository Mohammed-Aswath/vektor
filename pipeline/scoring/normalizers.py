"""Pure mathematical and normalization utilities for sector scoring engines."""

import math
from typing import Optional


def clamp(val: Optional[float], min_val: float, max_val: float, default: float = 0.0) -> float:
    """Clamps a numeric value strictly within [min_val, max_val]. Handles None/NaN/Inf cleanly."""
    if val is None or not isinstance(val, (int, float)) or math.isnan(val) or math.isinf(val):
        return default
    return max(min_val, min(max_val, float(val)))


def safe_div(numerator: Optional[float], denominator: Optional[float], default: float = 0.0) -> float:
    """Safe division guarding against None, zero, NaN, and Inf."""
    if (
        numerator is None
        or denominator is None
        or not isinstance(numerator, (int, float))
        or not isinstance(denominator, (int, float))
        or math.isnan(numerator)
        or math.isnan(denominator)
        or math.isinf(numerator)
        or math.isinf(denominator)
        or abs(denominator) < 1e-12
    ):
        return default
    res = float(numerator) / float(denominator)
    if math.isnan(res) or math.isinf(res):
        return default
    return res


def min_max_scale(
    val: Optional[float],
    in_min: float,
    in_max: float,
    out_min: float = 0.0,
    out_max: float = 100.0,
    default: float = 50.0,
) -> float:
    """Linearly maps val from [in_min, in_max] to [out_min, out_max], clamped to output range."""
    if val is None or not isinstance(val, (int, float)) or math.isnan(val) or math.isinf(val):
        return default
    if abs(in_max - in_min) < 1e-12:
        return default
    norm = (float(val) - in_min) / (in_max - in_min)
    mapped = out_min + norm * (out_max - out_min)
    return clamp(mapped, min(out_min, out_max), max(out_min, out_max), default=default)


def linear_map(
    val: Optional[float],
    in_min: float,
    in_max: float,
    out_min: float,
    out_max: float,
    default: float = 50.0,
) -> float:
    """Alias for min_max_scale with explicit output boundaries."""
    return min_max_scale(val, in_min, in_max, out_min, out_max, default=default)


def compute_pe_score(
    current_pe: Optional[float],
    median_pe: Optional[float],
    default: float = 50.0,
) -> float:
    """
    Computes equity valuation score based on current P/E vs historical median P/E.
    Section 5.1.1: PE_Score = clamp(50 + (median_pe - current_pe) / median_pe * 50, 0, 100).
    Lower current P/E relative to median gives higher score (>50 = undervalued, <50 = overvalued).
    """
    if (
        current_pe is None
        or median_pe is None
        or not isinstance(current_pe, (int, float))
        or not isinstance(median_pe, (int, float))
        or math.isnan(current_pe)
        or math.isnan(median_pe)
        or math.isinf(current_pe)
        or math.isinf(median_pe)
        or median_pe <= 0
        or current_pe <= 0
    ):
        return default

    rel_diff = (float(median_pe) - float(current_pe)) / float(median_pe)
    raw_score = 50.0 + (rel_diff * 50.0)
    return clamp(raw_score, 0.0, 100.0, default=default)
