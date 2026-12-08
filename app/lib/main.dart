import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vektor_intel/app.dart';
import 'package:vektor_intel/core/constants/api_constants.dart';
import 'package:vektor_intel/data/local/cache_service.dart';
import 'package:vektor_intel/providers/supabase_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive CE
  await Hive.initFlutter();
  final cacheService = await CacheService.init();

  // Initialize Supabase Client (read-only anon key)
  await Supabase.initialize(
    url: ApiConstants.supabaseUrl,
    anonKey: ApiConstants.supabaseAnonKey,
  );

  runApp(
    ProviderScope(
      overrides: [
        cacheServiceProvider.overrideWithValue(cacheService),
      ],
      child: const VektorApp(),
    ),
  );
}
