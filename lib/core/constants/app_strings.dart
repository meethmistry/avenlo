/// App-wide copy shared across features, layers, and reusable widgets.
abstract class AppStrings {
  static const appName = 'Avenlo';

  static const edit = 'Edit';

  static const delete = 'Delete';

  static const save = 'Save';

  static const cancel = 'Cancel';

  static const close = 'Close';

  static const apply = 'Apply';

  static const back = 'Back';

  static const noValue = '—';

  static const retry = 'Retry';

  static const undo = 'Undo';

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

  static const income = 'Income';

  static const expense = 'Expense';

  static const transactions = 'Transactions';

  static const overview = 'Overview';

  static const analytics = 'Analytics';

  static const calculators = 'Calculators';

  static const addIncome = 'Add income';

  static const addExpense = 'Add expense';

  static const totalBalance = 'Total balance';

  static const allWalletsOnePlace = 'All your wallets, one place';

  static const notifications = 'Notifications';

  static const settings = 'Settings';

  static const currency = 'Currency';

  static String comingSoon(String title) => '$title coming soon';

  static const exitAppTitle = 'Exit app?';

  static const exitAppMessage = 'Press the back button again to exit the app.';

  static const no = 'No';

  static const exit = 'Exit';

  static const wallets = 'Wallets';

  static const transfer = 'Transfer';

  static const description = 'Description';

  static const titleRequired = 'Please enter a title';

  static const descriptionTooLong = 'Description cannot exceed 200 characters';

  static const notesTooLong = 'Notes cannot exceed 60 characters';

  static const readMore = 'Read more';

  static const showLess = 'Show less';

  static const amountInvalid = 'Enter a valid amount greater than zero';

  static const titleHint = 'e.g. Groceries';

  static const amountHint = '0';

  static const title = 'Title';

  static const amount = 'Amount';

  static const date = 'Date';

  static const time = 'Time';

  static const notes = 'Notes';

  static const today = 'Today';

  static const thisWeek = 'This week';

  static const thisMonth = 'This month';

  static const lastMonth = 'Last month';

  static const allTime = 'All time';

  static const everyRecord = 'Every record';

  static const pickDates = 'Pick dates';

  static const custom = 'Custom';

  static const customRange = 'Custom range';

  static const reset = 'Reset';

  static const startDate = 'Start date';

  static const endDate = 'End date';

  static const previousMonth = 'Previous month';

  static const nextMonth = 'Next month';

  static String applyDayCount(int days) =>
      'Apply - $days ${days == 1 ? 'day' : 'days'}';
}
