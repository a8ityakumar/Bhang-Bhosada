import 'package:flutter/material.dart';

/// Minimalist OLED pitch-black dark and editorial light themes for OpenCampus.
abstract final class AppTheme {
  static const Color _lightBg = Color(0xFFF6F7FA);
  static const Color _lightSurface = Color(0xFFFFFFFF);
  static const Color _lightBorder = Color(0xFFE1E5EE);
  static const Color _lightInk = Color(0xFF0B0D12);
  static const Color _lightMuted = Color(0xFF525866);

  static const Color _darkBg = Color(0xFF000000);
  static const Color _darkSurface = Color(0xFF0B0B0E);
  static const Color _darkBorder = Color(0xFF1F1F26);
  static const Color _darkInk = Color(0xFFFAFAFC);
  static const Color _darkMuted = Color(0xFFA1A1AA);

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
      surfaceContainerLowest: const Color(0xFFF0F2F7),
      surfaceContainerHighest: const Color(0xFFE5E9F2),
    );

    return _buildTheme(
      scheme: scheme,
      scaffoldBg: _lightBg,
      surface: _lightSurface,
      sheetBg: _lightSurface,
      border: _lightBorder,
      ink: _lightInk,
    );
  }

  /// True OLED pitch-black dark [ThemeData].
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
      surfaceContainerLowest: const Color(0xFF08080A),
      surfaceContainerHighest: const Color(0xFF16161B),
    );

    return _buildTheme(
      scheme: scheme,
      scaffoldBg: _darkBg,
      surface: _darkSurface,
      sheetBg: const Color(0xFF09090B),
      border: _darkBorder,
      ink: _darkInk,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme scheme,
    required Color scaffoldBg,
    required Color surface,
    required Color sheetBg,
    required Color border,
    required Color ink,
  }) {
    final isDark = scheme.brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      dividerTheme: DividerThemeData(color: border, thickness: 0.8, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: sheetBg,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: sheetBg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: border),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: isDark ? const Color(0xFF101014) : _lightSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: border),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? const Color(0xFF16161B) : _lightInk,
        contentTextStyle: TextStyle(
          color: isDark ? _darkInk : Colors.white,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: isDark ? BorderSide(color: border) : BorderSide.none,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? const Color(0xFF0E0E12)
            : surface.withValues(alpha: 0.92),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: ink, width: 1.4),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.1,
          ),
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
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.padded,
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
