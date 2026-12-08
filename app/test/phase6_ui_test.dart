import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:syncfusion_flutter_gauges/gauges.dart';
import 'package:vektor_intel/core/constants/sector_config.dart';
import 'package:vektor_intel/core/theme/app_colors.dart';
import 'package:vektor_intel/core/theme/app_theme.dart';
import 'package:vektor_intel/data/local/cache_service.dart';
import 'package:vektor_intel/data/models/news_article.dart';
import 'package:vektor_intel/data/models/price_point.dart';
import 'package:vektor_intel/data/models/sector_snapshot.dart';
import 'package:vektor_intel/features/dashboard/dashboard_screen.dart';
import 'package:vektor_intel/features/dashboard/widgets/sector_card.dart';
import 'package:vektor_intel/features/education/about_screen.dart';
import 'package:vektor_intel/features/news_feed/news_feed_screen.dart';
import 'package:vektor_intel/features/news_feed/widgets/news_tile.dart';
import 'package:vektor_intel/features/sector_detail/sector_detail_screen.dart';
import 'package:vektor_intel/features/sector_detail/widgets/comparison_block.dart';
import 'package:vektor_intel/features/sector_detail/widgets/metrics_grid.dart';
import 'package:vektor_intel/features/sector_detail/widgets/price_chart.dart';
import 'package:vektor_intel/features/sector_detail/widgets/score_gauge.dart';
import 'package:vektor_intel/features/sector_detail/widgets/sector_news_list.dart';
import 'package:vektor_intel/features/sector_detail/widgets/sub_score_bars.dart';
import 'package:vektor_intel/features/sector_detail/widgets/substance_hype_card.dart';
import 'package:vektor_intel/providers/news_providers.dart';
import 'package:vektor_intel/providers/price_history_providers.dart';
import 'package:vektor_intel/providers/sector_providers.dart';
import 'package:vektor_intel/providers/supabase_provider.dart';

