/// Supabase and API configuration constants.
///
/// SECURITY NOTICE:
/// NEVER include the `service_role` key anywhere in the Flutter client.
/// The Flutter application connects exclusively using the public read-only
/// `anon` key, with Row Level Security (RLS) policies enforcing SELECT-only access.
class ApiConstants {
  ApiConstants._();

  /// Supabase project URL (overridable via `--dart-define=SUPABASE_URL=...`)
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://hzzqlgfgzohfpfwzzwwe.supabase.co',
  );

  /// Public read-only anon key (overridable via `--dart-define=SUPABASE_ANON_KEY=...`)
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_grI7xGf5ZgmDuedPcUzKkQ_87bb8gmb',
  );

  // Table & View Names
  static const String latestSnapshotsView = 'latest_sector_snapshots';
  static const String dailySnapshotsTable = 'daily_sector_snapshots';
  static const String priceHistoryTable = 'price_history';
  static const String newsArticlesTable = 'news_articles';
  static const String macroIndicatorsTable = 'macro_indicators';
}
