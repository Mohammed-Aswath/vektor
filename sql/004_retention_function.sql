-- ==============================================================================
-- 004_retention_function.sql
-- Automated Data Retention & Pruning Function
-- Keeps database storage comfortably inside Supabase's 500 MB free tier.
-- Retention Policy:
--   - news_articles: prune > 45 days
--   - price_history: prune > 420 days (~14 months / 300 trading days)
--   - daily_sector_snapshots: prune > 365 days (1 year rolling)
--   - pipeline_runs: prune > 90 days
-- ==============================================================================

CREATE OR REPLACE FUNCTION prune_stale_market_data()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    deleted_news INT := 0;
    deleted_prices INT := 0;
    deleted_snapshots INT := 0;
    deleted_runs INT := 0;
    result jsonb;
BEGIN
    -- 1. Prune news articles older than 45 days
    DELETE FROM news_articles 
    WHERE published_date < CURRENT_DATE - INTERVAL '45 days';
    GET DIAGNOSTICS deleted_news = ROW_COUNT;

    -- 2. Prune price history older than 420 days (~300 trading days)
    DELETE FROM price_history 
    WHERE trade_date < CURRENT_DATE - INTERVAL '420 days';
    GET DIAGNOSTICS deleted_prices = ROW_COUNT;

    -- 3. Prune sector snapshots older than 365 days
    DELETE FROM daily_sector_snapshots 
    WHERE snapshot_date < CURRENT_DATE - INTERVAL '365 days';
    GET DIAGNOSTICS deleted_snapshots = ROW_COUNT;

    -- 4. Prune audit logs older than 90 days
    DELETE FROM pipeline_runs 
    WHERE started_at < NOW() - INTERVAL '90 days';
    GET DIAGNOSTICS deleted_runs = ROW_COUNT;

    result := jsonb_build_object(
        'status', 'success',
        'pruned_news_count', deleted_news,
        'pruned_price_count', deleted_prices,
        'pruned_snapshot_count', deleted_snapshots,
        'pruned_run_count', deleted_runs,
        'executed_at', NOW()
    );

    RETURN result;
END;
$$;

-- Security hardening: ensure only service_role (backend pipeline/admin) can trigger data pruning
REVOKE EXECUTE ON FUNCTION prune_stale_market_data() FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION prune_stale_market_data() FROM anon, authenticated;
GRANT EXECUTE ON FUNCTION prune_stale_market_data() TO service_role;
