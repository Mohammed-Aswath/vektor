-- ==============================================================================
-- 002_rls_policies.sql
-- Row Level Security (RLS) Configuration
-- Enables RLS on all 5 tables and grants public SELECT-only access to 'anon'
-- Write operations (INSERT/UPDATE/DELETE) restricted to 'service_role' (bypasses RLS)
-- ==============================================================================

-- 1. Enable RLS on all tables
ALTER TABLE daily_sector_snapshots ENABLE ROW LEVEL SECURITY;
ALTER TABLE price_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE news_articles ENABLE ROW LEVEL SECURITY;
ALTER TABLE macro_indicators ENABLE ROW LEVEL SECURITY;
ALTER TABLE pipeline_runs ENABLE ROW LEVEL SECURITY;

-- 2. Drop existing policies if re-running
DROP POLICY IF EXISTS "anon_read_snapshots" ON daily_sector_snapshots;
DROP POLICY IF EXISTS "anon_read_prices" ON price_history;
DROP POLICY IF EXISTS "anon_read_news" ON news_articles;
DROP POLICY IF EXISTS "anon_read_macro" ON macro_indicators;
DROP POLICY IF EXISTS "anon_read_runs" ON pipeline_runs;

-- 3. Public read-only policies for 'anon' role (Flutter mobile app)
CREATE POLICY "anon_read_snapshots" ON daily_sector_snapshots
    FOR SELECT TO anon USING (true);

CREATE POLICY "anon_read_prices" ON price_history
    FOR SELECT TO anon USING (true);

CREATE POLICY "anon_read_news" ON news_articles
    FOR SELECT TO anon USING (true);

CREATE POLICY "anon_read_macro" ON macro_indicators
    FOR SELECT TO anon USING (true);

CREATE POLICY "anon_read_runs" ON pipeline_runs
    FOR SELECT TO anon USING (true);

-- Note: The 'service_role' key used by the GitHub Actions Python pipeline
-- inherently bypasses Row Level Security in Supabase PostgreSQL, giving it
-- full INSERT, UPDATE, and DELETE permissions without exposing write endpoints.
