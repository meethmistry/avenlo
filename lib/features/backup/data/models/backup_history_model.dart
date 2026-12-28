import 'package:flutter/foundation.dart';

import 'package:avenlo/core/utils/id_generator.dart';

enum BackupType {
  full('full'),
  selected('selected');

  const BackupType(this.dbValue);
  final String dbValue;

  static BackupType fromDb(String value) =>
      BackupType.values.firstWhere((item) => item.dbValue == value);
}

enum BackupStatus {
  success('success'),
  failed('failed'),
  inProgress('in_progress');

  const BackupStatus(this.dbValue);
  final String dbValue;

  static BackupStatus fromDb(String value) =>
      BackupStatus.values.firstWhere((item) => item.dbValue == value);
}

@immutable
class BackupHistory {
  BackupHistory({
    String? id,
    required this.fileName,
    this.filePath,
    required this.backupType,
    this.fileSize = 0,
    required this.status,
    int? createdAt,
  }) : id = id ?? IdGenerator.newId(),
       createdAt = createdAt ?? AppClock.nowMs();

  factory BackupHistory.fromMap(Map<String, Object?> map) => BackupHistory(
    id: map['id'] as String,
    fileName: map['file_name'] as String,
    filePath: map['file_path'] as String?,
    backupType: BackupType.fromDb(map['backup_type'] as String),
    fileSize: map['file_size'] as int,
    status: BackupStatus.fromDb(map['status'] as String),
    createdAt: map['created_at'] as int,
  );

  final String id;
  final String fileName;
  final String? filePath;
  final BackupType backupType;
  final int fileSize;
  final BackupStatus status;
  final int createdAt;

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'file_name': fileName,
    'file_path': filePath,
    'backup_type': backupType.dbValue,
    'file_size': fileSize,
    'status': status.dbValue,
    'created_at': createdAt,
  };
}
