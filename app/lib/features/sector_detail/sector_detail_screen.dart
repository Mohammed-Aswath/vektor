import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';
import 'package:vektor_intel/core/theme/app_colors.dart';
import 'package:vektor_intel/core/theme/app_typography.dart';
import 'package:vektor_intel/features/sector_detail/sector_detail_shimmer.dart';
import 'package:vektor_intel/features/sector_detail/widgets/ai_summary_card.dart';
import 'package:vektor_intel/features/sector_detail/widgets/comparison_block.dart';
import 'package:vektor_intel/features/sector_detail/widgets/metrics_grid.dart';
import 'package:vektor_intel/features/sector_detail/widgets/price_chart.dart';
import 'package:vektor_intel/features/sector_detail/widgets/score_gauge.dart';
import 'package:vektor_intel/features/sector_detail/widgets/sector_news_list.dart';
import 'package:vektor_intel/features/sector_detail/widgets/sub_score_bars.dart';
import 'package:vektor_intel/features/sector_detail/widgets/substance_hype_card.dart';
import 'package:vektor_intel/providers/news_providers.dart';
import 'package:vektor_intel/providers/price_history_providers.dart';
import 'package:vektor_intel/providers/region_provider.dart';
import 'package:vektor_intel/providers/sector_providers.dart';

/// Comprehensive Deep-Dive screen for an individual sector.
class SectorDetailScreen extends ConsumerWidget {
  final String sectorId;

  const SectorDetailScreen({super.key, required this.sectorId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sector = Sector.fromId(sectorId);
    final currentRegion = ref.watch(regionProvider);
    final snapshotAsync = ref.watch(sectorSnapshotDetailProvider((sector, currentRegion)));

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${sector.label} Intelligence'),
            Text(
              '${currentRegion.label} Market (${currentRegion.currencySymbol})',
              style: AppTypography.caption.copyWith(color: AppColors.textSecondary, fontSize: 11),
            ),
          ],
        ),
        actions: [
          // Quick toggle between India and Global in AppBar
          TextButton.icon(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              foregroundColor: AppColors.accent,
            ),
            icon: Icon(
              currentRegion == Region.india ? Icons.public : Icons.currency_rupee,
              size: 16,
            ),
            label: Text(
              currentRegion == Region.india ? 'Switch Global' : 'Switch India',
              style: AppTypography.labelSmall.copyWith(color: AppColors.accent, fontSize: 11),
            ),
            onPressed: () {
              ref.read(regionProvider.notifier).toggleRegion();
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.accent,
        backgroundColor: AppColors.surface,
        onRefresh: () async {
          ref.invalidate(sectorSnapshotsProvider(currentRegion));
          ref.invalidate(newsArticlesProvider((sector, currentRegion)));
          for (final period in ChartPeriod.values) {
            ref.invalidate(priceHistoryProvider((sector, currentRegion, period)));
          }
          await ref.read(sectorSnapshotDetailProvider((sector, currentRegion)).future);
        },
        child: snapshotAsync.when(
          data: (snapshot) {
            if (snapshot == null) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(height: MediaQuery.of(context).size.height * 0.3),
                  Center(
                    child: Column(
                      children: [
                        const Icon(Icons.search_off_rounded, size: 48, color: AppColors.textMuted),
                        const SizedBox(height: 12),
                        Text(
                          'No Snapshot for ${sector.label} (${currentRegion.label})',
                          style: AppTypography.titleMedium.copyWith(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Data has not been populated or is undergoing pipeline sync.',
                          style: AppTypography.caption.copyWith(color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                // 1. Radial Score Gauge
                ScoreGauge(score: snapshot.scoreTotal),
                const SizedBox(height: 12),

                // 2. 40/30/30 Sub-Score Pillars
                SubScoreBars(
                  fundamental: snapshot.scoreFundamental,
                  technical: snapshot.scoreTechnical,
                  macroSentiment: snapshot.scoreMacroSentiment,
                ),
                const SizedBox(height: 12),

                // 3. Substance vs. Hype Classification Card
                SubstanceHypeCard(
                  state: snapshot.hypeStateEnum,
                  substanceScore: snapshot.substanceScore,
                  rationale: snapshot.llmHypeRationale,
                ),
                const SizedBox(height: 12),

                // 4. Daily AI Synthesis Card
                AiSummaryCard(
                  summary: snapshot.llmSummary,
                  provider: snapshot.llmProvider,
                ),
                const SizedBox(height: 12),

                // 5. Interactive Price Chart + SMA-50/200 + RSI-14
                PriceChart(sector: sector, region: currentRegion),
                const SizedBox(height: 12),

                // 6. India vs. Global Cross-Regional Comparison Block
                ComparisonBlock(
                  sector: sector,
                  currentSnapshot: snapshot,
                  currentRegion: currentRegion,
                ),
                const SizedBox(height: 12),

                // 7. Quantitative Indicators & Educational Metrics Grid
                MetricsGrid(snapshot: snapshot, region: currentRegion),
                const SizedBox(height: 12),

                // 8. Sector Catalysts & Curated News Feed
                SectorNewsList(sector: sector, region: currentRegion),
              ],
            );
          },
          loading: () => const SectorDetailShimmer(),
          error: (err, _) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              SizedBox(height: MediaQuery.of(context).size.height * 0.25),
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(Icons.error_outline, size: 44, color: AppColors.structuralDecline),
                      const SizedBox(height: 12),
                      Text(
                        'Failed to load deep-dive data',
                        style: AppTypography.titleMedium.copyWith(color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        err.toString(),
                        textAlign: TextAlign.center,
                        style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () {
                          ref.invalidate(sectorSnapshotsProvider(currentRegion));
                        },
                        icon: const Icon(Icons.refresh, size: 16),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
