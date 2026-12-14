import 'dart:ui';

import 'package:flutter/material.dart';

/// Pure OLED `#000000` black canvas in dark mode and airy alabaster backdrop
/// in light mode for high-contrast [LiquidGlassSurface] elevation.
class LiquidBackground extends StatelessWidget {
  /// Creates a [LiquidBackground].
  const LiquidBackground({super.key, required this.child});

  /// Foreground content rendered over the canvas.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (isDark) {
      return ColoredBox(
        color: Colors.black,
        child: child,
      );
    }

    return Stack(
      children: [
        Positioned.fill(
          child: ColoredBox(color: theme.scaffoldBackgroundColor),
        ),
        Positioned(
          top: -150,
          left: -40,
          right: -40,
          child: IgnorePointer(
            child: Container(
              height: 360,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.35),
                  radius: 1.0,
                  colors: <Color>[
                    Colors.white.withValues(alpha: 0.85),
                    theme.scaffoldBackgroundColor.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Smoked pure-black / frosted crystal container with backdrop blur, specular
/// hairline rim, and crisp shadow separation.
class LiquidGlassSurface extends StatelessWidget {
  /// Creates a [LiquidGlassSurface].
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.blurSigma = 20,
    this.padding,
    this.onTap,
    this.tintColor,
    this.borderColor,
  });

  /// Inner widget displayed inside the glass surface.
  final Widget child;

  /// Corner radius in logical pixels.
  final double borderRadius;

  /// Gaussian blur radius applied to the backdrop.
  final double blurSigma;

  /// Optional inner padding.
  final EdgeInsetsGeometry? padding;

  /// Optional tap callback wrapped in an [InkWell].
  final VoidCallback? onTap;

  /// Optional surface tint override.
  final Color? tintColor;

  /// Optional rim border color override.
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(borderRadius);

    final topColor = tintColor != null
        ? tintColor!.withValues(alpha: isDark ? 0.92 : 0.90)
        : (isDark
            ? const Color(0xFF0D0D10).withValues(alpha: 0.94)
            : Colors.white.withValues(alpha: 0.92));
    final bottomColor = tintColor != null
        ? tintColor!.withValues(alpha: isDark ? 0.96 : 0.82)
        : (isDark
            ? const Color(0xFF060608).withValues(alpha: 0.98)
            : const Color(0xFFF8F9FC).withValues(alpha: 0.84));
    final rimColor = borderColor ??
        (isDark
            ? Colors.white.withValues(alpha: 0.12)
            : Colors.white.withValues(alpha: 0.96));
    final shadowColor = Colors.black.withValues(alpha: isDark ? 0.80 : 0.06);

    final inner =
        padding != null ? Padding(padding: padding!, child: child) : child;

    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: shadowColor,
            blurRadius: isDark ? 24 : 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[topColor, bottomColor],
              ),
              border: Border.all(
                color: rimColor,
                width: 1.0,
              ),
            ),
            child: Material(
              color: Colors.transparent,
              child: onTap != null
                  ? InkWell(
                      onTap: onTap,
                      borderRadius: radius,
                      child: inner,
                    )
                  : inner,
            ),
          ),
        ),
      ),
    );
  }
}

/// Interactive liquid-glass pill chip with animated selection highlight.
class LiquidPillChip extends StatelessWidget {
  /// Creates a [LiquidPillChip].
  const LiquidPillChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  /// Chip text label.
  final String label;

  /// Whether this chip is currently selected.
  final bool selected;

  /// Callback invoked on tap.
  final VoidCallback onTap;

  /// Optional leading icon.
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = selected
        ? theme.colorScheme.primary
        : (isDark
            ? const Color(0xFF0A0A0D)
            : Colors.white.withValues(alpha: 0.88));
    final fg = selected
        ? theme.colorScheme.onPrimary
        : theme.colorScheme.onSurface;
    final border = selected
        ? theme.colorScheme.primary
        : (isDark
            ? Colors.white.withValues(alpha: 0.14)
            : theme.colorScheme.outlineVariant);

    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: fg),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: fg,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Frosted glass top app bar tuned for pure pitch-black `#000000` OLED dark mode.
class LiquidGlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Creates a [LiquidGlassAppBar].
  const LiquidGlassAppBar({
    super.key,
    required this.title,
    this.actions = const <Widget>[],
    this.centerTitle = false,
    this.leading,
  });

  /// Primary title widget (usually wrapped in `Semantics(header: true)`).
  final Widget title;

  /// Optional trailing action widgets.
  final List<Widget> actions;

  /// Centers [title] horizontally within the bar when `true`.
  final bool centerTitle;

  /// Optional leading widget (e.g. a back button).
  final Widget? leading;

  @override
  Size get preferredSize => const Size.fromHeight(62);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          decoration: BoxDecoration(
            color: (isDark ? Colors.black : theme.scaffoldBackgroundColor)
                .withValues(alpha: isDark ? 0.90 : 0.84),
            border: Border(
              bottom: BorderSide(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.06),
                width: 0.8,
              ),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: 62,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: centerTitle
                    ? Stack(
                        alignment: Alignment.center,
                        children: [
                          if (leading != null)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: leading!,
                            ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 56),
                            child: title,
                          ),
                          if (actions.isNotEmpty)
                            Align(
                              alignment: Alignment.centerRight,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: actions,
                              ),
                            ),
                        ],
                      )
                    : Row(
                        children: [
                          if (leading != null) ...[
                            leading!,
                            const SizedBox(width: 4),
                          ],
                          Expanded(child: title),
                          ...actions,
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
