import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'package:vektor_intel/core/theme/app_colors.dart';

/// Shimmer skeleton loader for the Sector Deep-Dive screen.
class SectorDetailShimmer extends StatelessWidget {
  const SectorDetailShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surface,
      highlightColor: AppColors.card,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildBox(height: 200),
          const SizedBox(height: 12),
          _buildBox(height: 120),
          const SizedBox(height: 12),
          _buildBox(height: 100),
          const SizedBox(height: 12),
          _buildBox(height: 280),
          const SizedBox(height: 12),
          _buildBox(height: 180),
        ],
      ),
    );
  }

  Widget _buildBox({required double height}) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 1),
      ),
    );
  }
}
