import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/core/utils/id_generator.dart';

import '../models/savings_model.dart';

class SavingsRepository {
  SavingsRepository(this._database);

  final AppDatabase _database;

  Future<List<SavingsGoal>> getGoals({SavingsGoalStatus? status}) async {
    final db = await _database.database;
    final rows = await db.query(
      'savings_goals',
      where: status == null ? null : 'status = ?',
      whereArgs: status == null ? null : [status.dbValue],
      orderBy: 'created_at DESC',
    );
    return rows.map(SavingsGoal.fromMap).toList(growable: false);
  }

  Future<SavingsGoal?> getGoalById(String id) async {
    final db = await _database.database;
    final rows = await db.query(
      'savings_goals',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : SavingsGoal.fromMap(rows.first);
  }

  Future<SavingsGoal> createGoal(SavingsGoal goal) async {
    final db = await _database.database;
    await db.insert('savings_goals', goal.toMap());
    return goal;
  }

  Future<SavingsGoal> updateGoal(SavingsGoal goal) async {
    final db = await _database.database;
    final updated = SavingsGoal.fromMap({
      ...goal.toMap(),
      'updated_at': AppClock.nowMs(),
    });
    await db.update(
      'savings_goals',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [goal.id],
    );
    return updated;
  }

  Future<void> deleteGoal(String id) async {
    final db = await _database.database;
    await db.delete('savings_goals', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<SavingsContribution>> getContributions(String goalId) async {
    final db = await _database.database;
    final rows = await db.query(
      'savings_contributions',
      where: 'goal_id = ?',
      whereArgs: [goalId],
      orderBy: 'contribution_date DESC, created_at DESC',
    );
    return rows.map(SavingsContribution.fromMap).toList(growable: false);
  }

  Future<SavingsContribution> addContribution(
    SavingsContribution contribution,
  ) async {
    final db = await _database.database;
    await db.insert('savings_contributions', contribution.toMap());
    return contribution;
  }

  Future<SavingsContribution> updateContribution(
    SavingsContribution contribution,
  ) async {
    final db = await _database.database;
    final updated = SavingsContribution.fromMap({
      ...contribution.toMap(),
      'updated_at': AppClock.nowMs(),
    });
    await db.update(
      'savings_contributions',
      updated.toMap(),
      where: 'id = ?',
      whereArgs: [contribution.id],
    );
    return updated;
  }

  Future<void> deleteContribution(String id) async {
    final db = await _database.database;
    await db.delete('savings_contributions', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<SavingsGoalProgress>> getProgress() async {
    final db = await _database.database;
    final rows = await db.query('v_savings_goal_progress');
    return rows.map(SavingsGoalProgress.fromMap).toList(growable: false);
  }

  Future<SavingsGoalProgress?> getGoalProgress(String goalId) async {
    final db = await _database.database;
    final rows = await db.query(
      'v_savings_goal_progress',
      where: 'goal_id = ?',
      whereArgs: [goalId],
      limit: 1,
    );
    return rows.isEmpty ? null : SavingsGoalProgress.fromMap(rows.first);
  }
}
