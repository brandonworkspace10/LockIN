import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Thin JSON-over-shared_preferences persistence. Small personal-app scale
/// (chat threads, generated study content) — no need for a real database.
class StorageService {
  StorageService._(this._prefs);
  final SharedPreferences _prefs;

  static StorageService? _instance;

  static Future<StorageService> instance() async {
    final existing = _instance;
    if (existing != null) return existing;
    final prefs = await SharedPreferences.getInstance();
    final created = StorageService._(prefs);
    _instance = created;
    return created;
  }

  Future<void> saveJson(String key, Object? value) =>
      _prefs.setString(key, jsonEncode(value));

  T? loadJson<T>(String key, T Function(dynamic decoded) fromJson) {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      return fromJson(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  Future<void> remove(String key) => _prefs.remove(key);
}
