abstract class AppRoutes {
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const home = '/home'; // MainScreen: holds the 4 swipeable tabs
  static const settings = '/settings';
  static const notifications = '/notifications';

  // Wallets
  static const wallets = '/wallets';
  static const walletNew = '/wallets/new';
  static String walletDetails(String id) => '/wallets/$id';
  static String walletEdit(String id) => '/wallets/$id/edit';
  static String walletTransactions(String id) => '/wallets/$id/transactions';

  // Categories
  static const categories = '/categories';
  static const categoryNew = '/categories/new';
  static String categoryDetails(String id) => '/categories/$id';
  static String categoryEdit(String id) => '/categories/$id/edit';

  // Transactions
  static const transactionNew = '/transactions/new';
  static String transactionDetails(String id) => '/transactions/$id';
  static String transactionEdit(String id) => '/transactions/$id/edit';

  // Transfers
  static const transferNew = '/transfers/new';
  static String transferDetails(String id) => '/transfers/$id';
  static String transferEdit(String id) => '/transfers/$id/edit';
}
