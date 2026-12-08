-- ==============================================================================
-- 001_create_tables.sql
-- Sector Intelligence & Portfolio R&D Database Schema
-- Defines ENUMs, 5 Core Tables, Constraints, and latest_sector_snapshots View
-- ==============================================================================

-- 1. Enumeration Types
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'sector_enum') THEN
        CREATE TYPE sector_enum AS ENUM ('gold', 'oil', 'energy', 'pharma', 'ai');
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'region_enum') THEN
        CREATE TYPE region_enum AS ENUM ('india', 'global');
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'hype_state_enum') THEN
        CREATE TYPE hype_state_enum AS ENUM (
            'true_value',        -- Price ↑ backed by fundamentals
            'hype_bubble',       -- Price ↑ driven by speculation
            'temporary_setback', -- Price ↓ but fundamentals intact
            'structural_decline' -- Price ↓ with fundamental damage
        );
    END IF;
END $$;

-- 2. Primary Intelligence Table: daily_sector_snapshots
CREATE TABLE IF NOT EXISTS daily_sector_snapshots (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sector sector_enum NOT NULL,
    region region_enum NOT NULL,
    snapshot_date DATE NOT NULL,
    benchmark_ticker TEXT NOT NULL,
    price_close NUMERIC(14,4),
    price_change_pct NUMERIC(8,4),
    volume BIGINT,
    volume_sma20 BIGINT,
    sma_50 NUMERIC(14,4),
    sma_200 NUMERIC(14,4),
    rsi_14 NUMERIC(6,2),
    pe_ratio NUMERIC(8,2),
    market_cap_b NUMERIC(14,2),
    sector_specific_json JSONB DEFAULT '{}'::jsonb,
    news_sentiment NUMERIC(4,2),
    news_article_count SMALLINT DEFAULT 0,
    score_fundamental NUMERIC(5,2),
    score_technical NUMERIC(5,2),
    score_macro_sentiment NUMERIC(5,2),
    score_total NUMERIC(5,2),
    hype_state hype_state_enum,
    substance_score NUMERIC(5,2),
    llm_summary TEXT,
    llm_hype_rationale TEXT,
    llm_provider TEXT,
    pipeline_run_id TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    CONSTRAINT uq_snapshots_sector_region_date UNIQUE (sector, region, snapshot_date)
);

-- 3. Historical Chart Data: price_history
CREATE TABLE IF NOT EXISTS price_history (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sector sector_enum NOT NULL,
    region region_enum NOT NULL,
    trade_date DATE NOT NULL,
    ticker TEXT NOT NULL,
    open NUMERIC(14,4),
    high NUMERIC(14,4),
    low NUMERIC(14,4),
    close NUMERIC(14,4) NOT NULL,
    volume BIGINT,
    sma_50 NUMERIC(14,4),
    sma_200 NUMERIC(14,4),
    rsi_14 NUMERIC(6,2),
    CONSTRAINT uq_price_history_sector_region_date_ticker UNIQUE (sector, region, trade_date, ticker)
);

-- 4. News Feed: news_articles
CREATE TABLE IF NOT EXISTS news_articles (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    sector sector_enum NOT NULL,
    region region_enum NOT NULL,
    published_date DATE NOT NULL,
    source_name TEXT NOT NULL,
    title TEXT NOT NULL,
    url TEXT NOT NULL,
    sentiment NUMERIC(4,2),
    summary_snippet TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    CONSTRAINT uq_news_articles_url UNIQUE (url)
);

-- 5. Macroeconomic Time Series: macro_indicators
CREATE TABLE IF NOT EXISTS macro_indicators (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    indicator_code TEXT NOT NULL,
    observation_date DATE NOT NULL,
    value NUMERIC(14,4) NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    CONSTRAINT uq_macro_indicators_code_date UNIQUE (indicator_code, observation_date)
);

-- 6. Operational Audit Log: pipeline_runs
CREATE TABLE IF NOT EXISTS pipeline_runs (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    run_id TEXT NOT NULL UNIQUE,
    run_type TEXT NOT NULL,
    started_at TIMESTAMPTZ NOT NULL,
    completed_at TIMESTAMPTZ,
    status TEXT NOT NULL DEFAULT 'running',
    errors_json JSONB DEFAULT '[]'::jsonb,
    fetcher_stats_json JSONB DEFAULT '{}'::jsonb
);

-- 7. Convenience View: latest_sector_snapshots (with security_invoker = true)
-- Ensures Flutter always receives the most recent snapshot per (sector, region)
-- while strictly enforcing the caller's RLS policies on daily_sector_snapshots.
CREATE OR REPLACE VIEW latest_sector_snapshots WITH (security_invoker = true) AS
SELECT DISTINCT ON (sector, region) *
FROM daily_sector_snapshots
ORDER BY sector, region, snapshot_date DESC;
