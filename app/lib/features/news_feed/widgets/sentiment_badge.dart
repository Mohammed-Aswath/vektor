import 'package:flutter/material.dart';
import 'package:vektor_intel/core/theme/app_colors.dart';
import 'package:vektor_intel/core/theme/app_typography.dart';

/// Badge displaying normalized financial headline sentiment (-1.0 to +1.0).
class SentimentBadge extends StatelessWidget {
  final double? score;

  const SentimentBadge({super.key, required this.score});

  @override
  Widget build(BuildContext context) {
    final val = score ?? 0.0;
    Color color;
    IconData icon;
    String label;

    if (val >= 0.15) {
      color = AppColors.bullish;
      icon = Icons.trending_up;
      label = '+${val.toStringAsFixed(2)}';
    } else if (val <= -0.15) {
      color = AppColors.bearish;
      icon = Icons.trending_down;
      label = val.toStringAsFixed(2);
    } else {
      color = AppColors.textSecondary;
      icon = Icons.trending_flat;
      label = val.toStringAsFixed(2);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.4), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTypography.monoBadge.copyWith(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
