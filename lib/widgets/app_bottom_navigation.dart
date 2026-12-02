import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/localization/app_localizations.dart';
import '../core/theme/app_colors.dart';

class AppBottomNavigation extends StatelessWidget {
  const AppBottomNavigation({super.key, required this.child});
  final Widget child;
  static const paths = [
    '/dashboard',
    '/timer',
    '/planner',
    '/statistics',
    '/profile'
  ];
  @override
  Widget build(BuildContext c) {
    final p = GoRouterState.of(c).uri.path;
    final found = paths.indexOf(p);
    return Scaffold(
        body: child,
        bottomNavigationBar: Container(
            decoration: BoxDecoration(
                color: Theme.of(c).cardColor,
                border: Border(
                    top: BorderSide(
                        color: AppColors.ink.withValues(alpha: .05)))),
            child: NavigationBar(
                height: 72,
                selectedIndex: found < 0 ? 0 : found,
                onDestinationSelected: (i) => c.go(paths[i]),
                destinations: [
                  NavigationDestination(
                      icon: const Icon(Icons.home_outlined),
                      selectedIcon: const Icon(Icons.home_rounded),
                      label: c.tr('home')),
                  NavigationDestination(
                      icon: const Icon(Icons.timer_outlined),
                      selectedIcon: const Icon(Icons.timer_rounded),
                      label: c.tr('timer')),
                  NavigationDestination(
                      icon: const Icon(Icons.calendar_month_outlined),
                      selectedIcon: const Icon(Icons.calendar_month_rounded),
                      label: c.tr('planner')),
                  NavigationDestination(
                      icon: const Icon(Icons.auto_graph_rounded),
                      selectedIcon: const Icon(Icons.auto_graph_rounded),
                      label: c.tr('stats')),
                  NavigationDestination(
                      icon: const Icon(Icons.face_rounded),
                      selectedIcon: const Icon(Icons.face_rounded),
                      label: c.tr('profile'))
                ])));
  }
}
