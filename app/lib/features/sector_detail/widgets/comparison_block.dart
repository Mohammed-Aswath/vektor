import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';
import 'package:vektor_intel/core/theme/app_colors.dart';
import 'package:vektor_intel/core/theme/app_typography.dart';
import 'package:vektor_intel/core/utils/formatters.dart';
import 'package:vektor_intel/data/models/sector_snapshot.dart';
import 'package:vektor_intel/features/dashboard/widgets/hype_pill.dart';
import 'package:vektor_intel/features/dashboard/widgets/score_badge.dart';
import 'package:vektor_intel/providers/sector_providers.dart';

/// Side-by-side cross-regional comparison matrix (India vs Global) for the current sector.
class ComparisonBlock extends ConsumerWidget {
  final Sector sector;
  final SectorSnapshot currentSnapshot;
  final Region currentRegion;

  const ComparisonBlock({
    super.key,
    required this.sector,
    required this.currentSnapshot,
    required this.currentRegion,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final oppositeRegion = currentRegion == Region.india ? Region.global : Region.india;
    final otherSnapshotAsync = ref.watch(
      sectorSnapshotDetailProvider((sector, oppositeRegion)),
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'INDIA VS. GLOBAL COMPARISON',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                    letterSpacing: 1.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${currentRegion.label} (Active) vs ${oppositeRegion.label}',
                style: AppTypography.caption.copyWith(color: AppColors.accent, fontSize: 10),
              ),
            ],
          ),
          const SizedBox(height: 14),

          otherSnapshotAsync.when(
            data: (otherSnapshot) {
              final indiaSnap = currentRegion == Region.india ? currentSnapshot : otherSnapshot;
              final globalSnap = currentRegion == Region.global ? currentSnapshot : otherSnapshot;

              return Column(
                children: [
                  _buildHeaderRow(),
                  const Divider(color: AppColors.border, height: 16),
                  _buildComparisonRow(
                    label: 'Benchmark',
                    indiaValue: indiaSnap?.benchmarkTicker ?? '--',
                    globalValue: globalSnap?.benchmarkTicker ?? '--',
                    isMono: true,
                  ),
                  const SizedBox(height: 8),
                  _buildComparisonRow(
                    label: 'Price',
                    indiaValue: indiaSnap?.formatDisplayPrice() ?? '--',
                    globalValue: globalSnap?.formatDisplayPrice() ?? '--',
                    isMono: true,
                  ),
                  const SizedBox(height: 8),
                  _buildComparisonRow(
                    label: 'Daily Chg',
                    indiaWidget: _buildPercentWidget(indiaSnap?.priceChangePct),
                    globalWidget: _buildPercentWidget(globalSnap?.priceChangePct),
                  ),
                  const SizedBox(height: 8),
                  _buildComparisonRow(
                    label: 'Composite',
                    indiaWidget: ScoreBadge(score: indiaSnap?.scoreTotal, compact: true),
                    globalWidget: ScoreBadge(score: globalSnap?.scoreTotal, compact: true),
                  ),
                  const SizedBox(height: 8),
                  _buildComparisonRow(
                    label: 'Regime',
                    indiaWidget: indiaSnap != null
                        ? HypePill(state: indiaSnap.hypeStateEnum, showIcon: false)
                        : const Text('--'),
                    globalWidget: globalSnap != null
                        ? HypePill(state: globalSnap.hypeStateEnum, showIcon: false)
                        : const Text('--'),
                  ),
                ],
              );
            },
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent),
              ),
            ),
            error: (_, __) => Text(
              'Comparative data unavailable.',
              style: AppTypography.caption.copyWith(color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderRow() {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Text(
            'METRIC',
            style: AppTypography.caption.copyWith(color: AppColors.textMuted, fontSize: 10),
          ),
        ),
        Expanded(
          flex: 4,
          child: Text(
            'INDIA (NSE)',
            style: AppTypography.caption.copyWith(
              color: currentRegion == Region.india ? AppColors.accent : AppColors.textSecondary,
              fontWeight: FontWeight.w600,
              fontSize: 10,
            ),
          ),
        ),
        Expanded(
          flex: 4,
          child: Text(
            'GLOBAL (US)',
            style: AppTypography.caption.copyWith(
              color: currentRegion == Region.global ? AppColors.accent : AppColors.textSecondary,
              fontWeight: FontWeight.w600,
              fontSize: 10,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildComparisonRow({
    required String label,
    String? indiaValue,
    String? globalValue,
    Widget? indiaWidget,
    Widget? globalWidget,
    bool isMono = false,
  }) {
    final textStyle = isMono ? AppTypography.codeSnippet.copyWith(fontSize: 11) : AppTypography.bodySmall;

    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Text(
            label,
            style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
          ),
        ),
        Expanded(
          flex: 4,
          child: indiaWidget ??
              Text(
                indiaValue ?? '--',
                style: textStyle.copyWith(color: AppColors.textPrimary),
              ),
        ),
        Expanded(
          flex: 4,
          child: globalWidget ??
              Text(
                globalValue ?? '--',
                style: textStyle.copyWith(color: AppColors.textPrimary),
              ),
        ),
      ],
    );
  }

  Widget _buildPercentWidget(double? pct) {
    if (pct == null) return const Text('--');
    final color = AppColors.getChangeColor(pct);
    return Text(
      Formatters.formatPercent(pct),
      style: AppTypography.monoBadge.copyWith(color: color, fontSize: 11),
    );
  }
}
