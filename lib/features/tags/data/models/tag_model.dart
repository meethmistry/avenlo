import 'package:flutter/foundation.dart';

import 'package:avenlo/core/utils/id_generator.dart';

@immutable
class Tag {
  Tag({String? id, required this.name, int? createdAt})
    : id = id ?? IdGenerator.newId(),
      createdAt = createdAt ?? AppClock.nowMs();

  factory Tag.fromMap(Map<String, Object?> map) => Tag(
    id: map['id'] as String,
    name: map['name'] as String,
    createdAt: map['created_at'] as int,
  );

  final String id;
  final String name;
  final int createdAt;

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'name': name,
    'created_at': createdAt,
  };
}
