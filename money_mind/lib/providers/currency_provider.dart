import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/currency_formatter.dart';

class CurrencyProvider extends ChangeNotifier {
  String _symbol;

  CurrencyProvider(String initialSymbol) : _symbol = initialSymbol {
    CurrencyFormatter.setSymbol(initialSymbol);
  }

  String get symbol => _symbol;

  Future<void> setSymbol(String symbol) async {
    if (_symbol == symbol) return;
    _symbol = symbol;
    CurrencyFormatter.setSymbol(symbol);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.currencySymbolKey, symbol);
    notifyListeners();
  }
}
