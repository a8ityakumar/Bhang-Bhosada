import 'dart:ui';

import 'package:flutter/material.dart';

/// Ambient softly-lit backdrop that gives foreground [LiquidGlassSurface] layers
/// subtle depth and color refraction.
class LiquidBackground extends StatelessWidget {
  /// Creates a [LiquidBackground].
  const LiquidBackground({super.key, required this.child});

  /// Foreground content rendered over the ambient canvas.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = theme.colorScheme.secondary;
    final warmTint = isDark ? const Color(0xFF7C3AED) : const Color(0xFF38BDF8);

    return Stack(
      children: [
        Positioned.fill(
          child: ColoredBox(color: theme.scaffoldBackgroundColor),
        ),
        Positioned(
          top: -120,
          left: -80,
          child: IgnorePointer(
            child: _AmbientOrb(
              size: 340,
              color: accent.withValues(alpha: isDark ? 0.14 : 0.08),
            ),
          ),
        ),
        Positioned(
          top: 180,
          right: -110,
          child: IgnorePointer(
            child: _AmbientOrb(
              size: 300,
              color: warmTint.withValues(alpha: isDark ? 0.12 : 0.07),
            ),
          ),
        ),
        Positioned(
          bottom: -100,
          left: 40,
          child: IgnorePointer(
            child: _AmbientOrb(
              size: 280,
              color: accent.withValues(alpha: isDark ? 0.10 : 0.05),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _AmbientOrb extends StatelessWidget {
  const _AmbientOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: <Color>[color, color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}

/// Frosted liquid-glass container with backdrop blur, specular top-left rim,
/// and subtle depth shadow.
class LiquidGlassSurface extends StatelessWidget {
  /// Creates a [LiquidGlassSurface].
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = 22,
    this.blurSigma = 18,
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

    final baseSurface = tintColor ?? theme.colorScheme.surface;
    final topAlpha = isDark ? 0.78 : 0.88;
    final bottomAlpha = isDark ? 0.66 : 0.78;
    final rimColor = borderColor ??
        (isDark
            ? Colors.white.withValues(alpha: 0.14)
            : Colors.white.withValues(alpha: 0.90));
    final shadowColor = Colors.black.withValues(alpha: isDark ? 0.36 : 0.06);

    final inner =
        padding != null ? Padding(padding: padding!, child: child) : child;

    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: shadowColor,
            blurRadius: 24,
            offset: const Offset(0, 10),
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
                colors: <Color>[
                  baseSurface.withValues(alpha: topAlpha),
                  baseSurface.withValues(alpha: bottomAlpha),
                ],
              ),
              border: Border.all(
                color: rimColor,
                width: 1.1,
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
        : theme.colorScheme.surface.withValues(alpha: isDark ? 0.72 : 0.84);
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
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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

/// Frosted glass top app bar used across main screens.
class LiquidGlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  /// Creates a [LiquidGlassAppBar].
  const LiquidGlassAppBar({
    super.key,
    required this.title,
    this.actions = const <Widget>[],
  });

  /// Primary title widget (usually wrapped in `Semantics(header: true)`).
  final Widget title;

  /// Optional trailing action widgets.
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(62);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor.withValues(
              alpha: isDark ? 0.72 : 0.78,
            ),
            border: Border(
              bottom: BorderSide(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.05),
              ),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: 62,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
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
