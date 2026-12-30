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
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';
import 'package:avenlo/shared/refresh/financial_refresh.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';
import 'package:avenlo/shared/currency/utils/currency_amount.dart';

import '../../data/models/transfer_model.dart';
import '../cubit/transfer_cubit.dart';
import '../cubit/transfer_state.dart';
import 'package:avenlo/features/transfers/presentation/constants/transfer_strings.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

class TransferDetailPage extends StatefulWidget {
  const TransferDetailPage({super.key, required this.transferId});

  final String transferId;

  @override
  State<TransferDetailPage> createState() => _TransferDetailPageState();
}

class _TransferDetailPageState extends State<TransferDetailPage> {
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

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final record = await context.read<TransferCubit>().fetchById(
        widget.transferId,
      );
      if (!mounted) return;
      if (record == null || record.isDeleted) {
        setState(() {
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
    await _load();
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
      context.pop(true);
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
    final c = context.colors;
    final record = _record;
    final isCreditCardPayment = _to?.type.isLiability ?? false;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          isCreditCardPayment
              ? FinanceStrings.creditCardPayment
              : TransferStrings.transferDetails,
        ),
      ),
      body: _loading
          ? const AppStateView(type: AppStateViewType.loading)
          : _error != null || record == null
          ? Center(
              child: Padding(
                padding: AppInsets.allL,
                child: AppStateView(
                  type: AppStateViewType.error,
                  description: _error ?? TransferStrings.transferNotFound,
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
              padding: AppInsets.page(context),
              children: [
                AppCard(
                  padding: AppInsets.allM,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isCreditCardPayment
                                ? Icons.credit_card_outlined
                                : Icons.swap_horiz_rounded,
                            color: isCreditCardPayment ? c.warning : c.info,
                          ),
                          AppGap.hS,
                          Expanded(
                            child: Text(
                              isCreditCardPayment
                                  ? FinanceStrings.creditCardPayment
                                  : AppStrings.transfer,
                              style: AppTextStyle.bodyStrong.copyWith(
                                color: isCreditCardPayment ? c.warning : c.info,
                              ),
                            ),
                          ),
                        ],
                      ),
                      AppGap.vM,
                      Text(
                        formatMinorUnitsForCode(
                          record.amount,
                          record.currencyCode,
                        ),
                        softWrap: true,
                        style: context.text.displayLarge,
                      ),
                      AppGap.vM,
                      Divider(height: AppDim.borderWidth, color: c.divider),
                      AppGap.vS,
                      AppLabelValueRow(
                        labelWidth: AppDim.labelColumnWidth,
                        label: FinanceStrings.fromWallet,
                        value: _from == null
                            ? record.fromWalletId
                            : FinanceStrings.walletNameType(
                                _from!.name,
                                _from!.type.label,
                              ),
                      ),
                      AppLabelValueRow(
                        labelWidth: AppDim.labelColumnWidth,
                        label: FinanceStrings.toWallet,
                        value: _to == null
                            ? record.toWalletId
                            : FinanceStrings.walletNameType(
                                _to!.name,
                                _to!.type.label,
                              ),
                      ),
                      AppLabelValueRow(
                        labelWidth: AppDim.labelColumnWidth,
                        label: AppStrings.date,
                        value: AppDateFormats.dateTime(
                          DateTime.fromMillisecondsSinceEpoch(
                            record.transferDate,
                          ),
                        ),
                      ),
                      AppLabelValueRow(
                        labelWidth: AppDim.labelColumnWidth,
                        label: AppStrings.currency,
                        value: record.currencyCode,
                      ),
                      if (record.note != null && record.note!.trim().isNotEmpty)
                        AppLabelValueRow(
                          labelWidth: AppDim.labelColumnWidth,
                          label: AppStrings.notes,
                          value: record.note!.trim(),
                          valueMaxLines: 2,
                          valueOverflow: TextOverflow.ellipsis,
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
      label: TransferStrings.editTransfer,
      icon: Icons.edit_outlined,
      size: AppButtonSize.small,
      onPressed: _deleting ? null : _edit,
    );
    final deleteButton = AppButton.outlined(
      label: AppStrings.delete,
      icon: Icons.delete_outline_rounded,
      destructive: true,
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
