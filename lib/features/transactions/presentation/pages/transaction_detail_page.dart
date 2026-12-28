import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:avenlo/app/router/app_routes.dart';
import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/utils/app_date_formats.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/core/widgets/app_dialog.dart';
import 'package:avenlo/core/widgets/app_label_value_row.dart';
import 'package:avenlo/core/widgets/app_snack_bar.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';
import 'package:avenlo/features/categories/data/models/category_model.dart';
import 'package:avenlo/features/categories/presentation/cubit/category_cubit.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';
import 'package:avenlo/features/wallets/presentation/utils/financial_refresh.dart';
import 'package:avenlo/features/wallets/presentation/widgets/wallet_visuals.dart';
import 'package:avenlo/shared/currency/utils/currency_amount.dart';

import '../../data/models/transaction_model.dart';
import '../cubit/transaction_cubit.dart';
import '../cubit/transaction_state.dart';

class TransactionDetailPage extends StatefulWidget {
  const TransactionDetailPage({super.key, required this.transactionId});

  final String transactionId;

  @override
  State<TransactionDetailPage> createState() => _TransactionDetailPageState();
}

class _TransactionDetailPageState extends State<TransactionDetailPage> {
  TransactionRecord? _record;
  Wallet? _wallet;
  Category? _category;
  bool _loading = true;
  String? _error;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final transactionCubit = context.read<TransactionCubit>();
      final walletCubit = context.read<WalletCubit>();
      final categoryCubit = context.read<CategoryCubit>();
      final record = await transactionCubit.fetchById(widget.transactionId);
      if (!mounted) return;
      if (record == null || record.isDeleted) {
        setState(() {
          _loading = false;
          _error = AppStrings.transactionNotFound;
        });
        return;
      }
      final wallet = await walletCubit.fetchById(record.walletId);
      Category? category;
      try {
        category = await categoryCubit.fetchById(record.categoryId);
      } catch (_) {
        category = null;
      }
      if (!mounted) return;
      setState(() {
        _record = record;
        _wallet = wallet;
        _category = category;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _edit() async {
    final record = _record;
    if (record == null) return;
    await context.push<Object?>(
      AppRoutes.transactionEdit(record.id),
      extra: record,
    );
    if (!mounted) return;
    await refreshFinancialState(context);
    if (!mounted) return;
    await _load();
  }

  Future<void> _delete() async {
    final record = _record;
    if (record == null || _deleting) return;
    final confirmed = await showAppConfirmDialog(
      context,
      title: AppStrings.deleteTransactionTitle,
      message: AppStrings.deleteTransactionBody,
      confirmLabel: AppStrings.delete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _deleting = true);
    final cubit = context.read<TransactionCubit>();
    final success = await cubit.softDelete(record.id);
    if (!mounted) return;
    if (success) {
      await refreshFinancialState(context);
      if (!mounted) return;
      context.pop(true);
      return;
    }
    final message = cubit.state is TransactionError
        ? (cubit.state as TransactionError).message
        : AppStrings.couldNotDeleteTransaction;
    setState(() => _deleting = false);
    AppSnackBar.show(context, message, isError: true);
  }

  String _paymentMethodLabel(PaymentMethod method) => switch (method) {
    PaymentMethod.cash => AppStrings.cash,
    PaymentMethod.upi => AppStrings.upi,
    PaymentMethod.bankTransfer => AppStrings.bankTransfer,
    PaymentMethod.debitCard => AppStrings.debitCard,
    PaymentMethod.creditCard => AppStrings.creditCard,
    PaymentMethod.netBanking => AppStrings.netBanking,
    PaymentMethod.other => AppStrings.other,
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final record = _record;
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.transactionDetails)),
      body: _loading
          ? const AppStateView(type: AppStateViewType.loading)
          : _error != null || record == null
          ? Center(
              child: Padding(
                padding: AppInsets.allL,
                child: AppStateView(
                  type: AppStateViewType.error,
                  description: _error ?? AppStrings.transactionNotFound,
                  actions: [
                    AppButton.outlined(
                      label: AppStrings.back,
                      fullWidth: false,
                      onPressed: () => context.pop(),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              clipBehavior: Clip.none,
              padding: EdgeInsets.fromLTRB(
                AppDim.m,
                AppDim.s,
                AppDim.m,
                AppDim.l + MediaQuery.viewPaddingOf(context).bottom,
              ),
              children: [
                AppCard(
                  padding: AppInsets.allM,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            record.type == TransactionType.income
                                ? Icons.south_west_rounded
                                : Icons.north_east_rounded,
                            color: record.type == TransactionType.income
                                ? c.success
                                : c.error,
                          ),
                          AppGap.hS,
                          Expanded(
                            child: Text(
                              record.type == TransactionType.income
                                  ? AppStrings.income
                                  : AppStrings.expense,
                              style: AppTextStyle.bodyStrong.copyWith(
                                color: record.type == TransactionType.income
                                    ? c.success
                                    : c.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                      AppGap.vM,
                      Text(
                        record.title,
                        style: context.text.titleLarge?.copyWith(
                          fontWeight: AppTextStyle.weightBold,
                        ),
                      ),
                      AppGap.vS,
                      Text(
                        AppStrings.signedAmount(
                          positive: record.type == TransactionType.income,
                          amount: formatMinorUnitsForCode(
                            record.amount,
                            record.currencyCode,
                          ),
                        ),
                        softWrap: true,
                        style: context.text.displayLarge?.copyWith(
                          color: record.type == TransactionType.income
                              ? c.success
                              : c.error,
                        ),
                      ),
                      AppGap.vM,
                      Divider(height: AppDim.borderWidth, color: c.divider),
                      AppGap.vS,
                      AppLabelValueRow(
                        labelWidth: AppDim.labelColumnWidth,
                        label: AppStrings.myWallet,
                        value: _wallet == null
                            ? record.walletId
                            : AppStrings.walletNameType(
                                _wallet!.name,
                                _wallet!.type.label,
                              ),
                      ),
                      AppLabelValueRow(
                        labelWidth: AppDim.labelColumnWidth,
                        label: AppStrings.category,
                        value: _category?.name ?? record.categoryId,
                      ),
                      AppLabelValueRow(
                        labelWidth: AppDim.labelColumnWidth,
                        label: AppStrings.date,
                        value: AppDateFormats.dateTime(
                          DateTime.fromMillisecondsSinceEpoch(
                            record.transactionDate,
                          ),
                        ),
                      ),
                      AppLabelValueRow(
                        labelWidth: AppDim.labelColumnWidth,
                        label: AppStrings.paymentMethod,
                        value: _paymentMethodLabel(record.paymentMethod),
                      ),
                      AppLabelValueRow(
                        labelWidth: AppDim.labelColumnWidth,
                        label: AppStrings.currency,
                        value: record.currencyCode,
                      ),
                      if (record.description != null &&
                          record.description!.trim().isNotEmpty)
                        AppLabelValueRow(
                          labelWidth: AppDim.labelColumnWidth,
                          label: AppStrings.description,
                          value: record.description!.trim(),
                        ),
                      if (record.notes != null &&
                          record.notes!.trim().isNotEmpty)
                        AppLabelValueRow(
                          labelWidth: AppDim.labelColumnWidth,
                          label: AppStrings.notes,
                          value: record.notes!.trim(),
                        ),
                    ],
                  ),
                ),
                AppGap.vM,
                _actionButtons(context),
              ],
            ),
    );
  }

  Widget _actionButtons(BuildContext context) {
    final editButton = AppButton.outlined(
      label: AppStrings.editTransaction,
      icon: Icons.edit_outlined,
      size: AppButtonSize.small,
      onPressed: _deleting ? null : _edit,
    );
    final deleteButton = AppButton.outlined(
      label: AppStrings.delete,
      icon: Icons.delete_outline_rounded,
      destructive: true,
      variant: AppButtonVariant.destructive,
      size: AppButtonSize.small,
      isLoading: _deleting,
      onPressed: _deleting ? null : _delete,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final stackActions =
            constraints.maxWidth < AppDim.compactWidthBreakpoint ||
            MediaQuery.textScalerOf(context).scale(1) >
                AppDim.largeTextScaleThreshold;
        if (stackActions) {
          return Column(children: [editButton, AppGap.vS, deleteButton]);
        }
        return Row(
          children: [
            Expanded(child: editButton),
            AppGap.hS,
            Expanded(child: deleteButton),
          ],
        );
      },
    );
  }
}
