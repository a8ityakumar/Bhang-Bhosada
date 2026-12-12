import 'package:flutter/material.dart';

import 'liquid_glass.dart';

/// Destination descriptor for a tab inside [FloatingPillDock].
@immutable
class DockDestination {
  /// Creates a [DockDestination].
  const DockDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.badgeCount = 0,
  });

  /// Short accessible tab label.
  final String label;

  /// Icon shown when inactive.
  final IconData icon;

  /// Icon shown when selected.
  final IconData selectedIcon;

  /// Optional unread counter badge shown on the tab icon.
  final int badgeCount;
}

/// Floating liquid-glass pill dock with primary tabs on the left and a detached
/// circular destination tab (such as Search) on the bottom-right corner.
class FloatingPillDock extends StatelessWidget {
  /// Creates a [FloatingPillDock].
  const FloatingPillDock({
    super.key,
    required this.destinations,
    required this.trailingDestination,
    required this.selectedIndex,
    required this.onSelect,
  });

  /// The primary navigation tabs inside the main pill (indexed `0..n-1`).
  final List<DockDestination> destinations;

  /// Standalone circular destination tab shown beside the main pill (indexed `destinations.length`).
  final DockDestination trailingDestination;

  /// Index of the currently active tab.
  final int selectedIndex;

  /// Called when any navigation tab (main pill or trailing circle) is tapped.
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final shadowColor = Colors.black.withValues(alpha: isDark ? 0.45 : 0.12);
    final trailingIndex = destinations.length;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: LiquidGlassSurface(
                    borderRadius: 34,
                    blurSigma: 24,
                    padding: const EdgeInsets.all(5),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < destinations.length; i++)
                          _DockTabItem(
                            destination: destinations[i],
                            selected: i == selectedIndex,
                            onTap: () => onSelect(i),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _TrailingDestinationCircle(
                  destination: trailingDestination,
                  selected: selectedIndex == trailingIndex,
                  shadowColor: shadowColor,
                  onTap: () => onSelect(trailingIndex),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DockTabItem extends StatelessWidget {
  const _DockTabItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final DockDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeBg = theme.colorScheme.primary;
    final activeFg = theme.colorScheme.onPrimary;
    final inactiveFg = theme.colorScheme.onSurfaceVariant;
    final badgeText = destination.badgeCount > 99
        ? '99+'
        : '${destination.badgeCount}';
    final semanticLabel = destination.badgeCount > 0
        ? '${destination.label} (${destination.badgeCount} unread)'
        : destination.label;

    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: semanticLabel,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(28),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minWidth: 52, minHeight: 48),
            padding: EdgeInsets.symmetric(
              horizontal: selected ? 16 : 14,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: selected ? activeBg : Colors.transparent,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedScale(
                      scale: selected ? 1.08 : 1.0,
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutBack,
                      child: Icon(
                        selected ? destination.selectedIcon : destination.icon,
                        size: 21,
                        color: selected ? activeFg : inactiveFg,
                      ),
                    ),
                    if (destination.badgeCount > 0)
                      Positioned(
                        top: -5,
                        right: -7,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? activeFg
                                : theme.colorScheme.error,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            badgeText,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: selected
                                  ? activeBg
                                  : theme.colorScheme.onError,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  child: selected
                      ? Padding(
                          padding: const EdgeInsets.only(left: 7),
                          child: Text(
                            destination.label,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: activeFg,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TrailingDestinationCircle extends StatelessWidget {
  const _TrailingDestinationCircle({
    required this.destination,
    required this.selected,
    required this.shadowColor,
    required this.onTap,
  });

  final DockDestination destination;
  final bool selected;
  final Color shadowColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activeBg = theme.colorScheme.primary;
    final activeFg = theme.colorScheme.onPrimary;
    final inactiveFg = theme.colorScheme.onSurface;

    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: destination.label,
      child: selected
          ? Material(
              color: activeBg,
              shape: CircleBorder(
                side: BorderSide(
                  color: Colors.white.withValues(alpha: isDark ? 0.18 : 0.25),
                ),
              ),
              child: InkWell(
                onTap: onTap,
                customBorder: const CircleBorder(),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: shadowColor,
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Center(
                    child: AnimatedScale(
                      scale: 1.08,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutBack,
                      child: Icon(
                        destination.selectedIcon,
                        size: 24,
                        color: activeFg,
                      ),
                    ),
                  ),
                ),
              ),
            )
          : LiquidGlassSurface(
              borderRadius: 28,
              blurSigma: 24,
              onTap: onTap,
              padding: EdgeInsets.zero,
              child: SizedBox(
                width: 56,
                height: 56,
                child: Center(
                  child: Icon(
                    destination.icon,
                    size: 24,
                    color: inactiveFg,
                  ),
                ),
              ),
            ),
    );
  }
}
