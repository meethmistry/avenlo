import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:avenlo/features/categories/data/models/category_model.dart';
import 'package:avenlo/features/categories/presentation/pages/categories_page.dart';
import 'package:avenlo/features/categories/presentation/pages/category_details_page.dart';
import 'package:avenlo/features/categories/presentation/pages/category_form_page.dart';
import 'package:avenlo/features/onboarding/presentation/cubit/onboarding_cubit.dart';
import 'package:avenlo/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:avenlo/features/notifications/presentation/pages/notifications_page.dart';
import 'package:avenlo/features/settings/presentation/pages/settings_page.dart';
import 'package:avenlo/features/shell/presentation/pages/main_screen.dart';
import 'package:avenlo/features/splash/presentation/pages/splash_page.dart';
import 'package:avenlo/features/transactions/data/models/transaction_model.dart';
import 'package:avenlo/features/transactions/presentation/pages/transaction_detail_page.dart';
import 'package:avenlo/features/transactions/presentation/pages/transaction_form_page.dart';
import 'package:avenlo/features/transfers/data/models/transfer_model.dart';
import 'package:avenlo/features/transfers/presentation/pages/transfer_detail_page.dart';
import 'package:avenlo/features/transfers/presentation/pages/transfer_form_page.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/presentation/pages/wallet_details_page.dart';
import 'package:avenlo/features/wallets/presentation/pages/wallet_form_page.dart';
import 'package:avenlo/features/wallets/presentation/pages/wallet_transactions_page.dart';
import 'package:avenlo/features/wallets/presentation/pages/wallets_page.dart';
import 'app_routes.dart';
import 'app_transitions.dart';

abstract class AppRouter {
  static final router = GoRouter(
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        pageBuilder: (context, s) {
          final seen = context.read<OnboardingCubit>().state;
          return AppTransitions.fade(
            s,
            SplashPage(nextRoute: seen ? AppRoutes.home : AppRoutes.onboarding),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        pageBuilder: (_, s) => AppTransitions.fade(s, const OnboardingPage()),
      ),
      // The 4 tabs live inside MainScreen (PageView), not in the router.
      GoRoute(
        path: AppRoutes.home,
        pageBuilder: (_, s) => AppTransitions.fade(s, const MainScreen()),
      ),
      GoRoute(
        path: AppRoutes.settings,
        pageBuilder: (_, s) => AppTransitions.slide(s, const SettingsPage()),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        pageBuilder: (_, s) =>
            AppTransitions.slide(s, const NotificationsPage()),
      ),

      // Wallets. Static paths must be declared before dynamic ones.
      GoRoute(
        path: AppRoutes.wallets,
        pageBuilder: (_, s) => AppTransitions.slide(s, const WalletListPage()),
      ),
      GoRoute(
        path: AppRoutes.walletNew,
        pageBuilder: (_, s) {
          final params = s.uri.queryParameters;
          final currency = params['currency'];
          final locked = params['lockCurrency'] == 'true';
          return AppTransitions.slide(
            s,
            WalletFormPage(
              lockedCurrencyCode: locked ? currency : null,
              initialCurrencyCode: locked ? null : currency,
            ),
          );
        },
      ),
      GoRoute(
        path: '/wallets/:id/edit',
        pageBuilder: (_, s) {
          final extra = s.extra;
          return AppTransitions.slide(
            s,
            WalletFormPage(
              walletId: s.pathParameters['id'],
              initialWallet: extra is Wallet ? extra : null,
            ),
          );
        },
      ),
      GoRoute(
        path: '/wallets/:id/transactions',
        pageBuilder: (_, s) => AppTransitions.slide(
          s,
          WalletTransactionsPage(walletId: s.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/wallets/:id',
        pageBuilder: (_, s) => AppTransitions.slide(
          s,
          WalletDetailsPage(walletId: s.pathParameters['id']!),
        ),
      ),

      // Categories. Static paths must be declared before dynamic ones.
      GoRoute(
        path: AppRoutes.categories,
        pageBuilder: (_, s) {
          final typeParam = s.uri.queryParameters['type'];
          final initialType = typeParam == CategoryType.income.dbValue
              ? CategoryType.income
              : typeParam == CategoryType.expense.dbValue
              ? CategoryType.expense
              : null;
          return AppTransitions.slide(
            s,
            CategoriesPage(initialType: initialType),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.categoryNew,
        pageBuilder: (_, s) {
          final params = s.uri.queryParameters;
          final typeParam = params['type'];
          final initialType = typeParam == CategoryType.income.dbValue
              ? CategoryType.income
              : CategoryType.expense;
          final parentId = params['parentId'];
          return AppTransitions.slide(
            s,
            CategoryFormPage(
              initialType: initialType,
              initialParentId: parentId,
              lockType: params['lockType'] == 'true' || parentId != null,
            ),
          );
        },
      ),
      GoRoute(
        path: '/categories/:id/edit',
        pageBuilder: (_, s) {
          final extra = s.extra;
          return AppTransitions.slide(
            s,
            CategoryFormPage(
              categoryId: s.pathParameters['id'],
              initialCategory: extra is Category ? extra : null,
            ),
          );
        },
      ),
      GoRoute(
        path: '/categories/:id',
        pageBuilder: (_, s) => AppTransitions.slide(
          s,
          CategoryDetailsPage(categoryId: s.pathParameters['id']!),
        ),
      ),

      // Transactions.
      GoRoute(
        path: AppRoutes.transactionNew,
        pageBuilder: (_, s) {
          final params = s.uri.queryParameters;
          final typeParam = params['type'];
          final walletId = params['walletId'];
          return AppTransitions.slide(
            s,
            TransactionFormPage(
              initialType: typeParam == TransactionType.income.dbValue
                  ? TransactionType.income
                  : TransactionType.expense,
              initialWalletId: walletId,
              lockWallet: params['lockWallet'] == 'true',
              lockType: params['lockType'] == 'true',
            ),
          );
        },
      ),
      GoRoute(
        path: '/transactions/:id/edit',
        pageBuilder: (_, s) {
          final extra = s.extra;
          return AppTransitions.slide(
            s,
            TransactionFormPage(
              transactionId: s.pathParameters['id'],
              initialTransaction: extra is TransactionRecord ? extra : null,
            ),
          );
        },
      ),
      GoRoute(
        path: '/transactions/:id',
        pageBuilder: (_, s) => AppTransitions.slide(
          s,
          TransactionDetailPage(transactionId: s.pathParameters['id']!),
        ),
      ),

      // Transfers.
      GoRoute(
        path: AppRoutes.transferNew,
        pageBuilder: (_, s) {
          final params = s.uri.queryParameters;
          return AppTransitions.slide(
            s,
            TransferFormPage(
              initialFromWalletId: params['fromWalletId'],
              initialToWalletId: params['toWalletId'],
              lockFromWallet: params['lockFromWallet'] == 'true',
              lockToWallet: params['lockToWallet'] == 'true',
            ),
          );
        },
      ),
      GoRoute(
        path: '/transfers/:id/edit',
        pageBuilder: (_, s) {
          final extra = s.extra;
          return AppTransitions.slide(
            s,
            TransferFormPage(
              transferId: s.pathParameters['id'],
              initialTransfer: extra is TransferRecord ? extra : null,
            ),
          );
        },
      ),
      GoRoute(
        path: '/transfers/:id',
        pageBuilder: (_, s) => AppTransitions.slide(
          s,
          TransferDetailPage(transferId: s.pathParameters['id']!),
        ),
      ),
    ],
  );
}
