# Sector Intelligence & Portfolio R&D Mobile App — Project Specification

## 1. Project Purpose & Vision
Build a sleek, professional, zero-cost mobile market intelligence application designed for an India-based retail investor currently in the **Research & Development (R&D) phase**. Before committing capital to individual equities, the user needs a reliable, daily, streamlined briefing across five core investment sectors:

1. **Gold**
2. **Oil**
3. **Energy (Traditional & Renewable)**
4. **Pharmaceuticals (Healthcare & Biotech)**
5. **Artificial Intelligence (Tech & Infrastructure)**

Because the user invests domestically in **India** while recognizing that Indian markets are heavily influenced by international macroeconomics and supply chains, every sector must be tracked across **two distinct scopes**: **India** and **Global**.

The app goes beyond raw market feeds by synthesizing prices, technical indicators, fundamentals, macroeconomic correlators, and curated financial news into two proprietary daily intelligence signals for each sector:
* **Sector Summary Score (0–100):** A composite daily health index with a concise AI-generated explanation.
* **Substance vs. Hype Indicator (Classification + Score):** A programmatic and AI-assisted signal determining whether a price rally is backed by real value or speculative hype, and whether a decline is a temporary setback or a structural loss.

---

## 2. Core Constraints & Non-Negotiables
* **100% Free Tier ($0/month):** Every API, database, compute pipeline, and LLM tier must operate comfortably within free limits.
* **No TypeScript / No Supabase Edge Functions:** The backend data pipeline must run in **Python** via **GitHub Actions** (avoiding Edge Function memory/CPU limits and enabling native Python financial libraries).
* **No Authentication in v1:** Public read-only access for the Flutter app secured via Supabase Row Level Security (RLS); write access restricted exclusively to the automated Python pipeline.
* **Daily Batch Cadence (No Tick-by-Tick Streaming):** Designed for calm, deliberate daily R&D (e.g., pre-market and/or post-market IST refreshes) rather than intraday day-trading noise.
* **High-Craft UI/UX:** Must feel like a modern, institutional-grade fintech product—clean, scannable, fast, and effortless to navigate.

---

