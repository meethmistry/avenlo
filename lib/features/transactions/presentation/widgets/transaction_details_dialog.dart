import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:avenlo/app/router/app_routes.dart';
import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/utils/app_date_formats.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/core/widgets/app_dialog.dart';
import 'package:avenlo/core/widgets/app_snack_bar.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';
import 'package:avenlo/features/categories/data/models/category_model.dart';
import 'package:avenlo/features/categories/presentation/constants/category_strings.dart';
import 'package:avenlo/features/categories/presentation/cubit/category_cubit.dart';
import 'package:avenlo/features/transactions/presentation/constants/transaction_strings.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';
import 'package:avenlo/shared/currency/utils/currency_amount.dart';
import 'package:avenlo/shared/finance/activity_details_dialog.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';
import 'package:avenlo/shared/finance/payment_method_label.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';
import 'package:avenlo/shared/refresh/financial_refresh.dart';

import '../../data/models/transaction_model.dart';
import '../cubit/transaction_cubit.dart';
import '../cubit/transaction_state.dart';

/// Opens the transaction details dialog using [accent] for its header.
Future<void> showTransactionDetailsDialog(
  BuildContext context, {
  required String transactionId,
  required Color accent,
}) {
  return showAppDialog<void>(
    context: context,
    builder: (_) =>
        TransactionDetailsDialog(transactionId: transactionId, accent: accent),
  );
}

class TransactionDetailsDialog extends StatefulWidget {
  const TransactionDetailsDialog({
    super.key,
    required this.transactionId,
    required this.accent,
  });

  final String transactionId;

  /// Header and note-box accent chosen from the screen the user opened this
  /// transaction from (transactions tab, wallet, or category).
  final Color accent;

  @override
  State<TransactionDetailsDialog> createState() =>
      _TransactionDetailsDialogState();
}

class _TransactionDetailsDialogState extends State<TransactionDetailsDialog> {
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

  Future<void> _load({bool showLoading = true}) async {
    if (!mounted) return;
    if (showLoading) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final transactionCubit = context.read<TransactionCubit>();
      final walletCubit = context.read<WalletCubit>();
      final categoryCubit = context.read<CategoryCubit>();
      final record = await transactionCubit.fetchById(widget.transactionId);
      if (!mounted) return;
      if (record == null || record.isDeleted) {
        setState(() {
          _record = null;
          _loading = false;
          _error = TransactionStrings.transactionNotFound;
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
        _error = null;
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
    await _load(showLoading: false);
  }

  Future<void> _delete() async {
    final record = _record;
    if (record == null || _deleting) return;
    final confirmed = await showAppConfirmDialog(
      context,
      title: TransactionStrings.deleteTransactionTitle,
      message: TransactionStrings.deleteTransactionBody,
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
      Navigator.of(context).pop(true);
      return;
    }
    final message = cubit.state is TransactionError
        ? (cubit.state as TransactionError).message
        : TransactionStrings.couldNotDeleteTransaction;
    setState(() => _deleting = false);
    AppSnackBar.show(context, message, isError: true);
  }

  @override
  Widget build(BuildContext context) {
    final record = _record;
    if (_loading) {
      return AppDialog(
        title: TransactionStrings.transactionDetails,
        showCloseButton: true,
        content: Padding(
          padding: EdgeInsets.symmetric(vertical: AppDim.xl),
          child: const Center(
            child: AppStateView(type: AppStateViewType.loading),
          ),
        ),
      );
    }
    if (_error != null || record == null) {
      return AppDialog(
        title: TransactionStrings.transactionDetails,
        showCloseButton: true,
        content: AppStateView(
          type: AppStateViewType.error,
          description: _error ?? TransactionStrings.transactionNotFound,
          compact: true,
          actions: [
            AppButton.outlined(
              label: AppStrings.back,
              fullWidth: false,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      );
    }

    final isIncome = record.type == TransactionType.income;
    final walletValue = _wallet == null
        ? record.walletId
        : FinanceStrings.walletNameType(_wallet!.name, _wallet!.type.label);

    return ActivityDetailsDialog(
      key: const ValueKey('transaction-details-dialog'),
      typeLabel: isIncome ? AppStrings.income : AppStrings.expense,
      title: record.title,
      amount: AppStrings.signedAmount(
        positive: isIncome,
        amount: formatMinorUnitsForCode(record.amount, record.currencyCode),
      ),
      icon: isIncome ? Icons.south_west_rounded : Icons.north_east_rounded,
      accent: widget.accent,
      details: [
        ActivityDetailRow(label: FinanceStrings.myWallet, value: walletValue),
        ActivityDetailRow(
          label: CategoryStrings.category,
          value: _category?.name ?? record.categoryId,
        ),
        ActivityDetailRow(
          label: AppStrings.date,
          value: AppDateFormats.dateTime(
            DateTime.fromMillisecondsSinceEpoch(record.transactionDate),
          ),
        ),
        ActivityDetailRow(
          label: TransactionStrings.paymentMethod,
          value: paymentMethodLabel(record.paymentMethod),
        ),
        ActivityDetailRow(
          label: AppStrings.currency,
          value: record.currencyCode,
        ),
      ],
      description: record.description,
      note: record.notes,
      editLabel: AppStrings.edit,
      deleteLabel: AppStrings.delete,
      onEdit: _edit,
      onDelete: _delete,
      isDeleting: _deleting,
      descriptionToggleKey: const ValueKey('transaction-description-toggle'),
      noteToggleKey: const ValueKey('transaction-note-toggle'),
    );
  }
}
