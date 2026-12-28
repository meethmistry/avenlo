import 'package:avenlo/core/database/app_database.dart';

import '../models/notification_model.dart';

class NotificationRepository {
  NotificationRepository(this._database);

  final AppDatabase _database;

  Future<List<AppNotification>> getAll({bool? unreadOnly}) async {
    final db = await _database.database;
    final rows = await db.query(
      'notifications',
      where: unreadOnly == true ? 'is_read = 0' : null,
      orderBy: 'created_at DESC',
    );
    return rows.map(AppNotification.fromMap).toList(growable: false);
  }

  Future<AppNotification> create(AppNotification notification) async {
    final db = await _database.database;
    await db.insert('notifications', notification.toMap());
    return notification;
  }

  Future<void> markRead(String id, {bool isRead = true}) async {
    final db = await _database.database;
    await db.update(
      'notifications',
      {'is_read': isRead ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> markAllRead() async {
    final db = await _database.database;
    await db.update('notifications', {'is_read': 1}, where: 'is_read = 0');
  }

  Future<void> delete(String id) async {
    final db = await _database.database;
    await db.delete('notifications', where: 'id = ?', whereArgs: [id]);
  }
}
