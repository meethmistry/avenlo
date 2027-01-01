import 'package:avenlo/core/constants/app_strings.dart';

/// Copy specific to wallet management, wallet details, forms, and dialogs.
abstract class WalletStrings {
  static const walletActions = 'Wallet actions';

  static const editWallet = 'Edit wallet';

  static const walletDetails = 'Wallet details';

  static const walletName = 'Wallet name';

  static const walletType = 'Wallet type';

  static const openingBalance = 'Opening balance';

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

  static const includedInTotalPill = 'Included in total';

  static const excludedFromTotalPill = 'Excluded from total';

  static const activate = 'Activate';

  static const activateWallet = 'Activate wallet';

  static const deactivate = 'Deactivate';

  static const noMatchingWallets = 'No wallets match your filters';

  static const clearFilters = 'Clear filters';

  static const filters = 'Filters';

  static const reset = 'Reset';

  static const walletsActive = 'Wallets Active';

  static String walletActivityCount(int active, int total) => '$active/$total';

  static const balanceLabel = 'Balance';

  static String zeroBalanceHint(String amount) =>
      'Balance is $amount. Add money to spend or transfer.';

  static const available = 'Available';

  static const payBill = 'Pay Bill';

  static const transferIn = 'Transfer In';

  static const transferOut = 'Transfer Out';

  static const onlyOneWalletTransferHint =
      'Add another active wallet to transfer money between wallets.';

  static String uniqueCurrencyTransferHint(String currencyCode) =>
      'No other active wallet uses $currencyCode. Add another active '
      '$currencyCode wallet to transfer.';

  static String noTransferSourceHint(String currencyCode) =>
      'Transfer In needs another active $currencyCode wallet with money to '
      'send.';

  static String noEligibleTransferHint(String currencyCode) =>
      'Transfers need another active $currencyCode wallet that can send or '
      'receive money.';

  static const currentBalance = 'Current balance';

  static const financialSummary = 'Financial summary';

  static const moneyIn = 'Money in';

  static const moneyOut = 'Money out';

  static const creditCardMoneyIn = 'Payments';

  static const creditCardMoneyOut = 'Spending';

  static const incomeTile = 'Income';

  static const expensesTile = 'Expenses';

  static const transfersIn = 'Transfers in';

  static const transfersOut = 'Transfers out';

  static const noActivityYet = 'No activity yet';

  static const readMore = 'Read more';

  static const showLess = 'Show less';

  static const outstandingLiability = 'Outstanding liability';

  static const transactionHistory = 'Transaction history';

  static const viewAll = 'View all';

  static const viewAllTransactions = 'View all transactions';

  static const walletTypeFilter = 'Type';

  static const statusFilter = 'Status';

  static const sortFilter = 'Sort by';

  static const sortNameAsc = 'Name (A-Z)';

  static const sortNameDesc = 'Name (Z-A)';

  static const sortRecentlyCreated = 'Recently created';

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

  static const walletNameRequired = 'Wallet name cannot be empty';

  static const walletNameTooLong = 'Wallet name cannot exceed 30 characters';

  static const openingBalanceInvalid = 'Enter a valid amount';

  static const openingBalanceNegative =
      'Opening balance cannot be negative for this wallet type';

  static String openingBalanceTooLow(String minimum) =>
      'Opening balance is too low. Minimum permitted opening balance is '
      '$minimum.';

  static const walletNameHint = 'e.g. Main Bank Account';

  static const walletDescriptionHint = 'Notes about this wallet';

  static const defaultOption = 'Default';

  static String defaultIconLabel(String iconKey) => 'Default ($iconKey)';

  static const defaultWalletIconHelp =
      'Default uses the icon for the selected wallet type.';

  static const creditCardOpeningBalanceHelp =
      'For a credit card, a positive amount is the opening outstanding balance; '
      'a negative amount is an overpayment (credit balance).';

  static const availableCreditFormula =
      'Available credit = credit limit − outstanding balance';

  static const openingExceedsLimitTitle =
      'Opening balance exceeds credit limit';

  static String openingExceedsLimitBody({
    required String opening,
    required String limit,
    required String available,
  }) =>
      'The opening outstanding balance ($opening) is higher than the credit '
      'limit ($limit). Available credit will be $available. Save this card '
      'anyway?';

  static const openingExceedsLimitConfirm = 'Save anyway';

  static String walletCurrencySemantics(String name, String formatted) =>
      '$name, $formatted';

  static const yourCurrencies = 'Your currencies';

  static const tapToSetDefaultCurrency = 'Tap to set your default currency';

  static const noCurrenciesWithBalance = 'No currencies with balance yet';

  static String walletTransactionsTitle(String name) =>
      '$name · ${AppStrings.transactions}';

  static const walletNotFound = 'Wallet not found';

  static const couldNotSaveWallet = 'Could not save wallet.';

  static const couldNotDeleteWallet = 'Could not delete wallet.';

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

  static const creditLimitRequired = 'Enter a credit limit for the credit card';

  static const creditLimitInvalid =
      'Enter a valid credit limit greater than zero';

  static const duplicateNameFragment = 'already exists';

  static const openingBalanceHistoryNote =
      'Changing the opening balance recalculates derived balances without '
      'modifying historical transactions.';

  static const currencyLockedByHistory =
      'Currency cannot be changed while financial history exists.';

  static const typeLockedByHistory =
      'Asset and credit card wallet types cannot be swapped while history exists.';
}
