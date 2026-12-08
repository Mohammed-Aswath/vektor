import 'package:flutter/material.dart';
import 'package:vektor_intel/core/theme/app_colors.dart';
import 'package:vektor_intel/core/theme/app_typography.dart';

/// Educational glossary entry model.
class GlossaryEntry {
  final String title;
  final String category;
  final String summary;
  final String interpretation;
  final String formulaOrSource;

  const GlossaryEntry({
    required this.title,
    required this.category,
    required this.summary,
    required this.interpretation,
    required this.formulaOrSource,
  });
}

/// Comprehensive financial glossary repository.
class MetricGlossary {
  static const Map<String, GlossaryEntry> entries = {
    'rsi': GlossaryEntry(
      title: 'RSI-14 (Relative Strength Index)',
      category: 'Momentum Technical Indicator',
      summary: 'Measures the magnitude and speed of recent price changes over a 14-day lookback window to evaluate overbought or oversold conditions.',
      interpretation: 'Values above 70 indicate an overbought/stretched momentum condition ripe for cooling; values below 30 indicate oversold territory where selling exhaustion may precede a bounce.',
      formulaOrSource: 'RSI = 100 - [100 / (1 + (Average Gain / Average Loss))]',
    ),
    'sma_50': GlossaryEntry(
      title: 'SMA-50 (50-Day Simple Moving Average)',
      category: 'Trend Following Technical Indicator',
      summary: 'Calculates the arithmetic average closing price over the trailing 50 trading sessions (approximately 10 calendar weeks).',
      interpretation: 'Represents intermediate-term trend support. When price trades above SMA-50, near-term momentum is constructive; crossing below signals momentum decay.',
      formulaOrSource: 'Sum(Close_i, i=1..50) / 50',
    ),
    'sma_200': GlossaryEntry(
      title: 'SMA-200 (200-Day Simple Moving Average)',
      category: 'Long-Term Structural Trend Line',
      summary: 'Calculates the arithmetic average closing price over the trailing 200 trading sessions (roughly 40 calendar weeks).',
      interpretation: 'The primary institutional line in the sand separating bull and bear regimes. Price above SMA-200 confirms secular expansion; a breakdown warns of cyclical headwind.',
      formulaOrSource: 'Sum(Close_i, i=1..200) / 200',
    ),
    'dxy': GlossaryEntry(
      title: 'DXY (US Dollar Index)',
      category: 'Macroeconomic Currency Benchmark',
      summary: 'Measures the valuation of the US Dollar relative to a basket of six major global trade partner currencies (EUR, JPY, GBP, CAD, SEK, CHF).',
      interpretation: 'An ascending DXY tightens global financial conditions, typically pressuring emerging market equities, gold, and crude oil priced in USD.',
      formulaOrSource: 'Federal Reserve / ICE Benchmark',
    ),
    'form_483': GlossaryEntry(
      title: 'FDA Form 483 / Warning Letter',
      category: 'Pharma Regulatory Risk',
      summary: 'Issued by the US FDA to pharmaceutical manufacturing plant management following an on-site inspection when investigators observe potential violations of Current Good Manufacturing Practice (cGMP).',
      interpretation: 'A Form 483 with data integrity or sterile processing observations can halt export shipments, delay ANDA/NDA approvals, and heavily compress pharmaceutical valuations.',
      formulaOrSource: 'US FDA Office of Regulatory Affairs Inspections Database',
    ),
    'substance_score': GlossaryEntry(
      title: 'Substance Score (0–100)',
      category: 'Vektor Proprietary Engine',
      summary: 'Deterministic quantitative metric evaluating whether a sector\'s price action is anchored in real fundamental earnings, balance sheet solvency, and structural cash flows rather than transient speculative hype.',
      interpretation: 'Scores >= 65 indicate robust underlying business economics; scores < 45 signal that market valuation outpaces fundamental reality, alerting to bubble fragility.',
      formulaOrSource: 'Fundamental Health (P/E & Margin Stability) + Cash Flow Solvency vs. Valuation Multiple Expansion',
    ),
    'pe_ratio': GlossaryEntry(
      title: 'P/E Ratio (Price-to-Earnings)',
      category: 'Equity Valuation Multiple',
      summary: 'Relates current benchmark or constituent market price to trailing twelve-month (TTM) net earnings per share.',
      interpretation: 'Compared against the sector\'s 1-year historical median. A high P/E implies premium growth expectations, while a low P/E may indicate undervaluation or structural headwinds.',
      formulaOrSource: 'Market Capitalization / TTM Net Income',
    ),
    'de_ratio': GlossaryEntry(
      title: 'D/E Ratio (Debt-to-Equity)',
      category: 'Capital Structure & Solvency',
      summary: 'Calculates total interest-bearing debt liabilities divided by total shareholder book equity.',
      interpretation: 'Crucial for capital-intensive sectors like Energy and Power. Elevated leverage increases vulnerability to interest rate hikes and commodity downcycles.',
      formulaOrSource: 'Total Long & Short Term Debt / Shareholders\' Equity',
    ),
    'sentiment': GlossaryEntry(
      title: 'News & Catalyst Sentiment',
      category: 'Quantitative NLP Score',
      summary: 'Normalized headline sentiment index spanning -1.0 (extreme bearish catalyst flow) to +1.0 (overwhelmingly bullish press).',
      interpretation: 'Computed via domain-specific financial lexicon analysis over Moneycontrol, Economic Times, LiveMint, Finnhub, and FDA press releases.',
      formulaOrSource: '(Bullish Keywords - Bearish Keywords) / Total Lexicon Hits',
    ),
    'eia': GlossaryEntry(
      title: 'EIA Weekly US Crude Inventories',
      category: 'Energy Commodity Physical Supply',
      summary: 'Weekly inventory report by the US Energy Information Administration tracking changes in commercial crude oil stockpiles (in million barrels).',
      interpretation: 'Drawdowns (negative delta) indicate physical oil demand exceeding supply, providing upward price support for Brent and WTI crude.',
      formulaOrSource: 'US EIA Weekly Petroleum Status Report (WCESTUS1)',
    ),
    'gold_inr': GlossaryEntry(
      title: 'India Gold (₹/gram)',
      category: 'Domestic Physical Bullion Price',
      summary: 'Effective landed cost of physical gold in India per gram, calculated from international spot prices adjusted for customs duty (6%), GST (3%), and USD/INR exchange rate.',
      interpretation: 'Formula: (Spot USD/oz / 31.1034768) * USD/INR * 1.0918. Reflects domestic import parity and festive/wedding demand dynamics.',
      formulaOrSource: 'COMEX/LBMA Spot Gold * USD/INR * 1.0918',
    ),
    'us_10y': GlossaryEntry(
      title: 'US 10-Year Treasury Yield',
      category: 'Global Risk-Free Rate Benchmark',
      summary: 'The benchmark sovereign bond yield issued by the United States government, serving as the discount rate for global equity DCF valuation models.',
      interpretation: 'Rising 10Y yields raise hurdle rates and reduce discounted present values of long-duration growth assets (such as AI & Tech equities).',
      formulaOrSource: 'St. Louis FRED Database (DGS10)',
    ),
  };

