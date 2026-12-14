import 'dart:ui';

import 'package:flutter/material.dart';

/// Pure OLED `#000000` black canvas in dark mode (with a subtle upper glass
/// catchlight wash) and airy alabaster backdrop in light mode for high-contrast
/// Apple-style Liquid Glass refraction.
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
        child: Stack(
          children: [
            Positioned(
              top: -120,
              left: -60,
              right: -60,
              child: IgnorePointer(
                child: Container(
                  height: 300,
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -0.45),
                      radius: 1.05,
                      colors: <Color>[
                        const Color(0xFF1D2434).withValues(alpha: 0.24),
                        Colors.black.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            child,
          ],
        ),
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
                    Colors.white.withValues(alpha: 0.92),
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

/// Paints Apple-inspired directional specular highlights around a rounded
/// container so glass edges catch light cleanly on top-left and bottom-right.
class _SpecularRimPainter extends CustomPainter {
  const _SpecularRimPainter({
    required this.borderRadius,
    required this.isDark,
    this.overrideColor,
  });

  static const double _strokeWidth = 1.1;

  final double borderRadius;
  final bool isDark;
  final Color? overrideColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final clampedRadius = borderRadius.clamp(0.0, size.shortestSide / 2);
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(_strokeWidth / 2),
      Radius.circular(clampedRadius),
    );

    final Paint paint;
    if (overrideColor != null) {
      paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _strokeWidth
        ..color = overrideColor!;
    } else {
      final colors = isDark
          ? <Color>[
              Colors.white.withValues(alpha: 0.36),
              Colors.white.withValues(alpha: 0.08),
              Colors.white.withValues(alpha: 0.20),
            ]
          : <Color>[
              Colors.white.withValues(alpha: 0.98),
              Colors.white.withValues(alpha: 0.42),
              const Color(0xFFCFD8EA).withValues(alpha: 0.78),
            ];

      paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _strokeWidth
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const <double>[0.0, 0.48, 1.0],
          colors: colors,
        ).createShader(rect);
    }

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _SpecularRimPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.isDark != isDark ||
        oldDelegate.overrideColor != overrideColor;
  }
}

/// Apple-style translucent Liquid Glass container with backdrop blur,
/// top specular sheen, and directional hairline rim catchlights.
class LiquidGlassSurface extends StatelessWidget {
  /// Creates a [LiquidGlassSurface].
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.blurSigma = 26,
    this.padding,
    this.onTap,
    this.tintColor,
    this.borderColor,
    this.backgroundOpacity,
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

  /// Optional opacity override for transparent media-overlay glass controls.
  final double? backgroundOpacity;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final radius = BorderRadius.circular(borderRadius);

    final topAlpha = backgroundOpacity ?? (isDark ? 0.68 : 0.78);
    final bottomAlpha = backgroundOpacity != null
        ? (backgroundOpacity! + 0.08).clamp(0.0, 1.0)
        : (isDark ? 0.80 : 0.64);
    final topColor = tintColor != null
        ? tintColor!.withValues(alpha: topAlpha)
        : (isDark
            ? const Color(0xFF1A1B22).withValues(alpha: backgroundOpacity ?? 0.64)
            : Colors.white.withValues(alpha: backgroundOpacity ?? 0.78));
    final bottomColor = tintColor != null
        ? tintColor!.withValues(alpha: bottomAlpha)
        : (isDark
            ? const Color(0xFF0A0A0E).withValues(alpha: bottomAlpha)
            : const Color(0xFFF3F6FC).withValues(alpha: bottomAlpha));
    final shadowColor = Colors.black.withValues(alpha: isDark ? 0.68 : 0.08);

