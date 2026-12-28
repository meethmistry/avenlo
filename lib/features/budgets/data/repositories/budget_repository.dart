import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/core/utils/id_generator.dart';

import '../models/budget_model.dart';

class BudgetRepository {
  BudgetRepository(this._database);

  final AppDatabase _database;

  Future<List<Budget>> getAll({bool? isActive}) async {
    final db = await _database.database;
    final rows = await db.query(
      'budgets',
      where: isActive == null ? null : 'is_active = ?',
      whereArgs: isActive == null ? null : [isActive ? 1 : 0],
      orderBy: 'created_at DESC',
    );
    return rows.map(Budget.fromMap).toList(growable: false);
  }

  Future<Budget?> getById(String id) async {
    final db = await _database.database;
    final rows = await db.query(
      'budgets',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Budget.fromMap(rows.first);
  }

  Future<Budget> create(Budget budget) async {
    final db = await _database.database;
    await db.insert('budgets', budget.toMap());
    return budget;
  }

  Future<Budget> update(Budget budget) async {
    final db = await _database.database;
    final updated = Budget.fromMap({
      ...budget.toMap(),
      'updated_at': AppClock.nowMs(),
    });
    await db.update(
      'budgets',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [budget.id],
    );
    return updated;
  }

  /// Budget categories cascade automatically through the foreign key.
  Future<void> delete(String id) async {
    final db = await _database.database;
    await db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<BudgetCategory>> getAllCategories({String? budgetId}) async {
    final db = await _database.database;
    final rows = await db.query(
      'budget_categories',
      where: budgetId == null ? null : 'budget_id = ?',
      whereArgs: budgetId == null ? null : [budgetId],
      orderBy: 'created_at ASC',
    );
    return rows.map(BudgetCategory.fromMap).toList(growable: false);
  }

  Future<BudgetCategory> addCategory(BudgetCategory link) async {
    final db = await _database.database;
    await db.insert('budget_categories', link.toMap());
    return link;
  }

  Future<void> removeCategory(String id) async {
    final db = await _database.database;
    await db.delete('budget_categories', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<BudgetSpending>> getSpending({String? budgetId}) async {
    final db = await _database.database;
    final rows = await db.query(
      'v_budget_spending',
      where: budgetId == null ? null : 'budget_id = ?',
      whereArgs: budgetId == null ? null : [budgetId],
      orderBy: 'start_date DESC',
    );
    return rows.map(BudgetSpending.fromMap).toList(growable: false);
  }
}
