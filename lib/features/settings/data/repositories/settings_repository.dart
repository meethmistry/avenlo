import 'package:sqflite/sqflite.dart';

import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/core/utils/id_generator.dart';

import '../models/app_setting_model.dart';

class SettingsRepository {
  SettingsRepository(this._database);

  final AppDatabase _database;

  Future<List<AppSetting>> getAll() async {
    final db = await _database.database;
    final rows = await db.query('app_settings', orderBy: 'key ASC');
    return rows.map(AppSetting.fromMap).toList(growable: false);
  }

  Future<AppSetting?> get(String key) async {
    final db = await _database.database;
    final rows = await db.query(
      'app_settings',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : AppSetting.fromMap(rows.first);
  }

  Future<AppSetting> set(String key, String value) async {
    final db = await _database.database;
    final setting = AppSetting(key: key, value: value);
    await db.insert(
      'app_settings',
      setting.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return setting;
  }

  Future<void> setMany(Map<String, String> values) async {
    final now = AppClock.nowMs();
    await _database.transaction((txn) async {
      for (final entry in values.entries) {
        await txn.insert('app_settings', {
          'key': entry.key,
          'value': entry.value,
          'updated_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<void> delete(String key) async {
    final db = await _database.database;
    await db.delete('app_settings', where: 'key = ?', whereArgs: [key]);
  }
}
