/// Thrown when a derived monetary value cannot be represented safely as a
/// 64-bit SQLite integer.
class FinancialOverflowException implements Exception {
  const FinancialOverflowException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Integer-safe financial calculations shared by repositories and cubits.
///
/// Monetary values are always stored as integer minor units. Percentages are
/// derived only for display; division-by-zero returns a safe zero value.
class FinanceMath {
  const FinanceMath._();

  static const int maxSqliteInteger = 9223372036854775807;
  static const int minSqliteInteger = -9223372036854775808;

  /// Converts [value] to a native integer, rejecting values outside SQLite's
  /// signed 64-bit range instead of allowing wraparound.
  static int safeInt(BigInt value, {String label = 'Financial amount'}) {
    if (value > BigInt.from(maxSqliteInteger) ||
        value < BigInt.from(minSqliteInteger)) {
      throw FinancialOverflowException(
        '$label is outside the supported range.',
      );
    }
    return value.toInt();
  }

  static int safeAdd(int left, int right, {String label = 'Financial total'}) =>
      safeInt(BigInt.from(left) + BigInt.from(right), label: label);

  static int safeSubtract(
    int left,
    int right, {
    String label = 'Financial amount',
  }) => safeInt(BigInt.from(left) - BigInt.from(right), label: label);

  static int netSavings({required int income, required int expenses}) =>
      safeSubtract(income, expenses, label: 'Net savings');

  /// Asset wallet balance:
  /// opening + income - expenses + incoming transfers - outgoing transfers.
  static int walletAssetBalance({
    required int openingBalance,
    required int income,
    required int expenses,
    required int incomingTransfers,
    required int outgoingTransfers,
  }) => safeInt(
    BigInt.from(openingBalance) +
        BigInt.from(income) -
        BigInt.from(expenses) +
        BigInt.from(incomingTransfers) -
        BigInt.from(outgoingTransfers),
    label: 'Wallet balance',
  );

  /// Raw signed credit card liability net:
  /// opening + expenses - income + outgoing transfers - incoming transfers.
  ///
  /// Positive values are outstanding debt; negative values are an overpayment
  /// (credit balance). This intermediate value is never exposed as an
  /// outstanding balance, which is clamped at zero.
  static int walletLiabilityNet({
    required int openingBalance,
    required int income,
    required int expenses,
    required int incomingTransfers,
    required int outgoingTransfers,
  }) => safeInt(
    BigInt.from(openingBalance) +
        BigInt.from(expenses) -
        BigInt.from(income) +
        BigInt.from(outgoingTransfers) -
        BigInt.from(incomingTransfers),
    label: 'Wallet balance',
  );

  /// Credit card outstanding balance: the positive part of the signed net.
  /// Never negative and never capped at the credit limit.
  static int walletLiabilityBalance({
    required int openingBalance,
    required int income,
    required int expenses,
    required int incomingTransfers,
    required int outgoingTransfers,
  }) {
    final net = walletLiabilityNet(
      openingBalance: openingBalance,
      income: income,
      expenses: expenses,
      incomingTransfers: incomingTransfers,
      outgoingTransfers: outgoingTransfers,
    );
    return net > 0 ? net : 0;
  }

  /// Credit card overpayment / credit balance: the negative part of the signed
  /// net. Stored and reported separately from outstanding debt.
  static int walletCreditBalance({
    required int openingBalance,
    required int income,
    required int expenses,
    required int incomingTransfers,
    required int outgoingTransfers,
  }) {
    final net = walletLiabilityNet(
      openingBalance: openingBalance,
      income: income,
      expenses: expenses,
      incomingTransfers: incomingTransfers,
      outgoingTransfers: outgoingTransfers,
    );
    return net < 0 ? -net : 0;
  }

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
  }) =>
      safeSubtract(creditLimit, outstandingBalance, label: 'Available credit');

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
  }) => safeSubtract(budgetAmount, spentAmount, label: 'Budget remaining');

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
