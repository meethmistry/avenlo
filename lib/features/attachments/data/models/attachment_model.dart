import 'package:flutter/foundation.dart';

import 'package:avenlo/core/utils/id_generator.dart';

@immutable
class Attachment {
  Attachment({
    String? id,
    required this.transactionId,
    required this.fileName,
    required this.filePath,
    required this.mimeType,
    required this.fileSize,
    int? createdAt,
  }) : id = id ?? IdGenerator.newId(),
       createdAt = createdAt ?? AppClock.nowMs();

  factory Attachment.fromMap(Map<String, Object?> map) => Attachment(
    id: map['id'] as String,
    transactionId: map['transaction_id'] as String,
    fileName: map['file_name'] as String,
    filePath: map['file_path'] as String,
    mimeType: map['mime_type'] as String,
    fileSize: map['file_size'] as int,
    createdAt: map['created_at'] as int,
  );

  final String id;
  final String transactionId;
  final String fileName;
  final String filePath;
  final String mimeType;
  final int fileSize;
  final int createdAt;

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'transaction_id': transactionId,
    'file_name': fileName,
    'file_path': filePath,
    'mime_type': mimeType,
    'file_size': fileSize,
    'created_at': createdAt,
  };
}
