import 'dart:convert';

import 'package:insafehands/models/user.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const _userKey = 'User';
  static const _useProductionApiKey = 'useProductionApi';

  Future<void> saveUser(User user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
  }

  Future<User?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return User.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  /// Persisted API environment. Defaults to [defaultValue] (production).
  Future<bool> getUseProductionApi({bool defaultValue = true}) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_useProductionApiKey) ?? defaultValue;
  }

  Future<void> setUseProductionApi(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_useProductionApiKey, value);
  }

  /// Clears the saved session user only — keeps API environment preference.
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey);
  }
}
