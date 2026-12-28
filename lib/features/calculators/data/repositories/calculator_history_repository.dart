import 'package:avenlo/core/database/app_database.dart';

import '../models/calculator_history_model.dart';

class CalculatorHistoryRepository {
  CalculatorHistoryRepository(this._database);

  final AppDatabase _database;

  Future<List<CalculatorHistory>> getAll({
    CalculatorType? calculatorType,
    int limit = 100,
  }) async {
    final db = await _database.database;
    final rows = await db.query(
      'calculator_history',
      where: calculatorType == null ? null : 'calculator_type = ?',
      whereArgs: calculatorType == null ? null : [calculatorType.dbValue],
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map(CalculatorHistory.fromMap).toList(growable: false);
  }

  Future<CalculatorHistory> create(CalculatorHistory history) async {
    final db = await _database.database;
    await db.insert('calculator_history', history.toMap());
    return history;
  }

  Future<void> delete(String id) async {
    final db = await _database.database;
    await db.delete('calculator_history', where: 'id = ?', whereArgs: [id]);
  }
}
