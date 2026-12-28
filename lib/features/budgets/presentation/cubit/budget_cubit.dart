import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/budget_model.dart';
import '../../data/repositories/budget_repository.dart';
import 'budget_state.dart';

class BudgetCubit extends Cubit<BudgetState> {
  BudgetCubit(this._repository) : super(const BudgetInitial());

  final BudgetRepository _repository;
  bool? _isActive;

  Future<void> load({bool? isActive}) async {
    _isActive = isActive;
    emit(const BudgetLoading());
    try {
      final budgets = await _repository.getAll(isActive: isActive);
      final spending = await _repository.getSpending();
      final categories = await _repository.getAllCategories();
      emit(
        BudgetLoaded(
          budgets: budgets,
          spending: {for (final item in spending) item.budgetId: item},
          categoriesByBudget: {
            for (final budget in budgets)
              budget.id: categories
                  .where((link) => link.budgetId == budget.id)
                  .toList(growable: false),
          },
        ),
      );
    } catch (error) {
      emit(BudgetError(error.toString()));
    }
  }

  Future<bool> create(Budget budget) =>
      _mutate(() => _repository.create(budget));

  Future<bool> update(Budget budget) =>
      _mutate(() => _repository.update(budget));

  Future<bool> delete(String id) => _mutate(() => _repository.delete(id));

  Future<bool> addCategory(BudgetCategory link) =>
      _mutate(() => _repository.addCategory(link));

  Future<bool> removeCategory(String id) =>
      _mutate(() => _repository.removeCategory(id));

  Future<bool> _mutate(Future<void> Function() action) async {
    try {
      await action();
      await load(isActive: _isActive);
      return true;
    } catch (error) {
      emit(BudgetError(error.toString()));
      return false;
    }
  }
}
