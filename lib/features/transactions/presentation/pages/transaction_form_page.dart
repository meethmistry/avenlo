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
import 'package:avenlo/core/widgets/app_dropdown_field.dart';
import 'package:avenlo/core/widgets/app_field_error.dart';
import 'package:avenlo/core/widgets/app_label_value_row.dart';
import 'package:avenlo/core/widgets/app_pickers.dart';
import 'package:avenlo/core/widgets/app_select_field.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';
import 'package:avenlo/core/widgets/app_text_field.dart';
import 'package:avenlo/features/categories/data/models/category_model.dart';
import 'package:avenlo/features/categories/presentation/cubit/category_cubit.dart';
import 'package:avenlo/features/categories/presentation/cubit/category_state.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_state.dart';
import 'package:avenlo/features/wallets/presentation/utils/financial_refresh.dart';
import 'package:avenlo/features/wallets/presentation/widgets/wallet_picker_sheet.dart';
import 'package:avenlo/features/wallets/presentation/widgets/wallet_visuals.dart';
import 'package:avenlo/shared/currency/cubit/currency_cubit.dart';
import 'package:avenlo/shared/currency/model/currency_model.dart';
import 'package:avenlo/shared/currency/utils/currency_amount.dart';

import '../../data/models/transaction_model.dart';
import '../cubit/transaction_cubit.dart';
import '../cubit/transaction_state.dart';
import 'package:avenlo/core/utils/app_date_bounds.dart';

class TransactionFormPage extends StatefulWidget {
  const TransactionFormPage({
    super.key,
    this.transactionId,
    this.initialType = TransactionType.expense,
    this.initialWalletId,
    this.lockWallet = false,
    this.lockType = false,
    this.initialTransaction,
  });

  final String? transactionId;
  final TransactionType initialType;
  final String? initialWalletId;

  /// Locks a preselected wallet so entries started from a wallet's quick
  /// actions always stay on that wallet.
  final bool lockWallet;

  /// Locks the initial transaction type so Income/Expense quick actions cannot
  /// be switched to the opposite type on the form.
  final bool lockType;
  final TransactionRecord? initialTransaction;

  @override
  State<TransactionFormPage> createState() => _TransactionFormPageState();
}

