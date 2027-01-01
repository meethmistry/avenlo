/// Copy specific to transfer list, detail, forms, and validation.
abstract class TransferStrings {
  static const transferNotFound = 'Transfer not found';

  static const couldNotSaveTransfer = 'Could not save transfer.';

  static const couldNotDeleteTransfer = 'Could not delete transfer.';

  static const newTransfer = 'New transfer';

  static const transferDetails = 'Transfer details';

  static const editTransfer = 'Edit transfer';

  static const deleteTransferTitle = 'Delete transfer?';

  static const deleteTransferBody =
      'This transfer will be removed and both wallet balances will be recalculated.';

  static const dateRequired = 'Please select a date';

  static const dateInFuture = 'Transfer date cannot be in the future';

  static const dateBeforeFromWalletCreation =
      'Date cannot be before the From wallet creation date';

  static const dateBeforeToWalletCreation =
      'Date cannot be before the To wallet creation date';

  static const timeRequired = 'Please select a time';

  static const timeInvalid = 'Select a valid time';

  static String timeRange(String start, String end) => 'Use $start–$end';

  static String timeFrom(String start) => 'Use $start or later';

  static String timeUntil(String end) => 'Use by $end';

  static String timeExact(String time) => 'Use $time';

  static const transferSameWallet = 'From and To wallets must be different';

  static const transferCurrencyMismatch =
      'Both wallets must use the same currency';

  static const transferToClearedCurrencyMismatch =
      'To wallet was cleared because its currency does not match the selected From wallet.';

  static const transferFromClearedCurrencyMismatch =
      'From wallet was cleared because its currency does not match the selected To wallet.';

  static const creditCardSourceNotSupported =
      'Credit cards cannot be used as a transfer source';

  static const creditCardToCreditCardUnsupported =
      'Transfers between credit cards are not supported';

  static const cardToCardFragment = 'Transfers between credit cards';

  static const paymentExceedsOverpaymentWarning =
      'This payment exceeds the outstanding balance. The extra amount will be '
      'recorded as an overpayment (credit balance) on the card.';

  static const transferWalletInactive =
      'Both wallets must be active to transfer';

  static const insufficientBalanceFragment = 'Insufficient balance';

  static const paymentExceedsFragment = 'Payment amount exceeds';

  static const bothWalletsActiveFragment = 'Both wallets must be active';

  static const transferSaved = 'Transfer saved';

  static const creditCardPaymentSaved = 'Credit card payment recorded';

  static const transferNoteHint = 'Add a note for this transfer';

  static const paymentExceedsOutstanding =
      'Payment amount exceeds the credit card outstanding balance';

  static const insufficientSourceBalance =
      'Insufficient balance in the source wallet';

  static const editCreditCardPayment = 'Edit credit card payment';

  static const onlyOneWalletForTransfer =
      'Only one active wallet is available. Add another active wallet to '
      'transfer.';

  static const uniqueCurrenciesForTransfer =
      'Each active wallet uses a different currency. Add another active wallet '
      'in the same currency to transfer.';

  static const noTransferSource =
      'No active wallet has money available to transfer. Add money to a wallet '
      'first.';

  static const noTransferDestination =
      'No other active wallet in the same currency can receive a transfer. Add '
      'another active wallet to continue.';
}
