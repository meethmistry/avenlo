import 'package:flutter/foundation.dart';

import 'package:avenlo/core/utils/id_generator.dart';

@immutable
class AppSetting {
  AppSetting({required this.key, required this.value, int? updatedAt})
    : updatedAt = updatedAt ?? AppClock.nowMs();

  factory AppSetting.fromMap(Map<String, Object?> map) => AppSetting(
    key: map['key'] as String,
    value: map['value'] as String,
    updatedAt: map['updated_at'] as int,
  );

  final String key;
  final String value;
  final int updatedAt;

  Map<String, Object?> toMap() => <String, Object?>{
    'key': key,
    'value': value,
    'updated_at': updatedAt,
  };
}
