/// Shared finance vocabulary used by shared finance widgets and features.
abstract class FinanceStrings {
  static const cash = 'Cash';

  static const upi = 'UPI';

  static const bank = 'Bank';

  static const bankTransfer = 'Bank transfer';

  static const debitCard = 'Debit card';

  static const creditCard = 'Credit card';

  static const netBanking = 'Net banking';

  static const other = 'Other';

  static const savings = 'Savings';

  static const investment = 'Investment';

  static const custom = 'Custom';

  static const active = 'Active';

  static const inactive = 'Inactive';

  static const filterIncluded = 'Included';

  static const filterExcluded = 'Excluded';

  static const all = 'All';

  static const filter = 'Filter';

  static const filterTransactions = 'Filter transactions';

  static const clear = 'Clear';

  static const dateRange = 'Date range';

  static const customRange = 'Custom range';

  static const allTime = 'All time';

  static const allTransactions = 'All transactions';

  static const previousMonth = 'Previous month';

  static const nextMonth = 'Next month';

  static const transfers = 'Transfers';

  static const categories = 'Categories';

  static const incomeCategories = 'Income categories';

  static const expenseCategories = 'Expense categories';

  static const allCategories = 'All categories';

  static String transactionCount(int count) =>
      count == 1 ? '1 transaction' : '$count transactions';

  static String selectedCount(int count) => '$count selected';

  static const wallet = 'Wallet';

  static const addWallet = 'Add wallet';

  static const addNewWallet = 'Add new wallet';

  static const selectWallet = 'Select wallet';

  static const walletRequired = 'Please select a wallet';

  static const myWallet = 'My Wallet';

  static const noActiveWallets =
      'No active wallets available. Add a wallet to continue.';

  static const noCompatibleAlternatives =
      'No other compatible wallets available.';

  static const noWalletsFound = 'No wallets found';

  static const unavailable = 'Unavailable';

  static const noOutstanding = 'No outstanding';

  static const noBalance = 'No balance';

  static const noWalletsTitle = 'No wallets yet';

  static const noWalletsMessage =
      'Add your first wallet to start tracking balances and transactions.';

  static const searchWalletsHint = 'Search wallets';

  static String pickerMatchesWallet(String label) => 'Matches $label';

  static String pickerClearsWallet(String label) => 'Selecting clears $label';

  static String chooseWallet(String label) => 'Choose $label';

  static const walletLockedFromDetails = 'Selected from wallet details';

  static const fromWallet = 'From wallet';

  static const toWallet = 'To wallet';

  static const fromWalletLockedForTransfer = 'Transferring from this wallet';

  static const toWalletLockedForTransfer = 'Transferring to this wallet';

  static const toWalletLockedForPayment = "Paying this card's bill";

  static const currencyPrefilledForTransfer =
      'Prefilled to match the selected transfer wallet. You can change it.';

  static const currencyLockedForTransfer =
      'Currency is locked to match the selected transfer wallet.';

  static String walletSelectorSubtitle({
    required String type,
    required String amount,
    bool outstanding = false,
  }) => '$type · ${outstanding ? '${FinanceStrings.outstanding} ' : ''}$amount';

  static String walletMeta(String type, String currencyCode) =>
      '$type · $currencyCode';

  static String walletNameType(String name, String type) => '$name · $type';

  static const outstanding = 'Outstanding';

  static const creditCardOutstanding = 'Credit card outstanding';

  static const creditLimit = 'Credit limit';

  static const limit = 'Limit';

  static const availableCredit = 'Available credit';

  static const overLimit = 'Over limit';

  static const overpayment = 'Overpayment';

  static const creditBalance = 'Credit balance';

  static String creditUsed(String percent) => '$percent used';

  static const creditCardPayment = 'Credit card payment';

  static const creditCardPurchase = 'Credit card purchase';

  static const noTransactionsYet = 'No transactions yet';

  static const noMatchingTransactions = 'No transactions match your filters';

  static const noWalletTransactions = 'No transactions for this wallet';

  static String outstandingAmount(String amount) =>
      '${FinanceStrings.outstanding} $amount';

  static String overpaymentAmount(String amount) =>
      '${FinanceStrings.overpayment} $amount';

  static String limitAmount(String amount) => '${FinanceStrings.limit} $amount';

  static String availableCreditAmount(String amount) =>
      '${FinanceStrings.availableCredit}: $amount';
}
