import 'package:flutter/material.dart';

/// Minimalist light and dark theme definitions for OpenCampus.
abstract final class AppTheme {
  static const Color _lightBg = Color(0xFFF7F7F9);
  static const Color _lightSurface = Color(0xFFFFFFFF);
  static const Color _lightBorder = Color(0xFFE5E6EB);
  static const Color _lightInk = Color(0xFF101116);
  static const Color _lightMuted = Color(0xFF4A4B56);

  static const Color _darkBg = Color(0xFF0C0D10);
  static const Color _darkSurface = Color(0xFF15161B);
  static const Color _darkBorder = Color(0xFF272832);
  static const Color _darkInk = Color(0xFFF4F4F7);
  static const Color _darkMuted = Color(0xFFA2A3B0);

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
      surfaceContainerLowest: const Color(0xFFF3F4F7),
      surfaceContainerHighest: const Color(0xFFEAECEF),
    );

    return _buildTheme(
      scheme: scheme,
      scaffoldBg: _lightBg,
      surface: _lightSurface,
      border: _lightBorder,
      ink: _lightInk,
      muted: _lightMuted,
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
      surfaceContainerLowest: const Color(0xFF1A1B22),
      surfaceContainerHighest: const Color(0xFF23242E),
    );

    return _buildTheme(
      scheme: scheme,
      scaffoldBg: _darkBg,
      surface: _darkSurface,
      border: _darkBorder,
      ink: _darkInk,
      muted: _darkMuted,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme scheme,
    required Color scaffoldBg,
    required Color surface,
    required Color border,
    required Color ink,
    required Color muted,
  }) {
    return ThemeData(
      useMaterial3: true,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        elevation: 0,
        indicatorColor: scheme.surfaceContainerHighest,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? ink : muted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected ? ink : muted,
            size: 22,
          );
        }),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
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
