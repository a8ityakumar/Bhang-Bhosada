import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

/// Member online / last-seen presence state from `public.user_presence`.
@immutable
class UserPresence {
  /// Creates a [UserPresence].
  const UserPresence({
    required this.lastSeenAt,
    required this.showPresence,
  });

  /// Constructs a [UserPresence] from a `user_presence` row, or returns `null`
  /// when presence is unavailable or hidden by the user (`show_presence = false`).
  static UserPresence? fromJson(
    Map<String, dynamic>? json, {
    bool allowHiddenForOwner = false,
  }) {
    if (json == null) return null;
    final show = json['show_presence'] != false;
    if (!show && !allowHiddenForOwner) return null;
    final rawSeen = json['last_seen_at'];
    if (rawSeen is! String || rawSeen.trim().isEmpty) {
      return allowHiddenForOwner
          ? UserPresence(lastSeenAt: DateTime.now().toUtc(), showPresence: show)
          : null;
    }
    final parsed = DateTime.tryParse(rawSeen)?.toLocal();
    if (parsed == null) return null;
    return UserPresence(lastSeenAt: parsed, showPresence: show);
  }

  /// Timestamp when the user was last active in foreground.
  final DateTime lastSeenAt;

  /// Whether the user has enabled presence sharing.
  final bool showPresence;

  /// Considered online if [showPresence] is enabled and [lastSeenAt] is within 2 minutes.
  bool isOnlineAt([DateTime? now]) {
    if (!showPresence) return false;
    final reference = (now ?? DateTime.now()).toLocal();
    return reference.difference(lastSeenAt).inSeconds <= 120;
  }

  /// Human-readable status string (`"Online"`, `"Last seen 5 min ago"`, etc.).
  String formatStatus([DateTime? now]) {
    if (!showPresence) return '';
    final reference = (now ?? DateTime.now()).toLocal();
    final diff = reference.difference(lastSeenAt);
    if (diff.inSeconds <= 120) {
      return 'Online';
    }
    if (diff.inMinutes < 60) {
      return 'Last seen ${diff.inMinutes} min ago';
    }

    final today = DateTime(reference.year, reference.month, reference.day);
    final seenDay = DateTime(lastSeenAt.year, lastSeenAt.month, lastSeenAt.day);
    final timeStr = DateFormat('h:mm a').format(lastSeenAt).toLowerCase();

    if (seenDay == today) {
      return 'Last seen today $timeStr';
    }
    if (seenDay == today.subtract(const Duration(days: 1))) {
      return 'Last seen yesterday $timeStr';
    }
    return 'Last seen ${DateFormat('MMM d').format(lastSeenAt)}';
  }
}
