import 'package:supabase_flutter/supabase_flutter.dart';

/// Translates backend rate-limit (429), auth/session (401), and Supabase errors
/// into clear user-facing messages.
abstract final class AppErrorMapper {
  /// Converts [error] into a concise, friendly UI error string.
  static String friendly(
    Object error, {
    String fallback = 'Something went wrong. Please try again.',
  }) {
    if (error is AuthException) {
      final msg = error.message.trim();
      final lower = msg.toLowerCase();
      final code = (error.code ?? '').toLowerCase();
      if (error.statusCode == '429' ||
          code == 'over_email_send_rate_limit' ||
          lower.contains('rate limit') ||
          lower.contains('too many')) {
        return 'Too many requests right now. Please wait a moment and try again.';
      }
      if (error.statusCode == '401' ||
          lower.contains('jwt') ||
          lower.contains('session expired') ||
          lower.contains('not authenticated') ||
          lower.contains('invalid refresh token')) {
        return 'Your session expired. Please sign in again.';
      }
      if (msg.isNotEmpty) return msg;
    }

    if (error is PostgrestException) {
      final msg = error.message.trim();
      final lower = msg.toLowerCase();
      final code = (error.code ?? '').trim();
      if (code == '429' ||
          code == 'P0001' && lower.contains('rate') ||
          lower.contains('rate limit') ||
          lower.contains('too many') ||
          lower.contains('hourly limit')) {
        return 'Slow down a little — you reached the hourly limit. Try again later.';
      }
      if (code == '401' ||
          code == 'PGRST301' ||
          lower.contains('jwt') ||
          lower.contains('not authenticated') ||
          lower.contains('permission denied')) {
        return 'Your session expired or lacks permission. Please sign in again.';
      }
      if (msg.isNotEmpty) return msg;
    }

    if (error is FunctionException) {
      if (error.status == 429) {
        return 'Too many requests right now. Please wait a moment and try again.';
      }
      if (error.status == 401) {
        return 'Your session expired. Please sign in again.';
      }
    }

    if (error is StorageException) {
      final msg = error.message.trim();
      final lower = msg.toLowerCase();
      if (error.statusCode == '429' || lower.contains('rate limit')) {
        return 'Too many upload requests right now. Wait a moment and try again.';
      }
      if (error.statusCode == '401' || lower.contains('expired')) {
        return 'Your session expired. Please sign in again.';
      }
      if (msg.isNotEmpty) return msg;
    }

    final raw = error.toString().toLowerCase();
    if (raw.contains('429') || raw.contains('rate limit')) {
      return 'Slow down a little and try again in a moment.';
    }
    if (raw.contains('401') || raw.contains('jwt expired')) {
      return 'Your session expired. Please sign in again.';
    }
    return fallback;
  }
}
