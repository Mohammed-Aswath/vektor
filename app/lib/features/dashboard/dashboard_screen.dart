import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';
import 'package:vektor_intel/core/theme/app_colors.dart';
import 'package:vektor_intel/core/theme/app_typography.dart';
import 'package:vektor_intel/features/dashboard/dashboard_shimmer.dart';
import 'package:vektor_intel/features/dashboard/widgets/sector_card.dart';
import 'package:vektor_intel/providers/price_history_providers.dart';
import 'package:vektor_intel/providers/region_provider.dart';
import 'package:vektor_intel/providers/sector_providers.dart';

/// Market Pulse Dashboard screen displaying real-time intelligence cards for all 5 sectors.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentRegion = ref.watch(regionProvider);
    final snapshotsAsync = ref.watch(sectorSnapshotsProvider(currentRegion));
    final isOffline = ref.watch(isOfflineProvider);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SvgPicture.asset(
                'assets/icons/vektor.svg',
                width: 26,
                height: 26,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Vektor'),
                  snapshotsAsync.maybeWhen(
                    data: (snapshots) {
                      if (snapshots.isEmpty) return const SizedBox.shrink();
                      final latestDate = snapshots.first.snapshotDate;
                      return Text(
                        'Snapshot: ${DateFormat('yyyy-MM-dd').format(latestDate)} • ${currentRegion.label}',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      );
                    },
                    orElse: () => Text(
                      'Market Pulse • ${currentRegion.label}',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh Intelligence',
            icon: const Icon(Icons.refresh_rounded, size: 20),
            onPressed: () {
              ref.invalidate(sectorSnapshotsProvider(currentRegion));
              for (final sector in Sector.values) {
                for (final period in ChartPeriod.values) {
                  ref.invalidate(priceHistoryProvider((sector, currentRegion, period)));
                }
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Offline Banner
          if (isOffline)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: AppColors.hypeBubble.withOpacity(0.15),
              child: Row(
                children: [
                  const Icon(Icons.cloud_off_rounded, color: AppColors.hypeBubble, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Offline Mode — Viewing cached market snapshots.',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.hypeBubble,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Region Switcher
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<Region>(
                segments: const [
                  ButtonSegment<Region>(
                    value: Region.india,
                    label: Text('India NSE'),
                    icon: Icon(Icons.currency_rupee, size: 16),
                  ),
                  ButtonSegment<Region>(
                    value: Region.global,
                    label: Text('Global US'),
                    icon: Icon(Icons.public, size: 16),
                  ),
                ],
                selected: {currentRegion},
                onSelectionChanged: (Set<Region> newSelection) {
                  ref.read(regionProvider.notifier).setRegion(newSelection.first);
                },
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  backgroundColor: MaterialStateProperty.resolveWith<Color?>(
                    (states) {
                      if (states.contains(MaterialState.selected)) {
                        return AppColors.accent.withOpacity(0.18);
                      }
                      return AppColors.surface;
                    },
                  ),
                  foregroundColor: MaterialStateProperty.resolveWith<Color?>(
                    (states) {
                      if (states.contains(MaterialState.selected)) {
                        return AppColors.accent;
                      }
                      return AppColors.textSecondary;
                    },
                  ),
                  side: MaterialStateProperty.all(
                    const BorderSide(color: AppColors.border, width: 1),
                  ),
                ),
              ),
            ),
          ),

          // Sector Snapshots List with Pull-to-Refresh
          Expanded(
            child: RefreshIndicator(
              color: AppColors.accent,
              backgroundColor: AppColors.surface,
              onRefresh: () async {
                ref.invalidate(sectorSnapshotsProvider(currentRegion));
                await ref.read(sectorSnapshotsProvider(currentRegion).future);
              },
              child: snapshotsAsync.when(
                data: (snapshots) {
                  if (snapshots.isEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(height: MediaQuery.of(context).size.height * 0.25),
                        Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.bar_chart_outlined,
                                size: 48,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No Sector Data Available',
                                style: AppTypography.titleMedium.copyWith(color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Pull down or tap refresh to query Supabase.',
                                style: AppTypography.bodySmall.copyWith(color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }

                  // Order sectors consistently: Gold, Oil, Energy, Pharma, AI
                  final sectorOrder = [
                    Sector.gold,
                    Sector.oil,
                    Sector.energy,
                    Sector.pharma,
                    Sector.ai,
                  ];

                  final sorted = [...snapshots]..sort((a, b) {
                      final idxA = sectorOrder.indexOf(a.sectorEnum);
                      final idxB = sectorOrder.indexOf(b.sectorEnum);
                      return (idxA != -1 ? idxA : 99).compareTo(idxB != -1 ? idxB : 99);
                    });

                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: sorted.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = sorted[index];
                      return SectorCard(
                        snapshot: item,
                        region: currentRegion,
                      );
                    },
                  );
                },
                loading: () => const DashboardShimmer(),
                error: (error, _) => ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              size: 44,
                              color: AppColors.structuralDecline,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Failed to Load Market Pulse',
                              style: AppTypography.titleMedium.copyWith(color: AppColors.textPrimary),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              error.toString(),
                              textAlign: TextAlign.center,
                              style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: () => ref.invalidate(sectorSnapshotsProvider(currentRegion)),
                              icon: const Icon(Icons.refresh, size: 16),
                              label: const Text('Retry Connection'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.accent,
                                foregroundColor: AppColors.background,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
