import 'package:flutter/material.dart';

/// Minimalist light and dark theme definitions for OpenCampus.
abstract final class AppTheme {
  static const Color _lightBg = Color(0xFFFAFAFA);
  static const Color _lightSurface = Color(0xFFFFFFFF);
  static const Color _lightBorder = Color(0xFFE6E6EA);
  static const Color _lightInk = Color(0xFF111115);
  static const Color _lightMuted = Color(0xFF5A5A66);

  static const Color _darkBg = Color(0xFF0D0D10);
  static const Color _darkSurface = Color(0xFF16161B);
  static const Color _darkBorder = Color(0xFF282830);
  static const Color _darkInk = Color(0xFFF4F4F6);
  static const Color _darkMuted = Color(0xFFA2A2AF);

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
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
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
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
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
      chipTheme: const ChipThemeData(
        materialTapTargetSize: MaterialTapTargetSize.padded,
      ),
    );
  }
}
