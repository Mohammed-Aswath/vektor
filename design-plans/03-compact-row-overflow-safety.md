# Plan 03: Enforce Compact-Viewport `Row` Overflow Constraints in `AboutScreen`, `ComparisonBlock`, `MetricsGrid`, and `HypePill`

- **Status:** Accepted for execution
- **Repository Baseline:** Non-git workspace (`e:\pp\app`)
- **Affected Surfaces:**
  - `AboutScreen` (`/about`) → `_buildInfoRow` (`app/lib/features/education/about_screen.dart`)
  - `SectorDetailScreen` (`/sector/:sectorId`) → `ComparisonBlock` (`app/lib/features/sector_detail/widgets/comparison_block.dart`), `MetricsGrid` (`app/lib/features/sector_detail/widgets/metrics_grid.dart`)
  - Shared primitive `HypePill` (`app/lib/features/dashboard/widgets/hype_pill.dart`) used on `SectorCard`, `SubstanceHypeCard`, `ComparisonBlock`, and `AboutScreen`

---

## 1. Problem & Evidence

Across the audited surface, sibling card headers and rows explicitly constrain variable-width text inside `Row`s using `Expanded`/`Flexible` and ellipsis truncation so they fit `360×800` Android viewports (`296px` inner card width after `16px` outer and `16px` inner padding):
- `ScoreGauge` (`app/lib/features/sector_detail/widgets/score_gauge.dart:30–41`)
- `SubScoreBars` (`app/lib/features/sector_detail/widgets/sub_score_bars.dart:77–108`)
- `PriceChart` (`app/lib/features/sector_detail/widgets/price_chart.dart:53–64, 428–450`)
- `SectorCard` (`app/lib/features/dashboard/widgets/sector_card.dart:107–128, 140–171`)

Four sibling components violate this compact-width pattern:
1. **`AboutScreen._buildInfoRow` (`app/lib/features/education/about_screen.dart:407–424`):** Places `Text(label)` and `Text(value)` directly in `Row(mainAxisAlignment: MainAxisAlignment.spaceBetween)`. On line 353, `'LLM Engine'` + `'Gemini 3.8 Flash (Fallback: Groq Llama-3.1)'` (`11px` JetBrains Mono, 42 chars ≈ `277px` + ~`62px` label) exceeds the `296px` inner card width at `360×800`.
2. **`ComparisonBlock` header (`app/lib/features/sector_detail/widgets/comparison_block.dart:42–58`):** Places `'INDIA VS. GLOBAL COMPARISON'` and `'${currentRegion.label} (Active) vs ${oppositeRegion.label}'` directly in `Row(mainAxisAlignment: MainAxisAlignment.spaceBetween)` without `Expanded`/`Flexible`.
3. **`MetricsGrid` header (`app/lib/features/sector_detail/widgets/metrics_grid.dart:34–50`):** Places `'QUANTITATIVE METRICS & INDICATORS'` and `'Tap ⓘ for glossary'` directly in `Row(mainAxisAlignment: MainAxisAlignment.spaceBetween)` without `Expanded`/`Flexible`.
4. **`HypePill` (`app/lib/features/dashboard/widgets/hype_pill.dart:42–58`):** Builds `Row(mainAxisSize: MainAxisSize.min, children: [..., Text(state.label)])` without `Flexible` or `overflow: TextOverflow.ellipsis`. When `ComparisonBlock` places `HypePill` inside `Expanded(flex: 4)` (`comparison_block.dart:96–104`, ~`107px` wide at `360px` screen width), longer state labels (`'Structural Decline'`, `'Temporary Setback'`) have no truncation constraint.

*(Note: `phase6_ui_test.dart` previously tested `DashboardScreen` and scrolled `SectorDetailScreen` only to `PriceChart`, never visiting `ComparisonBlock`, `MetricsGrid`, or `AboutScreen`.)*

---

## 2. Reusable Primitives & Exemplars

- **Header row exemplar:** `ScoreGauge` (`app/lib/features/sector_detail/widgets/score_gauge.dart:27–58`): wraps the left uppercase label in `Expanded(child: Text(..., maxLines: 1, overflow: TextOverflow.ellipsis))` followed by `const SizedBox(width: 8)` and the trailing text/badge.
- **Inline label/pill exemplar:** `SubScoreBars._buildPillarBar` (`app/lib/features/sector_detail/widgets/sub_score_bars.dart:77–90`): uses `Flexible(child: Text(..., maxLines: 1, overflow: TextOverflow.ellipsis))`.

---

## 3. Exact Implementation Steps

### Step 3.1: Constrain value text in `AboutScreen._buildInfoRow`
- **File:** `app/lib/features/education/about_screen.dart`
- **Lines:** `407–424`
- **Action:** Add spacing and wrap the right-hand `Text(value)` in `Expanded` with `textAlign: TextAlign.end` so long technical values wrap cleanly within `296px` without overflowing:
  ```dart
  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTypography.codeSnippet.copyWith(
              color: AppColors.textPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
  ```

### Step 3.2: Constrain `ComparisonBlock` header `Row`
- **File:** `app/lib/features/sector_detail/widgets/comparison_block.dart`
- **Lines:** `42–58`
- **Action:** Wrap the `'INDIA VS. GLOBAL COMPARISON'` `Text` in `Expanded` (`maxLines: 1, overflow: TextOverflow.ellipsis`) and add `const SizedBox(width: 8)` before the trailing region status `Text`.

### Step 3.3: Constrain `MetricsGrid` header `Row`
- **File:** `app/lib/features/sector_detail/widgets/metrics_grid.dart`
- **Lines:** `34–50`
- **Action:** Wrap the `'QUANTITATIVE METRICS & INDICATORS'` `Text` in `Expanded` (`maxLines: 1, overflow: TextOverflow.ellipsis`) and add `const SizedBox(width: 8)` before `'Tap ⓘ for glossary'`.

### Step 3.4: Add `Flexible` + ellipsis handling inside `HypePill`
- **File:** `app/lib/features/dashboard/widgets/hype_pill.dart`
- **Lines:** `42–58`
- **Action:** Wrap `Text(state.label, ...)` in `Flexible`:
  ```dart
  Flexible(
    child: Text(
      state.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTypography.labelSmall.copyWith(
        color: textColor,
        fontWeight: FontWeight.w600,
        fontSize: 11,
      ),
    ),
  ),
  ```

---

## 4. Verification Plan

1. Extend `app/test/phase6_ui_test.dart` (at `Size(360, 800)`):
   - In the `SectorDetailScreen` test, scroll through the entire screen down to `ComparisonBlock`, `MetricsGrid`, and `SectorNewsList` and assert `tester.takeException() == null`, including when `ComparisonBlock` renders `HypeState.structuralDecline` and `HypeState.temporarySetback`.
   - Add a `testWidgets` case pumping `AboutScreen` at `Size(360, 800)` and asserting `tester.takeException() == null` (no `RenderFlex` overflow in `_buildSystemCard`).
2. Run from `e:\pp\app`:
   - `flutter analyze` → expect 0 issues.
   - `flutter test` → expect all tests pass.
