import '../../data/models/budget_model.dart';

sealed class BudgetState {
  const BudgetState();
}

final class BudgetInitial extends BudgetState {
  const BudgetInitial();
}

final class BudgetLoading extends BudgetState {
  const BudgetLoading();
}

final class BudgetLoaded extends BudgetState {
  const BudgetLoaded({
    required this.budgets,
    required this.spending,
    required this.categoriesByBudget,
  });

  final List<Budget> budgets;
  final Map<String, BudgetSpending> spending;
  final Map<String, List<BudgetCategory>> categoriesByBudget;
}

final class BudgetError extends BudgetState {
  const BudgetError(this.message);

  final String message;
}
