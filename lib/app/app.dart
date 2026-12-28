import 'package:avenlo/core/utils/app_size.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:avenlo/app/router/app_router.dart';
import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/database/app_database.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_theme.dart';
import 'package:avenlo/features/attachments/data/repositories/attachment_repository.dart';
import 'package:avenlo/features/audit/data/repositories/audit_log_repository.dart';
import 'package:avenlo/features/backup/data/repositories/backup_repository.dart';
import 'package:avenlo/features/budgets/data/repositories/budget_repository.dart';
import 'package:avenlo/features/budgets/presentation/cubit/budget_cubit.dart';
import 'package:avenlo/features/calculators/data/repositories/calculator_history_repository.dart';
import 'package:avenlo/features/categories/data/repositories/category_repository.dart';
import 'package:avenlo/features/categories/presentation/cubit/category_cubit.dart';
import 'package:avenlo/features/notifications/data/repositories/notification_repository.dart';
import 'package:avenlo/features/notifications/presentation/cubit/notification_cubit.dart';
import 'package:avenlo/features/onboarding/presentation/cubit/onboarding_cubit.dart';
import 'package:avenlo/features/recurring/data/repositories/recurring_repository.dart';
import 'package:avenlo/features/recurring/presentation/cubit/recurring_cubit.dart';
import 'package:avenlo/features/reports/data/repositories/saved_report_repository.dart';
import 'package:avenlo/features/savings/data/repositories/savings_repository.dart';
import 'package:avenlo/features/savings/presentation/cubit/savings_cubit.dart';
import 'package:avenlo/features/settings/data/repositories/settings_repository.dart';
import 'package:avenlo/features/settings/presentation/cubit/app_settings_cubit.dart';
import 'package:avenlo/features/tags/data/repositories/tag_repository.dart';
import 'package:avenlo/features/transactions/data/repositories/transaction_repository.dart';
import 'package:avenlo/features/transactions/presentation/cubit/transaction_cubit.dart';
import 'package:avenlo/features/transfers/data/repositories/transfer_repository.dart';
import 'package:avenlo/features/transfers/presentation/cubit/transfer_cubit.dart';
import 'package:avenlo/features/wallets/data/repositories/wallet_repository.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';
import 'package:avenlo/shared/appearance/cubit/theme_cubit.dart';
import 'package:avenlo/shared/currency/cubit/currency_cubit.dart';

class AvenloApp extends StatelessWidget {
  const AvenloApp({super.key});

  @override
  Widget build(BuildContext context) {
    final view = View.of(context);
    AppSize.update(view.physicalSize / view.devicePixelRatio);
    final database = AppDatabase.instance;
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider(create: (_) => WalletRepository(database)),
        RepositoryProvider(create: (_) => CategoryRepository(database)),
        RepositoryProvider(create: (_) => TransactionRepository(database)),
        RepositoryProvider(create: (_) => TransferRepository(database)),
        RepositoryProvider(create: (_) => BudgetRepository(database)),
        RepositoryProvider(create: (_) => SavingsRepository(database)),
        RepositoryProvider(create: (_) => RecurringRepository(database)),
        RepositoryProvider(create: (_) => AttachmentRepository(database)),
        RepositoryProvider(create: (_) => TagRepository(database)),
        RepositoryProvider(create: (_) => NotificationRepository(database)),
        RepositoryProvider(create: (_) => SettingsRepository(database)),
        RepositoryProvider(create: (_) => AuditLogRepository(database)),
        RepositoryProvider(create: (_) => BackupRepository(database)),
        RepositoryProvider(
          create: (_) => CalculatorHistoryRepository(database),
        ),
        RepositoryProvider(create: (_) => SavedReportRepository(database)),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => ThemeCubit()),
          BlocProvider(create: (_) => CurrencyCubit()),
          BlocProvider(create: (_) => OnboardingCubit()),
          BlocProvider(
            create: (context) => WalletCubit(context.read<WalletRepository>()),
          ),
          BlocProvider(
            create: (context) =>
                CategoryCubit(context.read<CategoryRepository>()),
          ),
          BlocProvider(
            create: (context) =>
                TransactionCubit(context.read<TransactionRepository>()),
          ),
          BlocProvider(
            create: (context) =>
                TransferCubit(context.read<TransferRepository>()),
          ),
          BlocProvider(
            create: (context) => BudgetCubit(context.read<BudgetRepository>()),
          ),
          BlocProvider(
            create: (context) =>
                SavingsCubit(context.read<SavingsRepository>()),
          ),
          BlocProvider(
            create: (context) =>
                RecurringCubit(context.read<RecurringRepository>()),
          ),
          BlocProvider(
            create: (context) =>
                NotificationCubit(context.read<NotificationRepository>()),
          ),
          BlocProvider(
            create: (context) =>
                AppSettingsCubit(context.read<SettingsRepository>()),
          ),
        ],
        child: BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, mode) => MaterialApp.router(
            title: AppStrings.appName,
            debugShowCheckedModeBanner: false,
            routerConfig: AppRouter.router,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: mode,
            builder: (context, child) {
              final c = context.colors;
              final icons = context.isDark ? Brightness.light : Brightness.dark;
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: SystemUiOverlayStyle(
                  statusBarColor: c.transparent,
                  statusBarIconBrightness: icons,
                  statusBarBrightness: context.isDark
                      ? Brightness.dark
                      : Brightness.light,
                  systemNavigationBarColor: c.background,
                  systemNavigationBarIconBrightness: icons,
                ),
                child: MediaQuery.withClampedTextScaling(
                  minScaleFactor: AppDim.textScaleMin,
                  maxScaleFactor: AppDim.textScaleMax,
                  child: child!,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
