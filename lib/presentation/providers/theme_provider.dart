import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

final themeProvider = StateNotifierProvider<ThemeNotifier, bool>((ref) {
  return ThemeNotifier();
});

class ThemeNotifier extends StateNotifier<bool> {
  final Box _settingsBox = Hive.box('settings');

  ThemeNotifier() : super(false) {
    state = _settingsBox.get('isDark', defaultValue: false) as bool;
  }

  void toggle() {
    state = !state;
    _settingsBox.put('isDark', state);
  }
}

final currencyProvider = StateNotifierProvider<CurrencyNotifier, String>((ref) {
  return CurrencyNotifier();
});

class CurrencyNotifier extends StateNotifier<String> {
  final Box _settingsBox = Hive.box('settings');

  CurrencyNotifier() : super('₹') {
    state = _settingsBox.get('currency', defaultValue: '₹') as String;
  }

  void setCurrency(String symbol) {
    state = symbol;
    _settingsBox.put('currency', symbol);
  }
}

