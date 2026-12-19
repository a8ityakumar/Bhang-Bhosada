import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Strict URL launcher that permits only `https://` destinations and blocks
/// insecure or local schemes such as `http:`, `tel:`, `intent:`, and `file:`.
abstract final class SafeUrlLauncher {
  /// Validates and parses [rawUrl].
  ///
  /// When [allowImplicitHttps] is `true` (used for profile website inputs like
  /// `github.com/user`), schemeless hosts default to `https://`. Explicit
  /// non-`https` schemes always return `null`.
  static Uri? parseHttpsUri(
    String rawUrl, {
    bool allowImplicitHttps = false,
  }) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;

    final hasExplicitScheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*:').hasMatch(trimmed);
    final candidate =
        (!hasExplicitScheme && allowImplicitHttps) ? 'https://$trimmed' : trimmed;
    final uri = Uri.tryParse(candidate);
    if (uri == null) return null;
    if (uri.scheme.toLowerCase() != 'https') return null;
    if (uri.host.trim().isEmpty) return null;
    return uri;
  }

  /// Opens [rawUrl] externally if and only if it resolves to an `https://` URI.
  static Future<bool> openHttpsUrl(
    BuildContext context,
    String rawUrl, {
    bool allowImplicitHttps = false,
  }) async {
    final uri = parseHttpsUri(
      rawUrl,
      allowImplicitHttps: allowImplicitHttps,
    );
    if (uri == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Only secure https:// links can be opened.'),
          ),
        );
      }
      return false;
    }

    if (await canLaunchUrl(uri)) {
      return launchUrl(uri, mode: LaunchMode.externalApplication);
    }

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open website link.')),
      );
    }
    return false;
  }
}