    final inner =
        padding != null ? Padding(padding: padding!, child: child) : child;

    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: shadowColor,
            blurRadius: isDark ? 28 : 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: CustomPaint(
            foregroundPainter: _SpecularRimPainter(
              borderRadius: borderRadius,
              isDark: isDark,
              overrideColor: borderColor,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[topColor, bottomColor],
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 26,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(borderRadius),
                          ),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: <Color>[
                              Colors.white.withValues(alpha: isDark ? 0.12 : 0.45),
                              Colors.white.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Material(
                    color: Colors.transparent,
                    child: onTap != null
                        ? InkWell(
                            onTap: onTap,
                            borderRadius: radius,
                            child: inner,
                          )
                        : inner,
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

/// Circular `48x48` Apple Liquid Glass icon button for back, menu, and
/// floating chrome controls.
class LiquidGlassCircleButton extends StatelessWidget {
  /// Creates a [LiquidGlassCircleButton].
  const LiquidGlassCircleButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.iconSize = 20,
    this.iconColor,
    this.size = 44,
    this.translucentOverlay = false,
  });

  /// Icon displayed inside the glass circle.
  final IconData icon;

  /// Tooltip and semantic button label.
  final String tooltip;

  /// Tap callback; disables interactions when `null`.
  final VoidCallback? onPressed;

  /// Icon glyph size.
  final double iconSize;

  /// Optional icon tint override.
  final Color? iconColor;

  /// Visual circle diameter (minimum tap target stays >= 48dp via Semantics/padding).
  final double size;

  /// Renders extra-translucent smoked Liquid Glass tuned for floating over banners/photos.
  final bool translucentOverlay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final fg = iconColor ??
        (translucentOverlay ? Colors.white : theme.colorScheme.onSurface);

    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        excludeSemantics: true,
        label: tooltip,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
            child: LiquidGlassSurface(
              borderRadius: 999,
              blurSigma: translucentOverlay ? 20 : 24,
              tintColor: translucentOverlay
                  ? const Color(0xFF090A0E)
                  : (isDark ? const Color(0xFF181920) : Colors.white),
              backgroundOpacity: translucentOverlay ? 0.42 : null,
              borderColor: translucentOverlay
                  ? Colors.white.withValues(alpha: 0.34)
                  : null,
              onTap: onPressed,
              child: SizedBox(
                width: size,
                height: size,
                child: Icon(icon, size: iconSize, color: fg),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Interactive Apple-style liquid-glass pill chip with frosted backdrop blur
/// and spring selection highlight.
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
    final fg = selected
        ? theme.colorScheme.onPrimary
        : theme.colorScheme.onSurface;

    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: label,
      child: AnimatedScale(
        scale: selected ? 1.02 : 1.0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: CustomPaint(
              foregroundPainter: _SpecularRimPainter(
                borderRadius: 999,
                isDark: isDark,
                overrideColor: selected ? theme.colorScheme.primary : null,
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(999),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    constraints:
                        const BoxConstraints(minHeight: 48, minWidth: 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: selected
                          ? null
                          : LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: isDark
                                  ? <Color>[
                                      const Color(0xFF1C1D24)
                                          .withValues(alpha: 0.65),
                                      const Color(0xFF0D0D12)
                                          .withValues(alpha: 0.78),
                                    ]
                                  : <Color>[
                                      Colors.white.withValues(alpha: 0.80),
                                      const Color(0xFFF2F5FC)
                                          .withValues(alpha: 0.64),
                                    ],
                            ),
                      color: selected ? theme.colorScheme.primary : null,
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
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Frosted Apple Liquid Glass top app bar tuned for pure pitch-black `#000000`
/// OLED dark mode and luminous airy light mode.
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
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? <Color>[
                      const Color(0xFF14151A).withValues(alpha: 0.72),
                      Colors.black.withValues(alpha: 0.64),
                    ]
                  : <Color>[
                      Colors.white.withValues(alpha: 0.84),
                      theme.scaffoldBackgroundColor.withValues(alpha: 0.72),
                    ],
            ),
            border: Border(
              bottom: BorderSide(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.14)
                    : Colors.white.withValues(alpha: 0.88),
                width: 0.8,
              ),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: 62,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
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

/// Frosted Apple Liquid Glass wrapper for modal bottom sheets.
class LiquidGlassSheet extends StatelessWidget {
  /// Creates a [LiquidGlassSheet].
  const LiquidGlassSheet({
    super.key,
    required this.child,
    this.showDragHandle = true,
  });

  /// Sheet body widget.
  final Widget child;

  /// Whether to render the centered frosted drag pill at the top.
  final bool showDragHandle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    const radius = BorderRadius.vertical(top: Radius.circular(28));

    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? <Color>[
                      const Color(0xFF181920).withValues(alpha: 0.84),
                      const Color(0xFF09090D).withValues(alpha: 0.92),
                    ]
                  : <Color>[
                      Colors.white.withValues(alpha: 0.92),
                      const Color(0xFFF3F6FC).withValues(alpha: 0.84),
                    ],
            ),
            border: Border(
              top: BorderSide(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.24)
                    : Colors.white.withValues(alpha: 0.98),
                width: 1.0,
              ),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showDragHandle) ...[
                const SizedBox(height: 10),
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.28)
                        : Colors.black.withValues(alpha: 0.20),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 6),
              ],
              Flexible(child: child),
            ],
          ),
        ),
      ),
    );
  }
}
