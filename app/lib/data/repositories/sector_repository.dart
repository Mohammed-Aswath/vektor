import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vektor_intel/core/constants/api_constants.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';
import 'package:vektor_intel/data/models/macro_indicator.dart';
import 'package:vektor_intel/data/models/sector_snapshot.dart';

/// Repository for querying sector snapshots and macro time-series from Supabase.
class SectorRepository {
  final SupabaseClient _client;

  SectorRepository(this._client);

  /// Fetches the latest snapshot for all 5 sectors in a given region.
  Future<List<SectorSnapshot>> getLatestSnapshots(Region region) async {
    final response = await _client
        .from(ApiConstants.latestSnapshotsView)
        .select()
        .eq('region', region.id)
        .order('sector', ascending: true);

    return (response as List<dynamic>)
        .map((json) => SectorSnapshot.fromJson(Map<String, dynamic>.from(json)))
        .toList();
  }

  /// Fetches global macroeconomic indicators.
  Future<List<MacroIndicator>> getMacroIndicators({int limit = 20}) async {
    final response = await _client
        .from(ApiConstants.macroIndicatorsTable)
        .select()
        .order('observation_date', ascending: false)
        .limit(limit);

    return (response as List<dynamic>)
        .map((json) => MacroIndicator.fromJson(Map<String, dynamic>.from(json)))
        .toList();
  }
}
