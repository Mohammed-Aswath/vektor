import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vektor_intel/app.dart';
import 'package:vektor_intel/core/constants/api_constants.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';
import 'package:vektor_intel/core/router/app_router.dart';
import 'package:vektor_intel/core/theme/app_colors.dart';
import 'package:vektor_intel/data/local/cache_service.dart';
import 'package:vektor_intel/data/models/sector_snapshot.dart';
import 'package:vektor_intel/data/repositories/news_repository.dart';
import 'package:vektor_intel/data/repositories/price_history_repository.dart';
import 'package:vektor_intel/data/repositories/sector_repository.dart';
import 'package:vektor_intel/providers/supabase_provider.dart';

// Enables real network requests in Flutter test environment
class TestHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback = (cert, host, port) => true;
  }
}

void main() {
  late Directory tempDir;
  late CacheService testCacheService;
  late SupabaseClient supabaseClient;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = TestHttpOverrides();

    // 1. Initialize temporary Hive CE environment for unit testing
    tempDir = Directory.systemTemp.createTempSync('vektor_hive_test_');
    Hive.init(tempDir.path);
    testCacheService = await CacheService.init();

    // 2. Direct SupabaseClient connecting to live backend (read-only anon key)
    supabaseClient = SupabaseClient(
      ApiConstants.supabaseUrl,
      ApiConstants.supabaseAnonKey,
    );
  });

  tearDownAll(() async {
    try {
      await Hive.close();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    } catch (_) {}
  });

  group('Phase 5 Live Database & Repository Integration Tests', () {
    test('Live Supabase query returns 5 India and 5 Global snapshots with valid metadata', () async {
      final repo = SectorRepository(supabaseClient);

      // India snapshots
      final indiaSnapshots = await repo.getLatestSnapshots(Region.india);
      expect(indiaSnapshots.length, equals(5), reason: 'Must return exactly 5 Indian sector snapshots');

      // Global snapshots
      final globalSnapshots = await repo.getLatestSnapshots(Region.global);
      expect(globalSnapshots.length, equals(5), reason: 'Must return exactly 5 Global sector snapshots');

      // Verify India sample (Gold)
      final goldIndia = indiaSnapshots.firstWhere((s) => s.sector == 'gold');
      expect(goldIndia.benchmarkTicker, equals('GOLDBEES.NS'));
      expect(goldIndia.scoreTotal, isNotNull);
      expect(goldIndia.hypeState, isNotNull);
      expect(goldIndia.goldInrPerGram, isNotNull);
      debugPrint('\n[VERIFIED LIVE] India Gold Snapshot:');
      debugPrint('  Ticker: ${goldIndia.benchmarkTicker}, Date: ${goldIndia.snapshotDate}');
      debugPrint('  Score: ${goldIndia.scoreTotal}, Hype: ${goldIndia.hypeState}');
      debugPrint('  Gold INR/gram: ₹${goldIndia.goldInrPerGram}');
      debugPrint('  LLM Summary: ${goldIndia.llmSummary}');

      // Verify Global sample (AI)
      final aiGlobal = globalSnapshots.firstWhere((s) => s.sector == 'ai');
      expect(aiGlobal.benchmarkTicker, equals('SMH'));
      expect(aiGlobal.scoreTotal, isNotNull);
      expect(aiGlobal.hypeState, isNotNull);
      debugPrint('\n[VERIFIED LIVE] Global AI Snapshot:');
      debugPrint('  Ticker: ${aiGlobal.benchmarkTicker}, Date: ${aiGlobal.snapshotDate}');
      debugPrint('  Score: ${aiGlobal.scoreTotal}, Hype: ${aiGlobal.hypeState}');
      debugPrint('  LLM Summary: ${aiGlobal.llmSummary}');
    });

    test('Live PriceHistoryRepository returns sorted PricePoint bars with technical overlays', () async {
      final repo = PriceHistoryRepository(supabaseClient);

      final points = await repo.getPriceHistory(
        sector: Sector.gold,
        region: Region.india,
        period: ChartPeriod.y1,
      );

      expect(points.length, greaterThanOrEqualTo(200), reason: '1Y period must return at least 200 trading days');

      // Verify ascending order
      for (int i = 0; i < points.length - 1; i++) {
        expect(
          points[i].tradeDate.isBefore(points[i + 1].tradeDate) ||
              points[i].tradeDate.isAtSameMomentAs(points[i + 1].tradeDate),
          isTrue,
        );
      }

      // Verify technical indicators on recent bars
      final latest = points.last;
      expect(latest.close, greaterThan(0.0));
      expect(latest.sma50, isNotNull);
      expect(latest.sma200, isNotNull);
      expect(latest.rsi14, isNotNull);
      debugPrint('\n[VERIFIED LIVE] Price History Bar for ${latest.ticker} (${latest.tradeDate}):');
      debugPrint('  Close: ${latest.close}, SMA50: ${latest.sma50}, SMA200: ${latest.sma200}, RSI14: ${latest.rsi14}');
    });

    test('Live NewsRepository returns curated NewsArticle records', () async {
      final repo = NewsRepository(supabaseClient);
      final articles = await repo.getNewsArticles(limit: 10);

      expect(articles.isNotEmpty, isTrue);
      final first = articles.first;
      expect(first.title.isNotEmpty, isTrue);
      expect(first.url.isNotEmpty, isTrue);
      expect(first.sentiment, isNotNull);
      debugPrint('\n[VERIFIED LIVE] Sample News Article:');
      debugPrint('  Title: ${first.title}');
      debugPrint('  Source: ${first.sourceName}, Sentiment: ${first.sentiment}');
    });
  });

  group('Phase 5 CacheService Offline & Persistence Tests', () {
    test('CacheService writes and reads snapshots and selected region preference', () async {
      final sampleSnapshot = SectorSnapshot(
        sector: 'gold',
        region: 'india',
        snapshotDate: DateTime(2026, 11, 27),
        benchmarkTicker: 'GOLDBEES.NS',
        priceClose: 103.78,
        priceChangePct: 2.79,
        scoreTotal: 41.67,
        scoreFundamental: 50.0,
        scoreTechnical: 14.97,
        scoreMacroSentiment: 57.25,
        hypeState: 'temporary_setback',
        substanceScore: 50.55,
        sectorSpecificJson: {'gold_inr_per_gram': 11973.25},
      );

      // Save snapshots
      await testCacheService.saveSnapshots(Region.india, [sampleSnapshot]);

      // Read back
      final cached = testCacheService.getSnapshots(Region.india);
      expect(cached.length, equals(1));
      expect(cached.first.sector, equals('gold'));
      expect(cached.first.priceClose, equals(103.78));
      expect(cached.first.goldInrPerGram, equals(11973.25));

      // Test Region preference persistence
      await testCacheService.saveSelectedRegion(Region.global);
      expect(testCacheService.getSelectedRegion(), equals(Region.global));

      await testCacheService.saveSelectedRegion(Region.india);
      expect(testCacheService.getSelectedRegion(), equals(Region.india));
    });
  });

  group('Phase 5 Navigation & Dark Fintech Theme Widget Tests', () {
    testWidgets('appRouter resolves all routes with dark theme applied', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            cacheServiceProvider.overrideWithValue(testCacheService),
          ],
          child: const VektorApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Initial Route: Dashboard (/)
      expect(find.text('Vektor'), findsOneWidget);
      expect(find.byType(BottomNavigationBar), findsOneWidget);

      // Verify Dark Theme background
      final theme = Theme.of(tester.element(find.byType(Scaffold).first));
      expect(theme.scaffoldBackgroundColor, equals(AppColors.background));

      // 2. Navigate to Sector Detail (/sector/gold)
      appRouter.go('/sector/gold');
      await tester.pumpAndSettle();
      expect(find.text('Gold Intelligence'), findsOneWidget);

      // 3. Navigate to Catalysts News Feed (/news)
      appRouter.go('/news');
      await tester.pumpAndSettle();
      expect(find.text('Catalysts & Feed'), findsOneWidget);

      // 4. Navigate to Education & About (/about)
      appRouter.go('/about');
      await tester.pumpAndSettle();
      expect(find.text('Education & Methodology'), findsOneWidget);
    });
  });
}
