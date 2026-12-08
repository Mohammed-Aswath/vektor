import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';
import 'package:vektor_intel/core/theme/app_colors.dart';
import 'package:vektor_intel/core/theme/app_typography.dart';
import 'package:vektor_intel/features/dashboard/widgets/hype_pill.dart';
import 'package:vektor_intel/features/education/metric_tooltip.dart';
import 'package:vektor_intel/providers/news_providers.dart';
import 'package:vektor_intel/providers/price_history_providers.dart';
import 'package:vektor_intel/providers/sector_providers.dart';
import 'package:vektor_intel/providers/supabase_provider.dart';

/// Education & System Information screen displaying financial glossary, scoring breakdown, and cache controls.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cacheService = ref.watch(cacheServiceProvider);
    final lastRefresh = cacheService.getLastRefreshTime();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Education & Methodology'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          // 1. App Introduction Card
          _buildAppHeaderCard(),
          const SizedBox(height: 14),

          // 2. Scoring Methodology Card (40/30/30)
          _buildScoringMethodologyCard(),
          const SizedBox(height: 14),

          // 3. Substance vs. Hype Decision Matrix
          _buildDecisionMatrixCard(),
          const SizedBox(height: 14),

          // 4. Interactive Glossary
          _buildGlossarySection(context),
          const SizedBox(height: 14),

          // 5. System Status & Cache Controls
          _buildSystemCard(context, ref, lastRefresh),
        ],
      ),
    );
  }

  Widget _buildAppHeaderCard() {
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
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SvgPicture.asset(
                  'assets/icons/vektor.svg',
                  width: 36,
                  height: 36,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Vektor',
                      style: AppTypography.titleMedium.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Quantitative Sector R&D & Regime Classification',
                      style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Vektor synthesizes multi-asset market data, quantitative fundamental health, institutional technical momentum, and NLP headline sentiment across 5 core sectors (Gold, Oil, Energy, Pharma, AI) in both India (NSE) and Global (US) markets.',
            style: AppTypography.bodySmall.copyWith(color: AppColors.textPrimary, height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _buildScoringMethodologyCard() {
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
          Text(
            'COMPOSITE SCORING FORMULA',
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textSecondary,
              letterSpacing: 1.0,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border, width: 0.8),
            ),
            child: Text(
              'SectorScore = 0.40 × S_fundamental + 0.30 × S_technical + 0.30 × S_macro_sentiment',
              style: AppTypography.codeSnippet.copyWith(
                color: AppColors.accent,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 12),
          _buildPillarBullet('40% Fundamentals', 'P/E multiple expansion vs. 1-year median, debt solvency, and capital structure.'),
          const SizedBox(height: 6),
          _buildPillarBullet('30% Technics', 'SMA-50/200 trend alignment, 14-day RSI momentum, and 20-day volume Z-scores.'),
          const SizedBox(height: 6),
          _buildPillarBullet('30% Macro & Sentiment', 'Federal Reserve / FRED yields, DXY dollar index, EIA inventories, and local financial news NLP.'),
        ],
      ),
    );
  }

  Widget _buildPillarBullet(String title, String desc) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 4, right: 8),
          child: Icon(Icons.circle, size: 6, color: AppColors.accent),
        ),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: AppTypography.caption.copyWith(color: AppColors.textSecondary, height: 1.35),
              children: [
                TextSpan(
                  text: '$title: ',
                  style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                ),
                TextSpan(text: desc),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDecisionMatrixCard() {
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
          Text(
            'SUBSTANCE VS. HYPE DECISION MATRIX',
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textSecondary,
              letterSpacing: 1.0,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Mutually exclusive regime classification comparing fundamental solvency health with price momentum direction:',
            style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          _buildMatrixRow(HypeState.trueValue, 'Price UP', 'Fund >= 50', 'Real economic value creation'),
          const SizedBox(height: 8),
          _buildMatrixRow(HypeState.hypeBubble, 'Price UP', 'Fund < 50', 'Speculative multiple froth'),
          const SizedBox(height: 8),
          _buildMatrixRow(HypeState.temporarySetback, 'Price DOWN', 'Fund >= 50', 'Transient market dip / buy zone'),
          const SizedBox(height: 8),
          _buildMatrixRow(HypeState.structuralDecline, 'Price DOWN', 'Fund < 50', 'Confirmed balance sheet decay'),
        ],
      ),
    );
  }

  Widget _buildMatrixRow(HypeState state, String price, String fund, String desc) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.getHypeStateColor(state).withOpacity(0.3), width: 0.8),
      ),
      child: Row(
        children: [
          Flexible(
            flex: 4,
            child: HypePill(state: state, showIcon: false),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$price • $fund',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.codeSnippet.copyWith(
                    color: AppColors.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  desc,
                  style: AppTypography.caption.copyWith(color: AppColors.textSecondary, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlossarySection(BuildContext context) {
    final keys = [
      'rsi',
      'sma_50',
      'sma_200',
      'dxy',
      'form_483',
      'substance_score',
      'pe_ratio',
      'de_ratio',
      'sentiment',
      'eia',
      'gold_inr',
      'us_10y',
    ];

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
                  'INTERACTIVE FINANCIAL GLOSSARY',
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
                '${keys.length} Definitions',
                style: AppTypography.caption.copyWith(color: AppColors.accent, fontSize: 10),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Tap any financial indicator below to open full mathematical definitions, institutional interpretations, and data sources:',
            style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: keys.map((key) {
              final entry = MetricGlossary.get(key);
              return ActionChip(
                backgroundColor: AppColors.card,
                side: const BorderSide(color: AppColors.border, width: 0.8),
                avatar: const Icon(Icons.info_outline, size: 14, color: AppColors.accent),
                label: Text(
                  entry.title.split('(').first.trim(),
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                onPressed: () => MetricTooltip.show(context, key),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSystemCard(BuildContext context, WidgetRef ref, DateTime? lastRefresh) {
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
          Text(
            'SYSTEM DIAGNOSTICS & STORAGE',
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.textSecondary,
              letterSpacing: 1.0,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          _buildInfoRow('Database Engine', 'Supabase PostgreSQL (RLS Enforced)'),
          const SizedBox(height: 6),
          _buildInfoRow('Offline Storage', 'Hive CE (Encrypted Local Key-Value)'),
          const SizedBox(height: 6),
          _buildInfoRow('LLM Engine', 'Gemini 3.8 Flash (Fallback: Groq Llama-3.1)'),
          const SizedBox(height: 6),
          _buildInfoRow(
            'Last Cached Refresh',
            lastRefresh != null ? DateFormat('yyyy-MM-dd HH:mm').format(lastRefresh) : 'Initial Bootstrap',
          ),
          const SizedBox(height: 16),

          // Clear Cache Button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.structuralDecline,
                side: const BorderSide(color: AppColors.structuralDecline, width: 1),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              icon: const Icon(Icons.delete_sweep_outlined, size: 18),
              label: const Text('Clear Local Offline Cache & Resync'),
              onPressed: () async {
                final cache = ref.read(cacheServiceProvider);
                await cache.clearAll();

                // Invalidate all providers
                for (final r in Region.values) {
                  ref.invalidate(sectorSnapshotsProvider(r));
                  for (final s in Sector.values) {
                    ref.invalidate(newsArticlesProvider((s, r)));
                    for (final p in ChartPeriod.values) {
                      ref.invalidate(priceHistoryProvider((s, r, p)));
                    }
                  }
                }
                ref.invalidate(newsArticlesProvider((null, null)));

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      backgroundColor: AppColors.surface,
                      content: Text(
                        'Offline cache cleared. Data will refresh from Supabase.',
                        style: TextStyle(color: AppColors.textPrimary),
                      ),
                    ),
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTypography.codeSnippet.copyWith(
              color: AppColors.textPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
