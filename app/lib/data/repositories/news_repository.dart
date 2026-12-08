import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vektor_intel/core/constants/api_constants.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';
import 'package:vektor_intel/data/models/news_article.dart';

/// Repository for querying curated news articles with sentiment from Supabase.
class NewsRepository {
  final SupabaseClient _client;

  NewsRepository(this._client);

  /// Fetches news articles with optional sector and region filters.
  Future<List<NewsArticle>> getNewsArticles({
    Sector? sector,
    Region? region,
    int limit = 50,
  }) async {
    var query = _client.from(ApiConstants.newsArticlesTable).select();

    if (sector != null) {
      query = query.eq('sector', sector.id);
    }
    if (region != null) {
      query = query.eq('region', region.id);
    }

    final response = await query.order('published_date', ascending: false).limit(limit);

    return (response as List<dynamic>)
        .map((json) => NewsArticle.fromJson(Map<String, dynamic>.from(json)))
        .toList();
  }
}