class _TransactionFormPageState extends State<TransactionFormPage> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _notesController = TextEditingController();

  TransactionRecord? _existing;
  TransactionType _type = TransactionType.expense;
  String? _walletId;
  String? _categoryId;
  PaymentMethod _paymentMethod = PaymentMethod.cash;
  DateTime _date = DateTime.now();

  bool _loading = false;
  bool _saving = false;
  String? _titleError;
  String? _amountError;
  String? _walletError;
  String? _categoryError;
  String? _descriptionError;
  String? _notesError;
  String? _generalError;

  bool get _isEditing => widget.transactionId != null;

  /// A wallet passed from a wallet quick action locks the wallet selector even
  /// if the route did not carry the explicit lock flag.
  bool get _isWalletLocked => !_isEditing && widget.initialWalletId != null;

  /// Income/Expense wallet quick actions also lock the initial type so the form
  /// cannot switch to the opposite transaction type.
  bool get _isTypeLocked =>
      !_isEditing && (widget.lockType || widget.initialWalletId != null);

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    _walletId = widget.initialWalletId;
    final initial = widget.initialTransaction;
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
        final record = await context.read<TransactionCubit>().fetchById(
          widget.transactionId!,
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
    await context.read<CategoryCubit>().load(
      type: _type == TransactionType.income
          ? CategoryType.income
          : CategoryType.expense,
      includeInactive: true,
    );
    if (!mounted) return;

    final state = walletCubit.state;
    var changed = false;
    if (_walletId == null && state is WalletLoaded) {
      final activeIds = state.activeWallets.map((w) => w.id).toSet();
      final remembered = walletCubit.lastSelectedWalletId;
      if (remembered != null && activeIds.contains(remembered)) {
        _walletId = remembered;
      } else if (activeIds.isNotEmpty) {
        _walletId = state.activeWallets.first.id;
      }
      changed = true;
    }
    if (_existing == null &&
        _type == TransactionType.expense &&
        (_selectedWallet(state)?.type.isLiability ?? false)) {
      _paymentMethod = PaymentMethod.creditCard;
      changed = true;
    }
    if (changed && mounted) setState(() {});
  }

  void _applyExisting(TransactionRecord record) {
    _existing = record;
    _type = record.type;
    _walletId = record.walletId;
    _categoryId = record.categoryId;
    _paymentMethod = record.paymentMethod;
    _date = DateTime.fromMillisecondsSinceEpoch(record.transactionDate);
    _titleController.text = record.title;
    _amountController.text = minorUnitsToInput(
      record.amount,
      Currency.fromCode(record.currencyCode),
    );
    _descriptionController.text = record.description ?? '';
    _notesController.text = record.notes ?? '';
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _descriptionController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Wallet? _selectedWallet(WalletState state) {
    if (state is! WalletLoaded) return null;
    final id = _walletId;
    if (id == null) return null;
    return state.walletById(id);
  }

  Future<void> _pickWallet() async {
    if (_isWalletLocked) return;
    final id = await pickWallet(
      context,
      title: AppStrings.selectWallet,
      selectedWalletId: _walletId,
      activeOnly: true,
    );
    if (id == null || !mounted) return;
    final walletCubit = context.read<WalletCubit>();
    walletCubit.rememberWalletSelection(id);
    final isCreditCard =
        _selectedWallet(walletCubit.state)?.type.isLiability ?? false;
    setState(() {
      _walletId = id;
      _walletError = null;
      if (isCreditCard && _type == TransactionType.expense) {
        _paymentMethod = PaymentMethod.creditCard;
      }
    });
  }

  Future<void> _quickAddWallet() async {
    if (_isWalletLocked) return;
    final id = await context.push<String>(AppRoutes.walletNew);
    if (id == null || !mounted) return;
    final walletCubit = context.read<WalletCubit>();
    await walletCubit.refresh();
    if (!mounted) return;
    walletCubit.rememberWalletSelection(id);
    final isCreditCard =
        _selectedWallet(walletCubit.state)?.type.isLiability ?? false;
    setState(() {
      _walletId = id;
      _walletError = null;
      if (isCreditCard && _type == TransactionType.expense) {
        _paymentMethod = PaymentMethod.creditCard;
      }
    });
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

  void _setType(TransactionType type) {
    if (_isTypeLocked || type == _type) return;
    final selectedWallet = _selectedWallet(context.read<WalletCubit>().state);
    setState(() {
      _type = type;
      _categoryId = null;
      _categoryError = null;
      if (type == TransactionType.expense &&
          (selectedWallet?.type.isLiability ?? false)) {
        _paymentMethod = PaymentMethod.creditCard;
      }
    });
    context.read<CategoryCubit>().load(
      type: type == TransactionType.income
          ? CategoryType.income
          : CategoryType.expense,
      includeInactive: true,
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    final walletCubit = context.read<WalletCubit>();
    final walletState = walletCubit.state;
    final wallet = _selectedWallet(walletState);
    final currency = wallet == null
        ? (context.read<CurrencyCubit>().state ?? Currency.usd)
        : Currency.fromCode(wallet.currencyCode);

    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();
    final notes = _notesController.text.trim();
    final amount = parseAmountToMinorUnits(
      _amountController.text,
      decimalDigits: currency.decimalDigits,
    );
    final errors = <String>[];
    String? titleError;
    String? amountError;
    String? walletError;
    String? categoryError;
    String? descriptionError;
    String? notesError;
    if (title.isEmpty) {
      titleError = AppStrings.titleRequired;
      errors.add(AppStrings.titleRequired);
    }
    if (amount == null || amount <= 0) {
      amountError = AppStrings.amountInvalid;
      errors.add(AppStrings.amountInvalid);
    }
    if (wallet == null) {
      walletError = AppStrings.walletRequired;
      errors.add(AppStrings.walletRequired);
    }
    if (_categoryId == null) {
      categoryError = AppStrings.categoryRequired;
      errors.add(AppStrings.categoryRequired);
    }
    if (description.length > TransactionRecord.maxDescriptionLength) {
      descriptionError = AppStrings.descriptionTooLong;
      errors.add(AppStrings.descriptionTooLong);
    }
    if (notes.length > TransactionRecord.maxNotesLength) {
      notesError = AppStrings.notesTooLong;
      errors.add(AppStrings.notesTooLong);
    }
    if (errors.isNotEmpty) {
      setState(() {
        _titleError = titleError;
        _amountError = amountError;
        _walletError = walletError;
        _categoryError = categoryError;
        _descriptionError = descriptionError;
        _notesError = notesError;
        _generalError = null;
      });
      return;
    }

    final record = TransactionRecord(
      id: _existing?.id,
      type: _type,
      title: title,
      amount: amount!,
      currencyCode: wallet!.currencyCode,
      categoryId: _categoryId!,
      walletId: wallet.id,
      paymentMethod: _paymentMethod,
      transactionDate: _date.millisecondsSinceEpoch,
      description: description.isEmpty ? null : description,
      notes: notes.isEmpty ? null : notes,
      recurringId: _existing?.recurringId,
      isCleared: _existing?.isCleared ?? true,
      createdAt: _existing?.createdAt,
      updatedAt: _existing?.updatedAt,
      deletedAt: _existing?.deletedAt,
    );

    setState(() {
      _saving = true;
      _titleError = null;
      _amountError = null;
      _walletError = null;
      _categoryError = null;
      _descriptionError = null;
      _notesError = null;
      _generalError = null;
    });

    final cubit = context.read<TransactionCubit>();
    final success = _existing == null
        ? await cubit.create(record)
        : await cubit.update(record);
    if (!mounted) return;
    if (success) {
      walletCubit.rememberWalletSelection(wallet.id);
      await refreshFinancialState(context);
      if (!mounted) return;
      setState(() => _saving = false);
      context.pop(true);
      return;
    }

    final message = cubit.state is TransactionError
        ? (cubit.state as TransactionError).message
        : AppStrings.couldNotSaveTransaction;
    setState(() {
      _saving = false;
      _generalError = message;
    });
    if (cubit.state is TransactionError) {
      await cubit.refresh();
    }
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

  Widget _creditCardSummary(
    BuildContext context,
    Wallet wallet,
    WalletBalance balance,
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
                  AppStrings.creditCardPurchase,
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
            value: formatWalletAmount(wallet, balance.balance),
            valueColor: c.warning,
          ),
          AppLabelValueRow(
            compact: true,
            padding: EdgeInsets.symmetric(vertical: AppDim.xxs),
            spacing: 0,
            labelStyle: context.text.bodySmall,
            valueStyle: AppTextStyle.bodyStrong,
            label: AppStrings.availableCredit,
            value: formatWalletAmount(wallet, balance.availableCredit),
          ),
          AppLabelValueRow(
            compact: true,
            padding: EdgeInsets.symmetric(vertical: AppDim.xxs),
            spacing: 0,
            labelStyle: context.text.bodySmall,
            valueStyle: AppTextStyle.bodyStrong,
            label: AppStrings.creditLimit,
            value: formatWalletAmount(wallet, balance.creditLimit),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final title = _isEditing
        ? AppStrings.editTransaction
        : _type == TransactionType.income
        ? AppStrings.addIncome
        : AppStrings.addExpense;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: _loading
          ? const AppStateView(type: AppStateViewType.loading)
          : BlocBuilder<WalletCubit, WalletState>(
              builder: (context, walletState) {
                final wallet = _selectedWallet(walletState);
                final balance = wallet == null
                    ? null
                    : (walletState is WalletLoaded
                          ? walletState.balanceFor(wallet.id)
                          : null);
                final currency = wallet == null
                    ? (context.watch<CurrencyCubit>().state ?? Currency.usd)
                    : Currency.fromCode(wallet.currencyCode);
                final activeWallets = walletState is WalletLoaded
                    ? walletState.activeWallets
                    : const <Wallet>[];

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
                    SegmentedButton<TransactionType>(
                      key: const ValueKey('transaction-type-selector'),
                      segments: const [
                        ButtonSegment(
                          value: TransactionType.expense,
                          label: Text(AppStrings.expense),
                          icon: Icon(Icons.north_east_rounded),
                        ),
                        ButtonSegment(
                          value: TransactionType.income,
                          label: Text(AppStrings.income),
                          icon: Icon(Icons.south_west_rounded),
                        ),
                      ],
                      selected: {_type},
                      onSelectionChanged: _isTypeLocked
                          ? null
                          : (selection) => _setType(selection.first),
                    ),
                    AppGap.vM,
                    AppTextField(
                      controller: _titleController,
                      labelText: AppStrings.title,
                      hintText: AppStrings.titleHint,
                      errorText: _titleError,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) {
                        if (_titleError != null) {
                          setState(() => _titleError = null);
                        }
                      },
                    ),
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
                      key: const ValueKey('transaction-wallet-selector'),
                      label: AppStrings.myWallet,
                      errorText: _walletError,
                      helperText: _isWalletLocked
                          ? AppStrings.walletLockedFromDetails
                          : null,
                      helperStyle: _isWalletLocked
                          ? AppTextStyle.xxs.copyWith(color: c.textSecondary)
                          : null,
                      fillColor: _isWalletLocked
                          ? c.mutedFieldBackground
                          : null,
                      enabled: !_isWalletLocked,
                      onTap: _isWalletLocked ? null : _pickWallet,
                      trailing: Icon(
                        _isWalletLocked
                            ? Icons.lock_outline_rounded
                            : Icons.expand_more_rounded,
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
                                    AppStrings.selectWallet,
                                    style: context.text.bodyMedium?.copyWith(
                                      color: c.textDisabled,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Row(
                              children: [
                                WalletIconBadge(
                                  wallet: wallet,
                                  size: AppDim.largeIconSize,
                                ),
                                AppGap.hS,
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        wallet.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyle.bodyStrong.copyWith(
                                          color: c.textPrimary,
                                        ),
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
                                        style: context.text.bodySmall?.copyWith(
                                          color: c.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                    ),
                    if (wallet != null &&
                        wallet.type.isLiability &&
                        balance != null &&
                        _type == TransactionType.expense) ...[
                      AppGap.vS,
                      _creditCardSummary(context, wallet, balance),
                    ],
                    if (!_isWalletLocked) ...[
                      if (walletState is WalletLoaded &&
                          activeWallets.isEmpty) ...[
                        AppGap.vS,
                        AppCard(
                          color: c.warningBg,
                          padding: AppInsets.allS,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppStrings.noActiveWallets,
                                style: context.text.bodySmall?.copyWith(
                                  color: c.textPrimary,
                                ),
                              ),
                              AppButton.text(
                                onPressed: _quickAddWallet,
                                icon: Icons.add_rounded,
                                label: AppStrings.addNewWallet,
                                size: AppButtonSize.small,
                                fullWidth: false,
                              ),
                            ],
                          ),
                        ),
                      ] else if (walletState is WalletLoaded) ...[
                        Align(
                          alignment: Alignment.centerRight,
                          child: AppButton.text(
                            onPressed: _quickAddWallet,
                            icon: Icons.add_rounded,
                            label: AppStrings.addNewWallet,
                            size: AppButtonSize.small,
                            fullWidth: false,
                          ),
                        ),
                      ],
                    ],
                    AppGap.vS,
                    BlocBuilder<CategoryCubit, CategoryState>(
                      builder: (context, state) {
                        final categories = state is CategoryLoaded
                            ? state.categories
                            : const <Category>[];
                        final selectedValid = categories.any(
                          (category) => category.id == _categoryId,
                        );
                        return AppDropdownField<String>(
                          label: AppStrings.category,
                          value: selectedValid ? _categoryId : null,
                          hintText: AppStrings.selectCategory,
                          errorText: _categoryError,
                          items: {
                            for (final category in categories)
                              category.id: category.name,
                          },
                          onChanged: categories.isEmpty
                              ? null
                              : (value) {
                                  setState(() {
                                    _categoryId = value;
                                    _categoryError = null;
                                  });
                                },
                        );
                      },
                    ),
                    if ((context.watch<CategoryCubit>().state
                            is CategoryLoaded) &&
                        (context.watch<CategoryCubit>().state as CategoryLoaded)
                            .categories
                            .isEmpty)
                      Padding(
                        padding: EdgeInsets.only(top: AppDim.xs),
                        child: Text(
                          AppStrings.noCategoriesForType,
                          style: context.text.bodySmall?.copyWith(
                            color: c.warning,
                          ),
                        ),
                      ),
                    AppGap.vM,
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final stackFields =
                            constraints.maxWidth <
                                AppDim.compactWidthBreakpoint ||
                            MediaQuery.textScalerOf(context).scale(1) >
                                AppDim.largeTextScaleThreshold;
                        final dateField = AppSelectField(
                          label: AppStrings.date,
                          onTap: _pickDate,
                          trailing: Icon(
                            Icons.calendar_today_outlined,
                            size: AppDim.smallIconSize,
                            color: c.textSecondary,
                          ),
                          child: Text(
                            AppDateFormats.date(_date),
                            style: context.text.bodyMedium,
                          ),
                        );
                        final paymentField = AppDropdownField<PaymentMethod>(
                          label: AppStrings.paymentMethod,
                          value: _paymentMethod,
                          items: {
                            for (final method in PaymentMethod.values)
                              method: _paymentMethodLabel(method),
                          },
                          onChanged: (value) {
                            if (value != null) {
                              setState(() => _paymentMethod = value);
                            }
                          },
                        );
                        if (stackFields) {
                          return Column(
                            children: [dateField, AppGap.vS, paymentField],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: dateField),
                            AppGap.hS,
                            Expanded(child: paymentField),
                          ],
                        );
                      },
                    ),
                    AppGap.vM,
                    AppTextField(
                      controller: _descriptionController,
                      labelText: AppStrings.optional(AppStrings.description),
                      errorText: _descriptionError,
                      maxLength: TransactionRecord.maxDescriptionLength,
                      counterText: '',
                      maxLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) {
                        if (_descriptionError != null) {
                          setState(() => _descriptionError = null);
                        }
                      },
                    ),
                    AppGap.vM,
                    AppTextField(
                      controller: _notesController,
                      labelText: AppStrings.optional(AppStrings.notes),
                      errorText: _notesError,
                      maxLength: TransactionRecord.maxNotesLength,
                      counterText: '',
                      maxLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) {
                        if (_notesError != null) {
                          setState(() => _notesError = null);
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
