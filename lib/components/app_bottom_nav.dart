import 'dart:ui';

import 'package:flutter/material.dart';

/// Ein Tab der unteren Navigation.
class AppNavDestination {
  const AppNavDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Höhe der schwebenden iOS-Leiste inkl. Außenabstand (ohne Safe-Area).
const double kGlassNavBarHeight = 64;
const double kGlassNavBarMargin = 12;

bool usesGlassNav(BuildContext context) =>
    Theme.of(context).platform == TargetPlatform.iOS;

/// Platz, den die schwebende iOS-Leiste unten belegt (sonst 0).
double glassNavInset(BuildContext context) {
  if (!usesGlassNav(context)) return 0;
  final bottom = MediaQuery.paddingOf(context).bottom;
  return kGlassNavBarHeight + (bottom > 0 ? bottom : kGlassNavBarMargin);
}

/// Untere Navigation: Material-3-[NavigationBar] auf Android, schwebende,
/// durchscheinende "Glas"-Leiste auf iOS (Scaffold braucht `extendBody`).
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<AppNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    if (!usesGlassNav(context)) {
      return NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: onSelected,
        destinations: [
          for (final d in destinations)
            NavigationDestination(
              icon: Icon(d.icon),
              selectedIcon: Icon(d.selectedIcon),
              label: d.label,
              tooltip: d.label,
            ),
        ],
      );
    }

    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        kGlassNavBarMargin + 8,
        0,
        kGlassNavBarMargin + 8,
        bottom > 0 ? bottom : kGlassNavBarMargin,
      ),
      child: SizedBox(
        height: kGlassNavBarHeight,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: (dark ? Colors.black : Colors.white).withValues(
                  alpha: dark ? 0.35 : 0.55,
                ),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(
                  color: Colors.white.withValues(alpha: dark ? 0.15 : 0.6),
                ),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < destinations.length; i++)
                    Expanded(
                      child: _GlassItem(
                        destination: destinations[i],
                        selected: i == selectedIndex,
                        onTap: () => onSelected(i),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassItem extends StatelessWidget {
  const _GlassItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final AppNavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.primary : scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      excludeSemantics: true,
      child: Tooltip(
        message: destination.label,
        child: InkResponse(
          onTap: onTap,
          highlightShape: BoxShape.rectangle,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: selected
                    ? scheme.primary.withValues(alpha: 0.14)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(26),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    selected ? destination.selectedIcon : destination.icon,
                    color: color,
                    size: 26,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    destination.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
