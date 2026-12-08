"""Groq fallback client for structured financial narratives and master orchestrator."""

import os
import time
from typing import Any, Dict, List, Optional, Tuple

from groq import Groq

from pipeline.db.models import LlmNarrativeItem
from pipeline.llm.gemini_client import generate_gemini_narratives
from pipeline.llm.prompt_templates import build_user_prompt, get_system_instruction
from pipeline.llm.response_parser import parse_and_validate_narratives
from pipeline.utils.logger import logger

# Active Groq models
PRIMARY_GROQ_MODEL = "openai/gpt-oss-20b"
FALLBACK_GROQ_MODEL = "openai/gpt-oss-120b"


def get_groq_client() -> Optional[Groq]:
    """Instantiates the Groq client using GROQ_API_KEY."""
    api_key = os.getenv("GROQ_API_KEY")
    if not api_key:
        logger.warning("GROQ_API_KEY is not set in environment.")
        return None
    return Groq(api_key=api_key)


def _call_groq_model(
    client: Groq,
    model_name: str,
    payload: List[Dict[str, Any]],
    expected_pairs: List[Tuple[str, str]],
    max_retries: int = 2,
) -> Optional[List[LlmNarrativeItem]]:
    """Calls a specific Groq model with backoff and schema validation."""
    system_instruction = get_system_instruction()
    user_prompt = build_user_prompt(payload)

    for attempt in range(1, max_retries + 1):
        try:
            logger.info("Calling Groq [%s] (attempt %d/%d) for %d pairs...", model_name, attempt, max_retries, len(payload))
            completion = client.chat.completions.create(
                model=model_name,
                messages=[
                    {"role": "system", "content": system_instruction},
                    {"role": "user", "content": user_prompt},
                ],
                temperature=0.3,
                max_tokens=2500 if len(payload) > 5 else 1500,
                response_format={"type": "json_object"},
            )

            raw_text = completion.choices[0].message.content or ""
            items = parse_and_validate_narratives(raw_text, expected_pairs)
            logger.info("Groq [%s] successfully generated and validated %d narrative items.", model_name, len(items))
            return items

        except Exception as e:
            logger.warning("Groq [%s] attempt %d/%d failed: %s", model_name, attempt, max_retries, e)
            if attempt < max_retries:
                time.sleep(2 ** attempt)

    return None


def generate_groq_narratives(payload: List[Dict[str, Any]]) -> Optional[List[LlmNarrativeItem]]:
    """
    Fallback narrative generator trying primary openai/gpt-oss-20b,
    then secondary openai/gpt-oss-120b.
    """
    if not payload:
        return []

    client = get_groq_client()
    if not client:
        return None

    expected_pairs = [(str(item.get("sector")), str(item.get("region"))) for item in payload]

    # 1. Primary Groq model
    items = _call_groq_model(client, PRIMARY_GROQ_MODEL, payload, expected_pairs, max_retries=2)
    if items:
        return items

    # 2. Secondary Groq model
    logger.warning("Primary Groq model [%s] failed. Trying secondary Groq model [%s]...", PRIMARY_GROQ_MODEL, FALLBACK_GROQ_MODEL)
    items = _call_groq_model(client, FALLBACK_GROQ_MODEL, payload, expected_pairs, max_retries=2)
    return items


def generate_narratives(
    payload: List[Dict[str, Any]],
    force_provider: Optional[str] = None,
) -> Tuple[List[Dict[str, Any]], str]:
    """
    Master LLM orchestration function.
    Executes in priority order:
      1. Gemini (primary gemini-3.8-flash -> fallback gemini-3.5-flash-lite)
      2. Groq (primary openai/gpt-oss-20b -> fallback openai/gpt-oss-120b)
      3. Graceful degradation: deterministic scores only with llm_provider='none'

    Returns:
      (narrative_dict_list, llm_provider_string)
    """
    if not payload:
        return [], "none"

    # Step 1: Try Gemini (unless forced otherwise)
    if force_provider is None or force_provider == "gemini":
        try:
            gemini_items = generate_gemini_narratives(payload)
            if gemini_items:
                results = [item.model_dump() for item in gemini_items]
                return results, "gemini"
        except Exception as e:
            logger.error("Unexpected error in Gemini pipeline: %s", e)

    # Step 2: Fallback to Groq
    if force_provider is None or force_provider in ("gemini", "groq"):
        logger.warning("Gemini unavailable. Engaging Groq fallback client...")
        try:
            groq_items = generate_groq_narratives(payload)
            if groq_items:
                results = [item.model_dump() for item in groq_items]
                return results, "groq"
        except Exception as e:
            logger.error("Unexpected error in Groq fallback pipeline: %s", e)

    # Step 3: Graceful degradation (deterministic only)
    logger.error("All LLM providers failed or were bypassed. Engaging graceful degradation...")
    fallback_items = []
    for item in payload:
        fallback_items.append({
            "sector": str(item.get("sector")),
            "region": str(item.get("region")),
            "score_summary": "AI summary temporarily unavailable.",
            "hype_rationale": "Classification based on quantitative signals only.",
        })

    return fallback_items, "none"
