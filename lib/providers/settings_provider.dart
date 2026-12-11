import 'dart:convert';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsProvider extends ChangeNotifier {
  static const String _kTheme = 'theme_mode';
  static const String _kLang = 'language';
  static const String _kPin = 'pin_hash';

  SharedPreferences? _prefs;
  ThemeMode _themeMode = ThemeMode.system;
  String _lang = 'en';
  String? _pinHash;
  bool _unlocked = true;
  bool _suppressLock = false;

  ThemeMode get themeMode => _themeMode;
  String get lang => _lang;
  bool get pinEnabled => _pinHash != null;
  bool get unlocked => _unlocked;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;

    switch (prefs.getString(_kTheme)) {
      case 'light':
        _themeMode = ThemeMode.light;
        break;
      case 'dark':
        _themeMode = ThemeMode.dark;
        break;
      default:
        _themeMode = ThemeMode.system;
    }

    final savedLang = prefs.getString(_kLang);
    if (savedLang != null && (savedLang == 'en' || savedLang == 'gu')) {
      _lang = savedLang;
    } else {
      _lang =
          ui.PlatformDispatcher.instance.locale.languageCode == 'gu' ? 'gu' : 'en';
    }

    _pinHash = prefs.getString(_kPin);
    _unlocked = _pinHash == null;
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final value = mode == ThemeMode.light
        ? 'light'
        : mode == ThemeMode.dark
            ? 'dark'
            : 'system';
    await _prefs?.setString(_kTheme, value);
  }

  Future<void> setLanguage(String lang) async {
    _lang = lang;
    notifyListeners();
    await _prefs?.setString(_kLang, lang);
  }

  // ---------- PIN ----------

  static String _hash(String pin) =>
      sha256.convert(utf8.encode('my_expense_v1:$pin')).toString();

  bool verifyPin(String pin) => _pinHash != null && _hash(pin) == _pinHash;

  Future<void> setPin(String pin) async {
    _pinHash = _hash(pin);
    _unlocked = true;
    notifyListeners();
    await _prefs?.setString(_kPin, _pinHash!);
  }

  Future<void> disablePin() async {
    _pinHash = null;
    _unlocked = true;
    notifyListeners();
    await _prefs?.remove(_kPin);
  }

  void unlock() {
    _unlocked = true;
    notifyListeners();
  }

  /// Called when the app goes to the background. Returns true if it locked.
  bool lockIfNeeded() {
    if (_pinHash == null) return false;
    if (_suppressLock) {
      _suppressLock = false;
      return false;
    }
    if (!_unlocked) return false;
    _unlocked = false;
    notifyListeners();
    return true;
  }

  /// Use before opening the system file picker so the app does not lock itself.
  void suppressNextLock() => _suppressLock = true;
  void clearSuppress() => _suppressLock = false;
}
