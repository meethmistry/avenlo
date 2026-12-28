import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/utils/app_date_formats.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/core/widgets/app_field_error.dart';
import 'package:avenlo/core/widgets/app_label_value_row.dart';
import 'package:avenlo/core/widgets/app_pickers.dart';
import 'package:avenlo/core/widgets/app_select_field.dart';
import 'package:avenlo/core/widgets/app_snack_bar.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';
import 'package:avenlo/core/widgets/app_text_field.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_state.dart';
import 'package:avenlo/features/wallets/presentation/utils/financial_refresh.dart';
import 'package:avenlo/features/wallets/presentation/widgets/wallet_picker_sheet.dart';
import 'package:avenlo/features/wallets/presentation/widgets/wallet_visuals.dart';
import 'package:avenlo/shared/currency/model/currency_model.dart';
import 'package:avenlo/shared/currency/utils/currency_amount.dart';

import '../../data/models/transfer_model.dart';
import '../cubit/transfer_cubit.dart';
import '../cubit/transfer_state.dart';
import 'package:avenlo/core/utils/app_date_bounds.dart';

enum _TransferField { from, to }

class _CurrencyClearNotice {
  const _CurrencyClearNotice({
    required this.clearedField,
    this.previousFromId,
    this.previousToId,
    this.canUndo = false,
  });

  final _TransferField clearedField;
  final String? previousFromId;
  final String? previousToId;
  final bool canUndo;

  String get message => clearedField == _TransferField.to
      ? AppStrings.transferToClearedCurrencyMismatch
      : AppStrings.transferFromClearedCurrencyMismatch;
}

class TransferFormPage extends StatefulWidget {
  const TransferFormPage({
    super.key,
    this.transferId,
    this.initialFromWalletId,
    this.initialToWalletId,
    this.initialTransfer,
    this.lockFromWallet = false,
    this.lockToWallet = false,
  });

  final String? transferId;
  final String? initialFromWalletId;
  final String? initialToWalletId;
  final TransferRecord? initialTransfer;

  /// Locks a preselected From wallet when the flow starts from a wallet's
  /// Transfer Out action. The To wallet stays editable.
  final bool lockFromWallet;

  /// Locks a preselected To wallet when the flow starts from a wallet's
  /// Transfer In or Pay Bills action. The From wallet stays editable.
  final bool lockToWallet;

  @override
  State<TransferFormPage> createState() => _TransferFormPageState();
}