  static GlossaryEntry get(String key) {
    return entries[key.toLowerCase()] ??
        GlossaryEntry(
          title: key.toUpperCase(),
          category: 'Market Metric',
          summary: 'Quantitative indicator tracked by the Vektor Intelligence engine.',
          interpretation: 'Monitored daily to evaluate sector health and substance-to-hype alignment.',
          formulaOrSource: 'Vektor Multi-Source Data Pipeline',
        );
  }
}

/// Helper modal bottom-sheet to display glossary definitions with dark fintech styling.
class MetricTooltip {
  MetricTooltip._();

  static void show(BuildContext context, String metricKey) {
    final entry = MetricGlossary.get(metricKey);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        side: BorderSide(color: AppColors.border, width: 1),
      ),
      builder: (ctx) {
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              // Drag handle
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Title and category badge
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.title,
                          style: AppTypography.titleMedium.copyWith(color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.card,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: AppColors.border, width: 0.5),
                          ),
                          child: Text(
                            entry.category,
                            style: AppTypography.labelSmall.copyWith(color: AppColors.accent),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.textSecondary, size: 20),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Definition summary
              Text(
                'WHAT IT MEASURES',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.textSecondary,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                entry.summary,
                style: AppTypography.bodyMedium.copyWith(color: AppColors.textPrimary, height: 1.4),
              ),
              const SizedBox(height: 14),

              // Interpretation
              Text(
                'HOW TO INTERPRET',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.textSecondary,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                entry.interpretation,
                style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 14),

              // Formula or source
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.border, width: 0.8),
                ),
                child: Text(
                  'Source / Formula: ${entry.formulaOrSource}',
                  style: AppTypography.codeSnippet.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
}
