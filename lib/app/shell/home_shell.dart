import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/design/tokens.dart';
import '../../core/ui/ui.dart';

/// Bottom navigation for the five tabs (design: Home, Irrigation, Pump, Prices, More).
/// Each tab keeps its own navigation stack (StatefulShellRoute.indexedStack).
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _destinations = [
    (AppIcons.home, AppIcons.homeActive, 'Home'),
    (AppIcons.irrigation, AppIcons.irrigationActive, 'Irrigation'),
    (AppIcons.pump, AppIcons.pumpActive, 'Pump'),
    (AppIcons.prices, AppIcons.pricesActive, 'Prices'),
    (AppIcons.more, AppIcons.moreActive, 'More'),
  ];

  void _select(int index) => navigationShell.goBranch(
        index,
        // Tapping the current tab again returns to its root.
        initialLocation: index == navigationShell.currentIndex,
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: context.colors.borderDefault))),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: _select,
          destinations: [
            for (final (icon, active, label) in _destinations)
              NavigationDestination(icon: Icon(icon), selectedIcon: Icon(active), label: label),
          ],
        ),
      ),
    );
  }
}
