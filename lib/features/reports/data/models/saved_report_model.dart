import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:avenlo/core/utils/id_generator.dart';

enum ReportType {
  monthly('monthly'),
  yearly('yearly'),
  income('income'),
  expense('expense'),
  budget('budget'),
  savings('savings'),
  custom('custom');

  const ReportType(this.dbValue);
  final String dbValue;

  static ReportType fromDb(String value) =>
      ReportType.values.firstWhere((item) => item.dbValue == value);
}

@immutable
class SavedReport {
  SavedReport({
    String? id,
    required this.name,
    required this.reportType,
    required this.filtersJson,
    this.filePath,
    int? createdAt,
  }) : id = id ?? IdGenerator.newId(),
       createdAt = createdAt ?? AppClock.nowMs();

  factory SavedReport.fromMap(Map<String, Object?> map) => SavedReport(
    id: map['id'] as String,
    name: map['name'] as String,
    reportType: ReportType.fromDb(map['report_type'] as String),
    filtersJson: Map<String, dynamic>.from(
      jsonDecode(map['filters_json'] as String) as Map,
    ),
    filePath: map['file_path'] as String?,
    createdAt: map['created_at'] as int,
  );

  final String id;
  final String name;
  final ReportType reportType;
  final Map<String, dynamic> filtersJson;
  final String? filePath;
  final int createdAt;

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'name': name,
    'report_type': reportType.dbValue,
    'filters_json': jsonEncode(filtersJson),
    'file_path': filePath,
    'created_at': createdAt,
  };
}
