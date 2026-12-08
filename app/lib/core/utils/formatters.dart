import 'package:intl/intl.dart';

/// Financial number, currency, and date formatting utilities.
class Formatters {
  Formatters._();

  static final NumberFormat _inrCurrencyFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static final NumberFormat _inrCompactFormat = NumberFormat.compactCurrency(
    locale: 'en_IN',
    symbol: '₹',
  );

  static final NumberFormat _usdCurrencyFormat = NumberFormat.currency(
    locale: 'en_US',
    symbol: '\$',
    decimalDigits: 2,
  );

  static final NumberFormat _usdCompactFormat = NumberFormat.compactCurrency(
    locale: 'en_US',
    symbol: '\$',
  );

  static String formatCurrency(double? value, {bool isIndia = false, int decimals = 2}) {
    if (value == null) return '--';
    if (isIndia) {
      if (decimals == 0) {
        return NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0).format(value);
      }
      return _inrCurrencyFormat.format(value);
    } else {
      if (decimals == 0) {
        return NumberFormat.currency(locale: 'en_US', symbol: '\$', decimalDigits: 0).format(value);
      }
      return _usdCurrencyFormat.format(value);
    }
  }

  static String formatCompactCurrency(double? value, {bool isIndia = false}) {
    if (value == null) return '--';
    return isIndia ? _inrCompactFormat.format(value) : _usdCompactFormat.format(value);
  }

  static String formatPercent(double? value) {
    if (value == null) return '--';
    final sign = value > 0 ? '+' : '';
    return '$sign${value.toStringAsFixed(2)}%';
  }

  static String formatScore(double? score) {
    if (score == null) return '--';
    return score.toStringAsFixed(1);
  }

  static String formatVolume(int? volume) {
    if (volume == null) return '--';
    if (volume >= 1000000000) {
      return '${(volume / 1000000000).toStringAsFixed(2)}B';
    }
    if (volume >= 1000000) {
      return '${(volume / 1000000).toStringAsFixed(2)}M';
    }
    if (volume >= 1000) {
      return '${(volume / 1000).toStringAsFixed(1)}K';
    }
    return volume.toString();
  }

  static String formatDate(DateTime? date) {
    if (date == null) return '--';
    return DateFormat('MMM dd, yyyy').format(date);
  }

  static String formatRelativeDate(DateTime? date) {
    if (date == null) return '--';
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Today';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    }
    return DateFormat('MMM dd').format(date);
  }
}
