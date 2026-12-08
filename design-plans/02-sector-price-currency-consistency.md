# Plan 02: Unify Sector Display Price & `BZ=F` Currency Formatting Across Dashboard and Deep-Dive

- **Status:** Accepted for execution
- **Repository Baseline:** Non-git workspace (`e:\pp\app`)
- **Affected Surfaces:**
  - `DashboardScreen` (`/`) → `SectorCard` (`app/lib/features/dashboard/widgets/sector_card.dart`)
  - `SectorDetailScreen` (`/sector/:sectorId`) → `ComparisonBlock` (`app/lib/features/sector_detail/widgets/comparison_block.dart`), `PriceChart` (`app/lib/features/sector_detail/widgets/price_chart.dart`), `MetricsGrid` (`app/lib/features/sector_detail/widgets/metrics_grid.dart`)
- **Shared Model / Formatter Owners:** `SectorSnapshot` (`app/lib/data/models/sector_snapshot.dart`), `Formatters` (`app/lib/core/utils/formatters.dart`), `SectorConfig` (`app/lib/core/constants/sector_config.dart`)

---

## 1. Problem & Evidence

1. **Dashboard vs. Comparison price contradiction:**
   `SectorCard._formatDisplayPrice()` (`app/lib/features/dashboard/widgets/sector_card.dart:53–66`) implements the India-specific price display rule:
   - `(Sector.gold, Region.india)` with non-null `goldInrPerGram` → `'₹${goldInrPerGram.toStringAsFixed(1)}/g'`
   - `(Sector.oil, Region.india)` with non-null `brentInr` → `'₹${brentInr.toStringAsFixed(0)}/bbl'`
   - All other cases → `Formatters.formatCurrency(priceClose, isIndia: isIndia)`

   In contrast, `ComparisonBlock` (`app/lib/features/sector_detail/widgets/comparison_block.dart:77–82`) ignores `goldInrPerGram` and `brentInr` and formats `indiaSnap?.priceClose` unconditionally with `Formatters.formatCurrency(indiaSnap?.priceClose, isIndia: true)`. Because `SectorConfig.benchmarkTickers[(Sector.oil, Region.india)]` (`app/lib/core/constants/sector_config.dart:84`) is `'BZ=F'` (Brent Crude Futures stored in USD/bbl), `ComparisonBlock` displays:
   - `GOLDBEES.NS` ETF unit price (e.g., `₹103.78`) for India Gold while `SectorCard` displays `₹11973.3/g`;
   - USD `BZ=F` numeric value with a Rupee symbol (`₹72.50`) for India Oil while `SectorCard` displays `₹6250/bbl`.

2. **Misapplied `₹` currency symbol on USD-denominated `BZ=F` series & SMAs:**
   For `(Sector.oil, Region.india)`, `price_history` bars (`PricePoint.close`) and moving averages (`SectorSnapshot.sma50`, `SectorSnapshot.sma200`) are computed on `'BZ=F'` (USD/bbl). However:
   - `PriceChart` (`app/lib/features/sector_detail/widgets/price_chart.dart:297, 339`) passes `isIndia: widget.region == Region.india` to `Formatters.formatCompactCurrency` (Y-axis labels) and `Formatters.formatCurrency` (touch tooltip), labeling USD barrel values with `₹`.
   - `MetricsGrid` (`app/lib/features/sector_detail/widgets/metrics_grid.dart:75, 85`) passes `isIndia: region == Region.india` to `Formatters.formatCurrency` for `SMA-50` and `SMA-200`, labeling USD `BZ=F` averages with `₹` (while a separate `Brent (INR)` tile already shows INR/bbl).

---

## 2. Reusable Primitives & Exemplars

