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
import 'package:avenlo/features/transfers/presentation/constants/transfer_strings.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';
import 'package:avenlo/shared/currency/utils/currency_amount.dart';
import 'package:avenlo/shared/finance/activity_details_dialog.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';
import 'package:avenlo/shared/refresh/financial_refresh.dart';

import '../../data/models/transfer_model.dart';
import '../cubit/transfer_cubit.dart';
import '../cubit/transfer_state.dart';

/// Opens the transfer details dialog using [accent] for its header.
Future<void> showTransferDetailsDialog(
  BuildContext context, {
  required String transferId,
  required Color accent,
}) {
  return showAppDialog<void>(
    context: context,
    builder: (_) =>
        TransferDetailsDialog(transferId: transferId, accent: accent),
  );
}

class TransferDetailsDialog extends StatefulWidget {
  const TransferDetailsDialog({
    super.key,
    required this.transferId,
    required this.accent,
  });

  final String transferId;

  /// Header and note-box accent chosen from the screen the user opened this
  /// transfer from (transactions tab or a wallet).
  final Color accent;

  @override
  State<TransferDetailsDialog> createState() => _TransferDetailsDialogState();
}

class _TransferDetailsDialogState extends State<TransferDetailsDialog> {
  TransferRecord? _record;
  Wallet? _from;
  Wallet? _to;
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
      final record = await context.read<TransferCubit>().fetchById(
        widget.transferId,
      );
      if (!mounted) return;
      if (record == null || record.isDeleted) {
        setState(() {
          _record = null;
          _loading = false;
          _error = TransferStrings.transferNotFound;
        });
        return;
      }
      final walletCubit = context.read<WalletCubit>();
      final from = await walletCubit.fetchById(record.fromWalletId);
      final to = await walletCubit.fetchById(record.toWalletId);
      if (!mounted) return;
      setState(() {
        _record = record;
        _from = from;
        _to = to;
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
      AppRoutes.transferEdit(record.id),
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
      title: TransferStrings.deleteTransferTitle,
      message: TransferStrings.deleteTransferBody,
      confirmLabel: AppStrings.delete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _deleting = true);
    final cubit = context.read<TransferCubit>();
    final success = await cubit.softDelete(record.id);
    if (!mounted) return;
    if (success) {
      await refreshFinancialState(context);
      if (!mounted) return;
      Navigator.of(context).pop(true);
      return;
    }
    final message = cubit.state is TransferError
        ? (cubit.state as TransferError).message
        : TransferStrings.couldNotDeleteTransfer;
    setState(() => _deleting = false);
    AppSnackBar.show(context, message, isError: true);
  }

  @override
  Widget build(BuildContext context) {
    final record = _record;
    if (_loading) {
      return AppDialog(
        title: TransferStrings.transferDetails,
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
        title: TransferStrings.transferDetails,
        showCloseButton: true,
        content: AppStateView(
          type: AppStateViewType.error,
          description: _error ?? TransferStrings.transferNotFound,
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

    final isCreditCardPayment = _to?.type.isLiability ?? false;
    final fromName = _from?.name ?? record.fromWalletId;
    final toName = _to?.name ?? record.toWalletId;

    return ActivityDetailsDialog(
      key: const ValueKey('transfer-details-dialog'),
      typeLabel: isCreditCardPayment
          ? FinanceStrings.creditCardPayment
          : AppStrings.transfer,
      title: AppStrings.route(fromName, toName),
      amount: formatMinorUnitsForCode(record.amount, record.currencyCode),
      icon: isCreditCardPayment
          ? Icons.credit_card_outlined
          : Icons.swap_horiz_rounded,
      accent: widget.accent,
      details: [
        ActivityDetailRow(
          label: FinanceStrings.fromWallet,
          value: _from == null
              ? record.fromWalletId
              : FinanceStrings.walletNameType(_from!.name, _from!.type.label),
        ),
        ActivityDetailRow(
          label: FinanceStrings.toWallet,
          value: _to == null
              ? record.toWalletId
              : FinanceStrings.walletNameType(_to!.name, _to!.type.label),
        ),
        ActivityDetailRow(
          label: AppStrings.date,
          value: AppDateFormats.dateTime(
            DateTime.fromMillisecondsSinceEpoch(record.transferDate),
          ),
        ),
        ActivityDetailRow(
          label: AppStrings.currency,
          value: record.currencyCode,
        ),
      ],
      note: record.note,
      editLabel: AppStrings.edit,
      deleteLabel: AppStrings.delete,
      onEdit: _edit,
      onDelete: _delete,
      isDeleting: _deleting,
      noteToggleKey: const ValueKey('transfer-note-toggle'),
    );
  }
}
