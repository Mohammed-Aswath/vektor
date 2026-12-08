"""Uniform local financial lexicon sentiment scorer for Indian and Global news headlines."""

import math
from typing import Any, Dict, List, Optional, Tuple
from pipeline.scoring.normalizers import clamp

# Domain-Specific Financial Lexicons (Appendix B)
BULLISH_KEYWORDS = [
    "surge", "rally", "gains", "bullish", "upgrade", "beats", "record high",
    "outperform", "strong", "growth", "expansion", "approval", "cleared",
    "positive", "optimistic", "recovery", "breakthrough", "innovation",
    "deal win", "inflow", "profit rises", "dividend hike", "order win"
]

BEARISH_KEYWORDS = [
    "crash", "plunge", "decline", "bearish", "downgrade", "misses", "record low",
    "underperform", "weak", "contraction", "rejection", "warning", "violation",
    "negative", "pessimistic", "recession", "layoffs", "investigation",
    "form 483", "warning letter", "loss widens", "slump", "scrutiny"
]


def score_headline(title: str) -> float:
    """
    Scores a single headline from -1.0 (strongly bearish) to +1.0 (strongly bullish).
    Returns 0.0 for neutral headlines or when no keywords match.
    """
    if not title or not isinstance(title, str):
        return 0.0

    title_lower = title.lower()
    bull_count = sum(1 for kw in BULLISH_KEYWORDS if kw in title_lower)
    bear_count = sum(1 for kw in BEARISH_KEYWORDS if kw in title_lower)
    total = bull_count + bear_count

    if total == 0:
        return 0.0

    raw_sentiment = (bull_count - bear_count) / float(total)
    return round(clamp(raw_sentiment, -1.0, 1.0, default=0.0), 2)


def aggregate_sentiment(sentiments: List[float]) -> float:
    """
    Computes daily average sentiment clamped to [-1.0, 1.0].
    Defaults to 0.0 (neutral) if sentiments list is empty.
    """
    valid_scores = [
        s for s in sentiments
        if s is not None and isinstance(s, (int, float)) and not (math.isnan(s) or math.isinf(s))
    ]
    if not valid_scores:
        return 0.0

    avg = sum(valid_scores) / float(len(valid_scores))
    return round(clamp(avg, -1.0, 1.0, default=0.0), 2)


def process_articles_sentiment(articles: List[Dict[str, Any]]) -> Tuple[List[Dict[str, Any]], float, int]:
    """
    Applies uniform sentiment scoring to a list of article dicts.
    Each article dict must have a 'title' field.
    Returns:
        (scored_articles, aggregated_sentiment, article_count)
    """
    if not articles:
        return [], 0.0, 0

    scored = []
    sentiments = []
    for art in articles:
        art_copy = dict(art)
        title = art_copy.get("title", "")
        score = score_headline(title)
        art_copy["sentiment"] = score
        scored.append(art_copy)
        sentiments.append(score)

    agg = aggregate_sentiment(sentiments)
    return scored, agg, len(scored)
