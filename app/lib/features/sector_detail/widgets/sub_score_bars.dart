import 'package:flutter/material.dart';
import 'package:vektor_intel/core/theme/app_colors.dart';
import 'package:vektor_intel/core/theme/app_typography.dart';
import 'package:vektor_intel/core/utils/formatters.dart';

/// Horizontal progress bars breaking down the 40/30/30 composite score pillars.
class SubScoreBars extends StatelessWidget {
  final double? fundamental;
  final double? technical;
  final double? macroSentiment;

  const SubScoreBars({
    super.key,
    required this.fundamental,
    required this.technical,
    required this.macroSentiment,
  });

  @override
  Widget build(BuildContext context) {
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
          Text(
            'SCORE PILLAR BREAKDOWN',
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textSecondary,
              letterSpacing: 1.0,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 14),
          _buildPillarBar(
            title: 'Fundamental Solvency & Valuation',
            weight: '40% WT',
            score: fundamental,
          ),
          const SizedBox(height: 12),
          _buildPillarBar(
            title: 'Technical Trend & Momentum',
            weight: '30% WT',
            score: technical,
          ),
          const SizedBox(height: 12),
          _buildPillarBar(
            title: 'Macro Environment & Sentiment',
            weight: '30% WT',
            score: macroSentiment,
          ),
        ],
      ),
    );
  }

  Widget _buildPillarBar({
    required String title,
    required String weight,
    required double? score,
  }) {
    final clampedScore = (score ?? 0.0).clamp(0.0, 100.0);
    final ratio = clampedScore / 100.0;
    final color = AppColors.getScoreColor(score);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(
                      weight,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              Formatters.formatScore(score),
              style: AppTypography.monoBadge.copyWith(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Stack(
          children: [
            Container(
              height: 6,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            FractionallySizedBox(
              widthFactor: ratio,
              child: Container(
                height: 6,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
