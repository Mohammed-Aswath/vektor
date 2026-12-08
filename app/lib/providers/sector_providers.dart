import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';
import 'package:vektor_intel/data/models/macro_indicator.dart';
import 'package:vektor_intel/data/models/sector_snapshot.dart';
import 'package:vektor_intel/data/repositories/sector_repository.dart';
import 'package:vektor_intel/providers/supabase_provider.dart';

/// Indicates whether data was loaded from offline cache due to a network error.
final isOfflineProvider = StateProvider<bool>((ref) => false);

/// Provides the SectorRepository instance.
final sectorRepositoryProvider = Provider<SectorRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return SectorRepository(client);
});

/// Fetches latest sector snapshots for a region, falling back to Hive CE on network failure.
final sectorSnapshotsProvider = FutureProvider.family<List<SectorSnapshot>, Region>((ref, region) async {
  final repository = ref.watch(sectorRepositoryProvider);
  final cacheService = ref.watch(cacheServiceProvider);

  try {
    final liveData = await repository.getLatestSnapshots(region);
    if (liveData.isNotEmpty) {
      await cacheService.saveSnapshots(region, liveData);
      ref.read(isOfflineProvider.notifier).state = false;
      return liveData;
    }
  } catch (e) {
    // Attempt fallback from local cache
    final cachedData = cacheService.getSnapshots(region);
    if (cachedData.isNotEmpty) {
      ref.read(isOfflineProvider.notifier).state = true;
      return cachedData;
    }
    rethrow;
  }

  // Fallback to cache if liveData was empty
  final cached = cacheService.getSnapshots(region);
  if (cached.isNotEmpty) {
    ref.read(isOfflineProvider.notifier).state = true;
    return cached;
  }
  return [];
});

/// Fetches single sector snapshot.
final sectorSnapshotDetailProvider = FutureProvider.family<SectorSnapshot?, (Sector, Region)>((ref, params) async {
  final (sector, region) = params;
  final snapshotsAsync = await ref.watch(sectorSnapshotsProvider(region).future);

  try {
    return snapshotsAsync.firstWhere(
      (s) => s.sector.toLowerCase() == sector.id.toLowerCase(),
    );
  } catch (_) {
    return null;
  }
});

/// Fetches global macroeconomic indicators.
final macroIndicatorsProvider = FutureProvider<List<MacroIndicator>>((ref) async {
  final repository = ref.watch(sectorRepositoryProvider);
  final cacheService = ref.watch(cacheServiceProvider);

  try {
    final live = await repository.getMacroIndicators();
    if (live.isNotEmpty) {
      await cacheService.saveMacroIndicators(live);
      return live;
    }
  } catch (_) {
    final cached = cacheService.getMacroIndicators();
    if (cached.isNotEmpty) return cached;
  }

  return cacheService.getMacroIndicators();
});
