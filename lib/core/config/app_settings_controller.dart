import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persisted global appearance & frosted-glass settings for OpenCampus.
class AppSettingsController extends ChangeNotifier {
  /// Creates an [AppSettingsController].
  AppSettingsController();

  /// Shared application instance listened to by `MaterialApp` and frosted widgets.
  static final AppSettingsController instance = AppSettingsController();

  static const String _kFrostedEnabledKey = 'settings.frosted_enabled';
  static const String _kFrostedIntensityKey = 'settings.frosted_intensity';
  static const String _kThemeModeKey = 'settings.theme_mode';

  bool _frostedEnabled = true;
  double _frostedIntensity = 1.0;
  ThemeMode _themeMode = ThemeMode.system;
  bool _loaded = false;

  /// Whether real-time Gaussian frosted glass blur is enabled app-wide.
  bool get frostedEnabled => _frostedEnabled;

  /// Multiplier applied to base blur sigmas (`0.25`–`2.0`, default `1.0`).
  double get frostedIntensity => _frostedIntensity;

  /// Selected [ThemeMode] (`system`, `dark`, or `light`).
  ThemeMode get themeMode => _themeMode;

  /// Whether persisted preferences have been loaded at least once.
  bool get isLoaded => _loaded;

  /// Computes the active blur sigma after applying [frostedEnabled] and [frostedIntensity].
  double effectiveSigma(double baseSigma) {
    if (!_frostedEnabled || baseSigma <= 0) return 0;
    return (baseSigma * _frostedIntensity).clamp(0.0, 40.0);
  }

  /// Loads saved preferences from [SharedPreferences].
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _frostedEnabled = prefs.getBool(_kFrostedEnabledKey) ?? true;
      _frostedIntensity =
          (prefs.getDouble(_kFrostedIntensityKey) ?? 1.0).clamp(0.25, 2.0);
      final rawTheme = prefs.getString(_kThemeModeKey);
      _themeMode = switch (rawTheme) {
        'dark' => ThemeMode.dark,
        'light' => ThemeMode.light,
        _ => ThemeMode.system,
      };
    } catch (_) {
      // Keep safe defaults in environments without SharedPreferences.
    } finally {
      _loaded = true;
      notifyListeners();
    }
  }

  /// Enables or disables the frosted glass blur effect across the app.
  Future<void> setFrostedEnabled(bool enabled) async {
    if (_frostedEnabled == enabled) return;
    _frostedEnabled = enabled;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kFrostedEnabledKey, enabled);
    } catch (_) {}
  }

  /// Updates the global frosted glass blur intensity multiplier (`0.25`–`2.0`).
  Future<void> setFrostedIntensity(double value) async {
    final clamped = value.clamp(0.25, 2.0);
    if ((_frostedIntensity - clamped).abs() < 0.001) return;
    _frostedIntensity = clamped;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_kFrostedIntensityKey, clamped);
    } catch (_) {}
  }

  /// Updates the app [ThemeMode] (`system`, `dark`, or `light`).
  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kThemeModeKey,
        switch (mode) {
          ThemeMode.dark => 'dark',
          ThemeMode.light => 'light',
          ThemeMode.system => 'system',
        },
      );
    } catch (_) {}
  }

  /// Resets in-memory state to defaults (useful for isolated widget tests).
  @visibleForTesting
  void resetForTesting() {
    _frostedEnabled = true;
    _frostedIntensity = 1.0;
    _themeMode = ThemeMode.system;
    notifyListeners();
  }
}
