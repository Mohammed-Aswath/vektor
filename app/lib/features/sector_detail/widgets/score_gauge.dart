import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_gauges/gauges.dart';
import 'package:vektor_intel/core/theme/app_colors.dart';
import 'package:vektor_intel/core/theme/app_typography.dart';
import 'package:vektor_intel/core/utils/formatters.dart';

/// Radial 0–100 Gauge displaying overall composite sector score.
class ScoreGauge extends StatelessWidget {
  final double? score;

  const ScoreGauge({super.key, required this.score});

  @override
  Widget build(BuildContext context) {
    final gaugeScore = (score ?? 0.0).clamp(0.0, 100.0);
    final scoreColor = AppColors.getScoreColor(score);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'SECTOR COMPOSITE SCORE',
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: scoreColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  _getScoreLabel(score),
                  style: AppTypography.labelSmall.copyWith(
                    color: scoreColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 180,
            child: SfRadialGauge(
              axes: <RadialAxis>[
                RadialAxis(
                  startAngle: 160,
                  endAngle: 20,
                  minimum: 0,
                  maximum: 100,
                  interval: 20,
                  radiusFactor: 0.95,
                  canScaleToFit: true,
                  showLabels: false,
                  showTicks: false,
                  axisLineStyle: const AxisLineStyle(
                    thickness: 12,
                    cornerStyle: CornerStyle.bothCurve,
                    color: AppColors.card,
                  ),
                  ranges: <GaugeRange>[
                    GaugeRange(
                      startValue: 0,
                      endValue: 45,
                      color: AppColors.scoreLow,
                      startWidth: 12,
                      endWidth: 12,
                    ),
                    GaugeRange(
                      startValue: 45,
                      endValue: 65,
                      color: AppColors.scoreNeutral,
                      startWidth: 12,
                      endWidth: 12,
                    ),
                    GaugeRange(
                      startValue: 65,
                      endValue: 100,
                      color: AppColors.scoreHigh,
                      startWidth: 12,
                      endWidth: 12,
                    ),
                  ],
                  pointers: <GaugePointer>[
                    NeedlePointer(
                      value: gaugeScore,
                      needleColor: AppColors.textPrimary,
                      knobStyle: const KnobStyle(
                        color: AppColors.accent,
                        knobRadius: 0.08,
                        borderColor: AppColors.surface,
                        borderWidth: 2,
                      ),
                      tailStyle: const TailStyle(
                        width: 3,
                        length: 0.15,
                        color: AppColors.textSecondary,
                      ),
                      needleLength: 0.72,
                      needleStartWidth: 1,
                      needleEndWidth: 4,
                      enableAnimation: true,
                    ),
                  ],
                  annotations: <GaugeAnnotation>[
                    GaugeAnnotation(
                      widget: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            Formatters.formatScore(score),
                            style: AppTypography.monoLarge.copyWith(
                              color: scoreColor,
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '0 — 100 SCALE',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textMuted,
                              fontSize: 10,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                      angle: 90,
                      positionFactor: 0.65,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getScoreLabel(double? score) {
    if (score == null) return 'NO DATA';
    if (score >= 65.0) return 'BULLISH ALIGNED';
    if (score >= 45.0) return 'NEUTRAL MOMENTUM';
    return 'BEARISH / VULNERABLE';
  }
}
