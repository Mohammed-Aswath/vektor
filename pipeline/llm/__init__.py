"""LLM client and narrative generation package."""

from pipeline.llm.gemini_client import generate_gemini_narratives
from pipeline.llm.groq_client import generate_groq_narratives, generate_narratives
from pipeline.llm.prompt_templates import build_user_prompt, get_system_instruction
from pipeline.llm.response_parser import parse_and_validate_narratives

__all__ = [
    "generate_gemini_narratives",
    "generate_groq_narratives",
    "generate_narratives",
    "build_user_prompt",
    "get_system_instruction",
    "parse_and_validate_narratives",
]
