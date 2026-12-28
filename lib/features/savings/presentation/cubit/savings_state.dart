import '../../data/models/savings_model.dart';

sealed class SavingsState {
  const SavingsState();
}

final class SavingsInitial extends SavingsState {
  const SavingsInitial();
}

final class SavingsLoading extends SavingsState {
  const SavingsLoading();
}

final class SavingsLoaded extends SavingsState {
  const SavingsLoaded({
    required this.goals,
    required this.progress,
    required this.contributionsByGoal,
  });

  final List<SavingsGoal> goals;
  final Map<String, SavingsGoalProgress> progress;
  final Map<String, List<SavingsContribution>> contributionsByGoal;
}

final class SavingsError extends SavingsState {
  const SavingsError(this.message);

  final String message;
}
