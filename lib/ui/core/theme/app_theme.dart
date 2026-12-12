import 'package:flutter/material.dart';

/// Minimalist light and dark theme definitions tuned for liquid-glass surfaces.
abstract final class AppTheme {
  static const Color _lightBg = Color(0xFFF3F5FA);
  static const Color _lightSurface = Color(0xFFFFFFFF);
  static const Color _lightBorder = Color(0xFFDCE1EC);
  static const Color _lightInk = Color(0xFF0F1117);
  static const Color _lightMuted = Color(0xFF474A57);

  static const Color _darkBg = Color(0xFF090B10);
  static const Color _darkSurface = Color(0xFF151822);
  static const Color _darkBorder = Color(0xFF282C3C);
  static const Color _darkInk = Color(0xFFF4F6FB);
  static const Color _darkMuted = Color(0xFFA6AAB9);

  static const Color _accentLight = Color(0xFF2563EB);
  static const Color _accentDark = Color(0xFF60A5FA);

  /// Minimalist light [ThemeData].
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: _accentLight,
      brightness: Brightness.light,
      surface: _lightSurface,
    ).copyWith(
      primary: _lightInk,
      onPrimary: Colors.white,
      secondary: _accentLight,
      outlineVariant: _lightBorder,
      onSurface: _lightInk,
      onSurfaceVariant: _lightMuted,
      surfaceContainerLowest: const Color(0xFFEEF1F7),
      surfaceContainerHighest: const Color(0xFFE3E7F0),
    );

    return _buildTheme(
      scheme: scheme,
      scaffoldBg: _lightBg,
      surface: _lightSurface,
      border: _lightBorder,
      ink: _lightInk,
    );
  }

  /// Minimalist dark [ThemeData].
  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: _accentDark,
      brightness: Brightness.dark,
      surface: _darkSurface,
    ).copyWith(
      primary: _darkInk,
      onPrimary: _darkBg,
      secondary: _accentDark,
      outlineVariant: _darkBorder,
      onSurface: _darkInk,
      onSurfaceVariant: _darkMuted,
      surfaceContainerLowest: const Color(0xFF1A1E2B),
      surfaceContainerHighest: const Color(0xFF252A3B),
    );

    return _buildTheme(
      scheme: scheme,
      scaffoldBg: _darkBg,
      surface: _darkSurface,
      border: _darkBorder,
      ink: _darkInk,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme scheme,
    required Color scaffoldBg,
    required Color surface,
    required Color border,
    required Color ink,
  }) {
    return ThemeData(
      useMaterial3: true,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface.withValues(
          alpha: scheme.brightness == Brightness.dark ? 0.76 : 0.88,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: ink, width: 1.4),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
          side: BorderSide(color: border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
    );
  }
}
