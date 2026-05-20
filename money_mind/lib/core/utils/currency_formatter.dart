import 'package:intl/intl.dart';

class CurrencyFormatter {
  CurrencyFormatter._();

  static String _symbol = '₱';
  static String get symbol => _symbol;
  static void setSymbol(String symbol) => _symbol = symbol;

  static String format(double amount, {String? symbol}) {
    final s = symbol ?? _symbol;
    final formatter = NumberFormat('#,##0.00', 'en_US');
    return '$s${formatter.format(amount)}';
  }

  static String formatCompact(double amount, {String? symbol}) {
    final s = symbol ?? _symbol;
    if (amount >= 1000000) {
      return '$s${(amount / 1000000).toStringAsFixed(1)}M';
    } else if (amount >= 1000) {
      return '$s${(amount / 1000).toStringAsFixed(1)}K';
    }
    return format(amount, symbol: s);
  }
}