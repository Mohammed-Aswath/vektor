import 'package:flutter/material.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';
import 'package:vektor_intel/core/theme/app_colors.dart';
import 'package:vektor_intel/core/theme/app_typography.dart';
import 'package:vektor_intel/core/utils/formatters.dart';
import 'package:vektor_intel/features/dashboard/widgets/hype_pill.dart';
import 'package:vektor_intel/features/education/metric_tooltip.dart';

/// Semantic card detailing the Substance vs. Hype regime classification.
class SubstanceHypeCard extends StatelessWidget {
  final HypeState state;
  final double? substanceScore;
  final String? rationale;

  const SubstanceHypeCard({
    super.key,
    required this.state,
    required this.substanceScore,
    required this.rationale,
  });

  @override
  Widget build(BuildContext context) {
    final stateColor = AppColors.getHypeStateColor(state);
    final surfaceColor = AppColors.getHypeStateSurfaceColor(state);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: stateColor.withOpacity(0.6), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Pill & Substance Score
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: HypePill(state: state)),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    Formatters.formatScore(substanceScore),
                    style: AppTypography.monoBadge.copyWith(
                      color: stateColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: () => MetricTooltip.show(context, 'substance_score'),
                    borderRadius: BorderRadius.circular(12),
                    child: const Icon(
                      Icons.info_outline,
                      size: 15,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Classification Rationale
          Text(
            rationale != null && rationale!.trim().isNotEmpty
                ? rationale!
                : state.explanation,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textPrimary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
