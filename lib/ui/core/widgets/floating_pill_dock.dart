import 'package:flutter/material.dart';

import 'frosted_glass.dart';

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

/// Centered Nothing-inspired frosted glass pill dock: compact navigation tabs
/// paired with a high-contrast circular `+` upload button inside one real-time
/// translucent frosted pill.
class FloatingPillDock extends StatelessWidget {
  /// Creates a [FloatingPillDock].
  const FloatingPillDock({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
    required this.onCreateTap,
  });

  /// Navigation tabs inside the dock pill (e.g. Home, Search).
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

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        child: Center(
          child: FrostedGlassSurface(
            borderRadius: 999,
            blurSigma: 16,
            tintColor: isDark ? const Color(0xFF141519) : Colors.white,
            backgroundOpacity: isDark ? 0.38 : 0.62,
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
    final duration = frostedMotionDuration(context);
    final activeColor = theme.colorScheme.onSurface;
    final inactiveColor = theme.colorScheme.onSurfaceVariant;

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
            duration: duration,
            curve: Curves.easeOutCubic,
            width: 54,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: selected
                  ? (isDark
                      ? Colors.white.withValues(alpha: 0.12)
                      : Colors.black.withValues(alpha: 0.08))
                  : Colors.transparent,
              border: selected
                  ? Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.18)
                          : Colors.black.withValues(alpha: 0.10),
                      width: 0.9,
                    )
                  : null,
            ),
            child: Center(
              child: AnimatedScale(
                scale: selected ? 1.05 : 1.0,
                duration: duration,
                curve: Curves.easeOutCubic,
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
        shape: CircleBorder(
          side: BorderSide(
            color: (isDark ? Colors.white : Colors.black)
                .withValues(alpha: 0.16),
            width: 0.9,
          ),
        ),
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
