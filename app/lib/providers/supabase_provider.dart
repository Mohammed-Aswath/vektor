import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vektor_intel/data/local/cache_service.dart';

/// Provides the global SupabaseClient instance.
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

/// Provides the initialized CacheService instance.
/// Must be overridden in ProviderScope in main.dart.
final cacheServiceProvider = Provider<CacheService>((ref) {
  throw UnimplementedError('cacheServiceProvider must be initialized and overridden in ProviderScope');
});
