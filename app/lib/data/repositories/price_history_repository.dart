import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vektor_intel/core/constants/api_constants.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';
import 'package:vektor_intel/data/models/price_point.dart';

/// Repository for querying historical OHLCV & technical indicator bars from Supabase.
class PriceHistoryRepository {
  final SupabaseClient _client;

  PriceHistoryRepository(this._client);

  /// Fetches historical price bars filtered by sector, region, and lookback period.
  Future<List<PricePoint>> getPriceHistory({
    required Sector sector,
    required Region region,
    ChartPeriod period = ChartPeriod.y1,
  }) async {
    final cutoff = DateTime.now().subtract(Duration(days: period.days));
    final cutoffStr = cutoff.toIso8601String().split('T')[0];

    final response = await _client
        .from(ApiConstants.priceHistoryTable)
        .select()
        .eq('sector', sector.id)
        .eq('region', region.id)
        .gte('trade_date', cutoffStr)
        .order('trade_date', ascending: true);

    return (response as List<dynamic>)
        .map((json) => PricePoint.fromJson(Map<String, dynamic>.from(json)))
        .toList();
  }
}
