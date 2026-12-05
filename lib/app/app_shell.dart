import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/widgets/adaptive_layout.dart';

/// Descriptor de un destino principal dentro de [AppShell].
class AppShellDestination {
  const AppShellDestination({
    required this.label,
    required this.semanticLabel,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final String semanticLabel;
  final IconData icon;
  final IconData selectedIcon;
}

/// Contenedor principal adaptable:
/// - `< 600 dp`: [NavigationBar] inferior.
/// - `>= 600 dp`: [NavigationRail] lateral (extendido desde `>= 840 dp`).
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.currentIndex,
    required this.onDestinationSelected,
    required this.child,
    this.destinations = defaultDestinations,
  });

  /// Constructor directo para integración con `StatefulShellRoute` de `go_router`.
  factory AppShell.fromGoRouter({
    Key? key,
    required StatefulNavigationShell navigationShell,
    List<AppShellDestination> destinations = defaultDestinations,
  }) {
    return AppShell(
      key: key,
      currentIndex: navigationShell.currentIndex,
      onDestinationSelected: (int index) => navigationShell.goBranch(
        index,
        initialLocation: index == navigationShell.currentIndex,
      ),
      destinations: destinations,
      child: navigationShell,
    );
  }

  static const List<AppShellDestination> defaultDestinations = [
    AppShellDestination(
      label: 'Reparaciones',
      semanticLabel: 'Ir a Reparaciones',
      icon: Icons.build_outlined,
      selectedIcon: Icons.build_rounded,
    ),
    AppShellDestination(
      label: 'Inventario',
      semanticLabel: 'Ir a Inventario de componentes',
      icon: Icons.memory_outlined,
      selectedIcon: Icons.memory_rounded,
    ),
    AppShellDestination(
      label: 'Consumos',
      semanticLabel: 'Ir a Transacciones y consumos',
      icon: Icons.swap_horiz_outlined,
      selectedIcon: Icons.swap_horiz_rounded,
    ),
    AppShellDestination(
      label: 'Ajustes',
      semanticLabel: 'Ir a Configuración y accesibilidad',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
    ),
  ];

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget child;
  final List<AppShellDestination> destinations;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final bool useRail = !AdaptiveBreakpoints.isCompact(width);
        final bool extendedRail = AdaptiveBreakpoints.isExpanded(width);

        if (!useRail) {
          return Scaffold(
            body: SafeArea(top: false, child: child),
            bottomNavigationBar: NavigationBar(
              selectedIndex: currentIndex,
              onDestinationSelected: onDestinationSelected,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              destinations: [
                for (final AppShellDestination dest in destinations)
                  NavigationDestination(
                    icon: Semantics(
                      label: dest.semanticLabel,
                      child: Icon(dest.icon),
                    ),
                    selectedIcon: Semantics(
                      label: dest.semanticLabel,
                      child: Icon(dest.selectedIcon),
                    ),
                    label: dest.label,
                    tooltip: dest.semanticLabel,
                  ),
              ],
            ),
          );
        }

        return Scaffold(
          body: SafeArea(
            child: Row(
              children: [
                LayoutBuilder(
                  builder: (
                    BuildContext context,
                    BoxConstraints railConstraints,
                  ) {
                    return SingleChildScrollView(
                      child: SizedBox(
                        height: math.max(railConstraints.maxHeight, 340),
                        child: NavigationRail(
                          selectedIndex: currentIndex,
                          onDestinationSelected: onDestinationSelected,
                          extended: extendedRail,
                          labelType: extendedRail
                              ? NavigationRailLabelType.none
                              : NavigationRailLabelType.all,
                          destinations: [
                            for (final AppShellDestination dest in destinations)
                              NavigationRailDestination(
                                icon: Tooltip(
                                  message: dest.semanticLabel,
                                  child: Icon(dest.icon),
                                ),
                                selectedIcon: Tooltip(
                                  message: dest.semanticLabel,
                                  child: Icon(dest.selectedIcon),
                                ),
                                label: Text(dest.label),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const VerticalDivider(width: 1),
                Expanded(child: child),
              ],
            ),
          ),
        );
      },
    );
  }
}
