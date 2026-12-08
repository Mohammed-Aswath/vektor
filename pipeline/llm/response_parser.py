"""Validation and cleaning for LLM structured JSON narrative outputs."""

import json
import re
from typing import Any, Dict, List, Optional, Set, Tuple

from pipeline.db.models import LlmNarrativeItem
from pipeline.utils.logger import logger


def clean_llm_json_text(raw_text: str) -> str:
    """Removes markdown code fences, comments, and extraneous whitespace."""
    if not raw_text:
        return ""
    text = raw_text.strip()
    # Strip markdown code blocks: ```json ... ``` or ``` ... ```
    if text.startswith("```"):
        text = re.sub(r"^```(?:json)?\s*", "", text, flags=re.IGNORECASE)
        text = re.sub(r"\s*```$", "", text)
    return text.strip()


def parse_and_validate_narratives(
    raw_response: str,
    expected_pairs: List[Tuple[str, str]],
) -> List[LlmNarrativeItem]:
    """
    Parses LLM JSON string, validates against Pydantic schema, and verifies exact match
    with the expected (sector, region) pairs and minimum length rules.

    Args:
        raw_response: Raw output string from LLM.
        expected_pairs: List of expected (sector, region) tuples (e.g. [('gold', 'india'), ...]).

    Returns:
        List of validated LlmNarrativeItem objects.

    Raises:
        ValueError: If JSON is invalid, schema mismatches, count mismatches, or pair keys do not match.
    """
    cleaned_text = clean_llm_json_text(raw_response)
    if not cleaned_text:
        raise ValueError("LLM returned an empty response.")

    try:
        parsed = json.loads(cleaned_text)
    except json.JSONDecodeError as e:
        logger.error("JSON decode error in LLM response: %s. Raw snippet: %s", e, cleaned_text[:300])
        raise ValueError(f"Failed to parse LLM response as JSON: {e}") from e

    # If LLM wrapped list in a dictionary (e.g. {"items": [...]})
    if isinstance(parsed, dict):
        for key in ("items", "narratives", "sectors", "data"):
            if key in parsed and isinstance(parsed[key], list):
                parsed = parsed[key]
                break

    if not isinstance(parsed, list):
        raise ValueError(f"Expected a JSON list of items, got: {type(parsed).__name__}")

    if len(parsed) != len(expected_pairs):
        raise ValueError(
            f"Item count mismatch: expected {len(expected_pairs)} items, got {len(parsed)}."
        )

    # Validate each item with Pydantic
    validated_items: List[LlmNarrativeItem] = []
    received_pairs: Set[Tuple[str, str]] = set()

    for idx, item_raw in enumerate(parsed):
        if not isinstance(item_raw, dict):
            raise ValueError(f"Item at index {idx} is not a valid JSON object: {item_raw}")

        try:
            item = LlmNarrativeItem.model_validate(item_raw)
        except Exception as e:
            raise ValueError(f"Pydantic validation failed for item {idx}: {e}") from e

        # Enforce minimum narrative lengths
        if len(item.score_summary.strip()) < 20:
            raise ValueError(
                f"score_summary for {item.sector}-{item.region} too short (<20 chars): {item.score_summary!r}"
            )
        if len(item.hype_rationale.strip()) < 10:
            raise ValueError(
                f"hype_rationale for {item.sector}-{item.region} too short (<10 chars): {item.hype_rationale!r}"
            )

        pair_key = (item.sector.lower(), item.region.lower())
        received_pairs.add(pair_key)
        validated_items.append(item)

    # Verify all expected (sector, region) pairs are present
    expected_set = {(s.lower(), r.lower()) for s, r in expected_pairs}
    if received_pairs != expected_set:
        missing = expected_set - received_pairs
        extra = received_pairs - expected_set
        raise ValueError(
            f"Sector-region pairs mismatch! Missing: {missing}, Extra: {extra}"
        )

    return validated_items