void main() {
  late Directory tempDir;
  late CacheService testCacheService;

  final sampleDate = DateTime(2026, 11, 28);

  final mockIndiaSnapshots = [
    SectorSnapshot(
      id: 1,
      sector: 'gold',
      region: 'india',
      snapshotDate: sampleDate,
      benchmarkTicker: 'GOLDBEES.NS',
      priceClose: 82.45,
      priceChangePct: 1.25,
      scoreFundamental: 68.0,
      scoreTechnical: 72.0,
      scoreMacroSentiment: 65.0,
      scoreTotal: 68.3,
      substanceScore: 70.0,
      hypeState: 'true_value',
      sectorSpecificJson: {'gold_inr_per_gram': 8245.5, 'usd_inr': 84.5},
      llmSummary: 'Gold demand backed by strong festive volume and steady central bank accumulation.',
      llmHypeRationale: 'Substance confirmed by sustained import demand and currency tailwinds.',
      llmProvider: 'gemini-3.8-flash',
    ),
    SectorSnapshot(
      id: 2,
      sector: 'oil',
      region: 'india',
      snapshotDate: sampleDate,
      benchmarkTicker: 'BZ=F',
      priceClose: 6250.0,
      priceChangePct: -0.85,
      sma50: 71.25,
      sma200: 74.80,
      scoreFundamental: 55.0,
      scoreTechnical: 48.0,
      scoreMacroSentiment: 52.0,
      scoreTotal: 52.0,
      substanceScore: 54.0,
      hypeState: 'temporary_setback',
      sectorSpecificJson: {'brent_inr': 6250.0},
      llmSummary: 'Crude holds in range amid balanced domestic refinery intake.',
      llmProvider: 'gemini-3.8-flash',
    ),
    SectorSnapshot(
      id: 3,
      sector: 'energy',
      region: 'india',
      snapshotDate: sampleDate,
      benchmarkTicker: '^CNXENERGY',
      priceClose: 38240.0,
      priceChangePct: 0.45,
      scoreFundamental: 62.0,
      scoreTechnical: 58.0,
      scoreMacroSentiment: 60.0,
      scoreTotal: 60.2,
      substanceScore: 61.0,
      hypeState: 'true_value',
      llmSummary: 'Renewable and thermal dispatch continue expansion trend.',
      llmProvider: 'gemini-3.8-flash',
    ),
    SectorSnapshot(
      id: 4,
      sector: 'pharma',
      region: 'india',
      snapshotDate: sampleDate,
      benchmarkTicker: '^CNXPHARMA',
      priceClose: 21850.0,
      priceChangePct: -1.45,
      scoreFundamental: 44.0,
      scoreTechnical: 42.0,
      scoreMacroSentiment: 45.0,
      scoreTotal: 43.7,
      substanceScore: 42.0,
      hypeState: 'structural_decline',
      llmSummary: 'Regulatory compliance inspections present near-term margins pressure.',
      llmProvider: 'gemini-3.8-flash',
    ),
    SectorSnapshot(
      id: 5,
      sector: 'ai',
      region: 'india',
      snapshotDate: sampleDate,
      benchmarkTicker: '^CNXIT',
      priceClose: 42100.0,
      priceChangePct: 2.15,
      scoreFundamental: 48.0,
      scoreTechnical: 78.0,
      scoreMacroSentiment: 62.0,
      scoreTotal: 61.2,
      substanceScore: 49.0,
      hypeState: 'hype_bubble',
      llmSummary: 'Tech rally driven by cloud AI narrative despite moderated deal signings.',
      llmProvider: 'gemini-3.8-flash',
    ),
  ];

  final mockGlobalSnapshots = mockIndiaSnapshots.map((s) {
    return s.copyWith(
      region: 'global',
      priceClose: s.sector == 'gold' ? 2680.0 : 120.0,
      benchmarkTicker: s.sector == 'gold' ? 'GC=F' : 'SMH',
      sectorSpecificJson: {'dxy': 104.2, 'us_10y_yield': 4.35},
    );
  }).toList();

  final mockPricePoints = List.generate(20, (i) {
    return PricePoint(
      sector: 'gold',
      region: 'india',
      ticker: 'GOLDBEES.NS',
      tradeDate: DateTime(2026, 11, 1).add(Duration(days: i)),
      open: 100.0 + i,
      high: 105.0 + i,
      low: 99.0 + i,
      close: 102.0 + i,
      volume: 1500000 + i * 10000,
      sma50: 98.0 + (i * 0.5),
      sma200: 95.0 + (i * 0.2),
      rsi14: 55.0 + (i % 20),
    );
  });

  final mockArticles = [
    NewsArticle(
      id: 1,
      sector: 'pharma',
      region: 'india',
      publishedDate: DateTime.now().subtract(const Duration(hours: 3)),
      sourceName: 'Moneycontrol',
      title: 'Indian Pharma Major Clears US FDA Audit With Zero Observations',
      url: 'https://moneycontrol.com/news/business/pharma-audit-clean',
      sentiment: 0.65,
      summarySnippet: 'Successful inspection completed with no 483 citations issued.',
    ),
    NewsArticle(
      id: 2,
      sector: 'ai',
      region: 'global',
      publishedDate: DateTime.now().subtract(const Duration(hours: 5)),
      sourceName: 'Finnhub',
      title: 'Semiconductor Foundry Reports Record Quarter on Enterprise AI Demand',
      url: 'https://finnhub.io/news/semicon-record-ai',
      sentiment: 0.82,
      summarySnippet: 'Advanced packaging capacity booked through 2027.',
    ),
    NewsArticle(
      id: 3,
      sector: 'oil',
      region: 'india',
      publishedDate: DateTime.now().subtract(const Duration(hours: 8)),
      sourceName: 'Economic Times',
      title: 'Crude Stabilizes as Asian Refinery Run Rates Normalize',
      url: 'https://economictimes.indiatimes.com/oil-stable',
      sentiment: -0.10,
      summarySnippet: 'Benchmark Brent crude holds near \$74/bbl.',
    ),
  ];

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tempDir = Directory.systemTemp.createTempSync('vektor_phase6_test_');
    Hive.init(tempDir.path);
    testCacheService = await CacheService.init();
  });

  tearDownAll(() async {
    // No-op to avoid Windows lock during process exit
  });

  Widget createTestApp(Widget child, {Region initialRegion = Region.india}) {
    return ProviderScope(
      overrides: [
        cacheServiceProvider.overrideWithValue(testCacheService),
        sectorSnapshotsProvider.overrideWith((ref, region) async {
          return region == Region.india ? mockIndiaSnapshots : mockGlobalSnapshots;
        }),
        sectorSnapshotDetailProvider.overrideWith((ref, params) async {
          final (sector, region) = params;
          final list = region == Region.india ? mockIndiaSnapshots : mockGlobalSnapshots;
          return list.firstWhere((s) => s.sector == sector.id);
        }),
        priceHistoryProvider.overrideWith((ref, params) async {
          return mockPricePoints;
        }),
        newsArticlesProvider.overrideWith((ref, params) async {
          final (sec, reg) = params;
          return mockArticles.where((a) {
            final matchSec = sec == null || a.sector == sec.id;
            final matchReg = reg == null || a.region == reg.id;
            return matchSec && matchReg;
          }).toList();
        }),
      ],
      child: MaterialApp(
        theme: AppTheme.darkTheme,
        home: child,
      ),
    );
  }

  group('Phase 6 UI & Responsive Tests', () {
    testWidgets('Dashboard renders 5 sector cards and switches India/Global without overflow at 360x800', (tester) async {
      // Set compact Android mobile viewport (360x800)
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(createTestApp(const DashboardScreen()));
      await tester.pumpAndSettle();

      // Verify AppBar and Region switch
      expect(find.text('Vektor'), findsOneWidget);
      expect(find.text('India NSE'), findsOneWidget);
      expect(find.text('Global US'), findsOneWidget);

      // Verify sector cards rendered
      expect(find.byType(SectorCard), findsWidgets);
      expect(find.text('Gold'), findsOneWidget);
      expect(find.text('Crude Oil'), findsOneWidget);

      // Verify India Gold specific price formatting
      expect(find.text('₹8245.5/g'), findsOneWidget);

      // Scroll to reveal remaining sectors
      await tester.scrollUntilVisible(find.text('AI & Tech'), 100);
      expect(find.text('AI & Tech'), findsOneWidget);

      // Scroll back to top
      await tester.scrollUntilVisible(find.text('India NSE'), -100);
      await tester.pumpAndSettle();

      // Switch to Global region
      await tester.tap(find.text('Global US'));
      await tester.pumpAndSettle();

      // Verify Global snapshots rendered without overflow
      expect(find.byType(SectorCard), findsWidgets);
      expect(tester.takeException(), isNull, reason: 'Must not throw any layout overflow exception');
    });

    testWidgets('Sector Deep-Dive renders radial gauge, sub-scores, hype card, charts, and tooltip without overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(createTestApp(const SectorDetailScreen(sectorId: 'gold')));
      await tester.pumpAndSettle();

      // Verify AppBar
      expect(find.text('Gold Intelligence'), findsOneWidget);

      // Verify Gauge and Sub-Scores
      expect(find.byType(ScoreGauge), findsOneWidget);
      expect(find.byType(SubScoreBars), findsOneWidget);

      // Verify Substance vs Hype Card
      expect(find.byType(SubstanceHypeCard), findsOneWidget);
      expect(find.text('True Value'), findsWidgets);

      // Scroll to verify Price Chart
      await tester.scrollUntilVisible(
        find.byType(PriceChart),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.byType(PriceChart), findsOneWidget);

      // Scroll to verify ComparisonBlock, MetricsGrid, and SectorNewsList
      await tester.scrollUntilVisible(
        find.byType(ComparisonBlock),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.byType(ComparisonBlock), findsOneWidget);
      expect(
        find.descendant(of: find.byType(ComparisonBlock), matching: find.text('₹8245.5/g')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: find.byType(ComparisonBlock), matching: find.text('₹82.45')),
        findsNothing,
      );

      await tester.scrollUntilVisible(
        find.byType(MetricsGrid),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.byType(MetricsGrid), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byType(SectorNewsList),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.byType(SectorNewsList), findsOneWidget);

      // Scroll back up to tap the info icon on SubstanceHypeCard
      await tester.scrollUntilVisible(
        find.byIcon(Icons.info_outline).first,
        -150,
        scrollable: find.byType(Scrollable).first,
      );
      final infoIcon = find.byIcon(Icons.info_outline).first;
      await tester.tap(infoIcon);
      await tester.pumpAndSettle();

      // Verify modal sheet appears with glossary details
      expect(find.text('WHAT IT MEASURES'), findsOneWidget);
      expect(find.text('HOW TO INTERPRET'), findsOneWidget);

      // Close modal
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull, reason: 'Deep-dive screen must not overflow');
    });

    testWidgets('ScoreGauge aligns arc bands [0..45, 45..65, 65..100] with AppColors thresholds', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: ScoreGauge(score: 42.0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final radialGauge = tester.widget<SfRadialGauge>(find.byType(SfRadialGauge));
      final ranges = radialGauge.axes.first.ranges!;
      expect(ranges.length, equals(3));

      expect(ranges[0].startValue, equals(0));
      expect(ranges[0].endValue, equals(45));
      expect(ranges[0].color, equals(AppColors.scoreLow));

      expect(ranges[1].startValue, equals(45));
      expect(ranges[1].endValue, equals(65));
      expect(ranges[1].color, equals(AppColors.scoreNeutral));

      expect(ranges[2].startValue, equals(65));
      expect(ranges[2].endValue, equals(100));
      expect(ranges[2].color, equals(AppColors.scoreHigh));

      final scoreText = tester.widget<Text>(find.text('42.0'));
      expect(scoreText.style?.color, equals(AppColors.scoreLow));

      final statusText = tester.widget<Text>(find.text('BEARISH / VULNERABLE'));
      expect(statusText.style?.color, equals(AppColors.scoreLow));
    });

    testWidgets('India Oil formats BZ=F series and SMAs in USD while ComparisonBlock shows INR/bbl without overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(createTestApp(const SectorDetailScreen(sectorId: 'oil')));
      await tester.pumpAndSettle();

      // PriceChart for India Oil (BZ=F) must format Y-axis in USD ($), not INR (₹)
      await tester.scrollUntilVisible(
        find.byType(PriceChart),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: find.byType(PriceChart), matching: find.textContaining('\$')),
        findsWidgets,
      );
      expect(
        find.descendant(of: find.byType(PriceChart), matching: find.textContaining('₹')),
        findsNothing,
      );

      // ComparisonBlock displays India Oil in ₹/bbl and Temporary Setback pill without overflow
      await tester.scrollUntilVisible(
        find.byType(ComparisonBlock),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: find.byType(ComparisonBlock), matching: find.text('₹6250/bbl')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: find.byType(ComparisonBlock), matching: find.text('Temporary Setback')),
        findsWidgets,
      );

      // MetricsGrid displays BZ=F SMA-50 and SMA-200 in USD ($)
      await tester.scrollUntilVisible(
        find.byType(MetricsGrid),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: find.byType(MetricsGrid), matching: find.text('\$71.25')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: find.byType(MetricsGrid), matching: find.text('\$74.80')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: find.byType(MetricsGrid), matching: find.text('₹71.25')),
        findsNothing,
      );

      await tester.scrollUntilVisible(
        find.byType(SectorNewsList),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('ComparisonBlock renders Structural Decline pill at 360x800 without overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(createTestApp(const SectorDetailScreen(sectorId: 'pharma')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byType(ComparisonBlock),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: find.byType(ComparisonBlock), matching: find.text('Structural Decline')),
        findsWidgets,
      );

      await tester.scrollUntilVisible(
        find.byType(SectorNewsList),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('AboutScreen renders system diagnostics and long LLM Engine row at 360x800 without overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(createTestApp(const AboutScreen()));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('SYSTEM DIAGNOSTICS & STORAGE'), 150);
      expect(find.text('SYSTEM DIAGNOSTICS & STORAGE'), findsOneWidget);
      expect(find.text('Gemini 3.8 Flash (Fallback: Groq Llama-3.1)'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('News Feed filter chips filter articles properly', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(createTestApp(const NewsFeedScreen()));
      await tester.pumpAndSettle();

      // Initially shows all 3 mock articles
      expect(find.byType(NewsTile), findsNWidgets(3));

      // Filter by Pharma sector
      final pharmaChip = find.widgetWithText(ChoiceChip, 'Pharma');
      await tester.ensureVisible(pharmaChip);
      await tester.tap(pharmaChip);
      await tester.pumpAndSettle();

      // Only 1 pharma article should remain
      expect(find.byType(NewsTile), findsOneWidget);
      expect(find.text('Indian Pharma Major Clears US FDA Audit With Zero Observations'), findsOneWidget);

      // Filter by Global region
      final globalChip = find.widgetWithText(ChoiceChip, 'Global (US)');
      await tester.ensureVisible(globalChip);
      await tester.tap(globalChip);
      await tester.pumpAndSettle();

      // Pharma in Global has 0 articles in our mock list
      expect(find.text('No Articles Matching Filters'), findsOneWidget);

      // Reset to All Sectors
      final allSectorsChip = find.widgetWithText(ChoiceChip, 'All Sectors');
      await tester.ensureVisible(allSectorsChip);
      await tester.tap(allSectorsChip);
      await tester.pumpAndSettle();

      // Global AI article appears
      expect(find.byType(NewsTile), findsOneWidget);
      expect(find.text('Semiconductor Foundry Reports Record Quarter on Enterprise AI Demand'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
