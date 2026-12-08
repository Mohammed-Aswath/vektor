import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';
import 'package:vektor_intel/providers/supabase_provider.dart';

/// Manages currently selected market region (India vs Global) with Hive CE persistence.
final selectedRegionProvider = StateNotifierProvider<RegionNotifier, Region>((ref) {
  final cacheService = ref.watch(cacheServiceProvider);
  return RegionNotifier(cacheService);
});

/// Alias matching Section 7.3 specification.
final regionProvider = selectedRegionProvider;

class RegionNotifier extends StateNotifier<Region> {
  final dynamic _cacheService;

  RegionNotifier(this._cacheService) : super(_cacheService.getSelectedRegion());

  Future<void> setRegion(Region region) async {
    if (state == region) return;
    state = region;
    await _cacheService.saveSelectedRegion(region);
  }

  void toggleRegion() {
    final next = state == Region.india ? Region.global : Region.india;
    setRegion(next);
  }
}
