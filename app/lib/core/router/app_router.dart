import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vektor_intel/core/theme/app_colors.dart';
import 'package:vektor_intel/features/dashboard/dashboard_screen.dart';
import 'package:vektor_intel/features/education/about_screen.dart';
import 'package:vektor_intel/features/news_feed/news_feed_screen.dart';
import 'package:vektor_intel/features/sector_detail/sector_detail_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

/// Application router using GoRouter with StatefulShellRoute.
final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return AppShell(navigationShell: navigationShell);
      },
      branches: [
        // Branch 1: Dashboard & Sector Deep-Dive
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/',
              name: 'dashboard',
              builder: (context, state) => const DashboardScreen(),
              routes: [
                GoRoute(
                  path: 'sector/:sectorId',
                  name: 'sector_detail',
                  builder: (context, state) {
                    final sectorId = state.pathParameters['sectorId'] ?? 'gold';
                    return SectorDetailScreen(sectorId: sectorId);
                  },
                ),
              ],
            ),
          ],
        ),

        // Branch 2: News Catalyst Feed
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/news',
              name: 'news',
              builder: (context, state) => const NewsFeedScreen(),
            ),
          ],
        ),

        // Branch 3: Education & About
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/about',
              name: 'about',
              builder: (context, state) => const AboutScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);

/// Persistent bottom navigation bar shell.
class AppShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const AppShell({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border, width: 1)),
        ),
        child: BottomNavigationBar(
          currentIndex: navigationShell.currentIndex,
          onTap: (index) => navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          ),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard),
              label: 'Intelligence',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.newspaper_outlined),
              activeIcon: Icon(Icons.newspaper),
              label: 'Catalysts',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.info_outline),
              activeIcon: Icon(Icons.info),
              label: 'Education',
            ),
          ],
        ),
      ),
    );
  }
}
