import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/utils/app_date_formats.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/core/widgets/app_field_error.dart';
import 'package:avenlo/core/widgets/app_pickers.dart';
import 'package:avenlo/core/widgets/app_select_field.dart';
import 'package:avenlo/core/widgets/app_snack_bar.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';
import 'package:avenlo/core/widgets/app_text_field.dart';
import 'package:avenlo/core/widgets/app_time_picker_field.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_state.dart';
import 'package:avenlo/shared/refresh/financial_refresh.dart';
import 'package:avenlo/shared/finance/wallet_picker_sheet.dart';
import 'package:avenlo/shared/currency/model/currency_model.dart';
import 'package:avenlo/shared/currency/utils/currency_amount.dart';

import '../../data/models/transfer_model.dart';
import '../../domain/transfer_date_time_validator.dart';
import '../cubit/transfer_cubit.dart';
import '../cubit/transfer_state.dart';
import 'package:avenlo/core/utils/app_date_bounds.dart';
import '../widgets/transfer_credit_card_summary.dart';
import '../widgets/transfer_currency_notice.dart';
import '../widgets/transfer_wallet_selector_field.dart';
import 'package:avenlo/features/transfers/presentation/constants/transfer_strings.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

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
      ? TransferStrings.transferToClearedCurrencyMismatch
      : TransferStrings.transferFromClearedCurrencyMismatch;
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
  String? _dateError;
  String? _timeError;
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

  /// Explains why no transfer can be created from the current active wallets,
  /// or returns null when at least one valid source/destination pair exists.
  String? _transferUnavailableMessage(WalletLoaded loaded) {
    final activeWallets = loaded.activeWallets;
    if (activeWallets.isEmpty) return FinanceStrings.noActiveWallets;
    if (activeWallets.length == 1) {
      return TransferStrings.onlyOneWalletForTransfer;
    }

    final currencyCounts = <String, int>{};
    for (final wallet in activeWallets) {
      currencyCounts[wallet.currencyCode] =
          (currencyCounts[wallet.currencyCode] ?? 0) + 1;
    }
    if (!currencyCounts.values.any((count) => count > 1)) {
      return TransferStrings.uniqueCurrenciesForTransfer;
    }

    final existing = _existing != null && !_existing!.isDeleted
        ? _existing
        : null;
    bool canSend(Wallet wallet) {
      if (wallet.type.isLiability) return false;
      var available = loaded.balanceFor(wallet.id)?.balance ?? 0;
      if (existing?.fromWalletId == wallet.id) available += existing!.amount;
      return available > 0;
    }

    bool canReceive(Wallet wallet) => true;

    var hasSource = false;
    for (final from in activeWallets.where(canSend)) {
      hasSource = true;
      final hasDestination = activeWallets.any(
        (to) =>
            to.id != from.id &&
            to.currencyCode == from.currencyCode &&
            canReceive(to),
      );
      if (hasDestination) return null;
    }
    return hasSource
        ? TransferStrings.noTransferDestination
        : TransferStrings.noTransferSource;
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
        fromError = FinanceStrings.walletRequired;
      } else if (!from.isActive) {
        from = null;
        fromError = TransferStrings.transferWalletInactive;
      } else if (from.type.isLiability) {
        from = null;
        fromError = TransferStrings.creditCardSourceNotSupported;
      }
    }
    if (originalToId != null) {
      if (to == null || to.isDeleted) {
        to = null;
        toError = FinanceStrings.walletRequired;
      } else if (!to.isActive) {
        to = null;
        toError = TransferStrings.transferWalletInactive;
      }
    }
    if (from != null && to != null) {
      if (from.id == to.id) {
        if (_isFromLocked) {
          to = null;
          toError = TransferStrings.transferSameWallet;
        } else if (_isToLocked) {
          from = null;
          fromError = TransferStrings.transferSameWallet;
        } else {
          to = null;
          toError = TransferStrings.transferSameWallet;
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
        _fromError = FinanceStrings.walletRequired;
      });
      return;
    }
    if (!wallet.isActive) {
      setState(() => _fromError = TransferStrings.transferWalletInactive);
      return;
    }
    if (wallet.type.isLiability) {
      setState(() => _fromError = TransferStrings.creditCardSourceNotSupported);
      return;
    }

    final to = _walletById(state, _toWalletId);
    if (_isToLocked && to != null) {
      if (to.id == wallet.id) {
        setState(() => _fromError = TransferStrings.transferSameWallet);
        return;
      }
      if (to.currencyCode != wallet.currencyCode) {
        setState(() => _fromError = TransferStrings.transferCurrencyMismatch);
        return;
      }
    }
    String? toError;
    var clearsTo = false;
    if (_toWalletId != null) {
      if (to == null || to.isDeleted) {
        toError = FinanceStrings.walletRequired;
      } else if (!to.isActive) {
        toError = TransferStrings.transferWalletInactive;
      } else if (to.id == wallet.id) {
        toError = TransferStrings.transferSameWallet;
      } else if (to.currencyCode != wallet.currencyCode) {
        clearsTo = true;
      }
    }
    final previousFromId = _fromWalletId;
    final previousToId = _toWalletId;
    setState(() {
      _fromWalletId = wallet.id;
      _fromError = null;
      _dateError = null;
      _timeError = null;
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
        _toError = FinanceStrings.walletRequired;
      });
      return;
    }
    if (!wallet.isActive) {
      setState(() => _toError = TransferStrings.transferWalletInactive);
      return;
    }

    final from = _walletById(state, _fromWalletId);
    String? fromError;
    var clearsFrom = false;
    if (_fromWalletId != null) {
      if (from == null || from.isDeleted) {
        fromError = FinanceStrings.walletRequired;
      } else if (!from.isActive) {
        fromError = TransferStrings.transferWalletInactive;
      } else if (from.type.isLiability) {
        fromError = TransferStrings.creditCardSourceNotSupported;
      } else if (from.id == wallet.id) {
        if (_isFromLocked) {
          setState(() => _toError = TransferStrings.transferSameWallet);
          return;
        }
        fromError = TransferStrings.transferSameWallet;
      } else if (from.currencyCode != wallet.currencyCode) {
        if (_isFromLocked) {
          setState(() => _toError = TransferStrings.transferCurrencyMismatch);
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
      _dateError = null;
      _timeError = null;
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
      _dateError = null;
      _timeError = null;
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
    final existing = _existing;
    final existingAmount = existing != null && !existing.isDeleted
        ? existing.amount
        : 0;
    final existingFromWalletId = existing != null && !existing.isDeleted
        ? existing.fromWalletId
        : null;
    final id = await pickWallet(
      context,
      title: FinanceStrings.fromWallet,
      selectedWalletId: _fromWalletId,
      excludeWalletId: _toWalletId,
      activeOnly: true,
      currencyCode: lockedTo?.currencyCode,
      newWalletInitialCurrencyCode: to?.currencyCode ?? from?.currencyCode,
      lockNewWalletCurrency: lockedTo != null,
      groupByCurrency: true,
      referenceCurrencyCode: to?.currencyCode,
      referenceFieldLabel: FinanceStrings.toWallet,
      requireAlternative: true,
      // V1 blocks credit-card-source transfers entirely.
      walletFilter: (wallet) => !wallet.type.isLiability,
      walletUnavailable: (wallet, balance) {
        var available = balance?.balance ?? 0;
        if (wallet.id == existingFromWalletId) available += existingAmount;
        return available <= 0;
      },
      unavailableSectionLabel: FinanceStrings.noBalance,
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
      title: FinanceStrings.toWallet,
      selectedWalletId: _toWalletId,
      excludeWalletId: _fromWalletId,
      activeOnly: true,
      currencyCode: lockedFrom?.currencyCode,
      newWalletInitialCurrencyCode: from?.currencyCode ?? to?.currencyCode,
      lockNewWalletCurrency: lockedFrom != null,
      groupByCurrency: true,
      referenceCurrencyCode: from?.currencyCode,
      referenceFieldLabel: FinanceStrings.fromWallet,
      requireAlternative: true,
      // A credit card source cannot send to any destination in V1.
      walletFilter: (wallet) => from?.type.isLiability != true,
      walletUnavailable: (wallet, balance) => false,
      unavailableSectionLabel: FinanceStrings.unavailable,
    );
    if (id == null || !mounted) return;
    _applyToSelection(id);
  }

  DateTime _walletCreationDay(Wallet wallet) => AppDateBounds.startOfDay(
    DateTime.fromMillisecondsSinceEpoch(wallet.createdAt),
  );

  DateTime? _walletCreatedAt(Wallet? wallet) => wallet == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(wallet.createdAt);

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final walletState = context.read<WalletCubit>().state;
    final lastDate = AppDateBounds.startOfDay(now);
    var firstDate = AppDateBounds.startOfDay(AppDateBounds.earliest);
    for (final wallet in [
      _walletById(walletState, _fromWalletId),
      _walletById(walletState, _toWalletId),
    ]) {
      if (wallet == null) continue;
      final createdDay = _walletCreationDay(wallet);
      if (createdDay.isAfter(firstDate)) firstDate = createdDay;
    }
    if (firstDate.isAfter(lastDate)) firstDate = lastDate;

    var initialDate = AppDateBounds.startOfDay(_date);
    if (initialDate.isBefore(firstDate)) initialDate = firstDate;
    if (initialDate.isAfter(lastDate)) initialDate = lastDate;

    final picked = await showAppDatePicker(
      context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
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
      _dateError = null;
    });
    await _pickTime(fallbackToNowOnCancel: true);
  }

  Future<void> _pickTime({bool fallbackToNowOnCancel = false}) async {
    final picked = await showAppTimePicker(
      context,
      initialTime: TimeOfDay.fromDateTime(_date),
    );
    if (!mounted) return;
    final walletState = context.read<WalletCubit>().state;
    final from = _walletById(walletState, _fromWalletId);
    final to = _walletById(walletState, _toWalletId);
    if (picked == null) {
      if (!fallbackToNowOnCancel) return;
      final now = DateTime.now();
      final issue = TransferDateTimeValidator.timeIssue(
        date: _date,
        hour: now.hour,
        minute: now.minute,
        fromWalletCreatedAt: _walletCreatedAt(from),
        toWalletCreatedAt: _walletCreatedAt(to),
        now: now,
      );
      setState(() {
        _date = DateTime(
          _date.year,
          _date.month,
          _date.day,
          now.hour,
          now.minute,
        );
        _timeError = _timeErrorMessage(
          issue,
          fromWalletCreatedAt: _walletCreatedAt(from),
          toWalletCreatedAt: _walletCreatedAt(to),
          now: now,
        );
      });
      return;
    }
    final now = DateTime.now();
    final issue = TransferDateTimeValidator.timeIssue(
      date: _date,
      hour: picked.hour,
      minute: picked.minute,
      fromWalletCreatedAt: _walletCreatedAt(from),
      toWalletCreatedAt: _walletCreatedAt(to),
      now: now,
    );
    setState(() {
      _date = DateTime(
        _date.year,
        _date.month,
        _date.day,
        picked.hour,
        picked.minute,
      );
      _timeError = _timeErrorMessage(
        issue,
        fromWalletCreatedAt: _walletCreatedAt(from),
        toWalletCreatedAt: _walletCreatedAt(to),
        now: now,
      );
    });
  }

  String? _dateErrorMessage(TransferDateIssue? issue) => switch (issue) {
    null => null,
    TransferDateIssue.missing => TransferStrings.dateRequired,
    TransferDateIssue.inFuture => TransferStrings.dateInFuture,
    TransferDateIssue.beforeFromWalletCreation =>
      TransferStrings.dateBeforeFromWalletCreation,
    TransferDateIssue.beforeToWalletCreation =>
      TransferStrings.dateBeforeToWalletCreation,
  };

  String? _timeErrorMessage(
    TransferTimeIssue? issue, {
    DateTime? fromWalletCreatedAt,
    DateTime? toWalletCreatedAt,
    DateTime? now,
  }) {
    if (issue == null) return null;
    switch (issue) {
      case TransferTimeIssue.missing:
        return TransferStrings.timeRequired;
      case TransferTimeIssue.invalid:
        return TransferStrings.timeInvalid;
      case TransferTimeIssue.inFuture:
      case TransferTimeIssue.beforeFromWalletCreation:
      case TransferTimeIssue.beforeToWalletCreation:
        return _timeRangeMessage(
          fromWalletCreatedAt: fromWalletCreatedAt,
          toWalletCreatedAt: toWalletCreatedAt,
          now: now ?? DateTime.now(),
        );
    }
  }

  String _timeRangeMessage({
    DateTime? fromWalletCreatedAt,
    DateTime? toWalletCreatedAt,
    required DateTime now,
  }) {
    final dateDay = DateTime(_date.year, _date.month, _date.day);
    final today = DateTime(now.year, now.month, now.day);
    int? lowerMinutes;
    for (final createdAt in [fromWalletCreatedAt, toWalletCreatedAt]) {
      if (createdAt == null) continue;
      final createdDay = DateTime(
        createdAt.year,
        createdAt.month,
        createdAt.day,
      );
      if (createdDay != dateDay) continue;
      final minutes = createdAt.hour * 60 + createdAt.minute;
      if (lowerMinutes == null || minutes > lowerMinutes) {
        lowerMinutes = minutes;
      }
    }
    final int? upperMinutes = dateDay == today
        ? now.hour * 60 + now.minute
        : null;
    String format(int minutes) =>
        AppDateFormats.time(DateTime(2000, 1, 1, minutes ~/ 60, minutes % 60));
    if (lowerMinutes != null && upperMinutes != null) {
      final start = format(lowerMinutes);
      if (lowerMinutes == upperMinutes) return TransferStrings.timeExact(start);
      return TransferStrings.timeRange(start, format(upperMinutes));
    }
    if (lowerMinutes != null) {
      return TransferStrings.timeFrom(format(lowerMinutes));
    }
    if (upperMinutes != null) {
      return TransferStrings.timeUntil(format(upperMinutes));
    }
    return TransferStrings.timeInvalid;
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
      fromError = FinanceStrings.walletRequired;
    } else if (from.type.isLiability && to?.type.isLiability == true) {
      fromError = TransferStrings.creditCardToCreditCardUnsupported;
    } else if (from.type.isLiability) {
      fromError = TransferStrings.creditCardSourceNotSupported;
    } else if (!from.isActive) {
      fromError = TransferStrings.transferWalletInactive;
    }
    if (to == null || to.isDeleted) {
      toError = FinanceStrings.walletRequired;
    } else if (!to.isActive) {
      toError = TransferStrings.transferWalletInactive;
    }
    if (fromError == null && toError == null) {
      if (from!.id == to!.id) {
        toError = TransferStrings.transferSameWallet;
      } else if (from.currencyCode != to.currencyCode) {
        toError = TransferStrings.transferCurrencyMismatch;
      }
    }
    if (amount == null || amount <= 0) {
      amountError = AppStrings.amountInvalid;
    }
    if (note.length > TransferRecord.maxNoteLength) {
      noteError = AppStrings.notesTooLong;
    }
    final now = DateTime.now();
    final fromWalletCreatedAt = _walletCreatedAt(from);
    final toWalletCreatedAt = _walletCreatedAt(to);
    final dateError = _dateErrorMessage(
      TransferDateTimeValidator.dateIssue(
        date: _date,
        fromWalletCreatedAt: fromWalletCreatedAt,
        toWalletCreatedAt: toWalletCreatedAt,
        now: now,
      ),
    );
    final timeError = _timeErrorMessage(
      TransferDateTimeValidator.timeIssue(
        date: _date,
        hour: _date.hour,
        minute: _date.minute,
        fromWalletCreatedAt: fromWalletCreatedAt,
        toWalletCreatedAt: toWalletCreatedAt,
        now: now,
      ),
      fromWalletCreatedAt: fromWalletCreatedAt,
      toWalletCreatedAt: toWalletCreatedAt,
      now: now,
    );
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
          amountError = TransferStrings.insufficientSourceBalance;
        }
      }
    }
    if (fromError != null ||
        toError != null ||
        amountError != null ||
        noteError != null ||
        dateError != null ||
        timeError != null) {
      setState(() {
        _fromError = fromError;
        _toError = toError;
        _amountError = amountError;
        _noteError = noteError;
        _dateError = dateError;
        _timeError = timeError;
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
      _dateError = null;
      _timeError = null;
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
            ? TransferStrings.creditCardPaymentSaved
            : TransferStrings.transferSaved,
      );
      context.pop(true);
      return;
    }

    final rawMessage = transferCubit.state is TransferError
        ? (transferCubit.state as TransferError).message
        : TransferStrings.couldNotSaveTransfer;
    final message =
        rawMessage.contains(TransferStrings.insufficientBalanceFragment)
        ? TransferStrings.insufficientSourceBalance
        : rawMessage.contains(TransferStrings.paymentExceedsFragment)
        ? TransferStrings.paymentExceedsOutstanding
        : rawMessage.contains(TransferStrings.cardToCardFragment)
        ? TransferStrings.creditCardToCreditCardUnsupported
        : rawMessage.contains(TransferStrings.creditCardSourceNotSupported)
        ? TransferStrings.creditCardSourceNotSupported
        : rawMessage.contains(TransferStrings.bothWalletsActiveFragment)
        ? TransferStrings.transferWalletInactive
        : rawMessage;
    setState(() {
      _saving = false;
      _generalError = message;
    });
    if (transferCubit.state is TransferError) {
      await transferCubit.refresh();
    }
  }

  bool _paymentWouldOverpay({
    required Wallet to,
    required WalletBalance balance,
    required int amount,
  }) {
    var outstanding = BigInt.from(balance.balance);
    final existing = _existing;
    if (existing != null &&
        !existing.isDeleted &&
        existing.toWalletId == to.id) {
      outstanding += BigInt.from(existing.amount);
    }
    return BigInt.from(amount) > outstanding;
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
              ? TransferStrings.editCreditCardPayment
              : TransferStrings.editTransfer)
        : toIsCreditCard
        ? FinanceStrings.creditCardPayment
        : TransferStrings.newTransfer;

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
                final unavailableMessage = loaded == null
                    ? null
                    : _transferUnavailableMessage(loaded);
                final toBalance = to == null
                    ? null
                    : loaded?.balanceFor(to.id);
                final enteredAmount = parseAmountToMinorUnits(
                  _amountController.text,
                  decimalDigits: currency.decimalDigits,
                );
                final showsOverpaymentWarning =
                    to != null &&
                    to.type.isLiability &&
                    toBalance != null &&
                    enteredAmount != null &&
                    enteredAmount > 0 &&
                    _paymentWouldOverpay(
                      to: to,
                      balance: toBalance,
                      amount: enteredAmount,
                    );

                return ListView(
                  clipBehavior: Clip.none,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: AppInsets.page(context),
                  children: [
                    if (unavailableMessage != null) ...[
                      AppCard(
                        key: const ValueKey('transfer-availability-banner'),
                        color: c.warningBg,
                        padding: AppInsets.allS,
                        child: Text(
                          unavailableMessage,
                          style: context.text.bodySmall,
                        ),
                      ),
                      AppGap.vM,
                    ],
                    TransferWalletSelectorField(
                      label: FinanceStrings.fromWallet,
                      hint: FinanceStrings.selectWallet,
                      wallet: from,
                      balance: from == null
                          ? null
                          : loaded?.balanceFor(from.id),
                      error: _fromError,
                      onTap: _pickFrom,
                      selectorKey: const ValueKey('transfer-from-selector'),
                      locked: _isFromLocked,
                      lockedHelperText:
                          FinanceStrings.fromWalletLockedForTransfer,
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
                    TransferWalletSelectorField(
                      label: FinanceStrings.toWallet,
                      hint: FinanceStrings.selectWallet,
                      wallet: to,
                      balance: to == null ? null : loaded?.balanceFor(to.id),
                      error: _toError,
                      onTap: _pickTo,
                      selectorKey: const ValueKey('transfer-to-selector'),
                      locked: _isToLocked,
                      lockedHelperText: to?.type.isLiability ?? false
                          ? FinanceStrings.toWalletLockedForPayment
                          : FinanceStrings.toWalletLockedForTransfer,
                    ),
                    if (_currencyNotice != null) ...[
                      AppGap.vS,
                      TransferCurrencyNotice(
                        message: _currencyNotice!.message,
                        chooseLabel: FinanceStrings.chooseWallet(
                          _currencyNotice!.clearedField == _TransferField.to
                              ? FinanceStrings.toWallet
                              : FinanceStrings.fromWallet,
                        ),
                        canUndo: _currencyNotice!.canUndo,
                        onChoose:
                            _currencyNotice!.clearedField == _TransferField.to
                            ? _pickTo
                            : _pickFrom,
                        onUndo: _undoCurrencyChange,
                      ),
                    ],
                    if (to != null && to.type.isLiability) ...[
                      AppGap.vS,
                      TransferCreditCardSummary(
                        wallet: to,
                        balance: loaded?.balanceFor(to.id),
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
                        setState(() => _amountError = null);
                      },
                    ),
                    if (showsOverpaymentWarning) ...[
                      AppGap.vS,
                      AppCard(
                        key: const ValueKey('transfer-overpayment-warning'),
                        color: c.warningBg,
                        padding: AppInsets.allS,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              size: AppDim.smallIconSize,
                              color: c.warning,
                            ),
                            AppGap.hS,
                            Expanded(
                              child: Text(
                                TransferStrings
                                    .paymentExceedsOverpaymentWarning,
                                style: context.text.bodySmall?.copyWith(
                                  color: c.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    AppGap.vM,
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: AppSelectField(
                            key: const ValueKey('transfer-date-selector'),
                            label: AppStrings.date,
                            onTap: _pickDate,
                            errorText: _dateError,
                            trailing: Icon(
                              Icons.calendar_today_outlined,
                              size: AppDim.smallIconSize,
                              color: c.textSecondary,
                            ),
                            child: Text(
                              AppDateFormats.date(_date),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.bodyMedium,
                            ),
                          ),
                        ),
                        AppGap.hS,
                        Expanded(
                          child: AppTimePickerField(
                            key: const ValueKey('transfer-time-selector'),
                            label: AppStrings.time,
                            value: _date,
                            onTap: _pickTime,
                            errorText: _timeError,
                          ),
                        ),
                      ],
                    ),
                    AppGap.vM,
                    AppTextField(
                      controller: _noteController,
                      labelText: AppStrings.optional(AppStrings.notes),
                      hintText: TransferStrings.transferNoteHint,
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