class _TransferFormPageState extends State<TransferFormPage> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  TransferRecord? _existing;
  String? _fromWalletId;
  String? _toWalletId;
  DateTime _date = DateTime.now();

  bool _loading = false;
  bool _saving = false;
  String? _amountError;
  String? _fromError;
  String? _toError;
  String? _noteError;
  String? _generalError;
  _CurrencyClearNotice? _currencyNotice;

  bool get _isEditing => widget.transferId != null;

  /// A wallet passed for only one side is a wallet-scoped quick action
  /// (Transfer In / Transfer Out / Pay Bills), so that side stays locked even
  /// if the route did not carry an explicit lock flag.
  bool get _isFromLocked =>
      !_isEditing &&
      widget.initialFromWalletId != null &&
      (widget.lockFromWallet || widget.initialToWalletId == null);

  bool get _isToLocked =>
      !_isEditing &&
      widget.initialToWalletId != null &&
      (widget.lockToWallet || widget.initialFromWalletId == null);

  @override
  void initState() {
    super.initState();
    _fromWalletId = widget.initialFromWalletId;
    _toWalletId = widget.initialToWalletId;
    final initial = widget.initialTransfer;
    if (initial != null) _applyExisting(initial);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadInitial());
  }

  Future<void> _loadInitial() async {
    if (!mounted) return;
    final walletCubit = context.read<WalletCubit>();
    if (walletCubit.state is! WalletLoaded) {
      await walletCubit.load(includeInactive: true);
    }
    if (!mounted) return;

    if (_isEditing && _existing == null) {
      setState(() => _loading = true);
      try {
        final record = await context.read<TransferCubit>().fetchById(
          widget.transferId!,
        );
        if (!mounted) return;
        if (record == null || record.isDeleted) {
          context.pop();
          return;
        }
        _applyExisting(record);
      } catch (error) {
        if (mounted) setState(() => _generalError = error.toString());
      } finally {
        if (mounted) setState(() => _loading = false);
      }
    }
    if (!mounted) return;
    _reconcileInitialSelections();
  }

  void _applyExisting(TransferRecord record) {
    _existing = record;
    _fromWalletId = record.fromWalletId;
    _toWalletId = record.toWalletId;
    _date = DateTime.fromMillisecondsSinceEpoch(record.transferDate);
    _amountController.text = minorUnitsToInput(
      record.amount,
      Currency.fromCode(record.currencyCode),
    );
    _noteController.text = record.note ?? '';
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Wallet? _walletById(WalletState state, String? id) {
    if (state is! WalletLoaded || id == null) return null;
    return state.walletById(id);
  }

  Currency _currencyFor(Wallet? from, Wallet? to) {
    if (from != null) return Currency.fromCode(from.currencyCode);
    if (to != null) return Currency.fromCode(to.currencyCode);
    return Currency.usd;
  }

  /// Clears selections passed in from a route or edit record when the wallet
  /// is no longer selectable or no longer compatible with the other side.
  void _reconcileInitialSelections() {
    final state = context.read<WalletCubit>().state;
    if (state is! WalletLoaded) return;

    final originalFromId = _fromWalletId;
    final originalToId = _toWalletId;
    var from = _walletById(state, originalFromId);
    var to = _walletById(state, originalToId);
    String? fromError;
    String? toError;
    var currencyClearedTo = false;
    var currencyClearedFrom = false;

    if (originalFromId != null) {
      if (from == null || from.isDeleted) {
        from = null;
        fromError = AppStrings.walletRequired;
      } else if (!from.isActive) {
        from = null;
        fromError = AppStrings.transferWalletInactive;
      } else if (from.type.isLiability) {
        from = null;
        fromError = AppStrings.creditCardSourceNotSupported;
      }
    }
    if (originalToId != null) {
      if (to == null || to.isDeleted) {
        to = null;
        toError = AppStrings.walletRequired;
      } else if (!to.isActive) {
        to = null;
        toError = AppStrings.transferWalletInactive;
      }
    }
    if (from != null && to != null) {
      if (from.id == to.id) {
        if (_isFromLocked) {
          to = null;
          toError = AppStrings.transferSameWallet;
        } else if (_isToLocked) {
          from = null;
          fromError = AppStrings.transferSameWallet;
        } else {
          to = null;
          toError = AppStrings.transferSameWallet;
        }
      } else if (from.currencyCode != to.currencyCode) {
        if (_isFromLocked) {
          to = null;
          currencyClearedTo = true;
        } else if (_isToLocked) {
          from = null;
          currencyClearedFrom = true;
        } else {
          to = null;
          currencyClearedTo = true;
        }
      }
    }

    final nextFromId = from?.id;
    final nextToId = to?.id;
    if (nextFromId == originalFromId &&
        nextToId == originalToId &&
        fromError == null &&
        toError == null &&
        !currencyClearedTo &&
        !currencyClearedFrom) {
      return;
    }
    setState(() {
      _fromWalletId = nextFromId;
      _toWalletId = nextToId;
      if (fromError != null) _fromError = fromError;
      if (toError != null) _toError = toError;
      if (currencyClearedTo) {
        _toError = null;
        _currencyNotice = const _CurrencyClearNotice(
          clearedField: _TransferField.to,
        );
      } else if (currencyClearedFrom) {
        _fromError = null;
        _currencyNotice = const _CurrencyClearNotice(
          clearedField: _TransferField.from,
        );
      }
    });
  }

  void _applyFromSelection(String id) {
    if (_isFromLocked) return;
    final state = context.read<WalletCubit>().state;
    final wallet = _walletById(state, id);
    if (wallet == null || wallet.isDeleted) {
      setState(() {
        _fromWalletId = null;
        _fromError = AppStrings.walletRequired;
      });
      return;
    }
    if (!wallet.isActive) {
      setState(() => _fromError = AppStrings.transferWalletInactive);
      return;
    }
    if (wallet.type.isLiability) {
      setState(() => _fromError = AppStrings.creditCardSourceNotSupported);
      return;
    }

    final to = _walletById(state, _toWalletId);
    if (_isToLocked && to != null) {
      if (to.id == wallet.id) {
        setState(() => _fromError = AppStrings.transferSameWallet);
        return;
      }
      if (to.currencyCode != wallet.currencyCode) {
        setState(() => _fromError = AppStrings.transferCurrencyMismatch);
        return;
      }
    }
    String? toError;
    var clearsTo = false;
    if (_toWalletId != null) {
      if (to == null || to.isDeleted) {
        toError = AppStrings.walletRequired;
      } else if (!to.isActive) {
        toError = AppStrings.transferWalletInactive;
      } else if (to.id == wallet.id) {
        toError = AppStrings.transferSameWallet;
      } else if (to.currencyCode != wallet.currencyCode) {
        clearsTo = true;
      }
    }
    final previousFromId = _fromWalletId;
    final previousToId = _toWalletId;
    setState(() {
      _fromWalletId = wallet.id;
      _fromError = null;
      _generalError = null;
      if (clearsTo) {
        _toWalletId = null;
        _toError = null;
        _currencyNotice = _CurrencyClearNotice(
          clearedField: _TransferField.to,
          previousFromId: previousFromId,
          previousToId: previousToId,
          canUndo: true,
        );
      } else {
        _currencyNotice = null;
        if (toError != null) {
          _toWalletId = null;
          _toError = toError;
        } else {
          _toError = null;
        }
      }
    });
  }

  void _applyToSelection(String id) {
    if (_isToLocked) return;
    final state = context.read<WalletCubit>().state;
    final wallet = _walletById(state, id);
    if (wallet == null || wallet.isDeleted) {
      setState(() {
        _toWalletId = null;
        _toError = AppStrings.walletRequired;
      });
      return;
    }
    if (!wallet.isActive) {
      setState(() => _toError = AppStrings.transferWalletInactive);
      return;
    }

    final from = _walletById(state, _fromWalletId);
    String? fromError;
    var clearsFrom = false;
    if (_fromWalletId != null) {
      if (from == null || from.isDeleted) {
        fromError = AppStrings.walletRequired;
      } else if (!from.isActive) {
        fromError = AppStrings.transferWalletInactive;
      } else if (from.type.isLiability) {
        fromError = AppStrings.creditCardSourceNotSupported;
      } else if (from.id == wallet.id) {
        if (_isFromLocked) {
          setState(() => _toError = AppStrings.transferSameWallet);
          return;
        }
        fromError = AppStrings.transferSameWallet;
      } else if (from.currencyCode != wallet.currencyCode) {
        if (_isFromLocked) {
          setState(() => _toError = AppStrings.transferCurrencyMismatch);
          return;
        }
        clearsFrom = true;
      }
    }
    final previousFromId = _fromWalletId;
    final previousToId = _toWalletId;
    setState(() {
      _toWalletId = wallet.id;
      _toError = null;
      _generalError = null;
      if (clearsFrom) {
        _fromWalletId = null;
        _fromError = null;
        _currencyNotice = _CurrencyClearNotice(
          clearedField: _TransferField.from,
          previousFromId: previousFromId,
          previousToId: previousToId,
          canUndo: true,
        );
      } else {
        _currencyNotice = null;
        if (fromError != null) {
          _fromWalletId = null;
          _fromError = fromError;
        } else {
          _fromError = null;
        }
      }
    });
  }

  void _undoCurrencyChange() {
    final notice = _currencyNotice;
    if (notice == null || !notice.canUndo) return;
    setState(() {
      _fromWalletId = notice.previousFromId;
      _toWalletId = notice.previousToId;
      _fromError = null;
      _toError = null;
      _generalError = null;
      _currencyNotice = null;
    });
  }

  Future<void> _pickFrom() async {
    if (_isFromLocked) return;
    final state = context.read<WalletCubit>().state;
    final from = _walletById(state, _fromWalletId);
    final to = _walletById(state, _toWalletId);
    final lockedTo = _isToLocked ? to : null;
    final id = await pickWallet(
      context,
      title: AppStrings.fromWallet,
      selectedWalletId: _fromWalletId,
      excludeWalletId: _toWalletId,
      activeOnly: true,
      currencyCode: lockedTo?.currencyCode,
      newWalletInitialCurrencyCode: to?.currencyCode ?? from?.currencyCode,
      lockNewWalletCurrency: lockedTo != null,
      groupByCurrency: true,
      referenceCurrencyCode: to?.currencyCode,
      referenceFieldLabel: AppStrings.toWallet,
      requireAlternative: true,
      // V1 blocks credit-card-source transfers entirely.
      walletFilter: (wallet) => !wallet.type.isLiability,
    );
    if (id == null || !mounted) return;
    _applyFromSelection(id);
  }

  Future<void> _pickTo() async {
    if (_isToLocked) return;
    final state = context.read<WalletCubit>().state;
    final from = _walletById(state, _fromWalletId);
    final to = _walletById(state, _toWalletId);
    final lockedFrom = _isFromLocked ? from : null;
    final id = await pickWallet(
      context,
      title: AppStrings.toWallet,
      selectedWalletId: _toWalletId,
      excludeWalletId: _fromWalletId,
      activeOnly: true,
      currencyCode: lockedFrom?.currencyCode,
      newWalletInitialCurrencyCode: from?.currencyCode ?? to?.currencyCode,
      lockNewWalletCurrency: lockedFrom != null,
      groupByCurrency: true,
      referenceCurrencyCode: from?.currencyCode,
      referenceFieldLabel: AppStrings.fromWallet,
      requireAlternative: true,
      // A credit card source cannot send to any destination in V1.
      walletFilter: (wallet) => from?.type.isLiability != true,
    );
    if (id == null || !mounted) return;
    _applyToSelection(id);
  }

  Future<void> _pickDate() async {
    final picked = await showAppDatePicker(
      context,
      initialDate: _date,
      firstDate: AppDateBounds.earliest,
      lastDate: AppDateBounds.fixedLatest,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _date.hour,
        _date.minute,
      );
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final walletCubit = context.read<WalletCubit>();
    final transferCubit = context.read<TransferCubit>();
    final walletState = walletCubit.state;
    final from = _walletById(walletState, _fromWalletId);
    final to = _walletById(walletState, _toWalletId);
    final currency = _currencyFor(from, to);

    final amount = parseAmountToMinorUnits(
      _amountController.text,
      decimalDigits: currency.decimalDigits,
    );
    final note = _noteController.text.trim();

    String? fromError;
    String? toError;
    String? amountError;
    String? noteError;
    if (from == null || from.isDeleted) {
      fromError = AppStrings.walletRequired;
    } else if (from.type.isLiability) {
      fromError = AppStrings.creditCardSourceNotSupported;
    } else if (!from.isActive) {
      fromError = AppStrings.transferWalletInactive;
    }
    if (to == null || to.isDeleted) {
      toError = AppStrings.walletRequired;
    } else if (!to.isActive) {
      toError = AppStrings.transferWalletInactive;
    }
    if (fromError == null && toError == null) {
      if (from!.id == to!.id) {
        toError = AppStrings.transferSameWallet;
      } else if (from.currencyCode != to.currencyCode) {
        toError = AppStrings.transferCurrencyMismatch;
      }
    }
    if (amount == null || amount <= 0) {
      amountError = AppStrings.amountInvalid;
    }
    if (note.length > TransferRecord.maxNoteLength) {
      noteError = AppStrings.notesTooLong;
    }
    if (fromError == null &&
        toError == null &&
        amountError == null &&
        amount != null &&
        amount > 0 &&
        from != null &&
        to != null) {
      final loaded = walletState is WalletLoaded ? walletState : null;
      final fromBalance = loaded?.balanceFor(from.id);
      if (fromBalance != null) {
        var available = fromBalance.balance;
        if (_existing != null &&
            !_existing!.isDeleted &&
            _existing!.fromWalletId == from.id) {
          available += _existing!.amount;
        }
        if (amount > available) {
          amountError = AppStrings.insufficientSourceBalance;
        }
      }
      if (amountError == null && to.type.isLiability) {
        final toBalance = loaded?.balanceFor(to.id);
        if (toBalance != null) {
          var outstanding = toBalance.balance;
          if (_existing != null &&
              !_existing!.isDeleted &&
              _existing!.toWalletId == to.id) {
            outstanding += _existing!.amount;
          }
          if (amount > outstanding) {
            amountError = AppStrings.paymentExceedsOutstanding;
          }
        }
      }
    }
    if (fromError != null ||
        toError != null ||
        amountError != null ||
        noteError != null) {
      setState(() {
        _fromError = fromError;
        _toError = toError;
        _amountError = amountError;
        _noteError = noteError;
        _generalError = null;
      });
      return;
    }

    final fromWallet = from!;
    final toWallet = to!;
    final record = TransferRecord(
      id: _existing?.id,
      fromWalletId: fromWallet.id,
      toWalletId: toWallet.id,
      amount: amount!,
      currencyCode: fromWallet.currencyCode,
      transferDate: _date.millisecondsSinceEpoch,
      note: note.isEmpty ? null : note,
      createdAt: _existing?.createdAt,
      updatedAt: _existing?.updatedAt,
      deletedAt: _existing?.deletedAt,
    );

    setState(() {
      _saving = true;
      _amountError = null;
      _fromError = null;
      _toError = null;
      _noteError = null;
      _generalError = null;
    });

    final success = _existing == null
        ? await transferCubit.create(record)
        : await transferCubit.update(record);
    if (!mounted) return;
    if (success) {
      await refreshFinancialState(context);
      if (!mounted) return;
      setState(() => _saving = false);
      AppSnackBar.show(
        context,
        toWallet.type.isLiability
            ? AppStrings.creditCardPaymentSaved
            : AppStrings.transferSaved,
      );
      context.pop(true);
      return;
    }

    final rawMessage = transferCubit.state is TransferError
        ? (transferCubit.state as TransferError).message
        : AppStrings.couldNotSaveTransfer;
    final message = rawMessage.contains(AppStrings.insufficientBalanceFragment)
        ? AppStrings.insufficientSourceBalance
        : rawMessage.contains(AppStrings.paymentExceedsFragment)
        ? AppStrings.paymentExceedsOutstanding
        : rawMessage.contains(AppStrings.creditCardSourceNotSupported)
        ? AppStrings.creditCardSourceNotSupported
        : rawMessage.contains(AppStrings.bothWalletsActiveFragment)
        ? AppStrings.transferWalletInactive
        : rawMessage;
    setState(() {
      _saving = false;
      _generalError = message;
    });
    if (transferCubit.state is TransferError) {
      await transferCubit.refresh();
    }
  }

  Widget _currencyNoticeCard(BuildContext context) {
    final notice = _currencyNotice;
    if (notice == null) return const SizedBox.shrink();
    final c = context.colors;
    final clearedLabel = notice.clearedField == _TransferField.to
        ? AppStrings.toWallet
        : AppStrings.fromWallet;
    return Container(
      key: const ValueKey('transfer-currency-notice'),
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: AppDim.s + AppDim.xxs,
        vertical: AppDim.s,
      ),
      decoration: BoxDecoration(
        color: c.infoBg,
        borderRadius: BorderRadius.circular(AppDim.rM),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: AppDim.smallIconSize,
            color: c.info,
          ),
          AppGap.hS,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notice.message,
                  style: context.text.bodySmall?.copyWith(
                    color: c.textPrimary,
                    fontWeight: AppTextStyle.weightSemiBold,
                    height: AppTextStyle.lineHeightFormError,
                  ),
                ),
                AppGap.vXS,
                Wrap(
                  spacing: AppDim.xs,
                  runSpacing: 0,
                  children: [
                    AppButton.text(
                      key: const ValueKey('transfer-currency-choose-button'),
                      label: AppStrings.chooseWallet(clearedLabel),
                      icon: Icons.swap_horiz_rounded,
                      size: AppButtonSize.small,
                      height: AppDim.smallButtonHeight,
                      foregroundColor: c.info,
                      onPressed: notice.clearedField == _TransferField.to
                          ? _pickTo
                          : _pickFrom,
                    ),
                    if (notice.canUndo)
                      AppButton.text(
                        key: const ValueKey('transfer-currency-undo-button'),
                        label: AppStrings.undo,
                        icon: Icons.undo_rounded,
                        size: AppButtonSize.small,
                        height: AppDim.smallButtonHeight,
                        foregroundColor: c.textSecondary,
                        onPressed: _undoCurrencyChange,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _walletSelector({
    required BuildContext context,
    required String label,
    required String hint,
    required Wallet? wallet,
    required WalletBalance? balance,
    required String? error,
    required VoidCallback onTap,
    Key? selectorKey,
    bool locked = false,
    String? lockedHelperText,
  }) {
    final c = context.colors;
    final titleStyle = AppTextStyle.bodyStrong.copyWith(color: c.textPrimary);
    final subtitleStyle = context.text.bodySmall?.copyWith(
      color: c.textSecondary,
    );
    final iconSize = wallet == null
        ? null
        : walletBadgeSizeForSummary(titleStyle, subtitleStyle);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSelectField(
          key: selectorKey,
          label: label,
          helperText: locked ? lockedHelperText : null,
          helperStyle: locked
              ? AppTextStyle.xxs.copyWith(color: c.textSecondary)
              : null,
          fillColor: locked ? c.mutedFieldBackground : null,
          errorText: error,
          enabled: !locked,
          onTap: locked ? null : onTap,
          contentPadding: wallet == null
              ? null
              : EdgeInsets.symmetric(horizontal: AppDim.m, vertical: AppDim.m),
          trailing: Icon(
            locked ? Icons.lock_outline_rounded : Icons.expand_more_rounded,
            color: c.textSecondary,
            size: AppDim.smallIconSize,
          ),
          child: wallet == null
              ? Row(
                  children: [
                    Icon(
                      Icons.account_balance_wallet_outlined,
                      color: c.textDisabled,
                      size: AppDim.smallIconSize,
                    ),
                    AppGap.hS,
                    Expanded(
                      child: Text(
                        hint,
                        style: context.text.bodyMedium?.copyWith(
                          color: c.textDisabled,
                        ),
                      ),
                    ),
                  ],
                )
              : Row(
                  children: [
                    WalletIconBadge(wallet: wallet, size: iconSize),
                    AppGap.hS,
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            wallet.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: titleStyle,
                          ),
                          Text(
                            AppStrings.walletSelectorSubtitle(
                              type: wallet.type.label,
                              amount: formatWalletAmount(
                                wallet,
                                balance?.balance ?? 0,
                              ),
                              outstanding: wallet.type.isLiability,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: subtitleStyle,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _creditCardSummary(
    BuildContext context,
    Wallet wallet,
    WalletBalance? balance,
  ) {
    final c = context.colors;
    return AppCard(
      padding: AppInsets.allM,

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.credit_card_outlined,
                size: AppDim.smallIconSize,
                color: c.warning,
              ),
              AppGap.hS,
              Expanded(
                child: Text(
                  wallet.name,
                  style: context.text.bodyMedium?.copyWith(
                    fontWeight: AppTextStyle.weightBold,
                  ),
                ),
              ),
            ],
          ),
          AppGap.vS,
          AppLabelValueRow(
            compact: true,
            padding: EdgeInsets.symmetric(vertical: AppDim.xxs),
            spacing: 0,
            labelStyle: context.text.bodySmall,
            valueStyle: AppTextStyle.bodyStrong,
            label: AppStrings.outstanding,
            value: formatWalletAmount(wallet, balance?.balance ?? 0),
            valueColor: c.warning,
          ),
          AppLabelValueRow(
            compact: true,
            padding: EdgeInsets.symmetric(vertical: AppDim.xxs),
            spacing: 0,
            labelStyle: context.text.bodySmall,
            valueStyle: AppTextStyle.bodyStrong,
            label: AppStrings.availableCredit,
            value: formatWalletAmount(wallet, balance?.availableCredit ?? 0),
          ),
          AppLabelValueRow(
            compact: true,
            padding: EdgeInsets.symmetric(vertical: AppDim.xxs),
            spacing: 0,
            labelStyle: context.text.bodySmall,
            valueStyle: AppTextStyle.bodyStrong,
            label: AppStrings.creditLimit,
            value: formatWalletAmount(wallet, balance?.creditLimit ?? 0),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final toIsCreditCard = context.select<WalletCubit, bool>((cubit) {
      final state = cubit.state;
      return _walletById(state, _toWalletId)?.type.isLiability ?? false;
    });
    final title = _isEditing
        ? (toIsCreditCard
              ? AppStrings.editCreditCardPayment
              : AppStrings.editTransfer)
        : toIsCreditCard
        ? AppStrings.creditCardPayment
        : AppStrings.newTransfer;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: _loading
          ? const AppStateView(type: AppStateViewType.loading)
          : BlocBuilder<WalletCubit, WalletState>(
              builder: (context, walletState) {
                final loaded = walletState is WalletLoaded ? walletState : null;
                final from = _walletById(walletState, _fromWalletId);
                final to = _walletById(walletState, _toWalletId);
                final currency = _currencyFor(from, to);
                final activeWallets = loaded?.activeWallets ?? const <Wallet>[];

                return ListView(
                  clipBehavior: Clip.none,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(
                    AppDim.m,
                    AppDim.s,
                    AppDim.m,
                    AppDim.l + MediaQuery.viewPaddingOf(context).bottom,
                  ),
                  children: [
                    if (loaded != null && activeWallets.isEmpty) ...[
                      AppCard(
                        color: c.warningBg,
                        padding: AppInsets.allS,
                        child: Text(
                          AppStrings.noActiveWallets,
                          style: context.text.bodySmall,
                        ),
                      ),
                      AppGap.vM,
                    ],
                    _walletSelector(
                      context: context,
                      label: AppStrings.fromWallet,
                      hint: AppStrings.selectWallet,
                      wallet: from,
                      balance: from == null
                          ? null
                          : loaded?.balanceFor(from.id),
                      error: _fromError,
                      onTap: _pickFrom,
                      selectorKey: const ValueKey('transfer-from-selector'),
                      locked: _isFromLocked,
                      lockedHelperText: AppStrings.fromWalletLockedForTransfer,
                    ),
                    AppGap.vS,
                    Center(
                      child: Icon(
                        Icons.arrow_downward_rounded,
                        color: c.textDisabled,
                        size: AppDim.smallIconSize,
                      ),
                    ),
                    AppGap.vXS,
                    _walletSelector(
                      context: context,
                      label: AppStrings.toWallet,
                      hint: AppStrings.selectWallet,
                      wallet: to,
                      balance: to == null ? null : loaded?.balanceFor(to.id),
                      error: _toError,
                      onTap: _pickTo,
                      selectorKey: const ValueKey('transfer-to-selector'),
                      locked: _isToLocked,
                      lockedHelperText: to?.type.isLiability ?? false
                          ? AppStrings.toWalletLockedForPayment
                          : AppStrings.toWalletLockedForTransfer,
                    ),
                    if (_currencyNotice != null) ...[
                      AppGap.vS,
                      _currencyNoticeCard(context),
                    ],
                    if (to != null && to.type.isLiability) ...[
                      AppGap.vS,
                      _creditCardSummary(
                        context,
                        to,
                        loaded?.balanceFor(to.id),
                      ),
                    ],
                    AppGap.vM,
                    AppTextField(
                      controller: _amountController,
                      labelText: AppStrings.amount,
                      hintText: AppStrings.amountHint,
                      prefixText: AppStrings.currencyPrefix(currency.symbol),
                      errorText: _amountError,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) {
                        if (_amountError != null) {
                          setState(() => _amountError = null);
                        }
                      },
                    ),
                    AppGap.vM,
                    AppSelectField(
                      label: AppStrings.date,
                      onTap: _pickDate,
                      trailing: Icon(
                        Icons.calendar_today_outlined,
                        size: AppDim.smallIconSize,
                        color: c.textSecondary,
                      ),
                      child: Text(
                        AppDateFormats.dateTime(_date),
                        style: context.text.bodyMedium,
                      ),
                    ),
                    AppGap.vM,
                    AppTextField(
                      controller: _noteController,
                      labelText: AppStrings.optional(AppStrings.notes),
                      hintText: AppStrings.transferNoteHint,
                      errorText: _noteError,
                      maxLength: TransferRecord.maxNoteLength,
                      counterText: '',
                      maxLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) {
                        if (_noteError != null) {
                          setState(() => _noteError = null);
                        }
                      },
                    ),
                    if (_generalError != null) ...[
                      AppGap.vM,
                      AppFormError(_generalError!),
                    ],
                    AppGap.vL,
                    AppButton.filled(
                      label: AppStrings.save,
                      isLoading: _saving,
                      onPressed: _saving ? null : _save,
                    ),
                  ],
                );
              },
            ),
    );
  }
}
