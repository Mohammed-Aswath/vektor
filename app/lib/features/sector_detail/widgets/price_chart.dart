import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';
import 'package:vektor_intel/core/theme/app_colors.dart';
import 'package:vektor_intel/core/theme/app_typography.dart';
import 'package:vektor_intel/core/utils/formatters.dart';
import 'package:vektor_intel/data/models/price_point.dart';
import 'package:vektor_intel/features/education/metric_tooltip.dart';
import 'package:vektor_intel/providers/price_history_providers.dart';

/// Full interactive financial chart with SMA-50, SMA-200, and RSI-14 sub-panel.
class PriceChart extends ConsumerStatefulWidget {
  final Sector sector;
  final Region region;

  const PriceChart({
    super.key,
    required this.sector,
    required this.region,
  });

  @override
  ConsumerState<PriceChart> createState() => _PriceChartState();
}

class _PriceChartState extends ConsumerState<PriceChart> {
  ChartPeriod _selectedPeriod = ChartPeriod.m3;
  bool _showSma50 = true;
  bool _showSma200 = true;

  @override
  Widget build(BuildContext context) {
    final historyAsync = ref.watch(
      priceHistoryProvider((widget.sector, widget.region, _selectedPeriod)),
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
          // Header Row: Title & Period Chips
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'PRICE & MOMENTUM',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _buildPeriodChips(),
            ],
          ),

          const SizedBox(height: 12),

          // Overlays Legend & Toggles
          _buildLegend(),

          const SizedBox(height: 16),

