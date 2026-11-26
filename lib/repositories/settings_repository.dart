import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../core/database/local_database.dart';
import '../models/app_settings_model.dart';

class SettingsRepository {
  static const String _userSettingsKey = 'user_center_settings';
  static const String _developerSettingsKey = 'developer_license_settings';

  Future<void> _ensureSettingsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  Future<UserCenterSettings> getUserSettings() async {
    final db = await LocalDatabase.database;
    await _ensureSettingsTable(db);

    final res = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: [_userSettingsKey],
    );

    if (res.isEmpty) {
      final defaultSettings = UserCenterSettings();
      await saveUserSettings(defaultSettings);
      return defaultSettings;
    }

    try {
      final jsonMap = jsonDecode(res.first['value'] as String) as Map<String, dynamic>;
      return UserCenterSettings.fromJson(jsonMap);
    } catch (_) {
      return UserCenterSettings();
    }
  }

  Future<void> saveUserSettings(UserCenterSettings settings) async {
    final db = await LocalDatabase.database;
    await _ensureSettingsTable(db);

    final jsonStr = jsonEncode(settings.toJson());
    await db.insert(
      'app_settings',
      {'key': _userSettingsKey, 'value': jsonStr},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<DeveloperLicenseSettings> getDeveloperSettings() async {
    final db = await LocalDatabase.database;
    await _ensureSettingsTable(db);

    final res = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: [_developerSettingsKey],
    );

    if (res.isEmpty) {
      final defaultDev = DeveloperLicenseSettings();
      await saveDeveloperSettings(defaultDev);
      return defaultDev;
    }

    try {
      final jsonMap = jsonDecode(res.first['value'] as String) as Map<String, dynamic>;
      return DeveloperLicenseSettings.fromJson(jsonMap);
    } catch (_) {
      return DeveloperLicenseSettings();
    }
  }

  Future<void> saveDeveloperSettings(DeveloperLicenseSettings settings) async {
    final db = await LocalDatabase.database;
    await _ensureSettingsTable(db);

    final jsonStr = jsonEncode(settings.toJson());
    await db.insert(
      'app_settings',
      {'key': _developerSettingsKey, 'value': jsonStr},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Factory Reset: Used by iSecure Systems when deploying to a new HUID center.
  /// Wipes all existing lots, lot items, and customer test data.
  Future<void> factoryResetDatabase() async {
    final db = await LocalDatabase.database;
    await db.delete('lot_items');
    await db.delete('lots');
    await db.delete('customers');
  }
}
