import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:notifyloop/data/models/app_settings.dart';

class SettingsStore {
  static const _storageKey = 'notifyloop.settings.v1';

  Future<AppSettings> load() async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = preferences.getString(_storageKey);
    if (encoded == null || encoded.isEmpty) return const AppSettings();
    try {
      final decoded = jsonDecode(encoded) as Map<String, dynamic>;
      return AppSettings.fromJson(decoded);
    } on FormatException {
      return const AppSettings();
    } on TypeError {
      return const AppSettings();
    }
  }

  Future<void> save(AppSettings settings) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_storageKey, jsonEncode(settings.toJson()));
  }
}
