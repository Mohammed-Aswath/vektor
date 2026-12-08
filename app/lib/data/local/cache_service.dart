import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';
import 'package:vektor_intel/data/models/macro_indicator.dart';
import 'package:vektor_intel/data/models/news_article.dart';
import 'package:vektor_intel/data/models/price_point.dart';
import 'package:vektor_intel/data/models/sector_snapshot.dart';

/// Hive CE offline cache service with corruption recovery.
class CacheService {
  static const String boxSnapshotsIndia = 'snapshots_india';
  static const String boxSnapshotsGlobal = 'snapshots_global';
  static const String boxPriceHistory = 'price_cache';
  static const String boxNews = 'news_cache';
  static const String boxMacro = 'macro_cache';
  static const String boxPreferences = 'preferences';

  static const String keyLatest = 'latest';
  static const String keyPrefRegion = 'selected_region';
  static const String keyLastRefresh = 'last_refresh_timestamp';

  final Box _indiaBox;
  final Box _globalBox;
  final Box _priceBox;
  final Box _newsBox;
  final Box _macroBox;
  final Box _prefsBox;

  CacheService._({
    required Box indiaBox,
    required Box globalBox,
    required Box priceBox,
    required Box newsBox,
    required Box macroBox,
    required Box prefsBox,
  })  : _indiaBox = indiaBox,
        _globalBox = globalBox,
        _priceBox = priceBox,
        _newsBox = newsBox,
        _macroBox = macroBox,
        _prefsBox = prefsBox;

  /// Initializes all Hive CE boxes with automatic corruption recovery.
  static Future<CacheService> init() async {
    final indiaBox = await _openSafeBox(boxSnapshotsIndia);
    final globalBox = await _openSafeBox(boxSnapshotsGlobal);
    final priceBox = await _openSafeBox(boxPriceHistory);
    final newsBox = await _openSafeBox(boxNews);
    final macroBox = await _openSafeBox(boxMacro);
    final prefsBox = await _openSafeBox(boxPreferences);

    return CacheService._(
      indiaBox: indiaBox,
      globalBox: globalBox,
      priceBox: priceBox,
      newsBox: newsBox,
      macroBox: macroBox,
      prefsBox: prefsBox,
    );
  }

  static Future<Box> _openSafeBox(String name) async {
    try {
      return await Hive.openBox(name);
    } catch (e) {
      debugPrint('Corruption or error opening Hive box [$name]: $e. Recreating box...');
      try {
        await Hive.deleteBoxFromDisk(name);
      } catch (_) {}
      return await Hive.openBox(name);
    }
  }

  // ---------------------------------------------------------------------------
  // Snapshots Cache
  // ---------------------------------------------------------------------------

  Future<void> saveSnapshots(Region region, List<SectorSnapshot> snapshots) async {
    final box = region == Region.india ? _indiaBox : _globalBox;
    final jsonList = snapshots.map((s) => s.toJson()).toList();
    await box.put(keyLatest, jsonEncode(jsonList));
    await saveLastRefreshTime(DateTime.now());
  }

  List<SectorSnapshot> getSnapshots(Region region) {
    final box = region == Region.india ? _indiaBox : _globalBox;
    final raw = box.get(keyLatest);
    if (raw == null || raw is! String) return [];

    try {
      final List<dynamic> decoded = jsonDecode(raw);
      return decoded
          .map((item) => SectorSnapshot.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (e) {
      debugPrint('Error decoding cached snapshots for $region: $e');
      return [];
    }
  }

  // ---------------------------------------------------------------------------
  // Price History Cache
  // ---------------------------------------------------------------------------

  String _priceKey(Sector sector, Region region) => '${sector.id}_${region.id}';

  Future<void> savePriceHistory(
    Sector sector,
    Region region,
    List<PricePoint> points,
  ) async {
    final jsonList = points.map((p) => p.toJson()).toList();
    await _priceBox.put(_priceKey(sector, region), jsonEncode(jsonList));
  }

  List<PricePoint> getPriceHistory(Sector sector, Region region) {
    final raw = _priceBox.get(_priceKey(sector, region));
    if (raw == null || raw is! String) return [];

    try {
      final List<dynamic> decoded = jsonDecode(raw);
      return decoded
          .map((item) => PricePoint.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (e) {
      debugPrint('Error decoding cached price points: $e');
      return [];
    }
  }

  // ---------------------------------------------------------------------------
  // News Articles Cache
  // ---------------------------------------------------------------------------

  Future<void> saveNews(List<NewsArticle> articles) async {
    final jsonList = articles.map((a) => a.toJson()).toList();
    await _newsBox.put(keyLatest, jsonEncode(jsonList));
  }

  List<NewsArticle> getNews({Sector? sector, Region? region}) {
    final raw = _newsBox.get(keyLatest);
    if (raw == null || raw is! String) return [];

    try {
      final List<dynamic> decoded = jsonDecode(raw);
      var articles = decoded
          .map((item) => NewsArticle.fromJson(Map<String, dynamic>.from(item)))
          .toList();

      if (sector != null) {
        articles = articles.where((a) => a.sector.toLowerCase() == sector.id).toList();
      }
      if (region != null) {
        articles = articles.where((a) => a.region.toLowerCase() == region.id).toList();
      }
      return articles;
    } catch (e) {
      debugPrint('Error decoding cached news: $e');
      return [];
    }
  }

  // ---------------------------------------------------------------------------
  // Macro Indicators Cache
  // ---------------------------------------------------------------------------

  Future<void> saveMacroIndicators(List<MacroIndicator> indicators) async {
    final jsonList = indicators.map((m) => m.toJson()).toList();
    await _macroBox.put(keyLatest, jsonEncode(jsonList));
  }

  List<MacroIndicator> getMacroIndicators() {
    final raw = _macroBox.get(keyLatest);
    if (raw == null || raw is! String) return [];

    try {
      final List<dynamic> decoded = jsonDecode(raw);
      return decoded
          .map((item) => MacroIndicator.fromJson(Map<String, dynamic>.from(item)))
          .toList();
    } catch (e) {
      debugPrint('Error decoding cached macro indicators: $e');
      return [];
    }
  }

  // ---------------------------------------------------------------------------
  // User Preferences
  // ---------------------------------------------------------------------------

  Future<void> saveSelectedRegion(Region region) async {
    await _prefsBox.put(keyPrefRegion, region.id);
  }

  Region getSelectedRegion() {
    final val = _prefsBox.get(keyPrefRegion);
    if (val is String) {
      return Region.fromId(val);
    }
    return Region.india; // Default region
  }

  Future<void> saveLastRefreshTime(DateTime dt) async {
    await _prefsBox.put(keyLastRefresh, dt.toIso8601String());
  }

  DateTime? getLastRefreshTime() {
    final val = _prefsBox.get(keyLastRefresh);
    if (val is String) {
      return DateTime.tryParse(val);
    }
    return null;
  }

  /// Clears all cached market snapshots, price bars, news, and indicators from disk.
  Future<void> clearAll() async {
    await _indiaBox.clear();
    await _globalBox.clear();
    await _priceBox.clear();
    await _newsBox.clear();
    await _macroBox.clear();
  }
}
