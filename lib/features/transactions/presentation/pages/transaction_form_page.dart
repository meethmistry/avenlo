import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:avenlo/app/router/app_routes.dart';
import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/core/widgets/app_dropdown_field.dart';
import 'package:avenlo/core/widgets/app_field_error.dart';
import 'package:avenlo/core/widgets/app_pickers.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';
import 'package:avenlo/core/widgets/app_text_field.dart';
import 'package:avenlo/features/categories/data/models/category_model.dart';
import 'package:avenlo/features/categories/presentation/cubit/category_cubit.dart';
import 'package:avenlo/features/categories/presentation/cubit/category_state.dart';
import 'package:avenlo/features/wallets/data/models/wallet_model.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_cubit.dart';
import 'package:avenlo/features/wallets/presentation/cubit/wallet_state.dart';
import 'package:avenlo/shared/refresh/financial_refresh.dart';
import 'package:avenlo/shared/finance/wallet_picker_sheet.dart';
import 'package:avenlo/shared/currency/cubit/currency_cubit.dart';
import 'package:avenlo/shared/currency/model/currency_model.dart';
import 'package:avenlo/shared/currency/utils/currency_amount.dart';

import '../../data/models/transaction_model.dart';
import '../cubit/transaction_cubit.dart';
import '../cubit/transaction_state.dart';
import 'package:avenlo/core/utils/app_date_bounds.dart';
import '../widgets/transaction_category_selector_field.dart';
import '../widgets/transaction_credit_card_summary.dart';
import '../widgets/transaction_date_field.dart';
import '../widgets/transaction_wallet_selector_field.dart';
import 'package:avenlo/features/categories/presentation/constants/category_strings.dart';
import 'package:avenlo/features/categories/presentation/widgets/category_picker_sheet.dart';
import 'package:avenlo/features/transactions/presentation/constants/transaction_strings.dart';
import 'package:avenlo/shared/finance/constants/finance_strings.dart';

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
  String? _parentCategoryId;
  String? _subcategoryId;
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
    final categoryCubit = context.read<CategoryCubit>();
    await categoryCubit.load(
      type: _type == TransactionType.income
          ? CategoryType.income
          : CategoryType.expense,
      includeInactive: true,
    );
    if (!mounted) return;

    var changed = false;
    final categoryState = categoryCubit.state;
    if (categoryState is CategoryLoaded && _existing != null) {
      final storedCategory = categoryState.categoryById(_existing!.categoryId);
      if (storedCategory != null) {
        if (storedCategory.parentId != null) {
          _parentCategoryId = storedCategory.parentId;
          _subcategoryId = storedCategory.id;
        } else {
          _parentCategoryId = storedCategory.id;
          _subcategoryId = null;
        }
        changed = true;
      }
    }
    if (changed && mounted) setState(() {});
  }

  void _applyExisting(TransactionRecord record) {
    _existing = record;
    _type = record.type;
    _walletId = record.walletId;
    _parentCategoryId = record.categoryId;
    _subcategoryId = null;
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
      title: FinanceStrings.selectWallet,
      selectedWalletId: _walletId,
      activeOnly: true,
    );
    if (id == null || !mounted) return;
    final walletCubit = context.read<WalletCubit>();
    walletCubit.rememberWalletSelection(id);
    setState(() {
      _walletId = id;
      _walletError = null;
      _amountError = null;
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
    setState(() {
      _walletId = id;
      _walletError = null;
      _amountError = null;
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

  Category? _categoryFromState(CategoryState state, String? id) {
    if (state is! CategoryLoaded || id == null) return null;
    return state.categoryById(id);
  }

  CategoryType get _categoryType => _type == TransactionType.income
      ? CategoryType.income
      : CategoryType.expense;

  Future<void> _pickCategory() async {
    final id = await pickCategory(
      context,
      title: CategoryStrings.selectCategory,
      type: _categoryType,
      selectedCategoryId: _parentCategoryId,
      mainOnly: true,
    );
    if (id == null || !mounted) return;
    setState(() {
      if (_parentCategoryId != id) _subcategoryId = null;
      _parentCategoryId = id;
      _categoryError = null;
    });
  }

  void _setType(TransactionType type) {
    if (_isTypeLocked || type == _type) return;
    setState(() {
      _type = type;
      _parentCategoryId = null;
      _subcategoryId = null;
      _categoryError = null;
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
      walletError = FinanceStrings.walletRequired;
      errors.add(FinanceStrings.walletRequired);
    } else if (amountError == null &&
        amount != null &&
        _type == TransactionType.expense &&
        !wallet.type.isLiability) {
      final loaded = walletState is WalletLoaded ? walletState : null;
      final balance = loaded?.balanceFor(wallet.id);
      if (balance != null) {
        var available = balance.balance;
        final existing = _existing;
        if (existing != null &&
            !existing.isDeleted &&
            existing.walletId == wallet.id) {
          available += existing.type == TransactionType.expense
              ? existing.amount
              : -existing.amount;
        }
        if (amount > available) {
          amountError = TransactionStrings.insufficientWalletBalance;
          errors.add(TransactionStrings.insufficientWalletBalance);
        }
      }
    }
    if (_parentCategoryId == null) {
      categoryError = CategoryStrings.categoryRequired;
      errors.add(CategoryStrings.categoryRequired);
    }
    if (description.length > TransactionRecord.maxDescriptionLength) {
      descriptionError = TransactionStrings.descriptionTooLong;
      errors.add(TransactionStrings.descriptionTooLong);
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
      categoryId: _subcategoryId ?? _parentCategoryId!,
      walletId: wallet.id,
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

    final rawMessage = cubit.state is TransactionError
        ? (cubit.state as TransactionError).message
        : TransactionStrings.couldNotSaveTransaction;
    final message = rawMessage.contains('exceeds available wallet balance')
        ? TransactionStrings.insufficientWalletBalance
        : rawMessage;
    setState(() {
      _saving = false;
      _generalError = message;
    });
    if (cubit.state is TransactionError) {
      await cubit.refresh();
    }
  }

  bool _expenseWouldExceedLimit({
    required Wallet wallet,
    required WalletBalance balance,
    required int amount,
  }) {
    var signedNet = BigInt.from(balance.balance) -
        BigInt.from(balance.creditBalance);
    final existing = _existing;
    if (existing != null &&
        !existing.isDeleted &&
        existing.walletId == wallet.id) {
      signedNet = existing.type == TransactionType.expense
          ? signedNet - BigInt.from(existing.amount)
          : signedNet + BigInt.from(existing.amount);
    }
    final resultingNet = signedNet + BigInt.from(amount);
    return resultingNet > BigInt.from(balance.creditLimit);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final title = _isEditing
        ? TransactionStrings.editTransaction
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
                    ? null
                    : Currency.fromCode(wallet.currencyCode);
                final activeWallets = walletState is WalletLoaded
                    ? walletState.activeWallets
                    : const <Wallet>[];
                final enteredAmount = currency == null
                    ? null
                    : parseAmountToMinorUnits(
                        _amountController.text,
                        decimalDigits: currency.decimalDigits,
                      );
                final showsOverLimitWarning =
                    wallet != null &&
                    balance != null &&
                    wallet.type.isLiability &&
                    _type == TransactionType.expense &&
                    enteredAmount != null &&
                    enteredAmount > 0 &&
                    _expenseWouldExceedLimit(
                      wallet: wallet,
                      balance: balance,
                      amount: enteredAmount,
                    );

                return ListView(
                  clipBehavior: Clip.none,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: AppInsets.page(context),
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
                    TransactionWalletSelectorField(
                      wallet: wallet,
                      balance: balance,
                      error: _walletError,
                      locked: _isWalletLocked,
                      onTap: _pickWallet,
                    ),
                    if (wallet != null &&
                        wallet.type.isLiability &&
                        balance != null &&
                        _type == TransactionType.expense) ...[
                      AppGap.vS,
                      TransactionCreditCardSummary(
                        wallet: wallet,
                        balance: balance,
                      ),
                    ],
                    if (!_isWalletLocked &&
                        walletState is WalletLoaded &&
                        activeWallets.isEmpty) ...[
                      AppGap.vS,
                      AppCard(
                        color: c.warningBg,
                        padding: AppInsets.allS,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              FinanceStrings.noActiveWallets,
                              style: context.text.bodySmall?.copyWith(
                                color: c.textPrimary,
                              ),
                            ),
                            AppButton.text(
                              onPressed: _quickAddWallet,
                              icon: Icons.add_rounded,
                              label: FinanceStrings.addNewWallet,
                              size: AppButtonSize.small,
                              fullWidth: false,
                            ),
                          ],
                        ),
                      ),
                    ],
                    AppGap.vM,
                    AppTextField(
                      controller: _amountController,
                      labelText: AppStrings.amount,
                      hintText: AppStrings.amountHint,
                      prefix: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: currency == null
                            ? Icon(
                                Icons.currency_exchange_rounded,
                                size: AppDim.smallIconSize,
                                color: c.textSecondary,
                              )
                            : Text(
                                currency.symbol,
                                style: context.text.bodyMedium?.copyWith(
                                  color: c.textSecondary,
                                ),
                              ),
                      ),
                      errorText: _amountError,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) {
                        setState(() => _amountError = null);
                      },
                    ),
                    if (showsOverLimitWarning) ...[
                      AppGap.vS,
                      AppCard(
                        key: const ValueKey('transaction-overlimit-warning'),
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
                                TransactionStrings.overLimitExpenseWarning,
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
                    BlocBuilder<CategoryCubit, CategoryState>(
                      builder: (context, state) {
                        final parentId = _parentCategoryId;
                        final parent = _categoryFromState(state, parentId);
                        final parentActive = parent?.isActive ?? false;
                        final subcategories =
                            state is CategoryLoaded && parentId != null
                            ? state
                                  .childrenOf(parentId)
                                  .where(
                                    (category) =>
                                        category.id == _subcategoryId ||
                                        (category.isActive && parentActive),
                                  )
                                  .toList(growable: false)
                            : const <Category>[];
                        final hasSubcategories = subcategories.isNotEmpty;
                        final subcategoryHint = parentId == null
                            ? CategoryStrings.selectCategoryFirst
                            : hasSubcategories
                            ? CategoryStrings.selectSubcategory
                            : CategoryStrings.noSubcategoriesForCategory;
                        return Column(
                          children: [
                            TransactionCategorySelectorField(
                              category: parent,
                              error: _categoryError,
                              onTap: _pickCategory,
                            ),
                            AppGap.vM,
                            AppDropdownField<String>(
                              key: const ValueKey(
                                'transaction-subcategory-selector',
                              ),
                              label: CategoryStrings.subcategory,
                              value: _subcategoryId,
                              hintText: subcategoryHint,
                              items: {
                                for (final category in subcategories)
                                  category.id: category.name,
                              },
                              enabled: hasSubcategories,
                              onChanged: hasSubcategories
                                  ? (value) {
                                      if (value == null) return;
                                      setState(() => _subcategoryId = value);
                                    }
                                  : null,
                            ),
                          ],
                        );
                      },
                    ),
                    AppGap.vM,
                    TransactionDateField(date: _date, onPickDate: _pickDate),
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
