import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';
import 'package:vektor_intel/core/theme/app_colors.dart';
import 'package:vektor_intel/data/models/price_point.dart';
import 'package:vektor_intel/providers/price_history_providers.dart';

/// 14-day miniature sparkline chart for sector dashboard cards.
class SparklineMini extends ConsumerWidget {
  final Sector sector;
  final Region region;
  final double? fallbackChangePct;

  const SparklineMini({
    super.key,
    required this.sector,
    required this.region,
    this.fallbackChangePct,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(
      priceHistoryProvider((sector, region, ChartPeriod.m1)),
    );

    return historyAsync.when(
      data: (bars) {
        if (bars.length < 2) {
          return _buildFlatLine(fallbackChangePct);
        }
        // Take up to the last 14 bars
        final slice = bars.length > 14 ? bars.sublist(bars.length - 14) : bars;
        return _buildChart(slice);
      },
      loading: () => _buildFlatLine(fallbackChangePct),
      error: (_, __) => _buildFlatLine(fallbackChangePct),
    );
  }

  Widget _buildFlatLine(double? changePct) {
    final isPositive = (changePct ?? 0.0) >= 0;
    final color = isPositive ? AppColors.bullish : AppColors.bearish;

    return SizedBox(
      width: 58,
      height: 26,
      child: Center(
        child: Container(
          height: 1.5,
          color: color.withOpacity(0.4),
        ),
      ),
    );
  }

  Widget _buildChart(List<PricePoint> points) {
    final spots = <FlSpot>[];
    double minY = points.first.close;
    double maxY = points.first.close;

    for (var i = 0; i < points.length; i++) {
      final val = points[i].close;
      if (val < minY) minY = val;
      if (val > maxY) maxY = val;
      spots.add(FlSpot(i.toDouble(), val));
    }

    final isPositive = points.last.close >= points.first.close;
    final lineColor = isPositive ? AppColors.bullish : AppColors.bearish;

    // Guard against identical prices (division by zero)
    if (minY == maxY) {
      minY -= 1.0;
      maxY += 1.0;
    }

    return SizedBox(
      width: 58,
      height: 26,
      child: LineChart(
        LineChartData(
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          minX: 0,
          maxX: (points.length - 1).toDouble(),
          minY: minY,
          maxY: maxY,
          lineTouchData: const LineTouchData(enabled: false),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              curveSmoothness: 0.25,
              color: lineColor,
              barWidth: 1.8,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: lineColor.withOpacity(0.08),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
