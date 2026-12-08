import 'package:flutter/material.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';
import 'package:vektor_intel/core/theme/app_colors.dart';
import 'package:vektor_intel/core/theme/app_typography.dart';

/// Semantic pill indicating one of the 4 Substance vs. Hype states.
class HypePill extends StatelessWidget {
  final HypeState state;
  final bool showIcon;

  const HypePill({
    super.key,
    required this.state,
    this.showIcon = true,
  });

  IconData _getIcon(HypeState state) {
    switch (state) {
      case HypeState.trueValue:
        return Icons.verified_outlined;
      case HypeState.hypeBubble:
        return Icons.warning_amber_rounded;
      case HypeState.temporarySetback:
        return Icons.refresh_rounded;
      case HypeState.structuralDecline:
        return Icons.trending_down_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textColor = AppColors.getHypeStateColor(state);
    final surfaceColor = AppColors.getHypeStateSurfaceColor(state);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: textColor.withOpacity(0.5), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showIcon) ...[
            Icon(_getIcon(state), color: textColor, size: 12),
            const SizedBox(width: 4),
          ],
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
        ],
      ),
    );
  }
}
