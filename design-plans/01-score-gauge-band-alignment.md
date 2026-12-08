# Plan 01: Align `ScoreGauge` Arc Bands with Governing `AppColors` Score Thresholds

- **Status:** Accepted for execution
- **Repository Baseline:** Non-git workspace (`e:\pp\app`)
- **Affected Surface:** `SectorDetailScreen` (`/sector/:sectorId`) → `ScoreGauge` (`app/lib/features/sector_detail/widgets/score_gauge.dart`)
- **Governing Token Owner:** `AppColors` (`app/lib/core/theme/app_colors.dart`)

---

## 1. Problem & Evidence

Inside `app/lib/core/theme/app_colors.dart` (lines 35–37 and 73–78), the application defines three score-band colors and thresholds under `// Score Bands`:
- `scoreHigh` (`Color(0xFF3FB950)`): `score >= 65.0`
- `scoreNeutral` (`Color(0xFFD29922)`): `score >= 45.0`
- `scoreLow` (`Color(0xFFF85149)`): `score < 45.0`

`ScoreBadge` (`app/lib/features/dashboard/widgets/score_badge.dart:19`), `SubScoreBars` (`app/lib/features/sector_detail/widgets/sub_score_bars.dart:69`), and `ScoreGauge`'s own center score numeral and header status pill (`app/lib/features/sector_detail/widgets/score_gauge.dart:16, 46–55, 130–135, 160–165`) all use `AppColors.getScoreColor(score)` and the `45.0` / `65.0` cutoffs (`>= 65.0` → `'BULLISH ALIGNED'`, `>= 45.0` → `'NEUTRAL MOMENTUM'`, `< 45.0` → `'BEARISH / VULNERABLE'`).

However, `ScoreGauge`'s `GaugeRange` list (`app/lib/features/sector_detail/widgets/score_gauge.dart:80–102`) contradicts this contract in both thresholds and colors:
- `0` to `40`: `AppColors.structuralDecline` (`#EF5350`, a Substance vs. Hype token)
- `40` to `65`: `AppColors.hypeBubble` (`#FFB74D`, a Substance vs. Hype token)
- `65` to `100`: `AppColors.trueValue` (`#00E676`, a Substance vs. Hype token)

For any score in `[40.0, 45.0)` (for example, `41.67`), `NeedlePointer` points into the amber `40–65` arc while the center numeral (`41.7`) and header badge (`BEARISH / VULNERABLE`) render in red (`AppColors.scoreLow`).

---

## 2. Reusable Primitives & Exemplars

- **Color & Threshold Owner:** `AppColors` (`app/lib/core/theme/app_colors.dart:34–37, 73–78`)
  - `AppColors.scoreLow` (`< 45.0`)
  - `AppColors.scoreNeutral` (`45.0 – 64.9`)
  - `AppColors.scoreHigh` (`>= 65.0`)
- **Sibling Consumer:** `ScoreBadge` (`app/lib/features/dashboard/widgets/score_badge.dart:19`) and `SubScoreBars` (`app/lib/features/sector_detail/widgets/sub_score_bars.dart:69`).

---

## 3. Exact Implementation Steps

### Step 3.1: Update `GaugeRange` thresholds and colors in `ScoreGauge`
- **File:** `app/lib/features/sector_detail/widgets/score_gauge.dart`
- **Lines:** `80–102`
- **Action:** Replace the three `GaugeRange` definitions so their ranges and colors exactly match `AppColors.getScoreColor`:
  1. `startValue: 0`, `endValue: 45`, `color: AppColors.scoreLow`
  2. `startValue: 45`, `endValue: 65`, `color: AppColors.scoreNeutral`
  3. `startValue: 65`, `endValue: 100`, `color: AppColors.scoreHigh`
- Keep `startWidth: 12` and `endWidth: 12` unchanged.

---

## 4. Verification Plan

1. Add or update a widget test assertion in `app/test/phase6_ui_test.dart` confirming `ScoreGauge` renders three `GaugeRange` bands `[0..45, 45..65, 65..100]` using `AppColors.scoreLow`, `AppColors.scoreNeutral`, and `AppColors.scoreHigh`, and test a boundary score like `42.0` (`AppColors.scoreLow` + `'BEARISH / VULNERABLE'`).
2. Run static analysis from `e:\pp\app`:
   - `flutter analyze` → expect 0 issues.
3. Run tests from `e:\pp\app`:
   - `flutter test` → expect all tests pass.
