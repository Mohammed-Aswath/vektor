import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';
import 'package:vektor_intel/core/theme/app_colors.dart';
import 'package:vektor_intel/core/theme/app_typography.dart';
import 'package:vektor_intel/core/utils/formatters.dart';
import 'package:vektor_intel/core/utils/url_launcher_helper.dart';
import 'package:vektor_intel/data/models/news_article.dart';
import 'package:vektor_intel/providers/news_providers.dart';

/// News & catalyst stream for the specific sector and region.
class SectorNewsList extends ConsumerWidget {
  final Sector sector;
  final Region region;

  const SectorNewsList({
    super.key,
    required this.sector,
    required this.region,
  });

  Future<void> _launchArticle(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open article link.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final newsAsync = ref.watch(newsArticlesProvider((sector, region)));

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
                  'RECENT CATALYSTS & HEADLINES',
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
              const Icon(Icons.open_in_new, size: 14, color: AppColors.textMuted),
            ],
          ),
          const SizedBox(height: 12),

          newsAsync.when(
            data: (articles) {
              if (articles.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                    child: Text(
                      'No recent news articles logged for this sector.',
                      style: AppTypography.caption.copyWith(color: AppColors.textMuted),
                    ),
                  ),
                );
              }

              // Show up to 5 latest articles
              final displayList = articles.take(5).toList();

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: displayList.length,
                separatorBuilder: (_, __) => const Divider(color: AppColors.divider, height: 16),
                itemBuilder: (context, index) {
                  final article = displayList[index];
                  return _buildArticleTile(context, article);
                },
              );
            },
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent),
              ),
            ),
            error: (err, _) => Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                'Failed to load catalysts: $err',
                style: AppTypography.caption.copyWith(color: AppColors.textMuted),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArticleTile(BuildContext context, NewsArticle article) {
    final sentiment = article.sentimentScore;
    final sentimentColor = AppColors.getChangeColor(sentiment);

    return InkWell(
      onTap: () => _launchArticle(context, article.url),
      onTap: () => UrlLauncherHelper.openArticleUrl(context, article.url),
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    article.headline,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: sentimentColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    sentiment != null
                        ? '${sentiment > 0 ? "+" : ""}${sentiment.toStringAsFixed(2)}'
                        : '0.00',
                    style: AppTypography.monoBadge.copyWith(
                      color: sentimentColor,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  article.source,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w600,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '•',
                  style: AppTypography.caption.copyWith(color: AppColors.textMuted),
                ),
                const SizedBox(width: 6),
                Text(
                  Formatters.formatRelativeDate(article.publishedAt),
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
