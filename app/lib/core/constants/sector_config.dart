/// Enumeration types and configuration constants matching the Supabase PostgreSQL schema.
library;

enum Sector {
  gold('gold', 'Gold', 'Precious metals & safe-haven asset'),
  oil('oil', 'Crude Oil', 'Energy commodity & macro inflation driver'),
  energy('energy', 'Energy', 'Power generation & renewable transition'),
  pharma('pharma', 'Pharma', 'Healthcare & pharmaceutical innovators'),
  ai('ai', 'AI & Tech', 'Artificial intelligence & semiconductor infra');

  final String id;
  final String label;
  final String description;

  const Sector(this.id, this.label, this.description);

  static Sector fromId(String id) {
    return Sector.values.firstWhere(
      (s) => s.id.toLowerCase() == id.toLowerCase(),
      orElse: () => Sector.ai,
    );
  }
}

enum Region {
  india('india', 'India', 'NSE / Domestic Market', '₹'),
  global('global', 'Global', 'US & Global Benchmarks', '\$');

  final String id;
  final String label;
  final String subtitle;
  final String currencySymbol;

  const Region(this.id, this.label, this.subtitle, this.currencySymbol);

  static Region fromId(String id) {
    return Region.values.firstWhere(
      (r) => r.id.toLowerCase() == id.toLowerCase(),
      orElse: () => Region.india,
    );
  }
}

enum HypeState {
  trueValue('true_value', 'True Value', 'Price advance backed by sound underlying fundamentals'),
  hypeBubble('hype_bubble', 'Hype Bubble', 'Price run-up driven primarily by narrative and speculative momentum'),
  temporarySetback('temporary_setback', 'Temporary Setback', 'Price decline despite intact or sound underlying fundamentals'),
  structuralDecline('structural_decline', 'Structural Decline', 'Price drop confirmed by fundamental deterioration or weak metrics');

  final String id;
  final String label;
  final String explanation;

  const HypeState(this.id, this.label, this.explanation);

  static HypeState fromId(String? id) {
    if (id == null) return HypeState.temporarySetback;
    return HypeState.values.firstWhere(
      (h) => h.id.toLowerCase() == id.toLowerCase(),
      orElse: () => HypeState.temporarySetback,
    );
  }
}

enum ChartPeriod {
  m1('1M', '1 Month', 30),
  m3('3M', '3 Months', 90),
  m6('6M', '6 Months', 180),
  y1('1Y', '1 Year', 365);

  final String label;
  final String fullLabel;
  final int days;

  const ChartPeriod(this.label, this.fullLabel, this.days);
}

class SectorConfig {
  SectorConfig._();

  static const Map<(Sector, Region), String> benchmarkTickers = {
    (Sector.gold, Region.india): 'GOLDBEES.NS',
    (Sector.gold, Region.global): 'GC=F',
    (Sector.oil, Region.india): 'BZ=F',
    (Sector.oil, Region.global): 'BZ=F',
    (Sector.energy, Region.india): '^CNXENERGY',
    (Sector.energy, Region.global): 'XLE',
    (Sector.pharma, Region.india): '^CNXPHARMA',
    (Sector.pharma, Region.global): 'XLV',
    (Sector.ai, Region.india): '^CNXIT',
    (Sector.ai, Region.global): 'SMH',
  };

  static String getBenchmarkTicker(Sector sector, Region region) {
    return benchmarkTickers[(sector, region)] ?? '';
  }
}
