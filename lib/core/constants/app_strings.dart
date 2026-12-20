abstract class AppStrings {
  static const appName = 'Avenlo';

  // Common actions
  static const add = 'Add';
  static const edit = 'Edit';
  static const delete = 'Delete';
  static const save = 'Save';
  static const cancel = 'Cancel';
  static const done = 'Done';
  static const confirm = 'Confirm';
  static const close = 'Close';
  static const search = 'Search';
  static const apply = 'Apply';
  static const back = 'Back';
  static const next = 'Next';
  static const skip = 'Skip';
  static const getStarted = 'Get started';

  // Finance basics
  static const income = 'Income';
  static const expense = 'Expense';
  static const transactions = 'Transactions';
  static const balance = 'Balance';
  static const overview = 'Overview';
  static const analytics = 'Analytics';
  static const insights = 'Insights';
  static const calculators = 'Calculators';
  static const budget = 'Budget';
  static const goals = 'Goals';
  static const addTransaction = 'Add transaction';
  static const addIncome = 'Add income';
  static const addExpense = 'Add expense';
  static const totalBalance = 'Total balance';
  static const recentTransactions = 'Recent transactions';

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

  // Splash
  static const loadingData = 'Loading your data…';

  // Onboarding
  static const onboardingTitle1 = 'Track every transaction';
  static const onboardingSubtitle1 =
      'Add income and expenses in seconds. Organize them with categories, notes and receipts.';
  static const onboardingTitle2 = 'Plan smarter, save more';
  static const onboardingSubtitle2 =
      'Set budgets, build savings goals and see clear charts of where your money goes.';
  static const onboardingTitle3 = '15 smart calculators';
  static const onboardingSubtitle3 =
      'From loans and EMI to SIP, tax and tip splitting. Make every money decision with confidence.';

  // Placeholder pages
  static String comingSoon(String title) => '$title coming soon';

  // Currency picker
  static const currencyPopular = 'Popular';
  static const currencyAll = 'All currencies';
  static const selectCurrency = 'Select currency';
  static const chooseCurrencySubtitle =
      'Choose how amounts are shown across Avenlo';
  static const searchCurrencyHint = 'Search name, code or symbol';
  static const noCurrencyFound = 'No currency found';
  static String applyCurrency(String code) => 'Apply $code';
}
