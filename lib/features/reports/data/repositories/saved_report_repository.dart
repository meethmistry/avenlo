import 'package:avenlo/core/database/app_database.dart';

import '../models/saved_report_model.dart';

class SavedReportRepository {
  SavedReportRepository(this._database);

  final AppDatabase _database;

  Future<List<SavedReport>> getAll({ReportType? reportType}) async {
    final db = await _database.database;
    final rows = await db.query(
      'saved_reports',
      where: reportType == null ? null : 'report_type = ?',
      whereArgs: reportType == null ? null : [reportType.dbValue],
      orderBy: 'created_at DESC',
    );
    return rows.map(SavedReport.fromMap).toList(growable: false);
  }

  Future<SavedReport> create(SavedReport report) async {
    final db = await _database.database;
    await db.insert('saved_reports', report.toMap());
    return report;
  }

  Future<void> delete(String id) async {
    final db = await _database.database;
    await db.delete('saved_reports', where: 'id = ?', whereArgs: [id]);
  }
}
