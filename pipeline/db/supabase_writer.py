"""Supabase database writer module handling typed, idempotent upserts and audit logs."""

import math
import os
from datetime import date, datetime, timezone
from typing import Any, Dict, List, Optional, Union

from pydantic import BaseModel
from supabase import Client, create_client

from pipeline.config import Region
from pipeline.db.models import (
    DailySectorSnapshot,
    MacroIndicatorRow,
    NewsArticleRow,
    PipelineRunRow,
    PriceHistoryRow,
)
from pipeline.utils.logger import logger


def _sanitize_for_postgrest(obj: Any) -> Any:
    """Recursively converts objects to JSON-serializable types, converting NaN/Inf to None."""
    if obj is None:
        return None
    if isinstance(obj, (datetime, date)):
        return obj.isoformat()
    if isinstance(obj, float):
        if math.isnan(obj) or math.isinf(obj):
            return None
        return obj
    if isinstance(obj, (int, str, bool)):
        return obj
    if isinstance(obj, dict):
        return {k: _sanitize_for_postgrest(v) for k, v in obj.items()}
    if isinstance(obj, (list, tuple, set)):
        return [_sanitize_for_postgrest(item) for item in obj]
    if hasattr(obj, "value"):  # Enum support
        return obj.value
    if isinstance(obj, BaseModel):
        return _sanitize_for_postgrest(obj.model_dump(mode="json"))
    return str(obj)


def _prepare_row_dict(item: Union[BaseModel, Dict[str, Any]]) -> Dict[str, Any]:
    """Converts a model or dict into a sanitized PostgREST row dictionary, omitting auto-generated id."""
    if isinstance(item, BaseModel):
        data = item.model_dump(mode="json")
    else:
        data = dict(item)

    cleaned = _sanitize_for_postgrest(data)
    # Remove identity column if None or 0 to let Postgres generate it
    if "id" in cleaned and (cleaned["id"] is None or cleaned["id"] == 0):
        del cleaned["id"]
    # Remove created_at if None so Postgres applies DEFAULT NOW()
    if "created_at" in cleaned and cleaned["created_at"] is None:
        del cleaned["created_at"]

    return cleaned


def _chunk_list(data: List[Any], chunk_size: int = 500) -> List[List[Any]]:
    """Splits a list into chunks of at most chunk_size elements."""
    return [data[i : i + chunk_size] for i in range(0, len(data), chunk_size)]


