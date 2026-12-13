/// Shared normalization and validation for permanent unique OpenCampus usernames.
abstract final class UsernameValidator {
  static final RegExp _pattern = RegExp(r'^[a-z0-9._]{3,30}$');

  /// Strips leading `@` signs, trims whitespace, and lowercases [raw].
  static String normalize(String? raw) {
    return (raw ?? '').trim().replaceFirst(RegExp(r'^@+'), '').toLowerCase();
  }

  /// Returns an error message when [raw] is invalid, or `null` when valid.
  static String? validate(String? raw, {bool required = false}) {
    final normalized = normalize(raw);
    if (normalized.isEmpty) {
      return required ? 'Choose a unique username (3-30 characters).' : null;
    }
    if (!_pattern.hasMatch(normalized)) {
      return 'Username must be 3-30 characters using letters, numbers, dots, or underscores.';
    }
    return null;
  }
}
