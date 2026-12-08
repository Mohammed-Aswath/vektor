import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';
import 'package:vektor_intel/data/models/price_point.dart';
import 'package:vektor_intel/data/repositories/price_history_repository.dart';
import 'package:vektor_intel/providers/supabase_provider.dart';

/// Provides the PriceHistoryRepository instance.
final priceHistoryRepositoryProvider = Provider<PriceHistoryRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return PriceHistoryRepository(client);
});

/// Fetches historical price bars for a sector and region, falling back to cache on failure.
final priceHistoryProvider = FutureProvider.family<List<PricePoint>, (Sector, Region, ChartPeriod)>(
  (ref, params) async {
    final (sector, region, period) = params;
    final repository = ref.watch(priceHistoryRepositoryProvider);
    final cacheService = ref.watch(cacheServiceProvider);

    try {
      final liveData = await repository.getPriceHistory(
        sector: sector,
        region: region,
        period: period,
      );
      if (liveData.isNotEmpty) {
        await cacheService.savePriceHistory(sector, region, liveData);
        return liveData;
      }
    } catch (_) {
      final cached = cacheService.getPriceHistory(sector, region);
      if (cached.isNotEmpty) return cached;
      rethrow;
    }

    final cached = cacheService.getPriceHistory(sector, region);
    return cached;
  },
);
