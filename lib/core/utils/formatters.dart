import 'package:intl/intl.dart';

/// Shared display formatters for currency and percentages.
abstract final class AppFormatters {
  static final NumberFormat _usdFormat = NumberFormat.currency(
    locale: 'en_US',
    symbol: r'$',
    decimalDigits: 2,
  );

  static String currency(num value) => _usdFormat.format(value);

  static String discountPercent(double value) => '-${value.round()}%';
}