## 3. Dual-Scope Architecture (India vs. Global)
The application must clearly separate and compare **India** and **Global** market realities across all 5 sectors:
* Users should be able to effortlessly toggle between **India** and **Global** views (or compare them side-by-side inside a sector's detail page).
* Both scopes must have their own metrics, scores, Substance vs. Hype ratings, and regionally relevant news feeds.

---

## 4. Sector Verticals & Required Metrics

### A. Universal Baseline Metrics (Tracked Across All 5 Sectors)
* **Market Action:** Current price / benchmark index level, daily percentage change, trading volume.
* **Valuation & Fundamentals (where applicable):** Benchmark/basket P/E ratio, Market Cap, Free Cash Flow (FCF) / earnings trends.
* **Technical Indicators (computed locally):** 50-day Simple Moving Average (SMA 50), 200-day Simple Moving Average (SMA 200), 14-day Relative Strength Index (RSI).
* **News Sentiment:** Daily aggregated sentiment score ranging from `-1.0` (strongly bearish) to `+1.0` (strongly bullish).

### B. Sector-Specific Metrics & Bellwethers

| Sector | India Scope | Global Scope |
| :--- | :--- | :--- |
| **1. Gold** | Domestic Gold ETF proxies (e.g., `GOLDBEES.NS`), USD/INR exchange rate (`INR=X`), local import duty & domestic demand news. | COMEX Gold Futures (`GC=F`), Spot Gold, US Dollar Index (`DXY`), 10-Year US Treasury Yield, US CPI inflation, global ETF flows & central bank buying news. |
| **2. Oil** | INR-adjusted crude cost impact, domestic OMC/refining context, Russian crude import discount & energy policy news. | Brent Crude (`BZ=F`), WTI Crude (`CL=F`), weekly EIA crude oil inventory reports, production/rig data, OPEC+ quota announcements & geopolitical transit risks. |
| **3. Energy** | Nifty Energy index & domestic bellwethers (e.g., NTPC, Tata Power, Adani Green) — Debt-to-Equity (D/E), EBITDA, dividend yield, grid expansion & renewable capacity news. | Global Energy & Clean Energy benchmarks/majors (e.g., XLE, ICLN) — D/E, EBITDA, dividend yields, renewable transition & carbon/energy policy news. |
| **4. Pharmaceuticals** | Nifty Pharma index & bellwethers (e.g., Sun Pharma, Cipla, Dr. Reddy's) — US FDA plant inspection outcomes (Form 483s / EIRs), domestic pricing regulations, gross margins, R&D spend. | Global Pharma/Biotech benchmarks & leaders (e.g., XLV, IBB, Eli Lilly, Pfizer) — clinical trial phases, FDA/EMA PDUFA action dates, patent cliffs, R&D % of revenue. |
| **5. Artificial Intelligence** | Nifty IT & domestic AI deployment leaders (e.g., TCS, Infosys, emerging Indian AI ecosystem) — enterprise AI deal wins, YoY revenue growth, IT spend outlook. | Global AI & Semiconductor leaders/ETFs (e.g., SMH, BOTZ, Nvidia, Microsoft, Alphabet) — YoY revenue growth, cloud/GPU supply chain bottlenecks, ROE, AI antitrust & safety regulation news. |

---

## 5. Proprietary Daily Intelligence Engines

### A. Sector Summary Score (0–100 Index)
Generated daily for every `(sector, region)` pair using a weighted composite model:
* **Fundamental & Valuation Weight (40%):** Valuation context (P/E, earnings revisions, sector financial health ratios, or supply/demand fundamentals for commodities).
* **Technical Momentum Weight (30%):** Price vs. 50/200 SMA alignment, trend structure, and RSI conditions.
* **Macro & Sentiment Weight (30%):** Macroeconomic tailwinds/headwinds and daily aggregated news sentiment.
* **Output:**
  * Numerical score (`0` to `100`).
  * Component sub-scores (Fundamental, Technical, Macro/Sentiment) for visual breakdown.
  * Strict 2–3 sentence LLM-generated plain-English summary explaining which specific driver moved the score today.

### B. "Substance vs. Hype" Indicator (Tag + Score)
Designed to separate genuine fundamental moves from noise or panic. Contrasts **price action** against **volume, underlying fundamentals/macro data, and news sentiment intensity**.

* **4 Classification States:**
  1. **True Value (Upward):** Price rising + strong volume + backed by positive fundamentals, earnings revisions, or hard macro catalysts.
  2. **Hype Bubble (Upward):** Price rising + elevated news/sentiment buzz + stagnant/weak fundamentals or overstretched technicals (e.g., extreme RSI).
  3. **Temporary Setback (Downward):** Price falling + low volume or broad macro risk-off sell-off + intact sector fundamentals.
  4. **Structural Decline (Downward):** Price falling + high volume + negative intrinsic catalyst (e.g., FDA warning letter/trial failure, earnings collapse, major supply/regulatory shock).
* **Output:**
  * Classification Tag (one of the 4 states above).
  * Numerical **Substance Score** (e.g., 0–100 conviction/authenticity scale or signed scale—exact mathematical model to be designed in the implementation plan).
  * Concise 1–2 sentence rationale explaining *why* the movement received that label.

---

## 6. Approved Free-Tier Data & API Stack (Segregated by Role)
Do not force all data through one single provider. Use the specialized free sources below with ranked fallbacks for resilience:

| Information Need | Scope | Primary Source (#1) | Fallback Source (#2 / #3) |
| :--- | :--- | :--- | :--- |
| **Indian Equities & Sector Indices** | India | `yfinance` (`.NS` / `.BO` tickers) | `jugaad-data` (NSE index P/E, P/B, Dividend Yield, filings) |
| **Global Equities, ETFs & Fundamentals** | Global | **Finnhub** (free tier: quotes, fundamentals, earnings) | **Twelve Data** (800 credits/day) / `yfinance` |
| **Global Commodities & FX** | Global | **Alpha Vantage** (25 req/day — used selectively in daily batch) | `yfinance` (`GC=F`, `BZ=F`, `CL=F`, `DX-Y.NYB`, `INR=X`) |
| **Domestic Commodities Impact** | India | `yfinance` NSE ETF proxies (`GOLDBEES.NS` + `INR=X`) | MCX public feed scraper (optional backup) |
| **Macroeconomic Indicators (CPI, 10Y Yield, Rates)** | Global | **FRED API** (St. Louis Fed — official, free) | Alpha Vantage |
| **Oil Supply & Weekly Crude Inventories** | Global | **EIA Open Data API v2** (official, free) | News/RSS fallback |
| **Technical Indicators (SMA 50/200, RSI)** | Both | **Local Python Computation (`pandas-ta`)** | Pure `pandas`/`numpy` calculation |
| **Global Market News & Sentiment** | Global | **Finnhub News API** (free tier) | RSS Feeds (Reuters, Yahoo Finance, FDA) |
| **Indian Market News & Filings** | India | **Indian Financial RSS Feeds** (Moneycontrol, Economic Times, LiveMint) | NSE Corporate Announcements (`jugaad-data`) |
| **Daily AI Scoring & Summaries** | Both | **Gemini API (Free Tier)** | **Groq API (Free Tier)** |

---

## 7. Finalized Technical Architecture

| Layer | Approved Technology | Purpose & Implementation Notes |
| :--- | :--- | :--- |
| **Data Pipeline / Backend** | **Python 3.11+ on GitHub Actions** | Scheduled daily cron workflow(s). Fetches APIs/RSS, computes technicals (`pandas-ta`), runs deterministic + Gemini LLM scoring, writes snapshots to Supabase via `supabase-py`, and prunes raw news older than 30–60 days. Daily writes also keep Supabase free tier active. |
| **Database & Read API** | **Supabase (PostgreSQL)** | 500 MB free tier. Flutter reads directly via Supabase's auto-generated Data API (`supabase_flutter`). No custom backend server needed. |
| **Security (No Auth)** | **Supabase RLS** | Public `SELECT`-only policies for `anon` key. All `INSERT`/`UPDATE`/`DELETE` restricted to `service_role` key stored in GitHub Actions Secrets. |
| **Mobile Frontend** | **Flutter (Material 3)** | Cross-platform (Android/iOS). |
| **State & Navigation** | `flutter_riverpod` + `go_router` | Clean async state handling for India/Global toggles, pull-to-refresh, and deep-linking into sector detail screens. |
| **Data Visualization** | `fl_chart` + `syncfusion_flutter_gauges` | Trend sparklines, historical price/indicator charts, India vs. Global comparison overlays, and radial gauges for the 0–100 Score and Substance vs. Hype meter. |
| **UI Polish & Offline Cache** | `google_fonts`, `shimmer`, `hive` or `shared_preferences` | Tabular monospace numerals (`JetBrains Mono` / `Inter`) for crisp financial alignment, skeleton loading states, and local caching of the latest daily snapshot for instant offline startup and minimal Supabase egress. |

---

## 8. UI/UX Design Expectations
* **Visual Identity:** Institutional fintech aesthetic (refined dark mode primary theme, subtle surface elevation, restrained accent palette, semantic colors for Bullish/True Value, Hype/Caution, Temporary Setback, and Structural Decline).
* **Information Hierarchy:**
  * **Home / Market Pulse Screen:** Top-level **India | Global** segmented switch, daily market briefing timestamp, and clean scannable cards for all 5 sectors showing benchmark price/change, 0–100 Sector Score badge, Substance vs. Hype pill tag, and a mini sparkline.
  * **Sector Deep-Dive Screen:** Radial 0–100 Score gauge with Fundamental/Technical/Macro sub-score breakdown, prominent Substance vs. Hype card with score + rationale, interactive price & SMA/RSI chart, India vs. Global comparison block, sector-specific key metrics grid, and curated regional news list with sentiment badges and external article links.
  * **News / Catalyst Feed (Optional Tab or Drawer):** Unified daily feed filterable by Sector and Region (India / Global).
* **Usability:** Fast load via local cache, pull-to-refresh, zero visual clutter, clear tooltips explaining financial jargon (e.g., RSI, DXY, Form 483, Substance Score) to assist R&D learning.

---

## 9. Scope Boundaries (v1)
* **In Scope:** Automated Python data & AI scoring pipeline, GitHub Actions scheduling, Supabase PostgreSQL schema + RLS, complete Flutter mobile app covering all 5 sectors across India & Global scopes, local caching, and full UI/UX polish.
* **Out of Scope (v1):** User login/registration, brokerage integration, live trade execution, personal holdings/P&L entry, push notifications (can be considered for v2), and paid APIs.