class SupabaseWriter:
    """Encapsulates all Supabase PostgREST database operations."""

    def __init__(self, supabase_url: Optional[str] = None, service_key: Optional[str] = None):
        self.url = supabase_url or os.getenv("SUPABASE_URL")
        self.key = service_key or os.getenv("SUPABASE_SERVICE_KEY")

        if not self.url or not self.key:
            raise ValueError("SUPABASE_URL and SUPABASE_SERVICE_KEY must be provided or set in environment.")

        self.client: Client = create_client(self.url, self.key)
        logger.info("SupabaseWriter initialized for URL: %s", self.url)

    # --------------------------------------------------------------------------
    # Pipeline Runs Audit Logging
    # --------------------------------------------------------------------------

    def record_run_start(self, run_id: str, run_type: str) -> bool:
        """Records initial pipeline run entry with status 'running'."""
        try:
            row = {
                "run_id": run_id,
                "run_type": run_type,
                "started_at": datetime.now(timezone.utc).isoformat(),
                "status": "running",
                "errors_json": [],
                "fetcher_stats_json": {},
            }
            self.client.table("pipeline_runs").upsert(row, on_conflict="run_id").execute()
            logger.info("Pipeline run [%s] start recorded successfully.", run_id)
            return True
        except Exception as e:
            logger.error("Failed to record pipeline run start [%s]: %s", run_id, e)
            return False

    def update_run_status(
        self,
        run_id: str,
        status: str,
        errors_json: Optional[List[Any]] = None,
        fetcher_stats_json: Optional[Dict[str, Any]] = None,
    ) -> bool:
        """Updates pipeline run entry with completion time, final status, and audit metrics."""
        try:
            update_data = {
                "status": status,
                "completed_at": datetime.now(timezone.utc).isoformat(),
                "errors_json": _sanitize_for_postgrest(errors_json or []),
                "fetcher_stats_json": _sanitize_for_postgrest(fetcher_stats_json or {}),
            }
            self.client.table("pipeline_runs").update(update_data).eq("run_id", run_id).execute()
            logger.info("Pipeline run [%s] updated to status [%s].", run_id, status)
            return True
        except Exception as e:
            logger.error("Failed to update pipeline run status [%s]: %s", run_id, e)
            return False

    # --------------------------------------------------------------------------
    # Market Calendar & Stale Date Detection
    # --------------------------------------------------------------------------

    def get_latest_snapshot_dates(self, region: Optional[Union[Region, str]] = None) -> Dict[str, str]:
        """
        Reads latest_sector_snapshots view to get the most recent snapshot_date per sector.
        Returns dict like: {'gold': '2026-11-23', 'oil': '2026-11-23', ...}
        """
        try:
            query = self.client.from_("latest_sector_snapshots").select("sector, region, snapshot_date")
            if region:
                reg_val = region.value if hasattr(region, "value") else str(region)
                query = query.eq("region", reg_val)

            res = query.execute()
            mapping = {}
            for row in res.data or []:
                key = f"{row['sector']}_{row['region']}"
                mapping[key] = str(row["snapshot_date"])
            return mapping
        except Exception as e:
            logger.warning("Failed to query latest_sector_snapshots view: %s", e)
            return {}

    # --------------------------------------------------------------------------
    # Data Upserts
    # --------------------------------------------------------------------------

    def upsert_snapshots(self, rows: List[Union[DailySectorSnapshot, Dict[str, Any]]]) -> int:
        """Batch upserts into daily_sector_snapshots with on_conflict='sector,region,snapshot_date'."""
        if not rows:
            return 0

        prepared = [_prepare_row_dict(r) for r in rows]
        try:
            logger.info("Upserting %d daily_sector_snapshots rows...", len(prepared))
            res = (
                self.client.table("daily_sector_snapshots")
                .upsert(prepared, on_conflict="sector,region,snapshot_date")
                .execute()
            )
            count = len(res.data) if res.data else len(prepared)
            logger.info("Successfully upserted %d snapshots.", count)
            return count
        except Exception as e:
            logger.error("Failed to upsert daily_sector_snapshots: %s", e)
            raise

    def upsert_price_history(
        self,
        rows: List[Union[PriceHistoryRow, Dict[str, Any]]],
        chunk_size: int = 500,
    ) -> int:
        """Chunked batch upsert into price_history with on_conflict='sector,region,trade_date,ticker'."""
        if not rows:
            return 0

        prepared = [_prepare_row_dict(r) for r in rows]
        chunks = _chunk_list(prepared, chunk_size)
        total_upserted = 0

        logger.info("Upserting %d price_history rows in %d chunks...", len(prepared), len(chunks))
        for idx, chunk in enumerate(chunks, 1):
            try:
                res = (
                    self.client.table("price_history")
                    .upsert(chunk, on_conflict="sector,region,trade_date,ticker")
                    .execute()
                )
                upserted = len(res.data) if res.data else len(chunk)
                total_upserted += upserted
            except Exception as e:
                logger.error("Failed upserting price_history chunk %d/%d: %s", idx, len(chunks), e)
                raise

        logger.info("Successfully upserted %d total price_history rows.", total_upserted)
        return total_upserted

    def upsert_news_articles(
        self,
        rows: List[Union[NewsArticleRow, Dict[str, Any]]],
        chunk_size: int = 500,
    ) -> int:
        """Upserts news_articles with on_conflict='url', ignore_duplicates=True."""
        if not rows:
            return 0

        prepared = [_prepare_row_dict(r) for r in rows]
        chunks = _chunk_list(prepared, chunk_size)
        total_upserted = 0

        logger.info("Upserting %d news_articles rows in %d chunks...", len(prepared), len(chunks))
        for idx, chunk in enumerate(chunks, 1):
            try:
                res = (
                    self.client.table("news_articles")
                    .upsert(chunk, on_conflict="url", ignore_duplicates=True)
                    .execute()
                )
                upserted = len(res.data) if res.data else len(chunk)
                total_upserted += upserted
            except Exception as e:
                logger.error("Failed upserting news_articles chunk %d/%d: %s", idx, len(chunks), e)
                raise

        logger.info("Successfully upserted %d total news_articles rows.", total_upserted)
        return total_upserted

    def upsert_macro_indicators(
        self,
        rows: List[Union[MacroIndicatorRow, Dict[str, Any]]],
    ) -> int:
        """Upserts macro_indicators with on_conflict='indicator_code,observation_date'."""
        if not rows:
            return 0

        prepared = [_prepare_row_dict(r) for r in rows]
        try:
            logger.info("Upserting %d macro_indicators rows...", len(prepared))
            res = (
                self.client.table("macro_indicators")
                .upsert(prepared, on_conflict="indicator_code,observation_date")
                .execute()
            )
            count = len(res.data) if res.data else len(prepared)
            logger.info("Successfully upserted %d macro_indicators.", count)
            return count
        except Exception as e:
            logger.error("Failed to upsert macro_indicators: %s", e)
            raise

    # --------------------------------------------------------------------------
    # Retention / Pruning
    # --------------------------------------------------------------------------

    def run_retention_pruning(self) -> Dict[str, Any]:
        """Calls the deployed Postgres RPC prune_stale_market_data() and logs pruned counts."""
        try:
            logger.info("Executing retention pruning RPC 'prune_stale_market_data'...")
            res = self.client.rpc("prune_stale_market_data", {}).execute()
            prune_data = res.data or {}
            logger.info("Retention pruning completed: %s", prune_data)
            return prune_data
        except Exception as e:
            logger.error("Failed to execute retention pruning RPC: %s", e)
            return {"error": str(e)}
