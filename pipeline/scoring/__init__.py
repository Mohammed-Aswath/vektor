"""Scoring engine package."""

from pipeline.scoring.normalizers import clamp, compute_pe_score, linear_map, min_max_scale, safe_div
from pipeline.scoring.sector_score import (
    compute_commodity_fundamental_score,
    compute_equity_fundamental_score,
    compute_macro_sentiment_sub_score,
    compute_sector_scores,
    compute_technical_sub_score,
)
from pipeline.scoring.sentiment import (
    aggregate_sentiment,
    process_articles_sentiment,
    score_headline,
)
from pipeline.scoring.substance_hype import (
    categorize_volume,
    classify_substance_hype,
    compute_substance_score,
)

__all__ = [
    "clamp",
    "compute_pe_score",
    "linear_map",
    "min_max_scale",
    "safe_div",
    "compute_technical_sub_score",
    "compute_macro_sentiment_sub_score",
    "compute_commodity_fundamental_score",
    "compute_equity_fundamental_score",
    "compute_sector_scores",
    "score_headline",
    "aggregate_sentiment",
    "process_articles_sentiment",
    "categorize_volume",
    "classify_substance_hype",
    "compute_substance_score",
]
