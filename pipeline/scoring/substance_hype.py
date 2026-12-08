"""Substance vs. Hype classification engine and conviction scorer (Section 5.2).

Implements the exact 6-row mutually exclusive decision matrix:
    R1: UP   | HIGH or NORMAL | ALIGNED     | Any               -> true_value
    R2: UP   | HIGH or NORMAL | MISALIGNED  | Any               -> hype_bubble
    R3: UP   | LOW            | Any         | Any               -> hype_bubble
    R4: DOWN | HIGH           | ALIGNED     | Any               -> structural_decline
    R5: DOWN | NORMAL         | ALIGNED     | MOD or HIGH (neg) -> structural_decline
    R6: DOWN | Any remaining DOWN combination                   -> temporary_setback
"""

import math
from typing import Optional, Tuple
from pipeline.config import HypeState
from pipeline.scoring.normalizers import clamp


def categorize_volume(z_score: Optional[float]) -> str:
    """Categorizes volume Z-score into HIGH (>1.5), LOW (<-0.5), or NORMAL."""
    if z_score is None or not isinstance(z_score, (int, float)) or math.isnan(z_score) or math.isinf(z_score):
        return "NORMAL"
    if z_score > 1.5:
        return "HIGH"
    elif z_score < -0.5:
        return "LOW"
    else:
        return "NORMAL"


def classify_substance_hype(
    price_change_5d: Optional[float],
    volume_z_score: Optional[float],
    score_fundamental: Optional[float],
    news_sentiment: Optional[float],
) -> Tuple[HypeState, str]:
    """
    Evaluates the 6-row decision matrix top-to-bottom.
    Returns (HypeState, matched_rule_id).
    """
    # 1. Price Direction: UP (>= 0) or DOWN (< 0)
    change_5d = 0.0 if (price_change_5d is None or math.isnan(price_change_5d)) else float(price_change_5d)
    is_up = change_5d >= 0.0

    # 2. Volume Category
    vol_cat = categorize_volume(volume_z_score)

    # 3. Fundamental Alignment
    fund_score = 50.0 if (score_fundamental is None or math.isnan(score_fundamental)) else float(score_fundamental)
    if is_up:
        # On UP: ALIGNED if S_fund >= 55, else MISALIGNED
        is_aligned = fund_score >= 55.0
    else:
        # On DOWN: ALIGNED if S_fund <= 45 (confirms drop), MISALIGNED if S_fund > 45 (fundamentals intact)
        is_aligned = fund_score <= 45.0

    # 4. Sentiment Intensity & Direction
    sentiment = 0.0 if (news_sentiment is None or math.isnan(news_sentiment)) else float(news_sentiment)
    abs_sent = abs(sentiment)
    is_neg_mod_or_high = (sentiment <= -0.2)  # MOD negative [-0.5, -0.2] or HIGH negative (<-0.5)

    # Evaluate Decision Matrix Top-to-Bottom:
    if is_up:
        # R1: UP | HIGH or NORMAL | ALIGNED | Any -> true_value
        if vol_cat in ("HIGH", "NORMAL") and is_aligned:
            return HypeState.TRUE_VALUE, "R1"

        # R2: UP | HIGH or NORMAL | MISALIGNED | Any -> hype_bubble
        if vol_cat in ("HIGH", "NORMAL") and not is_aligned:
            return HypeState.HYPE_BUBBLE, "R2"

        # R3: UP | LOW | Any | Any -> hype_bubble
        if vol_cat == "LOW":
            return HypeState.HYPE_BUBBLE, "R3"

        # Fallback for UP
        return HypeState.HYPE_BUBBLE, "R3_FALLBACK"

    else:
        # R4: DOWN | HIGH | ALIGNED | Any -> structural_decline
        if vol_cat == "HIGH" and is_aligned:
            return HypeState.STRUCTURAL_DECLINE, "R4"

        # R5: DOWN | NORMAL | ALIGNED | MOD or HIGH (neg) -> structural_decline
        if vol_cat == "NORMAL" and is_aligned and is_neg_mod_or_high:
            return HypeState.STRUCTURAL_DECLINE, "R5"

        # R6: DOWN | Any remaining DOWN combination -> temporary_setback
        # Covers:
        #   - DOWN + MISALIGNED (S_fund > 45, fundamentals intact)
        #   - DOWN + LOW volume
        #   - DOWN + NORMAL volume + ALIGNED but sentiment is neutral/positive (news_sentiment > -0.2)
        return HypeState.TEMPORARY_SETBACK, "R6"


def compute_substance_score(
    volume_z_score: Optional[float],
    score_fundamental: Optional[float],
    score_technical: Optional[float],
    news_sentiment: Optional[float],
) -> float:
    """
    Computes substance_score (0-100 conviction scale):
        SubstanceScore = 0.25 * (C_vol + C_fund + C_tech + C_sent)
    """
    # 1. Volume conviction
    z = 0.0 if (volume_z_score is None or math.isnan(volume_z_score)) else float(volume_z_score)
    c_vol = clamp(50.0 + abs(z) * 15.0, 20.0, 95.0)

    # 2. Fundamental conviction (distance from neutral 50)
    fund = 50.0 if (score_fundamental is None or math.isnan(score_fundamental)) else float(score_fundamental)
    c_fund = clamp(50.0 + abs(fund - 50.0) * 1.2, 20.0, 95.0)

    # 3. Technical conviction (distance from neutral 50)
    tech = 50.0 if (score_technical is None or math.isnan(score_technical)) else float(score_technical)
    c_tech = clamp(50.0 + abs(tech - 50.0) * 1.2, 20.0, 95.0)

    # 4. Sentiment conviction
    sent = 0.0 if (news_sentiment is None or math.isnan(news_sentiment)) else float(news_sentiment)
    c_sent = clamp(abs(sent) * 100.0, 10.0, 95.0)

    raw_substance = 0.25 * (c_vol + c_fund + c_tech + c_sent)
    return round(clamp(raw_substance, 0.0, 100.0), 2)
