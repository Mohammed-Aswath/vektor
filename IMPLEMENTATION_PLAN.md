# Sector Intelligence & Portfolio R&D — Implementation Plan

> **Status:** APPROVED — Rev 3
> **Specification Reference:** [`project_specification.md`](file:///e:/pp/project_specification.md)
> **Last Updated:** 2026-11-21 (Rev 3 — approved production plan)

---

## Table of Contents

1. [System Architecture & End-to-End Data Flow](#1-system-architecture--end-to-end-data-flow)
2. [Monorepo Directory & File Structure](#2-monorepo-directory--file-structure)
3. [Supabase PostgreSQL Schema & Security Design](#3-supabase-postgresql-schema--security-design)
4. [Data Ingestion, Ticker Mapping & API Rate-Limit Budget](#4-data-ingestion-ticker-mapping--api-rate-limit-budget)
5. [Quantitative Scoring & "Substance vs. Hype" Engine](#5-quantitative-scoring--substance-vs-hype-engine)
6. [GitHub Actions Automation & Operations Plan](#6-github-actions-automation--operations-plan)
7. [Flutter App Architecture & UI/UX Design System](#7-flutter-app-architecture--uiux-design-system)
8. [Step-by-Step Phased Build Roadmap & Verification Plan](#8-step-by-step-phased-build-roadmap--verification-plan)
9. [Risks, Edge Cases & Mitigation Plan](#9-risks-edge-cases--mitigation-plan)

---

## 1. System Architecture & End-to-End Data Flow

### 1.1 Architecture Diagram

```mermaid
flowchart TB
    subgraph SOURCES["External Data Sources"]
        YF["yfinance\n(Indian & Global\nequities, commodities, FX)"]
        JD["jugaad-data\n(NSE indices, valuations)"]
        FH["Finnhub\n(Global equities,\nfundamentals, news)"]
        AV["Alpha Vantage\n(Commodities, FX,\nmacro fallback)"]
        FRED["FRED API\n(CPI, 10Y Yield,\nFed Funds Rate)"]
        EIA["EIA API v2\n(Crude inventories,\nproduction data)"]
        RSS["RSS Feeds\n(Moneycontrol, ET,\nLiveMint, Yahoo, FDA)"]
    end

    subgraph GHA["GitHub Actions (Region-Scoped Daily Cron)"]
        direction TB
        FETCH["Step 1: Data Fetcher Modules\n(branched by run_type: india/global)"]
        SENT["Step 2: Local Sentiment Scorer\n(lexicon-based, both regions, zero LLM dependency)"]
        TECH["Step 3: Technical Indicator Engine\n(pure pandas: SMA50, SMA200, RSI14)"]
        SCORE["Step 4: Deterministic Scoring Engine\n(Fundamental 40% / Technical 30%\n/ Macro-Sentiment 30%)"]
        SVH["Step 5: Substance vs. Hype Classifier\n(6-row decision matrix + conviction scoring)"]
        LLM["Step 6: LLM Narrative Engine\n(gemini-3.8-flash → Groq fallback)\n1 batched JSON call for 5 pairs"]
        WRITE["Step 7: Supabase Writer\n(Upsert snapshots + prune stale data)"]
    end

    subgraph SUPA["Supabase (PostgreSQL)"]
        direction TB
        DB[("PostgreSQL\n500 MB Free Tier\n+ Auto REST API")]
        VIEW["latest_sector_snapshots\n(security_invoker = true view)"]
        RLS["RLS Policies\nanon: SELECT only\nservice_role: ALL"]
    end

    subgraph FLUTTER["Flutter Mobile App"]
        direction TB
        CACHE["Hive CE Local Cache\n(Latest daily snapshot)"]
        STATE["Riverpod State\n(AsyncNotifier providers)"]
        UI["Material 3 Dark UI\n(Dashboard → Deep-Dive\n→ News Feed)"]
    end

    SOURCES --> FETCH
    FETCH --> SENT --> TECH --> SCORE --> SVH --> LLM --> WRITE
    WRITE -->|"service_role key\nUPSERT via supabase-py"| DB
    DB --- VIEW
    VIEW -->|"anon key\nREST API (auto-generated)"| STATE
    STATE --> CACHE
    CACHE --> UI
    RLS -.->|"enforces"| DB
```

### 1.2 Daily Scheduling Strategy (IST)

The pipeline runs twice daily to capture both Indian and US market closes. Each cron run is **region-scoped**: the India run processes only `region='india'` pairs, the US run processes only `region='global'` pairs. The manual `full_refresh` option processes both regions.

| Run | Cron (UTC) | IST Equivalent | Region Scope | Rationale |
|:----|:-----------|:---------------|:-------------|:----------|
| **India Post-Market** | `30 10 * * 1-5` | 4:00 PM IST | `india` only (5 sector-region pairs) | NSE closes at 3:30 PM IST; 30-min buffer for settlement data to propagate to yfinance/jugaad-data. |
| **US Post-Market** | `30 22 * * 1-5` | 4:00 AM IST (next day) | `global` only (5 sector-region pairs) | NYSE/NASDAQ close at 4:00 PM ET (9:30 PM IST winter / 1:30 AM IST summer). The 10:30 PM UTC cron covers both DST variants with a safe margin. Captures final US close, EIA weekly report (released Wednesdays ~10:30 AM ET), and FRED daily updates. |

**`snapshot_date` Derivation (Exchange Trade Date, NOT Pipeline Clock):**
- The pipeline does **not** use `CURRENT_DATE` or `datetime.now()` to set `snapshot_date`.
- Instead, `snapshot_date` is derived from the **actual exchange trade date** embedded in the market data returned by the data source:
  - **yfinance:** The last index of the `DataFrame` returned by `yf.download()` is the exchange's most recent trade date.
  - **Finnhub:** The `/quote` endpoint returns a `t` (timestamp) field representing the last trade time.
  - **FRED / EIA:** Each observation carries its own `date` / `period` field.
- This ensures that if the pipeline runs on a holiday or delayed cron, `snapshot_date` reflects the actual market session, not the wall-clock time of the pipeline run.
- Idempotent upsert: if the derived trade date already exists in `daily_sector_snapshots`, the pipeline performs an `ON CONFLICT ... DO UPDATE` to refresh the data without creating duplicates.

**Weekend & Holiday Handling:**
- Cron only fires Monday–Friday (`1-5`).
- Each fetcher module extracts the **exchange trade date** from the returned data (not the pipeline's wall clock). If the latest trade date matches the already-stored `snapshot_date` for that (sector, region), the pipeline logs "no new data — holiday or stale" and skips the upsert for that pair.
- Indian market holidays (Diwali, Republic Day, etc.): yfinance returns last available trading day's data with that date in the index → detected as already-stored → skipped.
- US market holidays (Thanksgiving, July 4th, etc.): Same stale-date detection logic via Finnhub's `t` timestamp or yfinance index date.

### 1.3 Data Flow Sequence (Single Daily Run)

```mermaid
sequenceDiagram
    participant GHA as GitHub Actions
    participant YF as yfinance
    participant FH as Finnhub
    participant FRED as FRED API
    participant EIA as EIA API
    participant RSS as RSS Feeds
    participant PANDAS as pandas (Technicals & Lexicon)
    participant LLM as Gemini / Groq
    participant SB as Supabase

    Note over GHA: Run type determined (india_postmarket or us_postmarket)
    alt India Run
        GHA->>YF: Fetch Indian equities, gold proxy, USD/INR (batch)
        GHA->>RSS: Parse Indian financial RSS feeds
    else Global Run
        GHA->>YF: Fetch commodities (GC=F, BZ=F, CL=F), FX, ETFs
        GHA->>FH: Fetch global equities, fundamentals, news
        GHA->>FRED: Fetch macro indicators (CPI, 10Y, Fed rate)
        GHA->>EIA: Fetch crude inventories & production (2 weeks)
        GHA->>RSS: Parse FDA press & drug safety RSS feeds
    end

    GHA->>PANDAS: Score all headlines via financial lexicon (-1.0 to +1.0)
    GHA->>PANDAS: Compute SMA50, SMA200, RSI14 from 250-day price history (pure pandas)
    PANDAS-->>GHA: Technical indicators & aggregated news sentiment

    GHA->>GHA: Run deterministic scoring engine (Fund 40% / Tech 30% / Macro-Sent 30%)
    GHA->>GHA: Run Substance vs. Hype 6-row decision matrix

    GHA->>LLM: Send 1 batched JSON prompt (5 pairs for this region)
    LLM-->>GHA: JSON with summaries + rationales

    GHA->>SB: UPSERT daily_sector_snapshots (5 rows for this region)
    GHA->>SB: UPSERT price_history (batch for this region)
    GHA->>SB: INSERT news_articles (new deduplicated articles)
    GHA->>SB: DELETE news older than 45 days
```

---

## 2. Monorepo Directory & File Structure

```
sector-intel/                          # Repository root
│
├── .github/
│   └── workflows/
│       ├── daily_pipeline.yml         # Main daily cron + manual dispatch
│       └── schema_migration.yml       # One-time / manual schema apply
│
├── pipeline/                          # Python backend (all pipeline code)
│   ├── requirements.txt               # Pinned dependencies
│   ├── main.py                        # Orchestrator entry point (branches by run_type)
│   ├── config.py                      # Constants: tickers, API URLs, sector enums, tax multipliers
│   ├── fetchers/                      # Data source modules
│   │   ├── __init__.py
│   │   ├── yfinance_fetcher.py        # Indian equities, commodities, FX
│   │   ├── jugaad_fetcher.py          # NSE index valuations, filings
│   │   ├── finnhub_fetcher.py         # Global equities, fundamentals, news
│   │   ├── alpha_vantage_fetcher.py   # Commodities/FX fallback
│   │   ├── fred_fetcher.py            # Macro indicators
│   │   ├── eia_fetcher.py             # Oil inventories (v2 API)
│   │   └── rss_fetcher.py             # Indian & global RSS news
│   ├── sentiment/
│   │   ├── __init__.py
│   │   └── lexicon_scorer.py         # Local lexicon sentiment for all headlines
│   ├── technicals/
│   │   ├── __init__.py
│   │   └── indicators.py             # SMA50, SMA200, RSI14 via pure pandas
│   ├── scoring/
│   │   ├── __init__.py
│   │   ├── sector_score.py            # 0-100 composite score engine
│   │   ├── substance_hype.py          # 6-row decision matrix + substance score
│   │   └── normalizers.py             # Min-max, z-score, percentile utilities
│   ├── llm/
│   │   ├── __init__.py
│   │   ├── gemini_client.py           # google-genai client (gemini-3.8-flash)
│   │   ├── groq_client.py             # Groq fallback client (llama-3.1-8b-instant)
│   │   ├── prompt_templates.py        # Structured JSON prompt contracts
│   │   └── response_parser.py         # JSON validation + retry logic
│   ├── db/
│   │   ├── __init__.py
│   │   ├── supabase_writer.py         # Upsert & prune operations
│   │   └── models.py                  # Pydantic models for DB rows
│   └── utils/
│       ├── __init__.py
│       ├── logger.py                  # Structured logging
│       ├── retry.py                   # Exponential backoff decorator
│       └── market_calendar.py         # Holiday / trading-day checks
│
├── sql/                               # Database schema & migrations
│   ├── 001_create_tables.sql          # Tables, ENUMs, latest_sector_snapshots view
│   ├── 002_rls_policies.sql           # Row Level Security policies
│   ├── 003_indexes.sql                # Performance indexes
│   └── 004_retention_function.sql     # Prune function (prune_stale_market_data)
│
├── app/                               # Flutter mobile application
│   ├── pubspec.yaml
│   ├── analysis_options.yaml
│   ├── lib/
│   │   ├── main.dart                  # App entry, ProviderScope, theme
│   │   ├── app.dart                   # MaterialApp.router, GoRouter setup
│   │   ├── core/
│   │   │   ├── theme/
│   │   │   │   ├── app_theme.dart     # ThemeData, ColorScheme, dark mode
│   │   │   │   ├── app_colors.dart    # Semantic color constants
│   │   │   │   └── app_typography.dart # Text styles, tabular numerals
│   │   │   ├── constants/
│   │   │   │   ├── sector_config.dart # Sector enums, icons, labels
│   │   │   │   └── api_constants.dart # Supabase URL/anon key
│   │   │   ├── router/
│   │   │   │   └── app_router.dart    # GoRouter route definitions
│   │   │   └── utils/
│   │   │       ├── formatters.dart    # Currency, percent, date formatters
│   │   │       └── extensions.dart    # Convenience extensions
│   │   ├── data/
│   │   │   ├── models/                # Freezed data classes
│   │   │   │   ├── sector_snapshot.dart
│   │   │   │   ├── price_point.dart
│   │   │   │   ├── news_article.dart
│   │   │   │   └── macro_indicator.dart
│   │   │   ├── repositories/
│   │   │   │   ├── sector_repository.dart      # Supabase queries (latest_sector_snapshots view)
│   │   │   │   ├── news_repository.dart
│   │   │   │   └── price_history_repository.dart
│   │   │   └── local/
│   │   │       └── cache_service.dart           # Hive CE box operations
│   │   ├── providers/                 # Riverpod providers
│   │   │   ├── supabase_provider.dart
│   │   │   ├── sector_providers.dart
│   │   │   ├── news_providers.dart
│   │   │   ├── price_history_providers.dart
│   │   │   └── region_provider.dart   # India/Global toggle state
│   │   └── features/
│   │       ├── dashboard/             # Home / Market Pulse screen
│   │       │   ├── dashboard_screen.dart
│   │       │   ├── widgets/
│   │       │   │   ├── region_toggle.dart
│   │       │   │   ├── sector_card.dart
│   │       │   │   ├── score_badge.dart
│   │       │   │   ├── hype_pill.dart
│   │       │   │   └── sparkline_mini.dart
│   │       │   └── dashboard_shimmer.dart
│   │       ├── sector_detail/         # Sector Deep-Dive screen
│   │       │   ├── sector_detail_screen.dart
│   │       │   ├── widgets/
│   │       │   │   ├── score_gauge.dart
│   │       │   │   ├── sub_score_bars.dart
│   │       │   │   ├── substance_hype_card.dart
│   │       │   │   ├── price_chart.dart
│   │       │   │   ├── technical_overlay.dart
│   │       │   │   ├── comparison_block.dart
│   │       │   │   ├── metrics_grid.dart
│   │       │   │   └── sector_news_list.dart
│   │       │   └── sector_detail_shimmer.dart
│   │       ├── news_feed/             # News / Catalyst Feed screen
│   │       │   ├── news_feed_screen.dart
│   │       │   └── widgets/
│   │       │       ├── news_tile.dart
│   │       │       ├── sentiment_badge.dart
│   │       │       └── filter_chips.dart
│   │       └── education/             # Tooltips / Glossary
│   │           └── metric_tooltip.dart
│   ├── assets/
│   │   └── sector_icons/              # Custom SVG sector icons
│   └── test/
│       └── ...                        # Widget & unit tests
│
├── PROJECT_SPEC.md                    # Original specification (read-only)
├── IMPLEMENTATION_PLAN.md             # This document
├── .gitignore
└── README.md
```

---

## 3. Supabase PostgreSQL Schema & Security Design

### 3.1 Enumeration Types

```sql
-- Custom ENUM types
CREATE TYPE sector_enum AS ENUM ('gold', 'oil', 'energy', 'pharma', 'ai');
CREATE TYPE region_enum AS ENUM ('india', 'global');
CREATE TYPE hype_state_enum AS ENUM (
    'true_value',        -- Price ↑ backed by fundamentals
    'hype_bubble',       -- Price ↑ driven by speculation
    'temporary_setback', -- Price ↓ but fundamentals intact
    'structural_decline' -- Price ↓ with fundamental damage
);
```

### 3.2 Table Definitions

#### Table 1: `daily_sector_snapshots` (Primary intelligence table)

This is the **core** table the Flutter app reads. One row per (sector, region, date).

| Column | Type | Constraints | Description |
|:-------|:-----|:------------|:------------|
| `id` | `BIGINT GENERATED ALWAYS AS IDENTITY` | `PRIMARY KEY` | Auto-increment PK |
| `sector` | `sector_enum` | `NOT NULL` | One of 5 sectors |
| `region` | `region_enum` | `NOT NULL` | india or global |
| `snapshot_date` | `DATE` | `NOT NULL` | Trading day this snapshot covers |
| `benchmark_ticker` | `TEXT` | `NOT NULL` | Primary ticker symbol used |
| `price_close` | `NUMERIC(14,4)` | | Closing price / index level |
| `price_change_pct` | `NUMERIC(8,4)` | | Daily % change |
| `volume` | `BIGINT` | | Trading volume |
| `volume_sma20` | `BIGINT` | | 20-day average volume (for z-score) |
| `sma_50` | `NUMERIC(14,4)` | | 50-day simple moving average |
| `sma_200` | `NUMERIC(14,4)` | | 200-day simple moving average |
| `rsi_14` | `NUMERIC(6,2)` | | 14-day RSI |
| `pe_ratio` | `NUMERIC(8,2)` | | P/E ratio (NULL for commodities) |
| `market_cap_b` | `NUMERIC(14,2)` | | Market cap in billions USD/INR |
| `sector_specific_json` | `JSONB` | `DEFAULT '{}'` | Flexible: D/E, EBITDA, dividend_yield, fcf, rd_spend_pct, eia_inventory_change, dxy, us_10y_yield, cpi_yoy, gold_inr_per_gram, etc. |
| `news_sentiment` | `NUMERIC(4,2)` | | Aggregated daily sentiment -1.0 to +1.0 |
| `news_article_count` | `SMALLINT` | `DEFAULT 0` | Number of articles scored |
| `score_fundamental` | `NUMERIC(5,2)` | | Fundamental sub-score 0–100 |
| `score_technical` | `NUMERIC(5,2)` | | Technical sub-score 0–100 |
| `score_macro_sentiment` | `NUMERIC(5,2)` | | Macro/Sentiment sub-score 0–100 |
| `score_total` | `NUMERIC(5,2)` | | Weighted composite 0–100 |
| `hype_state` | `hype_state_enum` | | Substance vs. Hype classification |
| `substance_score` | `NUMERIC(5,2)` | | 0–100 conviction scale |
| `llm_summary` | `TEXT` | | 2–3 sentence AI-generated explanation |
| `llm_hype_rationale` | `TEXT` | | 1–2 sentence hype classification reason |
| `llm_provider` | `TEXT` | | 'gemini' or 'groq' (traceability) |
| `pipeline_run_id` | `TEXT` | | GitHub Actions run ID for auditability |
| `created_at` | `TIMESTAMPTZ` | `DEFAULT NOW()` | Row insertion time |

**Unique Constraint (idempotent upserts):**
```sql
UNIQUE (sector, region, snapshot_date)
```

**Indexes:**
```sql
CREATE INDEX idx_snapshots_sector_region_date ON daily_sector_snapshots (sector, region, snapshot_date DESC);
CREATE INDEX idx_snapshots_date ON daily_sector_snapshots (snapshot_date DESC);
```

#### Table 2: `price_history` (Chart data — 250 trading days)

| Column | Type | Constraints | Description |
|:-------|:-----|:------------|:------------|
| `id` | `BIGINT GENERATED ALWAYS AS IDENTITY` | `PRIMARY KEY` | Auto-increment PK |
| `sector` | `sector_enum` | `NOT NULL` | |
| `region` | `region_enum` | `NOT NULL` | |
| `trade_date` | `DATE` | `NOT NULL` | |
| `ticker` | `TEXT` | `NOT NULL` | Specific ticker for this data point |
| `open` | `NUMERIC(14,4)` | | |
| `high` | `NUMERIC(14,4)` | | |
| `low` | `NUMERIC(14,4)` | | |
| `close` | `NUMERIC(14,4)` | `NOT NULL` | |
| `volume` | `BIGINT` | | |
| `sma_50` | `NUMERIC(14,4)` | | Pre-computed for chart overlay |
| `sma_200` | `NUMERIC(14,4)` | | Pre-computed for chart overlay |
| `rsi_14` | `NUMERIC(6,2)` | | Pre-computed for chart sub-panel |

**Unique Constraint:**
```sql
UNIQUE (sector, region, trade_date, ticker)
```

**Index:**
```sql
CREATE INDEX idx_price_history_lookup ON price_history (sector, region, trade_date DESC);
```

#### Table 3: `news_articles` (Curated news feed)

| Column | Type | Constraints | Description |
|:-------|:-----|:------------|:------------|
| `id` | `BIGINT GENERATED ALWAYS AS IDENTITY` | `PRIMARY KEY` | |
| `sector` | `sector_enum` | `NOT NULL` | |
| `region` | `region_enum` | `NOT NULL` | |
| `published_date` | `DATE` | `NOT NULL` | |
| `source_name` | `TEXT` | `NOT NULL` | 'finnhub', 'moneycontrol', 'economic_times', etc. |
| `title` | `TEXT` | `NOT NULL` | Article headline |
| `url` | `TEXT` | `NOT NULL` | External link |
| `sentiment` | `NUMERIC(4,2)` | | Individual article sentiment -1.0 to +1.0 |
| `summary_snippet` | `TEXT` | | First ~200 chars or LLM-generated snippet |
| `created_at` | `TIMESTAMPTZ` | `DEFAULT NOW()` | |

**Unique Constraint (deduplication):**
```sql
UNIQUE (url)
```

**Indexes:**
```sql
CREATE INDEX idx_news_sector_region_date ON news_articles (sector, region, published_date DESC);
CREATE INDEX idx_news_published ON news_articles (published_date DESC);
```

#### Table 4: `macro_indicators` (Global macro time series)

| Column | Type | Constraints | Description |
|:-------|:-----|:------------|:------------|
| `id` | `BIGINT GENERATED ALWAYS AS IDENTITY` | `PRIMARY KEY` | |
| `indicator_code` | `TEXT` | `NOT NULL` | 'US_CPI_YOY', 'US_10Y_YIELD', 'FED_RATE', 'DXY', 'INR_USD', 'EIA_CRUDE_INV' |
| `observation_date` | `DATE` | `NOT NULL` | |
| `value` | `NUMERIC(14,4)` | `NOT NULL` | |
| `created_at` | `TIMESTAMPTZ` | `DEFAULT NOW()` | |

**Unique Constraint:**
```sql
UNIQUE (indicator_code, observation_date)
```

**Index:**
```sql
CREATE INDEX idx_macro_lookup ON macro_indicators (indicator_code, observation_date DESC);
```

#### Table 5: `pipeline_runs` (Operational audit log)

| Column | Type | Constraints | Description |
|:-------|:-----|:------------|:------------|
| `id` | `BIGINT GENERATED ALWAYS AS IDENTITY` | `PRIMARY KEY` | |
| `run_id` | `TEXT` | `NOT NULL UNIQUE` | GitHub Actions run ID |
| `run_type` | `TEXT` | `NOT NULL` | 'india_postmarket', 'us_postmarket', or 'full_refresh' |
| `started_at` | `TIMESTAMPTZ` | `NOT NULL` | |
| `completed_at` | `TIMESTAMPTZ` | | |
| `status` | `TEXT` | `NOT NULL DEFAULT 'running'` | 'running', 'success', 'partial_failure', 'failed' |
| `errors_json` | `JSONB` | `DEFAULT '[]'` | Array of error objects |
| `fetcher_stats_json` | `JSONB` | `DEFAULT '{}'` | Per-source success/failure counts |

### 3.3 Row Level Security (RLS) Policies

```sql
-- Enable RLS on all tables
ALTER TABLE daily_sector_snapshots ENABLE ROW LEVEL SECURITY;
ALTER TABLE price_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE news_articles ENABLE ROW LEVEL SECURITY;
ALTER TABLE macro_indicators ENABLE ROW LEVEL SECURITY;
ALTER TABLE pipeline_runs ENABLE ROW LEVEL SECURITY;

-- ===== ANON (Flutter app / public) = SELECT ONLY =====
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

-- ===== SERVICE_ROLE (Python pipeline) = ALL OPERATIONS =====
-- service_role bypasses RLS by default in Supabase.
-- The Python pipeline uses the service_role key stored in GitHub Secrets.
```

### 3.4 Storage Budget & Data Retention

**Estimated storage per day (10 sector-region pairs):**

| Table | Rows/Day | Est. Row Size | Daily Bytes |
|:------|:---------|:--------------|:------------|
| `daily_sector_snapshots` | 10 | ~1.2 KB | ~12 KB |
| `price_history` | 10 (new day only) | ~120 B | ~1.2 KB |
| `news_articles` | ~50–80 | ~400 B | ~32 KB |
| `macro_indicators` | ~6 | ~60 B | ~360 B |
| `pipeline_runs` | 1–2 | ~500 B | ~1 KB |
| **Daily Total** | | | **~46 KB** |

**Projected storage at 365 days: ~16.8 MB** (well under 500 MB)

**Retention / Pruning Strategy:**
- `daily_sector_snapshots`: Keep **365 days** (rolling). Prune rows older than 365 days.
- `price_history`: Keep **300 trading days** (~14 months) per (sector, region, ticker). Prune oldest rows beyond 300.
- `news_articles`: Keep **45 days**. Aggressive pruning — news has diminishing value rapidly.
- `macro_indicators`: Keep **365 days**. These are tiny rows.
- `pipeline_runs`: Keep **90 days**.

### 3.5 `latest_sector_snapshots` Convenience View

To ensure the Flutter app always gets the most recent snapshot per (sector, region) — even across holidays where `snapshot_date` may be days old — we create a Postgres VIEW with `security_invoker = true`:

```sql
CREATE VIEW latest_sector_snapshots WITH (security_invoker = true) AS
SELECT DISTINCT ON (sector, region) *
FROM daily_sector_snapshots
ORDER BY sector, region, snapshot_date DESC;
```

**Usage from Flutter (Supabase REST API):**
```dart
// Queries the view exactly like a table
final response = await supabase
    .from('latest_sector_snapshots')
    .select()
    .eq('region', region.name);
```

Using `WITH (security_invoker = true)` ensures that row-level security policies of the calling user (`anon`) are enforced on the underlying `daily_sector_snapshots` table when querying the view.

---

## 4. Data Ingestion, Ticker Mapping & API Rate-Limit Budget

### 4.1 Complete Ticker & Series Mapping

#### 4.1.1 Gold Sector

| Metric | Region | Source | Ticker / Series ID | Notes |
|:-------|:-------|:-------|:-------------------|:------|
| Gold ETF Price (benchmark) | India | yfinance | `GOLDBEES.NS` | Nippon Gold ETF on NSE — used for charts and technicals (SMA, RSI) |
| Estimated Gold INR/gram (display) | India | Computed | `(GC=F / 31.1035) × USDINR=X × INDIA_GOLD_TAX_MULTIPLIER` | Synthetic domestic spot: troy-oz→gram, FX conversion, × 1.0918 (6% customs duty + 3% GST: `1.06 * 1.03`), defined as `INDIA_GOLD_TAX_MULTIPLIER = 1.0918` in `config.py`. Updated daily alongside `GOLDBEES.NS`. Stored in `sector_specific_json.gold_inr_per_gram`. |
| USD/INR Rate | India | yfinance | `USDINR=X` | FX impact on domestic gold |
| COMEX Gold Futures | Global | yfinance | `GC=F` | Primary global benchmark |
| US Dollar Index | Global | yfinance | `DX-Y.NYB` | Inverse correlator to gold |
| 10-Year US Treasury Yield | Global | FRED | `DGS10` | Opportunity cost for gold |
| US CPI YoY | Global | FRED | `CPIAUCSL` | Inflation driver (monthly) |
| Gold news (global) | Global | Finnhub / RSS | Finnhub general + Yahoo Finance RSS | Gold-related headlines |
| Gold news (India) | India | RSS | Moneycontrol, ET gold feeds | Domestic demand, import duty |

#### 4.1.2 Oil Sector

| Metric | Region | Source | Ticker / Series ID | Notes |
|:-------|:-------|:-------|:-------------------|:------|
| Brent Crude Futures | Global | yfinance | `BZ=F` | Primary global oil benchmark |
| WTI Crude Futures | Global | yfinance | `CL=F` | US domestic crude benchmark |
| INR-adjusted Brent | India | Computed | `BZ=F` × `USDINR=X` | Domestic crude cost impact |
| Indian Oil Corp (OMC proxy) | India | yfinance | `IOC.NS` | Domestic refining bellwether |
| BPCL | India | yfinance | `BPCL.NS` | Additional OMC proxy |
| EIA Weekly Crude Inventories | Global | EIA API v2 | `/v2/petroleum/stoc/wstk/data/?frequency=weekly&data[0]=value&facets[series][]=WCESTUS1&sort[0][column]=period&sort[0][direction]=desc&length=2` | Fetch 2 weeks to compute weekly delta `(week_0 - week_1) / 1000.0` in million barrels (coerce string `value` to `float`). Stored as `eia_inventory_change_mb`. |
| EIA Domestic Production | Global | EIA API v2 | `/v2/petroleum/crd/crpdn/data/?frequency=weekly&data[0]=value&facets[series][]=WCRFPUS2&sort[0][column]=period&sort[0][direction]=desc&length=2` | US crude production in thousand barrels/day. Divide by `1000.0` for `eia_production_mbpd` (million barrels/day). |
| Oil news (global) | Global | Finnhub / RSS | General news + "oil" filter | OPEC+, geopolitics |
| Oil news (India) | India | RSS | ET Energy, Moneycontrol | Russian crude, OMC policy |

#### 4.1.3 Energy Sector

| Metric | Region | Source | Ticker / Series ID | Notes |
|:-------|:-------|:-------|:-------------------|:------|
| Nifty Energy Index | India | yfinance | `^CNXENERGY` | Sector benchmark, fallback: jugaad-data |
| NTPC | India | yfinance | `NTPC.NS` | Thermal power bellwether (volume summed for Z-score) |
| Tata Power | India | yfinance | `TATAPOWER.NS` | Diversified energy (volume summed for Z-score) |
| Adani Green Energy | India | yfinance | `ADANIGREEN.NS` | Renewable leader (volume summed for Z-score) |
| XLE (Energy Select SPDR) | Global | yfinance | `XLE` | Traditional energy ETF |
| ICLN (iShares Clean Energy) | Global | yfinance | `ICLN` | Clean/renewable energy ETF |
| Energy news (global) | Global | Finnhub / RSS | Filtered news | Renewable transition, policy |
| Energy news (India) | India | RSS | ET, LiveMint energy feeds | Grid expansion, capacity |

#### 4.1.4 Pharmaceuticals Sector

| Metric | Region | Source | Ticker / Series ID | Notes |
|:-------|:-------|:-------|:-------------------|:------|
| Nifty Pharma Index | India | yfinance | `^CNXPHARMA` | Sector benchmark |
| Sun Pharma | India | yfinance | `SUNPHARMA.NS` | Largest Indian pharma (volume summed for Z-score) |
| Cipla | India | yfinance | `CIPLA.NS` | Generic drug leader (volume summed for Z-score) |
| Dr. Reddy's | India | yfinance | `DRREDDY.NS` | US-facing generics (volume summed for Z-score) |
| XLV (Health Care Select) | Global | yfinance | `XLV` | Healthcare sector ETF |
| IBB (iShares Biotech) | Global | yfinance | `IBB` | Biotech-focused ETF |
| Eli Lilly | Global | Finnhub | `LLY` | GLP-1/innovation bellwether |
| Pfizer | Global | Finnhub | `PFE` | Big Pharma bellwether |
| FDA RSS Feeds | Global | RSS | `https://www.fda.gov/about-fda/contact-fda/stay-informed/rss-feeds/press-releases/rss.xml` and `.../drug-safety-and-availability/rss.xml` | PDUFA dates, Form 483s, drug approvals/warnings |
| Pharma news (India) | India | RSS | Moneycontrol pharma, ET health | FDA inspections, pricing |

#### 4.1.5 Artificial Intelligence Sector

| Metric | Region | Source | Ticker / Series ID | Notes |
|:-------|:-------|:-------|:-------------------|:------|
| Nifty IT Index | India | yfinance | `^CNXIT` | IT sector benchmark |
| TCS | India | yfinance | `TCS.NS` | AI/digital services (volume summed for Z-score) |
| Infosys | India | yfinance | `INFY.NS` | IT consulting + AI (volume summed for Z-score) |
| SMH (VanEck Semiconductor) | Global | yfinance | `SMH` | Semiconductor/AI infra ETF |
| BOTZ (Global Robotics & AI) | Global | yfinance | `BOTZ` | AI-focused ETF |
| Nvidia | Global | Finnhub | `NVDA` | GPU/AI infrastructure leader |
| Microsoft | Global | Finnhub | `MSFT` | Azure AI, OpenAI partner |
| Alphabet | Global | Finnhub | `GOOGL` | Gemini, DeepMind, Cloud AI |
| AI news (global) | Global | Finnhub / RSS | General + "AI" filter | Regulation, deals, launches |
| AI news (India) | India | RSS | ET Tech, LiveMint tech | IT spend, AI deals |

### 4.2 Daily API Call Budget

#### yfinance (Unofficial Yahoo Finance — courtesy throttling)
- Multi-ticker batch downloads: `yf.download()` with 5–10 tickers per call = ~3–4 actual HTTP requests per region run.
- Rate-limited with 1s sleep between calls.

#### Finnhub (Free Tier: 60 calls/minute, 30 calls/second)
- Quotes: 5 calls (`NVDA`, `MSFT`, `GOOGL`, `LLY`, `PFE`)
- Financial metrics: 5 calls
- Company news: 5 calls
- General news: 2 calls
- Total Finnhub calls per global run: **17 calls** (well under 60/min limit).

#### Alpha Vantage (Free Tier: 25 requests/day)
- **Reserved as fallback only:** 0 calls in normal operation. Up to 10 calls if yfinance fails.

#### FRED API (Free Tier: 120 requests/minute)
- `DGS10`, `CPIAUCSL`, `FEDFUNDS`: **3 calls/day** (global run).

#### EIA API v2 (Free Tier: 1,000 requests/day)
- Weekly Crude Inventories (`WCESTUS1`): 1 call
- Weekly Crude Production (`WCRFPUS2`): 1 call
- Total: **2 calls/day** (global run).

#### Gemini API (Free Tier: 15 RPM, 1,500 req/day, 1M tokens/min)
- Batched sector narratives: **1 call per pipeline run**.
- Region run sends 5 sector-region pairs (or 10 on `full_refresh`).
- Token budget per call: ~1,200 input tokens + ~400 output tokens = ~1,600 tokens.
- Total Gemini calls per day: **2 normal runs = 2 calls** (max 6 with retries) = 0.4% of daily limit.

#### Groq API (Free Tier: 30 RPM, 14,400 req/day)
- **Fallback only:** 0 calls in normal operation. Used if Gemini fails 3 times.

#### RSS Feeds (No rate limits — public XML)
- Moneycontrol, Economic Times, LiveMint, Yahoo Finance, FDA RSS feeds: ~8–9 feeds per day.

**Budget Summary Table:**

| Provider | Daily Calls | Free Limit | Utilization |
|:---------|:------------|:-----------|:------------|
| yfinance | ~6 HTTP reqs | Unofficial | Minimal |
| Finnhub | 17 | ~86,400/day (60/min) | 0.02% |
| Alpha Vantage | 0 (fallback: ≤10) | 25/day | 0% (40% worst case) |
| FRED | 3 | ~172,800/day (120/min) | 0.002% |
| EIA | 2 | 1,000/day | 0.2% |
| Gemini | ≤6 (1 batched/run × 2 runs, up to 3 retries) | 1,500/day | 0.4% |
| Groq | 0 (fallback: ≤6) | 14,400/day | 0% |
| RSS | ~9 feeds | Unlimited | N/A |

### 4.3 Error Handling & Degradation Strategy

```
Layer 1: Retry with exponential backoff (max 3 attempts, base 2s)
    ↓ if all retries fail
Layer 2: Fallback to secondary data source
    ↓ if fallback also fails
Layer 3: Graceful degradation — use last known value + flag staleness
```

---

## 5. Quantitative Scoring & "Substance vs. Hype" Engine

### 5.1 Sector Summary Score (0–100)

The composite score is computed deterministically in Python. The LLM only generates narrative explanations; it does **not** determine numerical scores.

$$\text{SectorScore} = 0.40 \times S_{\text{fundamental}} + 0.30 \times S_{\text{technical}} + 0.30 \times S_{\text{macro\_sentiment}}$$

#### 5.1.1 Fundamental Sub-Score ($S_{\text{fundamental}}$) — 0 to 100

**For Equity Sectors (Energy, Pharma, AI):**
- **India:** Index P/E from `jugaad-data` compared against its 1-year median.
- **Global:** Benchmark P/E compared against configurable historical median in `config.py` (`SECTOR_PE_MEDIANS = {"energy_global": 14.0, "pharma_global": 22.0, "ai_global": 30.0}`).
- Formula: `PE_Score = clamp(50 + (median_pe - current_pe) / median_pe * 50, 0, 100)`.
- Combined with quarterly earnings revisions and financial leverage health (D/E, FCF).

**For Commodity Sectors (Gold, Oil):**
- **Gold:** Real yields (`DGS10 - CPI`), US Dollar Index (`DXY`), and CPI inflation trend.
- **Oil:** EIA weekly inventory delta `(week_0 - week_1) / 1000.0`, US production trend, and Brent-WTI spread.

#### 5.1.2 Technical Sub-Score ($S_{\text{technical}}$) — 0 to 100
- Computed in pure pandas: Price vs. SMA-50 (25%), Price vs. SMA-200 (25%), Golden/Death cross alignment (25%), RSI-14 curve mapping (25%).

#### 5.1.3 Macro & Sentiment Sub-Score ($S_{\text{macro\_sentiment}}$) — 0 to 100
- News Sentiment (45%): Scored deterministically by the local financial lexicon scorer across all headlines (-1.0 to +1.0 mapped to 0–100).
- News Volume Intensity (20%): Amplifier for high-conviction news bursts.
- Macro Correlator Tailwinds/Headwinds (35%): Broad market trend (S&P 500 for global, Nifty 50 for India) or macro inputs.

### 5.2 Substance vs. Hype Classification Engine

#### Input Dimensions
1. **Price Direction (`D_price`):** Trailing 5-day percentage change (`UP` or `DOWN`).
2. **Volume Z-Score (`Z_vol`):** For Indian equity sectors, calculated from the **summed volume of sector bellwether stocks** (e.g., NTPC + Tata Power + Adani Green). For commodities/ETFs, uses benchmark ticker volume. Formula: `(today_vol - sma20_vol) / std20_vol`. Categorized as `HIGH` (>1.5), `LOW` (<-0.5), or `NORMAL`. Div-by-zero safe.
3. **Fundamental Alignment (`F_align`):**
   - On `UP`: `ALIGNED` if $S_{\text{fundamental}} \ge 55$, else `MISALIGNED`.
   - On `DOWN`: `ALIGNED` if $S_{\text{fundamental}} \le 45$ (fundamentals confirm the price drop); `MISALIGNED` if $S_{\text{fundamental}} > 45$ (underlying fundamentals remain intact).
4. **Sentiment Intensity (`S_intensity`):** `abs(news_sentiment)`. `HIGH` (>0.5), `MOD` (0.2–0.5), `LOW` (<0.2).

#### Decision Matrix

The 6 rows below are evaluated **top-to-bottom**; the first matching row determines the classification:

| Row | Price Dir. | Volume | Fundamental Align | Sentiment | → Classification |
|:----|:-----------|:-------|:------------------|:----------|:-----------------|
| R1 | UP | HIGH or NORMAL | ALIGNED | Any | **true_value** |
| R2 | UP | HIGH or NORMAL | MISALIGNED | Any | **hype_bubble** |
| R3 | UP | LOW | Any | Any | **hype_bubble** |
| R4 | DOWN | HIGH | ALIGNED | Any | **structural_decline** |
| R5 | DOWN | NORMAL | ALIGNED | MOD or HIGH (neg) | **structural_decline** |
| R6 | DOWN | Any remaining DOWN combination | — | Any | **temporary_setback** |

**Mutual-Exclusivity Proof:**
- **UP direction (R1–R3):** Exhaustively partitioned by volume and alignment.
  - HIGH or NORMAL volume + ALIGNED → R1 (`true_value`).
  - HIGH or NORMAL volume + MISALIGNED → R2 (`hype_bubble`).
  - LOW volume (any alignment) → R3 (`hype_bubble`).
- **DOWN direction (R4–R6):**
  - HIGH volume + ALIGNED ($S_{\text{fundamental}} \le 45$) → R4 (`structural_decline`).
  - NORMAL volume + ALIGNED ($S_{\text{fundamental}} \le 45$) + negative sentiment (MOD or HIGH) → R5 (`structural_decline`).
  - Any remaining DOWN combination (e.g. LOW volume, or MISALIGNED fundamentals where $S_{\text{fundamental}} > 45$, or NORMAL volume with neutral/positive sentiment) → R6 (`temporary_setback`).

#### Substance Score (0–100)
$$\text{SubstanceScore} = \frac{1}{4} \left( C_{\text{vol}} + C_{\text{fund}} + C_{\text{tech}} + C_{\text{sent}} \right)$$
Measures conviction in the classification from volume z-score, fundamental clarity, technical trend agreement, and sentiment intensity.

### 5.3 LLM Prompt Contract (Gemini API — Structured Narratives)

The LLM receives pre-computed scores and market metrics and generates **only narrative text** (`score_summary` and `hype_rationale`), not numerical scores or sentiment. News sentiment is scored deterministically in Step 3 *before* the scoring engine runs using the local keyword/lexicon scorer across both Indian RSS and Global Finnhub headlines, creating zero circular dependency.

> [!IMPORTANT]
> **1 batched Gemini call per pipeline run:**
> - `india_postmarket`: **5 sector-region pairs** (`region = 'india'`)
> - `us_postmarket`: **5 sector-region pairs** (`region = 'global'`)
> - `full_refresh`: **10 sector-region pairs** (both regions)
> With 2 scheduled runs/day and up to 3 retries each, worst-case is 6 calls/day (0.4% of the 1,500/day free limit).

#### Gemini Model & SDK

| Parameter | Value |
|:----------|:------|
| Python SDK | **`google-genai`** (import: `from google import genai`) — the current official Google GenAI SDK. |
| Model | **`gemini-3.8-flash`** (primary free-tier model). Fallback: **`gemini-3.5-flash-lite`**, then Groq **`llama-3.1-8b-instant`**. |
| Temperature | 0.3 (low creativity, high factual adherence) |
| Max output tokens | 1500 (2500 for `full_refresh`) |
| Response MIME type | `application/json` (via `response_mime_type="application/json"` in `GenerateContentConfig`) |
| Safety settings | Block none (financial content can trigger false positives) |

#### Request Payload (Structured JSON Prompt)

```json
{
  "system_instruction": "You are a concise, institutional-grade financial analyst. For each sector-region pair, you receive pre-computed quantitative scores and market data. Your job is to generate ONLY the narrative explanations. Never hallucinate data points. Never invent numbers. Reference only the data provided. Respond in valid JSON matching the exact schema below.",
  "prompt": "Generate daily intelligence narratives for the following sector-region pairs. For each entry, produce: (1) a 2-3 sentence 'score_summary' explaining which specific driver moved the sector score today, and (2) a 1-2 sentence 'hype_rationale' explaining why the sector received its Substance vs. Hype classification.\n\nReturn ONLY a JSON array matching this schema:\n[\n  {\n    \"sector\": \"<sector_id>\",\n    \"region\": \"<region_id>\",\n    \"score_summary\": \"<2-3 sentences>\",\n    \"hype_rationale\": \"<1-2 sentences>\"\n  }\n]\n\nData payload:\n<SECTOR_DATA_ARRAY>"
}
```

#### JSON Validation & Retry Rules

```python
def get_llm_narratives(sector_data: list[dict]) -> list[dict]:
    # sector_data has 5 items (or 10 on full_refresh)
    for attempt in range(3):  # Max 3 attempts
        try:
            response = call_gemini(sector_data)  # gemini-3.8-flash (fallback: gemini-3.5-flash-lite)
            parsed = json.loads(response)
            
            # Validate schema
            assert isinstance(parsed, list)
            assert len(parsed) == len(sector_data)
            for item in parsed:
                assert 'sector' in item and 'region' in item
                assert 'score_summary' in item and len(item['score_summary']) > 20
                assert 'hype_rationale' in item and len(item['hype_rationale']) > 10
            
            return parsed
        
        except (json.JSONDecodeError, AssertionError, Exception) as e:
            if attempt < 2:
                log.warning(f"Gemini attempt {attempt+1} failed: {e}. Retrying...")
                time.sleep(2 ** attempt)  # 1s, 2s backoff
            else:
                log.error("Gemini failed 3 times. Falling back to Groq.")
                return call_groq_fallback(sector_data)  # Groq llama-3.1-8b-instant
    
    # Ultimate fallback: deterministic scores only
    return [{"sector": d["sector"], "region": d["region"],
             "score_summary": "AI summary temporarily unavailable.",
             "hype_rationale": "Classification based on quantitative signals only."}
            for d in sector_data]
```

---

## 6. GitHub Actions Automation & Operations Plan

### 6.1 Workflow File: `daily_pipeline.yml`

```yaml
name: Daily Sector Intelligence Pipeline

on:
  schedule:
    # India post-market: 4:00 PM IST = 10:30 UTC
    - cron: '30 10 * * 1-5'
    # US post-market: 4:00 AM IST = 22:30 UTC  
    - cron: '30 22 * * 1-5'
  workflow_dispatch:
    inputs:
      run_type:
        description: 'Pipeline run type'
        required: true
        default: 'manual'
        type: choice
        options:
          - manual
          - india_postmarket
          - us_postmarket
          - full_refresh

jobs:
  run-pipeline:
    runs-on: ubuntu-latest
    timeout-minutes: 15
    
    steps:
      - name: Checkout repository
        uses: actions/checkout@v4

      - name: Set up Python 3.11
        uses: actions/setup-python@v5
        with:
          python-version: '3.11'

      - name: Cache pip dependencies
        uses: actions/cache@v4
        with:
          path: ~/.cache/pip
          key: pip-${{ hashFiles('pipeline/requirements.txt') }}
          restore-keys: pip-

      - name: Install dependencies
        run: pip install -r pipeline/requirements.txt

      - name: Determine run type
        id: run-type
        run: |
          if [ "${{ github.event_name }}" = "schedule" ]; then
            HOUR=$(date -u +%H)
            if [ "$HOUR" -lt 15 ]; then
              echo "run_type=india_postmarket" >> $GITHUB_OUTPUT
            else
              echo "run_type=us_postmarket" >> $GITHUB_OUTPUT
            fi
          else
            echo "run_type=${{ inputs.run_type || 'manual' }}" >> $GITHUB_OUTPUT
          fi

      - name: Run pipeline
        env:
          SUPABASE_URL: ${{ secrets.SUPABASE_URL }}
          SUPABASE_SERVICE_KEY: ${{ secrets.SUPABASE_SERVICE_KEY }}
          FINNHUB_API_KEY: ${{ secrets.FINNHUB_API_KEY }}
          ALPHA_VANTAGE_API_KEY: ${{ secrets.ALPHA_VANTAGE_API_KEY }}
          FRED_API_KEY: ${{ secrets.FRED_API_KEY }}
          EIA_API_KEY: ${{ secrets.EIA_API_KEY }}
          GEMINI_API_KEY: ${{ secrets.GEMINI_API_KEY }}
          GROQ_API_KEY: ${{ secrets.GROQ_API_KEY }}
          RUN_TYPE: ${{ steps.run-type.outputs.run_type }}
          GITHUB_RUN_ID: ${{ github.run_id }}
        run: python pipeline/main.py

      - name: Upload logs as artifact
        if: always()
        uses: actions/upload-artifact@v4
        with:
          name: pipeline-logs-${{ github.run_id }}
          path: pipeline/logs/
          retention-days: 7
```

### 6.2 Required Repository Secrets

| Secret Name | Source | Purpose |
|:------------|:-------|:--------|
| `SUPABASE_URL` | Supabase project settings | PostgreSQL REST API base URL |
| `SUPABASE_SERVICE_KEY` | Supabase project settings → API keys | Full write access (bypasses RLS) |
| `FINNHUB_API_KEY` | finnhub.io free registration | Global equities, fundamentals, news |
| `ALPHA_VANTAGE_API_KEY` | alphavantage.co | Commodities/FX fallback |
| `FRED_API_KEY` | fred.stlouisfed.org | Macro indicators |
| `EIA_API_KEY` | api.eia.gov | Oil inventories & production |
| `GEMINI_API_KEY` | Google AI Studio | Primary LLM for narratives |
| `GROQ_API_KEY` | console.groq.com | Fallback LLM |

### 6.3 Pipeline Execution Flow (main.py)

```
main.py orchestration:
│
├── 1. Initialize logger, determine run_type from env ('india_postmarket', 'us_postmarket', 'full_refresh')
│      Map target regions:
│      - 'india_postmarket' -> regions = ['india'] (5 sector pairs)
│      - 'us_postmarket'    -> regions = ['global'] (5 sector pairs)
│      - 'full_refresh'     -> regions = ['india', 'global'] (10 sector pairs)
├── 2. Record pipeline_run start in Supabase
│
├── 3. FETCH & LOCAL SENTIMENT PHASE (branch by target regions)
│   ├── If 'india' in regions:
│   │   ├── 3a. yfinance_fetcher.fetch_india()     → Tickers: GOLDBEES.NS, IOC.NS, NTPC.NS, etc.
│   │   ├── 3b. jugaad_fetcher.fetch_indices()     → NSE index P/E & valuations
│   │   └── 3c. rss_fetcher.fetch_india_news()     → Moneycontrol, ET, LiveMint RSS
│   ├── If 'global' in regions:
│   │   ├── 3d. yfinance_fetcher.fetch_global()    → Commodities (GC=F, BZ=F, CL=F), FX, ETFs
│   │   ├── 3e. finnhub_fetcher.fetch_global()     → NVDA, MSFT, GOOGL, LLY, PFE quotes & news
│   │   ├── 3f. fred_fetcher.fetch_macro()         → DGS10, CPIAUCSL, FEDFUNDS
│   │   ├── 3g. eia_fetcher.fetch_inventories()    → WCESTUS1 & WCRFPUS2 (2 weeks each)
│   │   └── 3h. rss_fetcher.fetch_global_news()    → FDA press/drug RSS, Yahoo Finance
│   └── 3i. Local Sentiment Scorer:
│           Scores ALL headlines (India RSS + Finnhub + Global RSS) using uniform financial lexicon.
│           Produces article sentiment (-1.0 to +1.0) and aggregated daily sector sentiment.
│
├── 4. TECHNICAL PHASE (pure pandas)
│   └── indicators.compute_all() → SMA50, SMA200, RSI14 (from 250-day price history)
│
├── 5. SCORING PHASE
│   ├── 5a. sector_score.compute_all()   → 0-100 composite (Fund 40% / Tech 30% / Macro-Sentiment 30%)
│   └── 5b. substance_hype.classify()    → 6-row decision matrix + substance score
│
├── 6. LLM PHASE (1 batched call for target regions: 5 or 10 pairs)
│   └── gemini_client.generate_narratives() → gemini-3.8-flash (fallback: gemini-3.5-flash-lite)
│       └── (fallback) groq_client.generate_narratives() → Groq llama-3.1-8b-instant
│
├── 7. WRITE PHASE
│   ├── 7a. Upsert daily_sector_snapshots (5 rows for single region, 10 for full_refresh)
│   ├── 7b. Upsert price_history (new trade day OHLCV + technicals for target region)
│   ├── 7c. Insert new news_articles (deduplicated by URL)
│   ├── 7d. Upsert macro_indicators (if global in regions)
│   └── 7e. Prune stale data (retention policy)
│
├── 8. Update pipeline_run status to 'success' or 'partial_failure'
└── 9. Exit (GitHub Actions captures exit code)
```

---

## 7. Flutter App Architecture & UI/UX Design System

### 7.1 Design Tokens

#### 7.1.1 Color Palette (Dark Fintech Theme)

```dart
// === BASE SURFACE COLORS ===
static const background     = Color(0xFF0D1117);  // Deep charcoal black
static const surface        = Color(0xFF161B22);  // Card/sheet surfaces
static const surfaceVariant = Color(0xFF21262D);  // Elevated surfaces
static const border         = Color(0xFF30363D);  // Subtle dividers

// === TEXT HIERARCHY ===
static const textPrimary    = Color(0xFFE6EDF3);  // High-emphasis text
static const textSecondary  = Color(0xFF8B949E);  // Medium-emphasis
static const textTertiary   = Color(0xFF484F58);  // Low-emphasis / disabled

// === SEMANTIC COLORS (Substance vs. Hype States) ===
static const trueValue         = Color(0xFF00E676);  // Bright green — real value
static const trueValueSurface  = Color(0xFF0A2E1A);  // Dark green background
static const hypeBubble        = Color(0xFFFFB74D);  // Warm amber — caution
static const hypeBubbleSurface = Color(0xFF2E2008);  // Dark amber background
static const tempSetback       = Color(0xFF42A5F5);  // Cool blue — patience
static const tempSetbackSurface= Color(0xFF0A1E2E);  // Dark blue background
static const structDecline     = Color(0xFFEF5350);  // Alert red — danger
static const structDeclineSurface = Color(0xFF2E0A0A); // Dark red background

// === SCORE GRADIENT ===
static const scoreBullish    = Color(0xFF00E676);  // 80–100
static const scoreMildBull   = Color(0xFF66BB6A);  // 60–79
static const scoreNeutral    = Color(0xFFFFB74D);  // 40–59
static const scoreMildBear   = Color(0xFFEF5350);  // 20–39
static const scoreBearish    = Color(0xFFD32F2F);  // 0–19

// === ACCENT ===
static const primary         = Color(0xFF58A6FF);  // Links, active elements
static const primaryVariant  = Color(0xFF1F6FEB);  // Pressed states
```

#### 7.1.2 Typography Hierarchy

```dart
// Font families
static const headingFont = 'Inter';          // Clean geometric sans-serif
static const bodyFont    = 'Inter';          // Consistent body text
static const monoFont    = 'JetBrains Mono'; // Tabular numerals for financial data

// Text styles
static final displayLarge  = TextStyle(fontFamily: headingFont, fontSize: 28, fontWeight: FontWeight.w700, letterSpacing: -0.5);
static final titleLarge    = TextStyle(fontFamily: headingFont, fontSize: 20, fontWeight: FontWeight.w600);
static final titleMedium   = TextStyle(fontFamily: headingFont, fontSize: 16, fontWeight: FontWeight.w600);
static final bodyLarge     = TextStyle(fontFamily: bodyFont,    fontSize: 15, fontWeight: FontWeight.w400, height: 1.5);
static final bodyMedium    = TextStyle(fontFamily: bodyFont,    fontSize: 13, fontWeight: FontWeight.w400, height: 1.4);
static final labelLarge    = TextStyle(fontFamily: bodyFont,    fontSize: 12, fontWeight: FontWeight.w500, letterSpacing: 0.5);

// Financial numerals (tabular for column alignment)
static final priceDisplay  = TextStyle(fontFamily: monoFont, fontSize: 22, fontWeight: FontWeight.w600,
                                        fontFeatures: [FontFeature.tabularFigures()]);
static final priceBody     = TextStyle(fontFamily: monoFont, fontSize: 15, fontWeight: FontWeight.w500,
                                        fontFeatures: [FontFeature.tabularFigures()]);
static final percentBadge  = TextStyle(fontFamily: monoFont, fontSize: 13, fontWeight: FontWeight.w600,
                                        fontFeatures: [FontFeature.tabularFigures()]);
```

### 7.2 Screen-by-Screen Blueprint

#### 7.2.1 Home / Market Pulse Dashboard
- Top-level `SegmentedButton`: India vs. Global.
- 5 sector cards showing benchmark price, % change, 14-day sparkline (`fl_chart`), 0–100 score badge, and Substance vs. Hype pill.
- Pull-to-refresh invalidates Riverpod state.

#### 7.2.2 Sector Deep-Dive Screen
- Radial score gauge (`syncfusion_flutter_gauges`) with sub-score breakdown (Fundamental, Technical, Macro/Sentiment).
- Prominent Substance vs. Hype card with classification tag, substance score, and 1–2 sentence rationale.
- 2–3 sentence LLM daily summary card.
- Interactive price chart with SMA-50 and SMA-200 overlay lines, plus RSI sub-panel.
- India vs. Global side-by-side comparison block.
- Metrics grid with educational tooltips.
- Curated regional news list with sentiment badges.

#### 7.2.3 News / Catalyst Feed Screen
- Filterable by sector and region chips. Shows headline, source, relative time, and sentiment badge. Tapping opens external article via `url_launcher`.

### 7.3 Riverpod State Architecture

```dart
// === REGION TOGGLE STATE (Persisted in Hive CE) ===
final regionProvider = StateNotifierProvider<RegionNotifier, Region>((ref) {
  return RegionNotifier(ref.read(cacheServiceProvider));
});

// === SECTOR SNAPSHOTS (Queries latest_sector_snapshots view, cached in Hive CE) ===
final sectorSnapshotsProvider = FutureProvider.family<List<SectorSnapshot>, Region>((ref, region) async {
  try {
    final snapshots = await ref.read(sectorRepositoryProvider).getLatestSnapshots(region);
    await ref.read(cacheServiceProvider).cacheSnapshots(region, snapshots);
    return snapshots;
  } catch (e) {
    return ref.read(cacheServiceProvider).getCachedSnapshots(region);
  }
});
```

### 7.4 GoRouter Navigation Map

- `/` → DashboardScreen (Market Pulse)
- `/sector/:sectorId` → SectorDetailScreen
- `/news` → NewsFeedScreen
- `/about` → AboutScreen

### 7.5 Offline-First Local Caching Strategy

**Cache technology:** `hive_ce` / `hive_ce_flutter` (maintained community edition of Hive).

| Box Name | Key | Value | TTL |
|:---------|:----|:------|:----|
| `snapshots_india` | `sector_enum` string | JSON-encoded `SectorSnapshot` | Until next successful refresh |
| `snapshots_global` | `sector_enum` string | JSON-encoded `SectorSnapshot` | Until next successful refresh |
| `price_cache` | `{sector}_{region}_{period}` | JSON-encoded `List<PricePoint>` | 24 hours |
| `news_cache` | `{sector}_{region}` | JSON-encoded `List<NewsArticle>` | 12 hours |
| `preferences` | String keys | Region toggle, last refresh timestamp | Permanent |

### 7.6 Flutter Package List (pubspec.yaml)

```yaml
dependencies:
  flutter:
    sdk: flutter

  # === State Management & Navigation ===
  flutter_riverpod: ^2.5.0      # Async-safe state management
  riverpod_annotation: ^2.3.0   # Code generation for providers
  go_router: ^14.0.0            # Declarative routing with deep links

  # === Supabase ===
  supabase_flutter: ^2.5.0      # Supabase client (REST API + auth bypass)

  # === Data Visualization ===
  fl_chart: ^0.69.0             # Line charts, bar charts, sparklines
  syncfusion_flutter_gauges: ^26.0.0  # Radial gauge for 0-100 score

  # === Data Models ===
  freezed_annotation: ^2.4.0    # Immutable data classes
  json_annotation: ^4.9.0       # JSON serialization

  # === Local Cache ===
  hive_ce: ^2.24.0              # Modern, maintained Hive community edition
  hive_ce_flutter: ^2.3.0       # Flutter adapter for Hive CE

  # === UI Polish ===
  google_fonts: ^6.2.0          # Inter + JetBrains Mono
  shimmer: ^3.0.0               # Skeleton loading animations
  url_launcher: ^6.3.0          # Open news articles in browser
  intl: ^0.19.0                 # Date/number formatting

  # === Utilities ===
  collection: ^1.19.0           # List utilities
  equatable: ^2.0.5             # Value equality for filter objects

dev_dependencies:
  flutter_test:
    sdk: flutter
  build_runner: ^2.4.0          # Code generation
  freezed: ^2.5.0               # Freezed code generator
  json_serializable: ^6.8.0     # JSON code generator
  riverpod_generator: ^2.4.0    # Riverpod code generator
  flutter_lints: ^4.0.0         # Lint rules
  mocktail: ^1.0.0              # Mocking for tests
```

---

## 8. Step-by-Step Phased Build Roadmap & Verification Plan

### Phase 1: Database & RLS Setup
**Deliverables:**
- `sql/001_create_tables.sql` (ENUMs, 5 tables, `latest_sector_snapshots` view with `security_invoker = true`)
- `sql/002_rls_policies.sql` (RLS enabled on all 5 tables + public `anon` SELECT-only policies)
- `sql/003_indexes.sql` (Performance indexes on all tables)
- `sql/004_retention_function.sql` (`prune_stale_market_data()` function)

**Verification Checklist:**
- [ ] All 5 tables and view created in Supabase
- [ ] `SELECT * FROM latest_sector_snapshots` works with `anon` key
- [ ] `INSERT INTO daily_sector_snapshots (...)` fails with `anon` key (RLS blocks)
- [ ] `INSERT INTO daily_sector_snapshots (...)` succeeds with `service_role` key
- [ ] Unique constraints verified

---

### Phase 2: Python Data Fetchers & Technical Indicators
**Deliverables:**
- Pipeline scaffolding with pinned `requirements.txt`
- Pure `pandas` technical indicator computation (SMA-50, SMA-200, RSI-14)
- Domain-specific local lexicon sentiment scorer
- All fetcher modules (yfinance, jugaad-data, Finnhub, FRED, EIA v2, RSS)

**Verification Checklist:**
- [ ] All fetchers return expected schema
- [ ] Pure pandas technical indicators match benchmark calculations
- [ ] Local sentiment engine correctly scores financial headlines

---

### Phase 3: Scoring Engine & LLM Integration
**Deliverables:**
- `sector_score.py` implementing exact formulas
- `substance_hype.py` implementing 6-row decision matrix
- `gemini_client.py` using `google-genai` SDK and `gemini-3.8-flash` (fallback `gemini-3.5-flash-lite`, then Groq `llama-3.1-8b-instant`)

**Verification Checklist:**
- [ ] 0–100 composite scores computed deterministically for all sectors
- [ ] 6-row decision matrix returns valid mutually-exclusive states
- [ ] 1 batched Gemini call generates structured narratives for 5 pairs (or 10 on full_refresh)

---

### Phase 4: Supabase Writer & GitHub Actions
**Deliverables:**
- `supabase_writer.py` with idempotent upsert logic
- `main.py` orchestrator branching by `run_type`
- `.github/workflows/daily_pipeline.yml`

**Verification Checklist:**
- [ ] Pipeline runs end-to-end locally and writes to Supabase
- [ ] GitHub Actions cron workflow executes successfully
- [ ] Retention pruning deletes stale records

---

### Phase 5: Flutter Core & Data Layer
**Deliverables:**
- Flutter project with `hive_ce` cache
- Supabase client reading `latest_sector_snapshots`
- Riverpod state providers and Freezed models

**Verification Checklist:**
- [ ] App launches and connects to Supabase
- [ ] Data cached locally in Hive CE for instant offline launch

---

### Phase 6: UI Screens, Charts & UX Polish
**Deliverables:**
- Dashboard with region switch
- Sector Deep-Dive with radial score gauge and price chart
- News feed with filter chips

---

## 9. Risks, Edge Cases & Mitigation Plan

### 9.1 Data Source Risks
- **yfinance API changes:** Pin `yfinance>=1.8.0`. Fallback to `jugaad-data` for Indian indices and Alpha Vantage for commodities.
- **Finnhub free limits:** 17 calls per global run is far below 60/min limit.
- **EIA API v2 changes:** Uses stable v2 petroleum endpoints with 2-week history fetch.

### 9.2 Market Calendar Risks
- **Exchange holidays:** Pipeline derives `snapshot_date` from actual trade date returned by source, not pipeline clock. Detects already-stored date and skips duplicate upsert.
- **DST transitions:** 22:30 UTC covers both EDT and EST.

### 9.3 Data Quality Risks
- **Volume = 0 on Indian indices:** Sums volume across 3 sector bellwether stocks for robust volume Z-score computation.
- **NaN in technical calculations:** Rolling calculations in `pandas` return NaN for first N bars; pipeline fetches 250+ bars of history.
- **Missing ETF fundamentals:** ETF `.info` trailing P/E or sector median baseline from `config.py`.

### 9.4 LLM Risks
- **Model deprecation:** Uses active `gemini-3.8-flash` with `google-genai` SDK, fallback to `gemini-3.5-flash-lite`, then Groq `llama-3.1-8b-instant`.
- **JSON hallucinations:** Strict Pydantic validation on the 5-item array (or 10-item on `full_refresh`). Retries up to 3 times before fallback.
- **Deterministic scoring independence:** The LLM does NOT score sentiment or sectors; it only drafts narratives.

---

## Appendix A: Python Dependencies (`requirements.txt`)

```
yfinance>=1.8.0
jugaad-data>=0.37.1
finnhub-python==2.4.20
pandas==2.2.2
numpy==1.26.4
requests==2.32.3
feedparser==6.0.11
supabase==2.7.0
pydantic==2.8.2
google-genai>=3.6.0
groq==0.11.0
python-dateutil==2.9.0
tenacity==8.5.0
```

---

## Appendix B: News Sentiment Scoring (Uniform Local Lexicon Engine)

Neither Indian financial RSS feeds nor Finnhub's free `/news` and `/company-news` endpoints return sentiment scores. To guarantee zero external circular dependency and eliminate API rate consumption, a deterministic local keyword/lexicon scorer processes all headlines (India RSS and Finnhub/Global RSS alike) in Step 3 *before* the scoring engine runs.

**Domain-Specific Financial Lexicon:**

```python
BULLISH_KEYWORDS = [
    'surge', 'rally', 'gains', 'bullish', 'upgrade', 'beats', 'record high',
    'outperform', 'strong', 'growth', 'expansion', 'approval', 'cleared',
    'positive', 'optimistic', 'recovery', 'breakthrough', 'innovation',
    'deal win', 'inflow', 'profit rises', 'dividend hike', 'order win'
]

BEARISH_KEYWORDS = [
    'crash', 'plunge', 'decline', 'bearish', 'downgrade', 'misses', 'record low',
    'underperform', 'weak', 'contraction', 'rejection', 'warning', 'violation',
    'negative', 'pessimistic', 'recession', 'layoffs', 'investigation',
    'form 483', 'warning letter', 'loss widens', 'slump', 'scrutiny'
]

def score_headline(title: str) -> float:
    """Scores a single headline from -1.0 (strongly bearish) to +1.0 (strongly bullish)."""
    title_lower = title.lower()
    bull_count = sum(1 for kw in BULLISH_KEYWORDS if kw in title_lower)
    bear_count = sum(1 for kw in BEARISH_KEYWORDS if kw in title_lower)
    total = bull_count + bear_count
    if total == 0:
        return 0.0  # Neutral
    return round((bull_count - bear_count) / total, 2)  # Range: -1.0 to +1.0
```

**Aggregated daily sentiment per (sector, region):**
$$\text{DailySentiment} = \text{clamp}\left(\frac{\sum_{i=1}^{N} s_i}{N},\; -1.0,\; +1.0\right)$$
Where $s_i$ is the sentiment of article $i$ and $N$ is the total article count. Defaults to `0.0` (neutral) if no articles are found for that sector-region today.

---

## Appendix C: Sector-Specific JSON Schema (`sector_specific_json` column)

Each sector stores different supplementary metrics in the `sector_specific_json` JSONB column:

**Gold (India):**
```json
{"usd_inr": 83.45, "gold_inr_per_gram": 6245.50, "duty_gst_factor": 1.0918}
```

**Gold (Global):**
```json
{"dxy": 103.2, "us_10y_yield": 4.25, "cpi_yoy": 3.1, "real_yield": 1.15}
```

**Oil (India):**
```json
{"brent_inr": 7250, "usd_inr": 83.45, "omc_avg_pe": 8.5}
```

**Oil (Global):**
```json
{"wti_close": 78.50, "brent_wti_spread": 4.20, "eia_inventory_change_mb": -2.1, "eia_production_mbpd": 13.2}
```

**Energy (India):**
```json
{"ntpc_de": 1.8, "tatapower_de": 1.5, "adanigreen_de": 4.2, "avg_dividend_yield": 1.8, "avg_ebitda_margin": 22.5}
```

**Energy (Global):**
```json
{"xle_de": 0.4, "icln_de": 0.8, "avg_dividend_yield": 3.2, "avg_ebitda_margin": 18.5}
```

**Pharma (India):**
```json
{"sunpharma_gross_margin": 72.5, "cipla_rd_pct": 5.2, "drreddy_gross_margin": 58.0, "pending_fda_actions": 2}
```

**Pharma (Global):**
```json
{"lly_pe": 65.0, "pfe_pe": 12.5, "avg_rd_pct": 18.5, "upcoming_pdufa_count": 3}
```

**AI (India):**
```json
{"tcs_revenue_growth_yoy": 4.5, "infy_revenue_growth_yoy": 3.8, "it_spend_outlook": "stable"}
```

**AI (Global):**
```json
{"nvda_revenue_growth_yoy": 122.0, "msft_cloud_growth_yoy": 29.0, "googl_cloud_growth_yoy": 26.0, "nvda_roe": 115.0, "smh_pe": 28.5}
```
