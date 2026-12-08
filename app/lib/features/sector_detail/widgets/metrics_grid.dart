import 'package:flutter/material.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';
import 'package:vektor_intel/core/theme/app_colors.dart';
import 'package:vektor_intel/core/theme/app_typography.dart';
import 'package:vektor_intel/core/utils/formatters.dart';
import 'package:vektor_intel/data/models/sector_snapshot.dart';
import 'package:vektor_intel/features/education/metric_tooltip.dart';

/// Grid of quantitative key-value metrics with educational tooltip triggers.
class MetricsGrid extends StatelessWidget {
  final SectorSnapshot snapshot;
  final Region region;

  const MetricsGrid({
    super.key,
    required this.snapshot,
    required this.region,
  });

  @override
  Widget build(BuildContext context) {
    final tiles = _buildMetricTiles(context);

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
                  'QUANTITATIVE METRICS & INDICATORS',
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
                'Tap ⓘ for glossary',
                style: AppTypography.caption.copyWith(color: AppColors.textMuted, fontSize: 10),
              ),
            ],
          ),
          const SizedBox(height: 14),

          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 2.2,
            children: tiles,
          ),
        ],
      ),
    );
  }

  List<Widget> _buildMetricTiles(BuildContext context) {
    final list = <Widget>[];
    final isInrBenchmark = region == Region.india && snapshot.benchmarkTicker != 'BZ=F';

    // 1. SMA-50
    list.add(_buildTile(
      context: context,
      title: 'SMA-50',
      value: snapshot.sma50 != null
          ? Formatters.formatCurrency(snapshot.sma50, isIndia: isInrBenchmark)
          : '--',
      tooltipKey: 'sma_50',
    ));

    // 2. SMA-200
    list.add(_buildTile(
      context: context,
      title: 'SMA-200',
      value: snapshot.sma200 != null
          ? Formatters.formatCurrency(snapshot.sma200, isIndia: isInrBenchmark)
          : '--',
      tooltipKey: 'sma_200',
    ));

    // 3. RSI-14
    list.add(_buildTile(
      context: context,
      title: 'RSI-14',
      value: snapshot.rsi14 != null ? snapshot.rsi14!.toStringAsFixed(1) : '--',
      tooltipKey: 'rsi',
      valueColor: _getRsiColor(snapshot.rsi14),
    ));

    // 4. P/E Ratio
    list.add(_buildTile(
      context: context,
      title: 'P/E Ratio',
      value: snapshot.peRatio != null ? '${snapshot.peRatio!.toStringAsFixed(1)}x' : 'N/A (Commodity)',
      tooltipKey: 'pe_ratio',
    ));

    // 5. News Sentiment
    list.add(_buildTile(
      context: context,
      title: 'Catalyst Sentiment',
      value: snapshot.newsSentiment != null
          ? '${(snapshot.newsSentiment! > 0 ? "+" : "")}${snapshot.newsSentiment!.toStringAsFixed(2)}'
          : '--',
      tooltipKey: 'sentiment',
      valueColor: snapshot.newsSentiment != null ? AppColors.getChangeColor(snapshot.newsSentiment) : null,
    ));

    // Sector-specific metrics from JSON
    final json = snapshot.sectorSpecificJson;

    if (json.containsKey('gold_inr_per_gram')) {
      final val = json['gold_inr_per_gram'];
      list.add(_buildTile(
        context: context,
        title: 'Gold ₹/Gram',
        value: val is num ? '₹${val.toStringAsFixed(1)}' : val.toString(),
        tooltipKey: 'gold_inr',
      ));
    }

    if (json.containsKey('brent_inr')) {
      final val = json['brent_inr'];
      list.add(_buildTile(
        context: context,
        title: 'Brent (INR)',
        value: val is num ? '₹${val.toStringAsFixed(0)}/bbl' : val.toString(),
        tooltipKey: 'brent_inr',
      ));
    }

    if (json.containsKey('usd_inr')) {
      final val = json['usd_inr'];
      list.add(_buildTile(
        context: context,
        title: 'USD/INR',
        value: val is num ? '₹${val.toStringAsFixed(2)}' : val.toString(),
        tooltipKey: 'usd_inr',
      ));
    }

    if (json.containsKey('eia_inventory_change_mb')) {
      final val = json['eia_inventory_change_mb'];
      list.add(_buildTile(
        context: context,
        title: 'EIA Stocks Delta',
        value: val is num ? '${val > 0 ? "+" : ""}${val.toStringAsFixed(2)} mb' : val.toString(),
        tooltipKey: 'eia',
      ));
    }

    if (json.containsKey('dxy')) {
      final val = json['dxy'];
      list.add(_buildTile(
        context: context,
        title: 'US Dollar (DXY)',
        value: val is num ? val.toStringAsFixed(2) : val.toString(),
        tooltipKey: 'dxy',
      ));
    }

    if (json.containsKey('us_10y_yield')) {
      final val = json['us_10y_yield'];
      list.add(_buildTile(
        context: context,
        title: 'US 10Y Yield',
        value: val is num ? '${val.toStringAsFixed(2)}%' : val.toString(),
        tooltipKey: 'us_10y',
      ));
    }

    return list;
  }

  Widget _buildTile({
    required BuildContext context,
    required String title,
    required String value,
    required String tooltipKey,
    Color? valueColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              InkWell(
                onTap: () => MetricTooltip.show(context, tooltipKey),
                child: const Icon(
                  Icons.info_outline,
                  size: 13,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.monoMedium.copyWith(
              color: valueColor ?? AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Color? _getRsiColor(double? rsi) {
    if (rsi == null) return null;
    if (rsi >= 70) return AppColors.structuralDecline;
    if (rsi <= 30) return AppColors.trueValue;
    return AppColors.textPrimary;
  }
}
