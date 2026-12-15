import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets/app_logo.dart';
import '../core/widgets/responsive.dart';
import 'localization/app_localizations.dart';

class _Destination {
  final IconData icon;
  final IconData selectedIcon;
  final String labelKey;

  const _Destination(this.icon, this.selectedIcon, this.labelKey);
}

const _destinations = [
  _Destination(Icons.home_outlined, Icons.home, 'nav_home'),
  _Destination(Icons.search, Icons.search, 'nav_explore'),
  _Destination(Icons.spa_outlined, Icons.spa, 'nav_routine'),
  _Destination(Icons.auto_awesome_outlined, Icons.auto_awesome, 'nav_discover'),
  _Destination(Icons.person_outline, Icons.person, 'nav_profile'),
];

/// Adaptive navigation: bottom bar on narrow screens, navigation rail on tablets,
/// extended rail (sidebar with labels and logo) on desktops.
class AppShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const AppShell({super.key, required this.navigationShell});

  void _select(int index) {
    navigationShell.goBranch(index, initialLocation: index == navigationShell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final size = Breakpoints.of(width);

    if (size == ScreenSize.compact) {
      return Scaffold(
        body: navigationShell,
        bottomNavigationBar: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: _select,
          destinations: [
            for (final d in _destinations)
              NavigationDestination(
                icon: Icon(d.icon),
                selectedIcon: Icon(d.selectedIcon),
                label: context.t(d.labelKey),
              ),
          ],
        ),
      );
    }

    final extended = size == ScreenSize.expanded;
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            extended: extended,
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: _select,
            labelType: extended ? NavigationRailLabelType.none : NavigationRailLabelType.all,
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: AppLogo(width: extended ? 120 : 56),
            ),
            destinations: [
              for (final d in _destinations)
                NavigationRailDestination(
                  icon: Icon(d.icon),
                  selectedIcon: Icon(d.selectedIcon),
                  label: Text(context.t(d.labelKey)),
                ),
            ],
          ),
          VerticalDivider(width: 1, color: Theme.of(context).colorScheme.outlineVariant),
          Expanded(child: navigationShell),
        ],
      ),
    );
  }
}
