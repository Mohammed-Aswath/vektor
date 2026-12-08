-- ==============================================================================
-- 003_indexes.sql
-- Performance Optimization Indexes
-- Optimizes daily snapshot queries, price history chart lookups, news filtering,
-- and latest view queries.
-- ==============================================================================

-- 1. Indexes on daily_sector_snapshots
-- Accelerates latest_sector_snapshots view DISTINCT ON and region queries
CREATE INDEX IF NOT EXISTS idx_snapshots_sector_region_date 
    ON daily_sector_snapshots (sector, region, snapshot_date DESC);

CREATE INDEX IF NOT EXISTS idx_snapshots_date 
    ON daily_sector_snapshots (snapshot_date DESC);

-- 2. Indexes on price_history
-- Accelerates historical range lookups for 1M, 3M, 6M, 1Y charts
CREATE INDEX IF NOT EXISTS idx_price_history_lookup 
    ON price_history (sector, region, trade_date DESC);

CREATE INDEX IF NOT EXISTS idx_price_history_ticker_date 
    ON price_history (ticker, trade_date DESC);

-- 3. Indexes on news_articles
-- Accelerates sector-region feed filtering and recency ordering
CREATE INDEX IF NOT EXISTS idx_news_sector_region_date 
    ON news_articles (sector, region, published_date DESC);

CREATE INDEX IF NOT EXISTS idx_news_published 
    ON news_articles (published_date DESC);

-- 4. Indexes on macro_indicators
-- Accelerates metric lookup by code and latest observation
CREATE INDEX IF NOT EXISTS idx_macro_lookup 
    ON macro_indicators (indicator_code, observation_date DESC);

-- 5. Indexes on pipeline_runs
-- Accelerates audit log ordering and monitoring
CREATE INDEX IF NOT EXISTS idx_pipeline_runs_started 
    ON pipeline_runs (started_at DESC);
