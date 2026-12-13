/// Supabase project configuration with `--dart-define` override support.
abstract final class SupabaseConfig {
  /// The Supabase project URL.
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://iauztdmldrdayrkpodqw.supabase.co',
  );

  /// The Supabase publishable API key for client applications.
  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_7SW5ZGYav1uIOGSp1LpQ0Q_2HyJOeEZ',
  );

  /// The OAuth and magic-link deep-link callback URI for mobile targets.
  static const String redirectUri = 'io.opencampus.app://login-callback/';

  /// The storage bucket name used for universal user uploads.
  static const String uploadsBucket = 'uploads';
}
