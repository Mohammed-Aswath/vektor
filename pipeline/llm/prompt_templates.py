"""Batched structured prompt templates for Gemini and Groq LLM narrative generation."""

import json
from typing import Any, Dict, List, Union


def get_system_instruction() -> str:
    """Returns the strict system instruction ensuring grounded financial narratives."""
    return (
        "You are a concise, institutional-grade quantitative financial analyst. "
        "For each sector-region pair, you receive pre-computed quantitative scores, technical indicators, "
        "and market data. Your job is to generate ONLY the narrative explanations: "
        "(1) a 2-3 sentence 'score_summary' explaining what key quantitative driver moved the sector score today, "
        "and (2) a 1-2 sentence 'hype_rationale' explaining why the sector received its Substance vs. Hype classification. "
        "CRITICAL RULES: "
        "- Never hallucinate data points. "
        "- Never invent prices, percentages, or ratios not present in the payload. "
        "- Never alter scores or classifications. "
        "- Ground your narrative strictly in the provided payload. "
        "- Return ONLY a JSON array matching the exact required schema."
    )


def format_sector_item_for_prompt(data: Dict[str, Any]) -> Dict[str, Any]:
    """Formats a single sector snapshot into a concise, token-efficient dictionary."""
    top_headlines = data.get("top_news", [])
    if isinstance(top_headlines, list):
        headline_titles = [h.get("title", "") if isinstance(h, dict) else str(h) for h in top_headlines[:3]]
    else:
        headline_titles = []

    return {
        "sector": str(data.get("sector")),
        "region": str(data.get("region")),
        "benchmark_ticker": data.get("benchmark_ticker"),
        "price_close": data.get("price_close"),
        "price_change_pct": data.get("price_change_pct"),
        "score_total": data.get("score_total"),
        "score_fundamental": data.get("score_fundamental"),
        "score_technical": data.get("score_technical"),
        "score_macro_sentiment": data.get("score_macro_sentiment"),
        "hype_state": str(data.get("hype_state")),
        "substance_score": data.get("substance_score"),
        "news_sentiment": data.get("news_sentiment"),
        "top_headlines": headline_titles,
        "key_metrics": data.get("sector_specific_json", {}),
    }


def build_user_prompt(payload: List[Dict[str, Any]]) -> str:
    """
    Constructs the prompt containing the batched sector-region data payload
    for 5 items (postmarket run) or 10 items (full_refresh).
    """
    compact_payload = [format_sector_item_for_prompt(item) for item in payload]
    json_data = json.dumps(compact_payload, indent=2)

    return (
        f"Generate daily intelligence narratives for the following {len(payload)} sector-region pairs.\n\n"
        "For each entry, produce:\n"
        "1. 'score_summary': 2-3 concise sentences explaining the primary driver of today's sector score.\n"
        "2. 'hype_rationale': 1-2 concise sentences explaining why this sector was classified as its assigned hype_state.\n\n"
        "Return ONLY a JSON array of objects with the exact schema:\n"
        "[\n"
        "  {\n"
        '    "sector": "<sector_id>",\n'
        '    "region": "<region_id>",\n'
        '    "score_summary": "<2-3 sentences>",\n'
        '    "hype_rationale": "<1-2 sentences>"\n'
        "  }\n"
        "]\n\n"
        f"Data payload:\n{json_data}"
    )
