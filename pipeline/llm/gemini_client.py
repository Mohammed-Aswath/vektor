"""Gemini API client for structured financial narratives using the google-genai SDK."""

import os
import time
from typing import Any, Dict, List, Optional, Tuple

from google import genai
from google.genai import types

from pipeline.db.models import LlmNarrativeItem
from pipeline.llm.prompt_templates import build_user_prompt, get_system_instruction
from pipeline.llm.response_parser import parse_and_validate_narratives
from pipeline.utils.logger import logger

# Modern active Gemini models
PRIMARY_GEMINI_MODEL = "gemini-3.8-flash"
FALLBACK_GEMINI_MODEL = "gemini-3.5-flash-lite"


def get_gemini_client() -> Optional[genai.Client]:
    """Instantiates the official Google GenAI client using GEMINI_API_KEY with explicit timeout."""
    api_key = os.getenv("GEMINI_API_KEY")
    if not api_key:
        logger.warning("GEMINI_API_KEY is not set in environment.")
        return None
    return genai.Client(api_key=api_key, http_options=types.HttpOptions(timeout=35.0))


def _call_gemini_model(
    client: genai.Client,
    model_name: str,
    payload: List[Dict[str, Any]],
    expected_pairs: List[Tuple[str, str]],
    max_retries: int = 2,
) -> Optional[List[LlmNarrativeItem]]:
    """Calls a specific Gemini model with exponential backoff and schema validation."""
    system_instruction = get_system_instruction()
    user_prompt = build_user_prompt(payload)

    config = types.GenerateContentConfig(
        system_instruction=system_instruction,
        temperature=0.3,
        max_output_tokens=2500 if len(payload) > 5 else 1500,
        response_mime_type="application/json",
    )

    for attempt in range(1, max_retries + 1):
        try:
            logger.info("Calling Gemini [%s] (attempt %d/%d) for %d pairs...", model_name, attempt, max_retries, len(payload))
            response = client.models.generate_content(
                model=model_name,
                contents=user_prompt,
                config=config,
            )

            raw_text = response.text or ""
            items = parse_and_validate_narratives(raw_text, expected_pairs)
            logger.info("Gemini [%s] successfully generated and validated %d narrative items.", model_name, len(items))
            return items

        except Exception as e:
            logger.warning("Gemini [%s] attempt %d/%d failed: %s", model_name, attempt, max_retries, e)
            if attempt < max_retries:
                time.sleep(2.0)

    return None


def generate_gemini_narratives(payload: List[Dict[str, Any]]) -> Optional[List[LlmNarrativeItem]]:
    """
    Batched narrative generator trying primary gemini-3.8-flash,
    falling back to gemini-3.5-flash-lite if primary fails.
    Returns None if both fail.
    """
    if not payload:
        return []

    client = get_gemini_client()
    if not client:
        return None

    expected_pairs = [(str(item.get("sector")), str(item.get("region"))) for item in payload]

    # 1. Primary Model: gemini-3.8-flash (2 retries)
    items = _call_gemini_model(client, PRIMARY_GEMINI_MODEL, payload, expected_pairs, max_retries=2)
    if items:
        return items

    # 2. Secondary Fallback: gemini-3.5-flash-lite (2 retries)
    logger.warning("Primary Gemini model [%s] failed. Attempting secondary fallback [%s]...", PRIMARY_GEMINI_MODEL, FALLBACK_GEMINI_MODEL)
    items = _call_gemini_model(client, FALLBACK_GEMINI_MODEL, payload, expected_pairs, max_retries=2)
    return items