          // Main Price Chart
          historyAsync.when(
            data: (bars) {
              if (bars.isEmpty) {
                return _buildEmptyState('No price history available for this period.');
              }
              return Column(
                children: [
                  SizedBox(
                    height: 220,
                    child: _buildMainPriceChart(bars),
                  ),
                  const SizedBox(height: 16),
                  const Divider(color: AppColors.border, height: 1),
                  const SizedBox(height: 12),
                  _buildRsiSubPanel(bars),
                ],
              );
            },
            loading: () => const SizedBox(
              height: 260,
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.accent,
                ),
              ),
            ),
            error: (err, _) => SizedBox(
              height: 200,
              child: Center(
                child: Text(
                  'Failed to load price bars: $err',
                  style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodChips() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: ChartPeriod.values.map((period) {
        final isSelected = _selectedPeriod == period;
        return Padding(
          padding: const EdgeInsets.only(left: 4),
          child: InkWell(
            onTap: () {
              if (_selectedPeriod != period) {
                setState(() => _selectedPeriod = period);
              }
            },
            borderRadius: BorderRadius.circular(6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.accent.withOpacity(0.18) : AppColors.card,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: isSelected ? AppColors.accent : AppColors.border,
                  width: 1,
                ),
              ),
              child: Text(
                period.label,
                style: AppTypography.monoBadge.copyWith(
                  color: isSelected ? AppColors.accent : AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildLegend() {
    return Wrap(
      spacing: 12,
      runSpacing: 6,
      children: [
        _buildLegendItem(
          label: 'Close Price',
          color: AppColors.priceLine,
          isActive: true,
          onTap: null,
        ),
        _buildLegendItem(
          label: 'SMA-50',
          color: AppColors.sma50,
          isActive: _showSma50,
          onTap: () => setState(() => _showSma50 = !_showSma50),
          infoKey: 'sma_50',
        ),
        _buildLegendItem(
          label: 'SMA-200',
          color: AppColors.sma200,
          isActive: _showSma200,
          onTap: () => setState(() => _showSma200 = !_showSma200),
          infoKey: 'sma_200',
        ),
      ],
    );
  }

  Widget _buildLegendItem({
    required String label,
    required Color color,
    required bool isActive,
    VoidCallback? onTap,
    String? infoKey,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 3,
              decoration: BoxDecoration(
                color: isActive ? color : color.withOpacity(0.25),
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTypography.caption.copyWith(
                color: isActive ? AppColors.textPrimary : AppColors.textMuted,
                fontSize: 11,
              ),
            ),
            if (infoKey != null) ...[
              const SizedBox(width: 3),
              InkWell(
                onTap: () => MetricTooltip.show(context, infoKey),
                child: const Icon(Icons.info_outline, size: 12, color: AppColors.textMuted),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMainPriceChart(List<PricePoint> bars) {
    final priceSpots = <FlSpot>[];
    final sma50Spots = <FlSpot>[];
    final sma200Spots = <FlSpot>[];

    double minY = bars.first.close;
    double maxY = bars.first.close;

    for (var i = 0; i < bars.length; i++) {
      final bar = bars[i];
      final x = i.toDouble();

      priceSpots.add(FlSpot(x, bar.close));
      if (bar.close < minY) minY = bar.close;
      if (bar.close > maxY) maxY = bar.close;

      if (_showSma50 && bar.sma50 != null) {
        sma50Spots.add(FlSpot(x, bar.sma50!));
        if (bar.sma50! < minY) minY = bar.sma50!;
        if (bar.sma50! > maxY) maxY = bar.sma50!;
      }

      if (_showSma200 && bar.sma200 != null) {
        sma200Spots.add(FlSpot(x, bar.sma200!));
        if (bar.sma200! < minY) minY = bar.sma200!;
        if (bar.sma200! > maxY) maxY = bar.sma200!;
      }
    }

    final padding = (maxY - minY) * 0.05;
    minY = (minY - padding).clamp(0.0, double.infinity);
    maxY = maxY + padding;

    if (minY == maxY) {
      minY -= 1.0;
      maxY += 1.0;
    }

    final isInrPriced =
        widget.region == Region.india &&
        SectorConfig.getBenchmarkTicker(widget.sector, widget.region) != 'BZ=F';

    return LineChart(
      LineChartData(
        clipData: const FlClipData.all(),
        minX: 0,
        maxX: (bars.length - 1).toDouble(),
        minY: minY,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: (maxY - minY) / 4,
          getDrawingHorizontalLine: (value) => const FlLine(
            color: AppColors.divider,
            strokeWidth: 0.8,
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 48,
              getTitlesWidget: (value, meta) {
                if (value == meta.min || value == meta.max) {
                  return const SizedBox.shrink();
                }
                return Text(
                  Formatters.formatCompactCurrency(value, isIndia: isInrPriced),
                  style: AppTypography.codeSnippet.copyWith(fontSize: 10, color: AppColors.textMuted),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: (bars.length / 4).clamp(1.0, double.infinity),
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= bars.length) return const SizedBox.shrink();
                final date = bars[idx].tradeDate;
                return Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    DateFormat('MM/dd').format(date),
                    style: AppTypography.codeSnippet.copyWith(fontSize: 9, color: AppColors.textMuted),
                  ),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineTouchData: LineTouchData(
          enabled: true,
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => AppColors.card,
            tooltipRoundedRadius: 8,
            tooltipBorder: const BorderSide(color: AppColors.border, width: 1),
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final idx = spot.x.toInt();
                if (idx < 0 || idx >= bars.length) return null;
                final bar = bars[idx];
                final isPrice = spot.barIndex == 0;

                if (isPrice) {
                  final dateStr = DateFormat('yyyy-MM-dd').format(bar.tradeDate);
                  final priceStr = Formatters.formatCurrency(bar.close, isIndia: isInrPriced);
                  return LineTooltipItem(
                    '$dateStr\nClose: $priceStr',
                    AppTypography.codeSnippet.copyWith(color: AppColors.textPrimary, fontSize: 11),
                  );
                }

                if (_showSma50 && spot.barIndex == 1 && bar.sma50 != null) {
                  return LineTooltipItem(
                    'SMA-50: ${bar.sma50!.toStringAsFixed(2)}',
                    AppTypography.codeSnippet.copyWith(color: AppColors.sma50, fontSize: 10),
                  );
                }

                if (_showSma200 && bar.sma200 != null) {
                  return LineTooltipItem(
                    'SMA-200: ${bar.sma200!.toStringAsFixed(2)}',
                    AppTypography.codeSnippet.copyWith(color: AppColors.sma200, fontSize: 10),
                  );
                }

                return null;
              }).whereType<LineTooltipItem>().toList();
            },
          ),
        ),
        lineBarsData: [
          // Close Price
          LineChartBarData(
            spots: priceSpots,
            isCurved: true,
            curveSmoothness: 0.2,
            color: AppColors.priceLine,
            barWidth: 2.0,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.priceLine.withOpacity(0.06),
            ),
          ),

          // SMA-50 Overlay
          if (_showSma50 && sma50Spots.isNotEmpty)
            LineChartBarData(
              spots: sma50Spots,
              isCurved: true,
              curveSmoothness: 0.25,
              color: AppColors.sma50,
              barWidth: 1.5,
              dotData: const FlDotData(show: false),
            ),

          // SMA-200 Overlay
          if (_showSma200 && sma200Spots.isNotEmpty)
            LineChartBarData(
              spots: sma200Spots,
              isCurved: true,
              curveSmoothness: 0.25,
              color: AppColors.sma200,
              barWidth: 1.5,
              dotData: const FlDotData(show: false),
            ),
        ],
      ),
    );
  }

  Widget _buildRsiSubPanel(List<PricePoint> bars) {
    final rsiSpots = <FlSpot>[];
    for (var i = 0; i < bars.length; i++) {
      final rsi = bars[i].rsi14;
      if (rsi != null) {
        rsiSpots.add(FlSpot(i.toDouble(), rsi));
      }
    }

    final latestRsi = bars.isNotEmpty ? bars.last.rsi14 : null;
    Color rsiColor = AppColors.textPrimary;
    if (latestRsi != null) {
      if (latestRsi >= 70) rsiColor = AppColors.structuralDecline;
      if (latestRsi <= 30) rsiColor = AppColors.trueValue;
    }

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
                      'RSI-14 (14D MOMENTUM)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                        letterSpacing: 0.8,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: () => MetricTooltip.show(context, 'rsi'),
                    child: const Icon(Icons.info_outline, size: 13, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Text(
              latestRsi != null ? latestRsi.toStringAsFixed(1) : '--',
              style: AppTypography.monoBadge.copyWith(
                color: rsiColor,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 60,
          child: rsiSpots.isEmpty
              ? _buildEmptyState('Computing RSI window...')
              : LineChart(
                  LineChartData(
                    clipData: const FlClipData.all(),
                    minX: 0,
                    maxX: (bars.length - 1).toDouble(),
                    minY: 0,
                    maxY: 100,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: 30,
                      checkToShowHorizontalLine: (val) => val == 30 || val == 70,
                      getDrawingHorizontalLine: (val) => FlLine(
                        color: val == 70
                            ? AppColors.structuralDecline.withOpacity(0.5)
                            : AppColors.trueValue.withOpacity(0.5),
                        strokeWidth: 0.8,
                        dashArray: [4, 4],
                      ),
                    ),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          getTitlesWidget: (val, _) {
                            if (val == 30 || val == 70) {
                              return Text(
                                val.toInt().toString(),
                                style: AppTypography.codeSnippet.copyWith(fontSize: 9, color: AppColors.textMuted),
                              );
                            }
                            return const SizedBox.shrink();
                          },
                        ),
                      ),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      bottomTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    borderData: FlBorderData(show: false),
                    lineTouchData: const LineTouchData(enabled: false),
                    lineBarsData: [
                      LineChartBarData(
                        spots: rsiSpots,
                        isCurved: true,
                        curveSmoothness: 0.2,
                        color: rsiColor,
                        barWidth: 1.5,
                        dotData: const FlDotData(show: false),
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(String msg) {
    return SizedBox(
      height: 100,
      child: Center(
        child: Text(
          msg,
          style: AppTypography.caption.copyWith(color: AppColors.textMuted),
        ),
      ),
    );
  }
}
