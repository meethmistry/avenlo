import 'package:flutter/foundation.dart';

import 'package:avenlo/core/utils/id_generator.dart';

enum NotificationType {
  budget('budget'),
  savings('savings'),
  recurring('recurring'),
  general('general');

  const NotificationType(this.dbValue);
  final String dbValue;

  static NotificationType fromDb(String value) =>
      NotificationType.values.firstWhere((item) => item.dbValue == value);
}

@immutable
class AppNotification {
  AppNotification({
    String? id,
    required this.title,
    required this.message,
    required this.type,
    this.referenceId,
    this.isRead = false,
    int? createdAt,
  }) : id = id ?? IdGenerator.newId(),
       createdAt = createdAt ?? AppClock.nowMs();

  factory AppNotification.fromMap(Map<String, Object?> map) => AppNotification(
    id: map['id'] as String,
    title: map['title'] as String,
    message: map['message'] as String,
    type: NotificationType.fromDb(map['type'] as String),
    referenceId: map['reference_id'] as String?,
    isRead: (map['is_read'] as int) == 1,
    createdAt: map['created_at'] as int,
  );

  final String id;
  final String title;
  final String message;
  final NotificationType type;
  final String? referenceId;
  final bool isRead;
  final int createdAt;

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'title': title,
    'message': message,
    'type': type.dbValue,
    'reference_id': referenceId,
    'is_read': isRead ? 1 : 0,
    'created_at': createdAt,
  };
}
