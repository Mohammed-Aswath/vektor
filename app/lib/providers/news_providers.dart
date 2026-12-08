import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';
import 'package:vektor_intel/data/models/news_article.dart';
import 'package:vektor_intel/data/repositories/news_repository.dart';
import 'package:vektor_intel/providers/supabase_provider.dart';

/// Provides the NewsRepository instance.
final newsRepositoryProvider = Provider<NewsRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return NewsRepository(client);
});

/// Fetches news articles with optional sector and region filters, falling back to cache.
final newsArticlesProvider = FutureProvider.family<List<NewsArticle>, (Sector?, Region?)>(
  (ref, params) async {
    final (sector, region) = params;
    final repository = ref.watch(newsRepositoryProvider);
    final cacheService = ref.watch(cacheServiceProvider);

    try {
      final liveData = await repository.getNewsArticles(
        sector: sector,
        region: region,
      );
      if (liveData.isNotEmpty) {
        if (sector == null && region == null) {
          await cacheService.saveNews(liveData);
        }
        return liveData;
      }
    } catch (_) {
      final cached = cacheService.getNews(sector: sector, region: region);
      if (cached.isNotEmpty) return cached;
      rethrow;
    }

    final cached = cacheService.getNews(sector: sector, region: region);
    return cached;
  },
);
