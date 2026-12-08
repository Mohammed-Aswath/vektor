import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';
import 'package:vektor_intel/core/theme/app_colors.dart';
import 'package:vektor_intel/core/theme/app_typography.dart';
import 'package:vektor_intel/core/utils/formatters.dart';
import 'package:vektor_intel/data/models/sector_snapshot.dart';
import 'package:vektor_intel/features/dashboard/widgets/hype_pill.dart';
import 'package:vektor_intel/features/dashboard/widgets/score_badge.dart';
import 'package:vektor_intel/features/dashboard/widgets/sparkline_mini.dart';

/// Card component representing a single sector in the Market Pulse dashboard.
class SectorCard extends StatelessWidget {
  final SectorSnapshot snapshot;
  final Region region;

  const SectorCard({
    super.key,
    required this.snapshot,
    required this.region,
  });

  IconData _getSectorIcon(Sector sector) {
    switch (sector) {
      case Sector.gold:
        return Icons.toll_outlined;
      case Sector.oil:
        return Icons.water_drop_outlined;
      case Sector.energy:
        return Icons.bolt_outlined;
      case Sector.pharma:
        return Icons.medication_outlined;
      case Sector.ai:
        return Icons.memory_outlined;
    }
  }

  Color _getSectorIconColor(Sector sector) {
    switch (sector) {
      case Sector.gold:
        return const Color(0xFFFFD700);
      case Sector.oil:
        return const Color(0xFF8D6E63);
      case Sector.energy:
        return const Color(0xFF64B5F6);
      case Sector.pharma:
        return const Color(0xFF81C784);
      case Sector.ai:
        return const Color(0xFFBA68C8);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sector = snapshot.sectorEnum;
    final change = snapshot.priceChangePct;
    final changeColor = AppColors.getChangeColor(change);
    final iconColor = _getSectorIconColor(sector);

    return InkWell(
      onTap: () {
        context.push('/sector/${sector.id}');
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Icon, Sector Name, Benchmark Ticker, and Hype State Pill
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    _getSectorIcon(sector),
                    color: iconColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sector.label,
                        style: AppTypography.titleMedium.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        snapshot.benchmarkTicker,
                        style: AppTypography.codeSnippet.copyWith(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                HypePill(state: snapshot.hypeStateEnum),
              ],
            ),

            const SizedBox(height: 16),

            // Middle & Bottom Row: Price, % Change, Sparkline, and Score Badge
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Price and Daily Change (Expanded to prevent horizontal overflow on narrow screens)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        snapshot.formatDisplayPrice(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.monoMedium.copyWith(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                        decoration: BoxDecoration(
                          color: changeColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          Formatters.formatPercent(change),
                          style: AppTypography.monoBadge.copyWith(
                            color: changeColor,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 6),

                // 14-day Miniature Sparkline
                SparklineMini(
                  sector: sector,
                  region: region,
                  fallbackChangePct: change,
                ),

                const SizedBox(width: 8),

                // Sector 0-100 Score Badge
                ScoreBadge(score: snapshot.scoreTotal),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
