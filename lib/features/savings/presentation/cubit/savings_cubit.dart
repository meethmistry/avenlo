import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/savings_model.dart';
import '../../data/repositories/savings_repository.dart';
import 'savings_state.dart';

class SavingsCubit extends Cubit<SavingsState> {
  SavingsCubit(this._repository) : super(const SavingsInitial());

  final SavingsRepository _repository;
  SavingsGoalStatus? _statusFilter;

  Future<void> load({SavingsGoalStatus? status}) async {
    _statusFilter = status;
    emit(const SavingsLoading());
    try {
      final goals = await _repository.getGoals(status: status);
      final progress = await _repository.getProgress();
      final contributions = <String, List<SavingsContribution>>{};
      for (final goal in goals) {
        contributions[goal.id] = await _repository.getContributions(goal.id);
      }
      emit(
        SavingsLoaded(
          goals: goals,
          progress: {for (final item in progress) item.goalId: item},
          contributionsByGoal: contributions,
        ),
      );
    } catch (error) {
      emit(SavingsError(error.toString()));
    }
  }

  Future<bool> createGoal(SavingsGoal goal) =>
      _mutate(() => _repository.createGoal(goal));

  Future<bool> updateGoal(SavingsGoal goal) =>
      _mutate(() => _repository.updateGoal(goal));

  Future<bool> deleteGoal(String id) =>
      _mutate(() => _repository.deleteGoal(id));

  Future<bool> addContribution(SavingsContribution contribution) =>
      _mutate(() => _repository.addContribution(contribution));

  Future<bool> updateContribution(SavingsContribution contribution) =>
      _mutate(() => _repository.updateContribution(contribution));

  Future<bool> deleteContribution(String id) =>
      _mutate(() => _repository.deleteContribution(id));

  Future<bool> _mutate(Future<void> Function() action) async {
    try {
      await action();
      await load(status: _statusFilter);
      return true;
    } catch (error) {
      emit(SavingsError(error.toString()));
      return false;
    }
  }
}