- **Canonical price display rule:** `SectorCard._formatDisplayPrice()` (`app/lib/features/dashboard/widgets/sector_card.dart:53–66`).
- **Model with custom helpers:** `SectorSnapshot` (`app/lib/data/models/sector_snapshot.dart:9, 45–66`) already defines `const SectorSnapshot._()` and helper getters (`sectorEnum`, `regionEnum`, `goldInrPerGram`, `brentInr`), so adding a helper method requires no `build_runner` regeneration.
- **Ticker configuration:** `SectorConfig.benchmarkTickers` (`app/lib/core/constants/sector_config.dart:81–96`) defines `(Sector.oil, Region.india): 'BZ=F'`.

---

## 3. Exact Implementation Steps

### Step 3.1: Promote `formatDisplayPrice()` onto `SectorSnapshot`
- **File:** `app/lib/data/models/sector_snapshot.dart`
- **Action:** Import `package:vektor_intel/core/utils/formatters.dart` and add a `String formatDisplayPrice()` method on `SectorSnapshot`:
  ```dart
  String formatDisplayPrice() {
    final isIndia = regionEnum == Region.india;
    if (isIndia && sectorEnum == Sector.gold && goldInrPerGram != null) {
      return '₹${goldInrPerGram!.toStringAsFixed(1)}/g';
    }
    if (isIndia && sectorEnum == Sector.oil && brentInr != null) {
      return '₹${brentInr!.toStringAsFixed(0)}/bbl';
    }
    final useInrCurrency = isIndia && benchmarkTicker != 'BZ=F';
    return Formatters.formatCurrency(priceClose, isIndia: useInrCurrency);
  }
  ```
  (Note: The `benchmarkTicker != 'BZ=F'` guard also prevents putting `₹` on `BZ=F` if `brentInr` is ever absent.)

### Step 3.2: Reuse `snapshot.formatDisplayPrice()` in `SectorCard` and `ComparisonBlock`
- **File 1:** `app/lib/features/dashboard/widgets/sector_card.dart`
  - Remove `_formatDisplayPrice()` (lines 53–66) and replace `_formatDisplayPrice()` at line 145 with `snapshot.formatDisplayPrice()`.
- **File 2:** `app/lib/features/sector_detail/widgets/comparison_block.dart`
  - In the `'Price'` comparison row (lines 77–82), replace `Formatters.formatCurrency(indiaSnap?.priceClose, isIndia: true)` with `indiaSnap?.formatDisplayPrice() ?? '--'`, and replace `Formatters.formatCurrency(globalSnap?.priceClose, isIndia: false)` with `globalSnap?.formatDisplayPrice() ?? '--'`.

### Step 3.3: Format `BZ=F` OHLCV & SMA values in USD (`$`) in `PriceChart` and `MetricsGrid`
- **File 1:** `app/lib/features/sector_detail/widgets/price_chart.dart`
  - Define `final isInrPriced = widget.region == Region.india && widget.sector != Sector.oil;` (or check `SectorConfig.getBenchmarkTicker(widget.sector, widget.region) != 'BZ=F'`) inside `_buildMainPriceChart`, and pass `isIndia: isInrPriced` to `Formatters.formatCompactCurrency` (line 297) and `Formatters.formatCurrency` (line 339).
- **File 2:** `app/lib/features/sector_detail/widgets/metrics_grid.dart`
  - Define `final isInrBenchmark = region == Region.india && snapshot.benchmarkTicker != 'BZ=F';` inside `_buildMetricTiles`, and pass `isIndia: isInrBenchmark` when formatting `snapshot.sma50` (line 75) and `snapshot.sma200` (line 85).

---

## 4. Verification Plan

1. Add/update assertions in `app/test/phase6_ui_test.dart`:
   - On `SectorDetailScreen(sectorId: 'gold')`, scroll to `ComparisonBlock` and verify India Gold displays `₹8245.5/g` (matching `SectorCard`) rather than `₹82.45`.
   - Test `SectorDetailScreen(sectorId: 'oil')` in India mode and verify `ComparisonBlock` displays `₹6250/bbl`, while `MetricsGrid` SMA-50/200 and `PriceChart` format `BZ=F` values with `$` instead of `₹`.
2. Run from `e:\pp\app`:
   - `flutter analyze` → expect 0 issues.
   - `flutter test` → expect all tests pass.
