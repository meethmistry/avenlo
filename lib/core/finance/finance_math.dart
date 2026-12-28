/// Integer-safe financial calculations shared by repositories and cubits.
///
/// Monetary values are always stored as integer minor units. Percentages are
/// derived only for display; division-by-zero returns a safe zero value.
class FinanceMath {
  const FinanceMath._();

  static int netSavings({required int income, required int expenses}) =>
      income - expenses;

  /// Asset wallet balance:
  /// opening + income - expenses + incoming transfers - outgoing transfers.
  static int walletAssetBalance({
    required int openingBalance,
    required int income,
    required int expenses,
    required int incomingTransfers,
    required int outgoingTransfers,
  }) =>
      openingBalance +
      income -
      expenses +
      incomingTransfers -
      outgoingTransfers;

  /// Credit card liability balance (outstanding amount) using the same
  /// accounting rules as `v_wallet_balances`.
  static int walletLiabilityBalance({
    required int openingBalance,
    required int income,
    required int expenses,
    required int incomingTransfers,
    required int outgoingTransfers,
  }) =>
      openingBalance +
      expenses -
      income +
      outgoingTransfers -
      incomingTransfers;

  static int walletBalance({
    required bool isLiability,
    required int openingBalance,
    required int income,
    required int expenses,
    required int incomingTransfers,
    required int outgoingTransfers,
  }) => isLiability
      ? walletLiabilityBalance(
          openingBalance: openingBalance,
          income: income,
          expenses: expenses,
          incomingTransfers: incomingTransfers,
          outgoingTransfers: outgoingTransfers,
        )
      : walletAssetBalance(
          openingBalance: openingBalance,
          income: income,
          expenses: expenses,
          incomingTransfers: incomingTransfers,
          outgoingTransfers: outgoingTransfers,
        );

  /// Available credit on a credit card:
  /// credit limit - outstanding balance.
  static int creditCardAvailable({
    required int creditLimit,
    required int outstandingBalance,
  }) => creditLimit - outstandingBalance;

  /// Credit card utilization ratio: outstanding / credit limit.
  /// Returns 0 when the limit is zero or negative to avoid division errors.
  static double creditCardUtilization({
    required int creditLimit,
    required int outstandingBalance,
  }) {
    if (creditLimit <= 0) return 0;
    return outstandingBalance / creditLimit;
  }

  /// Credit card utilization as a percentage:
  /// (outstanding / credit limit) * 100.
  static double creditCardUtilizationPercent({
    required int creditLimit,
    required int outstandingBalance,
  }) =>
      creditCardUtilization(
        creditLimit: creditLimit,
        outstandingBalance: outstandingBalance,
      ) *
      100;

  /// Available credit ratio: (available / credit limit), where available is
  /// credit limit - outstanding. Returns 0 for zero or negative limits.
  static double creditCardAvailableRatio({
    required int creditLimit,
    required int outstandingBalance,
  }) {
    if (creditLimit <= 0) return 0;
    return creditCardAvailable(
          creditLimit: creditLimit,
          outstandingBalance: outstandingBalance,
        ) /
        creditLimit;
  }

  /// Available credit as a percentage:
  /// (available / credit limit) * 100.
  static double creditCardAvailablePercent({
    required int creditLimit,
    required int outstandingBalance,
  }) =>
      creditCardAvailableRatio(
        creditLimit: creditLimit,
        outstandingBalance: outstandingBalance,
      ) *
      100;

  /// Whether the outstanding balance exceeds the card's credit limit.
  static bool creditCardOverLimit({
    required int creditLimit,
    required int outstandingBalance,
  }) {
    if (creditLimit <= 0) return outstandingBalance > 0;
    return outstandingBalance > creditLimit;
  }

  static int budgetRemaining({
    required int budgetAmount,
    required int spentAmount,
  }) => budgetAmount - spentAmount;

  /// Returns basis points (10000 = 100%) using integer arithmetic.
  static int percentageBasisPoints({
    required int numerator,
    required int denominator,
  }) {
    if (denominator == 0) return 0;
    final scaled = numerator * 10000;
    final rounded =
        (scaled + (scaled >= 0 ? denominator ~/ 2 : -denominator ~/ 2)) ~/
        denominator;
    return rounded;
  }

  /// Budget percentage: (spent / budget) * 100, in basis points.
  static int budgetPercentageBasisPoints({
    required int spentAmount,
    required int budgetAmount,
  }) =>
      percentageBasisPoints(numerator: spentAmount, denominator: budgetAmount);

  /// Savings progress: (current / target) * 100, in basis points.
  static int savingsProgressBasisPoints({
    required int currentSavings,
    required int targetAmount,
  }) => percentageBasisPoints(
    numerator: currentSavings,
    denominator: targetAmount,
  );

  /// Savings rate: ((income - expenses) / income) * 100, in basis points.
  static int savingsRateBasisPoints({
    required int income,
    required int expenses,
  }) {
    if (income <= 0) return 0;
    return percentageBasisPoints(
      numerator: netSavings(income: income, expenses: expenses),
      denominator: income,
    );
  }

  static double basisPointsToPercent(int basisPoints) => basisPoints / 100;
}
