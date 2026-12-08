import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vektor_intel/core/router/app_router.dart';
import 'package:vektor_intel/core/theme/app_theme.dart';

/// Root application widget configuring routing and theme.
class VektorApp extends ConsumerWidget {
  const VektorApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Vektor',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      routerConfig: appRouter,
    );
  }
}
