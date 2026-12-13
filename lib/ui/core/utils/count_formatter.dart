/// Shared compact counter formatter matching `(10.9k, 11M, 2B)` styling.
abstract final class CountFormatter {
  /// Formats [count] into a compact social stat string using lowercase `k`
  /// for thousands, uppercase `M` for millions, and uppercase `B` for billions.
  static String compact(int count) {
    if (count < 0) return '0';
    if (count >= 1000000000) {
      return _formatScaled(count / 1000000000, 'B');
    }
    if (count >= 1000000) {
      return _formatScaled(count / 1000000, 'M');
    }
    if (count >= 1000) {
      return _formatScaled(count / 1000, 'k');
    }
    return '$count';
  }

  static String _formatScaled(double value, String suffix) {
    final fixed = value.toStringAsFixed(1);
    final clean =
        fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed;
    return '$clean$suffix';
  }
}
