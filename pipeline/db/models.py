"""Pydantic v2 database and LLM response models matching the Supabase schema."""

import math
from datetime import date, datetime
from typing import Any, Dict, List, Optional, Union
from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

from pipeline.config import HypeState, Region, Sector


def sanitize_float(v: Any) -> Optional[float]:
    """Converts NaN, Inf, and invalid numeric values to None."""
    if v is None:
        return None
    if isinstance(v, (int, float)):
        if math.isnan(v) or math.isinf(v):
            return None
        return float(v)
    if isinstance(v, str):
        v_clean = v.strip().lower()
        if v_clean in ("nan", "inf", "-inf", "none", "null", ""):
            return None
        try:
            val = float(v_clean)
            if math.isnan(val) or math.isinf(val):
                return None
            return val
        except ValueError:
            return None
    return None


class SanitizedBaseModel(BaseModel):
    """Base model that sanitizes float fields to remove NaN and Inf."""
    model_config = ConfigDict(populate_by_name=True, from_attributes=True, use_enum_values=True)

    @model_validator(mode="before")
    @classmethod
    def sanitize_all_floats(cls, data: Any) -> Any:
        if not isinstance(data, dict):
            return data
        cleaned = {}
        for k, v in data.items():
            if isinstance(v, float) and (math.isnan(v) or math.isinf(v)):
                cleaned[k] = None
            else:
                cleaned[k] = v
        return cleaned


class DailySectorSnapshot(SanitizedBaseModel):
    """Matches the Supabase daily_sector_snapshots table."""
    id: Optional[int] = None
    sector: Sector
    region: Region
    snapshot_date: date
    benchmark_ticker: str
    price_close: Optional[float] = None
    price_change_pct: Optional[float] = None
    volume: Optional[int] = None
    volume_sma20: Optional[int] = None
    sma_50: Optional[float] = None
    sma_200: Optional[float] = None
    rsi_14: Optional[float] = None
    pe_ratio: Optional[float] = None
    market_cap_b: Optional[float] = None
    sector_specific_json: Dict[str, Any] = Field(default_factory=dict)
    news_sentiment: Optional[float] = None
    news_article_count: int = 0
    score_fundamental: Optional[float] = None
    score_technical: Optional[float] = None
    score_macro_sentiment: Optional[float] = None
    score_total: Optional[float] = None
    hype_state: Optional[HypeState] = None
    substance_score: Optional[float] = None
    llm_summary: Optional[str] = None
    llm_hype_rationale: Optional[str] = None
    llm_provider: Optional[str] = None
    pipeline_run_id: Optional[str] = None
    created_at: Optional[datetime] = None

    @field_validator(
        "price_close", "price_change_pct", "sma_50", "sma_200", "rsi_14",
        "pe_ratio", "market_cap_b", "news_sentiment", "score_fundamental",
        "score_technical", "score_macro_sentiment", "score_total", "substance_score",
        mode="before"
    )
    @classmethod
    def validate_floats(cls, v: Any) -> Optional[float]:
        return sanitize_float(v)


class PriceHistoryRow(SanitizedBaseModel):
    """Matches the Supabase price_history table."""
    id: Optional[int] = None
    sector: Sector
    region: Region
    trade_date: date
    ticker: str
    open: Optional[float] = None
    high: Optional[float] = None
    low: Optional[float] = None
    close: float
    volume: Optional[int] = None
    sma_50: Optional[float] = None
    sma_200: Optional[float] = None
    rsi_14: Optional[float] = None

    @field_validator("open", "high", "low", "close", "sma_50", "sma_200", "rsi_14", mode="before")
    @classmethod
    def validate_floats(cls, v: Any) -> Optional[float]:
        return sanitize_float(v)


class NewsArticleRow(SanitizedBaseModel):
    """Matches the Supabase news_articles table."""
    id: Optional[int] = None
    sector: Sector
    region: Region
    published_date: date
    source_name: str
    title: str
    url: str
    sentiment: Optional[float] = None
    summary_snippet: Optional[str] = None
    created_at: Optional[datetime] = None

    @field_validator("sentiment", mode="before")
    @classmethod
    def validate_sentiment(cls, v: Any) -> Optional[float]:
        return sanitize_float(v)


class MacroIndicatorRow(SanitizedBaseModel):
    """Matches the Supabase macro_indicators table."""
    id: Optional[int] = None
    indicator_code: str
    observation_date: date
    value: float
    created_at: Optional[datetime] = None

    @field_validator("value", mode="before")
    @classmethod
    def validate_val(cls, v: Any) -> Optional[float]:
        val = sanitize_float(v)
        return val if val is not None else 0.0


class PipelineRunRow(SanitizedBaseModel):
    """Matches the Supabase pipeline_runs table."""
    id: Optional[int] = None
    run_id: str
    run_type: str
    started_at: datetime
    completed_at: Optional[datetime] = None
    status: str = "running"
    errors_json: List[Any] = Field(default_factory=list)
    fetcher_stats_json: Dict[str, Any] = Field(default_factory=dict)


# ------------------------------------------------------------------------------
# LLM Validation Models
# ------------------------------------------------------------------------------

class LlmNarrativeItem(BaseModel):
    """Structured narrative output for a single sector-region pair."""
    sector: str = Field(..., description="Sector identifier: gold, oil, energy, pharma, or ai")
    region: str = Field(..., description="Region identifier: india or global")
    score_summary: str = Field(..., description="2-3 sentence explanation of what drove the sector score today")
    hype_rationale: str = Field(..., description="1-2 sentence explanation of the Substance vs. Hype classification")

    @field_validator("sector", mode="before")
    @classmethod
    def normalize_sector(cls, v: Any) -> str:
        return str(v).strip().lower()

    @field_validator("region", mode="before")
    @classmethod
    def normalize_region(cls, v: Any) -> str:
        return str(v).strip().lower()


class LlmNarrativeResponse(BaseModel):
    """Batch container for LLM narrative items."""
    items: List[LlmNarrativeItem]
