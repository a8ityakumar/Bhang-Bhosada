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
  });

  /// Short accessible tab label.
  final String label;

  /// Icon shown when inactive.
  final IconData icon;

  /// Icon shown when selected.
  final IconData selectedIcon;
}

/// Sleek centered pure-black floating pill dock modeled after the OpenCampus
/// prototype: compact navigation tabs paired with a high-contrast circular `+`
/// upload button inside one cohesive frosted pill.
class FloatingPillDock extends StatelessWidget {
  /// Creates a [FloatingPillDock].
  const FloatingPillDock({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
    required this.onCreateTap,
  });

  /// Navigation tabs inside the dock pill (e.g. Home, Search, Space).
  final List<DockDestination> destinations;

  /// Index of the currently active tab.
  final int selectedIndex;

  /// Called when a navigation tab is tapped.
  final ValueChanged<int> onSelect;

  /// Called when the high-contrast circular `+` button is tapped.
  final VoidCallback onCreateTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final pillTint = isDark ? const Color(0xFF101014) : Colors.white;
    final pillBorder = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : Colors.black.withValues(alpha: 0.08);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        child: Center(
          child: LiquidGlassSurface(
            borderRadius: 999,
            blurSigma: 26,
            tintColor: pillTint,
            borderColor: pillBorder,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < destinations.length; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  _DockIconButton(
                    destination: destinations[i],
                    selected: i == selectedIndex,
                    onTap: () => onSelect(i),
                  ),
                ],
                const SizedBox(width: 8),
                _DockCreateButton(onTap: onCreateTap),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DockIconButton extends StatelessWidget {
  const _DockIconButton({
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
    final isDark = theme.brightness == Brightness.dark;
    final activeColor = theme.colorScheme.onSurface;
    final inactiveColor = theme.colorScheme.onSurfaceVariant;
    final activeHalo = selected
        ? (isDark
            ? Colors.white.withValues(alpha: 0.10)
            : Colors.black.withValues(alpha: 0.06))
        : Colors.transparent;

    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: destination.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: 52,
            height: 48,
            decoration: BoxDecoration(
              color: activeHalo,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Center(
              child: AnimatedScale(
                scale: selected ? 1.08 : 1.0,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutBack,
                child: Icon(
                  selected ? destination.selectedIcon : destination.icon,
                  size: 24,
                  color: selected ? activeColor : inactiveColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DockCreateButton extends StatelessWidget {
  const _DockCreateButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = isDark ? Colors.white : theme.colorScheme.primary;
    final fg = isDark ? Colors.black : Colors.white;

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: 'Create post or upload',
      child: Material(
        color: bg,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(
              child: Icon(Icons.add_rounded, size: 26, color: fg),
            ),
          ),
        ),
      ),
    );
  }
}
