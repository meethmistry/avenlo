abstract class AppStrings {
  static const appName = 'Avenlo';

  // Common actions
  static const edit = 'Edit';
  static const delete = 'Delete';
  static const save = 'Save';
  static const cancel = 'Cancel';
  static const close = 'Close';
  static const apply = 'Apply';
  static const back = 'Back';
  static const continueAction = 'Continue';
  static const skip = 'Skip';
  static const getStarted = 'Get Started';
  static const noValue = '—';
  static const retry = 'Retry';

  // Shared formatting
  static const metaSeparator = ' · ';
  static const rangeSeparator = ' – ';
  static const rangeOpen = '…';
  static String meta(String left, String right) => '$left · $right';
  static String optional(String label) => '$label (optional)';
  static String route(String from, String to) => '$from → $to';
  static String currencyPrefix(String symbol) => '$symbol ';
  static String signedAmount({
    required bool positive,
    required String amount,
  }) => '${positive ? '+' : '-'}$amount';
  static String percent(String value) => '$value%';

  // Finance basics
  static const income = 'Income';
  static const expense = 'Expense';
  static const transactions = 'Transactions';
  static const overview = 'Overview';
  static const analytics = 'Analytics';
  static const calculators = 'Calculators';
  static const addIncome = 'Add income';
  static const addExpense = 'Add expense';
  static const totalBalance = 'Total balance';

  // Shared tagline
  static const allWalletsOnePlace = 'All your wallets, one place';

  // Notifications
  static const notifications = 'Notifications';

  // Payment methods and wallet type labels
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

  // Navigation / settings
  static const settings = 'Settings';
  static const appearance = 'Appearance';
  static const general = 'General';
  static const currency = 'Currency';

  // Theme
  static const themeSystem = 'System';
  static const themeLight = 'Light';
  static const themeDark = 'Dark';
  static String themeSemantics(String theme) => '$theme theme';

  // Onboarding
  static const onboardingTitle1 = 'Take control of your money';
  static const onboardingSubtitle1 =
      'Track income and expenses with ease. See exactly what goes to food, transport, shopping and more.';
  static const onboardingSubtitle2 =
      'Keep bank, UPI and digital wallets together. Check balances and transfer money in a few taps.';
  static const onboardingTitle3 = 'Make smarter money decisions';
  static const onboardingSubtitle3 =
      'Get clear insights into your spending habits, stay on budget and reach your financial goals.';

  // Placeholder pages
  static String comingSoon(String title) => '$title coming soon';

  // Currency picker
  static const currencyPopular = 'Popular';
  static const currencyAll = 'All currencies';
  static const selectCurrency = 'Select currency';
  static const currencyRequiredMessage =
      'Please select a currency first to use the app.';
  static const searchCurrencyHint = 'Search name, code or symbol';
  static const noCurrencyFound = 'No currency found';
  static const noCurrencyBalance = 'No currencies with balance yet';
  static String currencyCount(int count) =>
      count == 1 ? '1 currency' : '$count currencies';
  static String applyCurrency(String code) => 'Apply $code';
  static String currencySubtitle(String code, String name) => '$code  $name';
  static String currencyTrailing(String code, String symbol) =>
      '$code  $symbol';

  // Exit confirmation
  static const exitAppTitle = 'Exit app?';
  static const exitAppMessage = 'Press the back button again to exit the app.';
  static const no = 'No';
  static const exit = 'Exit';

  // Wallets
  static const wallets = 'Wallets';
  static const addWallet = 'Add wallet';
  static const walletActions = 'Wallet actions';
  static const editWallet = 'Edit wallet';
  static const deleteWallet = 'Delete wallet';
  static const walletDetails = 'Wallet details';
  static const walletName = 'Wallet name';
  static const walletType = 'Wallet type';
  static const openingBalance = 'Opening balance';
  static const description = 'Description';
  static const icon = 'Icon';
  static const color = 'Color';
  static const selectIcon = 'Select icon';
  static const selectColor = 'Select color';
  static const includeInTotal = 'Include in total balance';
  static const includeInTotalSubtitle =
      'Count this wallet when calculating your total balance';
  static const include = 'Include';
  static const exclude = 'Exclude';
  static String includeInTotalTitle(String name) =>
      'Include $name in total balance?';
  static const includeInTotalBody =
      'This wallet will be counted when calculating your total balance.';
  static String excludeFromTotalTitle(String name) =>
      'Exclude $name from total balance?';
  static const excludeFromTotalBody =
      'This wallet will not be counted when calculating your total balance.';
  static const active = 'Active';
  static const inactive = 'Inactive';
  static const includedInTotalPill = 'Included in total';
  static const excludedFromTotalPill = 'Excluded from total';
  static const activate = 'Activate';
  static const activateWallet = 'Activate wallet';
  static const deactivate = 'Deactivate';
  static const searchWalletsHint = 'Search wallets';
  static const noWalletsFound = 'No wallets found';
  static const noWalletsTitle = 'No wallets yet';
  static const noWalletsMessage =
      'Add your first wallet to start tracking balances and transactions.';
  static const noMatchingWallets = 'No wallets match your filters';
  static const clearFilters = 'Clear filters';
  static const clear = 'Clear';
  static const filters = 'Filters';
  static const reset = 'Reset';
  static const myWallet = 'My Wallet';
  static const walletsActive = 'Wallets Active';
  static String walletActivityCount(int active, int total) => '$active/$total';
  static const outstanding = 'Outstanding';
  static const balanceLabel = 'Balance';
  static const available = 'Available';
  static const creditCardOutstanding = 'Credit card outstanding';
  static const creditLimit = 'Credit limit';
  static const limit = 'Limit';
  static const availableCredit = 'Available credit';
  static const overLimit = 'Over limit';
  static const creditCardPayment = 'Credit card payment';
  static const editCreditCardPayment = 'Edit credit card payment';
  static const payCreditCardBill = 'Pay credit card bill';
  static const payBill = 'Pay Bill';
  static const transferIn = 'Transfer In';
  static const transferOut = 'Transfer Out';
  static const creditCardPurchase = 'Credit card purchase';
  static const creditLimitRequired = 'Enter a credit limit for the credit card';
  static const creditLimitInvalid =
      'Enter a valid credit limit greater than zero';
  static const paymentExceedsOutstanding =
      'Payment amount exceeds the credit card outstanding balance';
  static const insufficientSourceBalance =
      'Insufficient balance in the source wallet';
  static const currentBalance = 'Current balance';
  static const balance = 'balance';
  static const financialSummary = 'Financial summary';
  static const moneyIn = 'Money in';
  static const moneyOut = 'Money out';
  static const incomeTile = 'Income';
  static const expensesTile = 'Expenses';
  static const transfersIn = 'Transfers in';
  static const transfersOut = 'Transfers out';
  static const noActivityYet = 'No activity yet';
  static const readMore = 'Read more';
  static const showLess = 'Show less';
  static const totalIncome = 'Total income';
  static const totalExpenses = 'Total expenses';
  static const incomingTransfers = 'Incoming transfers';
  static const outgoingTransfers = 'Outgoing transfers';
  static const outstandingLiability = 'Outstanding liability';
  static const transactionHistory = 'Transaction history';
  static const viewAllTransactions = 'View all transactions';
  static const all = 'All';
  static const transfers = 'Transfers';
  static const dateRange = 'Date range';
  static const walletTypeFilter = 'Type';
  static const statusFilter = 'Status';
  static const sortByBalance = 'Sort by balance';
  static const filterIncluded = 'Included';
  static const filterExcluded = 'Excluded';
  static const sortBalanceHigh = 'High to low';
  static const sortBalanceLow = 'Low to high';
  static const noTransactionsYet = 'No transactions yet';
  static const noWalletTransactions = 'No transactions for this wallet';
  static const addFirstWallet = 'Add first wallet';
  static const cannotDeleteWallet = "Can't delete this wallet";
  static const notNow = 'Not now';
  static const deleteWalletTitle = 'Delete wallet?';
  static const walletHasHistoryBody =
      'This wallet is linked to financial records that must be preserved. '
      'Deactivate it to stop using it for new transactions and transfers '
      'while keeping its history.';
  static const walletHasHistoryInactiveBody =
      'This wallet is linked to financial records that must be preserved, '
      "so it can't be deleted. Its history stays available.";
  static String deleteWalletBody(String name) =>
      'This will permanently delete "$name". This cannot be undone.';
  static String deactivateWalletTitle(String name) => 'Deactivate $name?';
  static const deactivateWalletBody =
      'You will not be able to choose this wallet for new income, expenses '
      'or transfers. Its history and balance stay available.';
  static String activateWalletTitle(String name) => 'Activate $name?';
  static const activateWalletBody =
      'This wallet will be available again for new transactions and transfers.';
  static const titleRequired = 'Please enter a title';
  static const walletNameRequired = 'Wallet name cannot be empty';
  static const walletNameTooLong = 'Wallet name cannot exceed 30 characters';
  static const descriptionTooLong = 'Description cannot exceed 200 characters';
  static const notesTooLong = 'Notes cannot exceed 200 characters';
  static const openingBalanceInvalid = 'Enter a valid amount';
  static const openingBalanceNegative =
      'Opening balance cannot be negative for this wallet type';
  static const amountInvalid = 'Enter a valid amount greater than zero';
  static const titleHint = 'e.g. Groceries';
  static const amountHint = '0';
  static const selectCategory = 'Select category';
  static const noCategoriesForType = 'No categories available for this type.';
  static const transferNoteHint = 'Add a note for this transfer';
  static const walletNameHint = 'e.g. Main Bank Account';
  static const walletDescriptionHint = 'Notes about this wallet';
  static const defaultOption = 'Default';
  static String defaultIconLabel(String iconKey) => 'Default ($iconKey)';
  static const defaultWalletIconHelp =
      'Default uses the icon for the selected wallet type.';
  static const creditCardOpeningBalanceHelp =
      'For a credit card, this is the opening outstanding balance and may be '
      'negative or positive.';
  static const availableCreditFormula =
      'Available credit = credit limit − outstanding balance';
  static String currencyCodeName(String code, String name) => '$code  ·  $name';
  static String walletCurrencySemantics(String name, String formatted) =>
      '$name, $formatted';
  static String walletMeta(String type, String currencyCode) =>
      '$type · $currencyCode';
  static String walletNameType(String name, String type) => '$name · $type';
  static String walletTransactionsTitle(String name) =>
      '$name · ${AppStrings.transactions}';
  static String walletSelectorSubtitle({
    required String type,
    required String amount,
    bool outstanding = false,
  }) => '$type · ${outstanding ? '${AppStrings.outstanding} ' : ''}$amount';
  static String creditCardPaymentActivityTitle(String from, String to) =>
      'Credit card payment: $from → $to';
  static String transferActivityTitle(String from, String to) =>
      'Transfer: $from → $to';
  static const transactionNotFound = 'Transaction not found';
  static const transferNotFound = 'Transfer not found';
  static const walletNotFound = 'Wallet not found';
  static const couldNotSaveWallet = 'Could not save wallet.';
  static const couldNotSaveTransaction = 'Could not save transaction.';
  static const couldNotSaveTransfer = 'Could not save transfer.';
  static const couldNotDeleteWallet = 'Could not delete wallet.';
  static const couldNotDeleteTransaction = 'Could not delete transaction.';
  static const couldNotDeleteTransfer = 'Could not delete transfer.';
  static const couldNotDeactivateWallet = 'Could not deactivate wallet.';
  static const couldNotUpdateWalletStatus = 'Could not update wallet status.';
  static const couldNotUpdateInclusion =
      'Could not update total balance inclusion.';
  static String walletActivated(String name) => '$name activated';
  static String walletDeactivated(String name) => '$name deactivated';
  static String walletIncludedInTotal(String name) =>
      '$name included in total balance';
  static String walletExcludedFromTotal(String name) =>
      '$name excluded from total balance';
  static String walletDeleted(String name) => '$name deleted';
  static String linkedRecords(String reason) => 'Linked records: $reason.';
  static String creditUsed(String percent) => '$percent used';
  static String outstandingAmount(String amount) =>
      '${AppStrings.outstanding} $amount';
  static String limitAmount(String amount) => '${AppStrings.limit} $amount';
  static String availableCreditAmount(String amount) =>
      '${AppStrings.availableCredit}: $amount';
  static String availableAmount(String amount) =>
      '${AppStrings.available} $amount';
  static String openingBalanceAmount(String amount) =>
      '${AppStrings.openingBalance} $amount';
  static const categoryRequired = 'Please select a category';
  static const walletRequired = 'Please select a wallet';
  static const transferSameWallet = 'From and To wallets must be different';
  static const transferCurrencyMismatch =
      'Both wallets must use the same currency';
  static const transferToClearedCurrencyMismatch =
      'To wallet was cleared because its currency does not match the selected From wallet.';
  static const transferFromClearedCurrencyMismatch =
      'From wallet was cleared because its currency does not match the selected To wallet.';
  static const creditCardSourceNotSupported =
      'Credit cards cannot be used as a transfer source';
  static const transferWalletInactive =
      'Both wallets must be active to transfer';
  static const insufficientBalanceFragment = 'Insufficient balance';
  static const paymentExceedsFragment = 'Payment amount exceeds';
  static const bothWalletsActiveFragment = 'Both wallets must be active';
  static const duplicateNameFragment = 'already exists';
  static const transferSaved = 'Transfer saved';
  static const creditCardPaymentSaved = 'Credit card payment recorded';
  static const noActiveWallets =
      'No active wallets available. Add a wallet to continue.';
  static const noCompatibleAlternatives =
      'No other compatible wallets available.';
  static const undo = 'Undo';
  static String chooseWallet(String label) => 'Choose $label';
  static String pickerMatchesWallet(String label) => 'Matches $label';
  static String pickerClearsWallet(String label) => 'Selecting clears $label';
  static const currencyPrefilledForTransfer =
      'Prefilled to match the selected transfer wallet. You can change it.';
  static const addNewWallet = 'Add new wallet';
  static const selectWallet = 'Select wallet';
  static const fromWallet = 'From wallet';
  static const toWallet = 'To wallet';
  static const paymentMethod = 'Payment method';
  static const category = 'Category';
  static const title = 'Title';
  static const amount = 'Amount';
  static const date = 'Date';
  static const notes = 'Notes';
  static const transfer = 'Transfer';
  static const newTransfer = 'New transfer';
  static const transferDetails = 'Transfer details';
  static const editTransfer = 'Edit transfer';
  static const transactionDetails = 'Transaction details';
  static const editTransaction = 'Edit transaction';
  static const deleteTransactionTitle = 'Delete transaction?';
  static const deleteTransactionBody =
      'This transaction will be removed and wallet balances will be recalculated.';
  static const deleteTransferTitle = 'Delete transfer?';
  static const deleteTransferBody =
      'This transfer will be removed and both wallet balances will be recalculated.';
  static const openingBalanceHistoryNote =
      'Changing the opening balance recalculates derived balances without '
      'modifying historical transactions.';
  static const currencyLockedByHistory =
      'Currency cannot be changed while financial history exists.';
  static const currencyLockedForTransfer =
      'Currency is locked to match the selected transfer wallet.';
  static const toWalletLockedForPayment = "Paying this card's bill";
  static const walletLockedFromDetails = 'Selected from wallet details';
  static const fromWalletLockedForTransfer = 'Transferring from this wallet';
  static const toWalletLockedForTransfer = 'Transferring to this wallet';
  static const typeLockedByHistory =
      'Asset and credit card wallet types cannot be swapped while history exists.';
}
