import 'dart:ui';

import 'package:flutter/material.dart';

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

/// Quick-upload action options surfaced from the multi-purpose dock.
enum DockQuickAction {
  /// Compose a text note or caption.
  note,

  /// Pick a photo from gallery.
  photo,

  /// Pick a video from gallery.
  video,

  /// Pick any file type (PDF, docs, audio, zip, etc.).
  file,
}

/// Floating glassmorphic pill dock with fluid tab transitions and an expandable
/// quick-upload action tray.
class FloatingPillDock extends StatelessWidget {
  /// Creates a [FloatingPillDock].
  const FloatingPillDock({
    super.key,
    required this.destinations,
    required this.selectedIndex,
    required this.onSelect,
    required this.quickMenuOpen,
    required this.onToggleQuickMenu,
    required this.onQuickAction,
  });

  /// The primary navigation tabs (e.g. Home, Search, Profile).
  final List<DockDestination> destinations;

  /// Index of the currently active tab.
  final int selectedIndex;

  /// Called when a navigation tab is tapped.
  final ValueChanged<int> onSelect;

  /// Whether the multi-purpose quick-upload tray is currently expanded.
  final bool quickMenuOpen;

  /// Toggles [quickMenuOpen].
  final VoidCallback onToggleQuickMenu;

  /// Invoked when a quick-upload pill is tapped.
  final ValueChanged<DockQuickAction> onQuickAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final glassBg = theme.colorScheme.surface.withValues(
      alpha: isDark ? 0.88 : 0.92,
    );
    final shadowColor = Colors.black.withValues(alpha: isDark ? 0.45 : 0.10);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _QuickUploadTray(
              isOpen: quickMenuOpen,
              glassBg: glassBg,
              shadowColor: shadowColor,
              onAction: onQuickAction,
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(32),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: glassBg,
                              borderRadius: BorderRadius.circular(32),
                              border: Border.all(
                                color: theme.colorScheme.outlineVariant,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: shadowColor,
                                  blurRadius: 24,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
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
                      ),
                    ),
                    const SizedBox(width: 10),
                    _DockActionButton(
                      isOpen: quickMenuOpen,
                      shadowColor: shadowColor,
                      onTap: onToggleQuickMenu,
                    ),
                  ],
                ),
              ),
            ),
          ],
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

    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: destination.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(26),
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
              borderRadius: BorderRadius.circular(26),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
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
                AnimatedSize(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  child: selected
                      ? Padding(
                          padding: const EdgeInsets.only(left: 8),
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

class _DockActionButton extends StatelessWidget {
  const _DockActionButton({
    required this.isOpen,
    required this.shadowColor,
    required this.onTap,
  });

  final bool isOpen;
  final Color shadowColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bgColor = isOpen
        ? theme.colorScheme.surface
        : theme.colorScheme.primary;
    final fgColor = isOpen
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onPrimary;

    return Semantics(
      button: true,
      expanded: isOpen,
      excludeSemantics: true,
      label: isOpen ? 'Close quick upload menu' : 'Open quick upload menu',
      child: Material(
        color: bgColor,
        shape: CircleBorder(
          side: isOpen
              ? BorderSide(color: theme.colorScheme.outlineVariant)
              : BorderSide.none,
        ),
        elevation: 0,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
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
              child: AnimatedRotation(
                turns: isOpen ? 0.125 : 0.0,
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutBack,
                child: Icon(Icons.add_rounded, size: 26, color: fgColor),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickUploadTray extends StatelessWidget {
  const _QuickUploadTray({
    required this.isOpen,
    required this.glassBg,
    required this.shadowColor,
    required this.onAction,
  });

  final bool isOpen;
  final Color glassBg;
  final Color shadowColor;
  final ValueChanged<DockQuickAction> onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedSize(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      child: isOpen
          ? Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AnimatedOpacity(
                opacity: 1.0,
                duration: const Duration(milliseconds: 220),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: glassBg,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: shadowColor,
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _QuickPill(
                            icon: Icons.edit_note_rounded,
                            label: 'Note',
                            onTap: () => onAction(DockQuickAction.note),
                          ),
                          _QuickPill(
                            icon: Icons.image_outlined,
                            label: 'Photo',
                            onTap: () => onAction(DockQuickAction.photo),
                          ),
                          _QuickPill(
                            icon: Icons.videocam_outlined,
                            label: 'Video',
                            onTap: () => onAction(DockQuickAction.video),
                          ),
                          _QuickPill(
                            icon: Icons.attach_file_rounded,
                            label: 'Any File',
                            onTap: () => onAction(DockQuickAction.file),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}

class _QuickPill extends StatelessWidget {
  const _QuickPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: 'Upload $label',
      child: Material(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 18, color: theme.colorScheme.onSurface),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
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
