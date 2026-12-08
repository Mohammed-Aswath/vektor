import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';
import 'package:vektor_intel/core/theme/app_colors.dart';
import 'package:vektor_intel/core/theme/app_typography.dart';
import 'package:vektor_intel/features/news_feed/widgets/news_tile.dart';
import 'package:vektor_intel/providers/news_providers.dart';

/// News & Catalyst Feed screen allowing filtering by sector and market region.
class NewsFeedScreen extends ConsumerStatefulWidget {
  const NewsFeedScreen({super.key});

  @override
  ConsumerState<NewsFeedScreen> createState() => _NewsFeedScreenState();
}

class _NewsFeedScreenState extends ConsumerState<NewsFeedScreen> {
  Sector? _selectedSector; // null represents "All"
  Region? _selectedRegion; // null represents "Both"

  @override
  Widget build(BuildContext context) {
    final newsAsync = ref.watch(newsArticlesProvider((_selectedSector, _selectedRegion)));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Catalysts & Feed'),
        actions: [
          IconButton(
            tooltip: 'Refresh Feed',
            icon: const Icon(Icons.refresh_rounded, size: 20),
            onPressed: () {
              ref.invalidate(newsArticlesProvider((_selectedSector, _selectedRegion)));
            },
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filter Section
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            decoration: const BoxDecoration(
              color: AppColors.background,
              border: Border(bottom: BorderSide(color: AppColors.border, width: 1)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Region Filter Chips (Both, India, Global)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildRegionChip(null, 'Both Regions'),
                      const SizedBox(width: 8),
                      _buildRegionChip(Region.india, 'India (NSE)'),
                      const SizedBox(width: 8),
                      _buildRegionChip(Region.global, 'Global (US)'),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // Sector Filter Chips (All, Gold, Oil, Energy, Pharma, AI)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildSectorChip(null, 'All Sectors'),
                      ...Sector.values.map((s) => Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: _buildSectorChip(s, s.label),
                          )),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // News Article Stream
          Expanded(
            child: RefreshIndicator(
              color: AppColors.accent,
              backgroundColor: AppColors.surface,
              onRefresh: () async {
                ref.invalidate(newsArticlesProvider((_selectedSector, _selectedRegion)));
                await ref.read(newsArticlesProvider((_selectedSector, _selectedRegion)).future);
              },
              child: newsAsync.when(
                data: (articles) {
                  if (articles.isEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(height: MediaQuery.of(context).size.height * 0.25),
                        Center(
                          child: Column(
                            children: [
                              const Icon(
                                Icons.newspaper_outlined,
                                size: 48,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No Articles Matching Filters',
                                style: AppTypography.titleMedium.copyWith(color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Try clearing your sector or region filter.',
                                style: AppTypography.caption.copyWith(color: AppColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    itemCount: articles.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      return NewsTile(article: articles[index]);
                    },
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(color: AppColors.accent),
                ),
                error: (err, _) => ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            const Icon(Icons.error_outline, size: 44, color: AppColors.structuralDecline),
                            const SizedBox(height: 12),
                            Text(
                              'Failed to load articles',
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
                              onPressed: () => ref.invalidate(
                                newsArticlesProvider((_selectedSector, _selectedRegion)),
                              ),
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
          ),
        ],
      ),
    );
  }

  Widget _buildRegionChip(Region? region, String label) {
    final isSelected = _selectedRegion == region;

    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) {
        setState(() => _selectedRegion = region);
      },
      selectedColor: AppColors.accent.withOpacity(0.18),
      backgroundColor: AppColors.card,
      labelStyle: AppTypography.caption.copyWith(
        color: isSelected ? AppColors.accent : AppColors.textSecondary,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
      ),
      side: BorderSide(
        color: isSelected ? AppColors.accent : AppColors.border,
        width: 1,
      ),
      visualDensity: VisualDensity.compact,
    );
  }

  Widget _buildSectorChip(Sector? sector, String label) {
    final isSelected = _selectedSector == sector;

    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) {
        setState(() => _selectedSector = sector);
      },
      selectedColor: AppColors.accent.withOpacity(0.18),
      backgroundColor: AppColors.card,
      labelStyle: AppTypography.caption.copyWith(
        color: isSelected ? AppColors.accent : AppColors.textSecondary,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
      ),
      side: BorderSide(
        color: isSelected ? AppColors.accent : AppColors.border,
        width: 1,
      ),
      visualDensity: VisualDensity.compact,
    );
  }
}
