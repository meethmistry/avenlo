import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/core/widgets/app_dropdown_field.dart';
import 'package:avenlo/core/widgets/app_field_error.dart';
import 'package:avenlo/core/widgets/app_pickers.dart';
import 'package:avenlo/core/widgets/app_section_label.dart';
import 'package:avenlo/core/widgets/app_select_field.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';
import 'package:avenlo/core/widgets/app_text_field.dart';
import 'package:avenlo/shared/currency/cubit/currency_cubit.dart';
import 'package:avenlo/shared/currency/model/currency_model.dart';
import 'package:avenlo/shared/currency/widgets/currency_picker_dialog.dart';
import 'package:avenlo/shared/currency/utils/currency_amount.dart';

import '../../data/models/wallet_history.dart';
import '../../data/models/wallet_model.dart';
import '../cubit/wallet_cubit.dart';
import '../cubit/wallet_state.dart';
import '../widgets/wallet_dialogs.dart';
import '../widgets/wallet_visuals.dart';

class WalletFormPage extends StatefulWidget {
  const WalletFormPage({
    super.key,
    this.walletId,
    this.initialWallet,
    this.lockedCurrencyCode,
    this.initialCurrencyCode,
  });

  final String? walletId;
  final Wallet? initialWallet;

  /// When set, a new wallet opens with this currency preselected and locked.
  final String? lockedCurrencyCode;

  /// When set, a new wallet opens with this currency preselected but editable.
  final String? initialCurrencyCode;

  @override
  State<WalletFormPage> createState() => _WalletFormPageState();
}

class _WalletFormPageState extends State<WalletFormPage> {
  final _nameController = TextEditingController();
  final _openingController = TextEditingController();
  final _creditLimitController = TextEditingController();
  final _descriptionController = TextEditingController();

  Wallet? _existing;
  WalletHistoryInfo? _history;
  WalletType _type = WalletType.cash;
  Currency _currency = Currency.usd;
  String? _icon;
  String? _color;
  bool _includeInTotal = true;

  bool _loadingExisting = false;
  bool _saving = false;
  String? _nameError;
  String? _currencyError;
  String? _openingError;
  String? _creditLimitError;
  String? _descriptionError;
  String? _generalError;

  bool get _isEditing => widget.walletId != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialWallet;
    if (initial != null) {
      _applyExisting(initial);
    } else {
      final locked = _lockedCurrency;
      final initial = _initialCurrency;
      if (locked != null) {
        _currency = locked;
      } else if (initial != null) {
        _currency = initial;
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitial();
    });
  }

  Future<void> _loadInitial() async {
    if (!mounted) return;
    final cubit = context.read<WalletCubit>();
    if (_existing == null) {
      if (_isEditing) {
        setState(() => _loadingExisting = true);
        try {
          final wallet = await cubit.fetchById(widget.walletId!);
          if (!mounted) return;
          if (wallet == null || wallet.isDeleted) {
            context.pop();
            return;
          }
          _applyExisting(wallet);
        } catch (error) {
          if (mounted) setState(() => _generalError = error.toString());
        } finally {
          if (mounted) setState(() => _loadingExisting = false);
        }
      } else {
        final currency =
            _lockedCurrency ??
            _initialCurrency ??
            context.read<CurrencyCubit>().state ??
            Currency.usd;
        if (mounted) setState(() => _currency = currency);
      }
    }
    if (_isEditing && _history == null) {
      try {
        final history = await cubit.historyInfo(widget.walletId!);
        if (mounted) setState(() => _history = history);
      } catch (_) {
        // History is also enforced by the repository on save/delete.
      }
    }
  }

  void _applyExisting(Wallet wallet) {
    _existing = wallet;
    _type = wallet.type;
    _currency = Currency.fromCode(wallet.currencyCode);
    _icon = wallet.icon;
    _color = wallet.color;
    _includeInTotal = wallet.includeInTotal;
    _nameController.text = wallet.name;
    _openingController.text = minorUnitsToInput(
      wallet.openingBalance,
      _currency,
    );
    _creditLimitController.text = wallet.creditLimit > 0
        ? minorUnitsToInput(wallet.creditLimit, _currency)
        : '';
    _descriptionController.text = wallet.description ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _openingController.dispose();
    _creditLimitController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Currency? get _lockedCurrency =>
      Currency.fromCodeOrNull(widget.lockedCurrencyCode?.trim().toUpperCase());

  Currency? get _initialCurrency =>
      Currency.fromCodeOrNull(widget.initialCurrencyCode?.trim().toUpperCase());

  bool get _currencyLocked =>
      (_existing != null && (_history?.hasAny ?? false)) ||
      _lockedCurrency != null;

  Future<void> _pickCurrency() async {
    if (_currencyLocked) return;
    final selected = await showCurrencySelectionDialog(
      context,
      initial: _currency,
    );
    if (selected == null || !mounted) return;
    setState(() {
      _currency = selected;
      _currencyError = null;
      final parsed = parseAmountToMinorUnits(
        _openingController.text,
        decimalDigits: selected.decimalDigits,
        allowNegative: _type.isLiability,
      );
      if (parsed != null) {
        _openingController.text = minorUnitsToInput(parsed, selected);
      }
      final parsedLimit = parseAmountToMinorUnits(
        _creditLimitController.text,
        decimalDigits: selected.decimalDigits,
      );
      if (parsedLimit != null) {
        _creditLimitController.text = minorUnitsToInput(parsedLimit, selected);
      }
    });
  }

  Future<void> _pickIcon() async {
    final selected = await showAppBottomSheet<String>(
      context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDim.rM)),
      ),
      builder: (sheetContext) {
        final c = sheetContext.colors;
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(AppDim.m, 0, AppDim.m, AppDim.m),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.selectIcon,
                  style: sheetContext.text.titleLarge?.copyWith(
                    fontWeight: AppTextStyle.weightBold,
                  ),
                ),
                AppGap.vM,
                Wrap(
                  spacing: AppDim.s,
                  runSpacing: AppDim.s,
                  children: [
                    _SelectableIcon(
                      key: const ValueKey('wallet-icon-default'),
                      icon: Icons.auto_awesome_outlined,
                      label: AppStrings.defaultOption,
                      selected: _icon == null,
                      onTap: () => Navigator.of(sheetContext).pop(''),
                    ),
                    for (final entry in walletIconOptions.entries)
                      _SelectableIcon(
                        key: ValueKey('wallet-icon-${entry.key}'),
                        icon: entry.value,
                        selected: _icon == entry.key,
                        onTap: () => Navigator.of(sheetContext).pop(entry.key),
                      ),
                  ],
                ),
                AppGap.vS,
                Text(
                  AppStrings.defaultWalletIconHelp,
                  style: sheetContext.text.bodySmall?.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (selected == null || !mounted) return;
    setState(() => _icon = selected.isEmpty ? null : selected);
  }

  Future<void> _pickColor() async {
    final colorOptions = <String>[...walletColorHexOptions];
    final savedColor = parseWalletColor(_color);
    if (savedColor != null &&
        !colorOptions.any((hex) => sameWalletColor(hex, _color))) {
      colorOptions.insert(0, colorToWalletHex(savedColor));
    }

    final selected = await showAppBottomSheet<String>(
      context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDim.rM)),
      ),
      builder: (sheetContext) {
        final isDark = sheetContext.colors.isDark;
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(AppDim.m, 0, AppDim.m, AppDim.m),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.selectColor,
                  style: sheetContext.text.titleLarge?.copyWith(
                    fontWeight: AppTextStyle.weightBold,
                  ),
                ),
                AppGap.vM,
                Wrap(
                  spacing: AppDim.s,
                  runSpacing: AppDim.s,
                  children: [
                    _SelectableColor(
                      key: const ValueKey('wallet-color-default'),
                      color: null,
                      selected: _color == null,
                      onTap: () => Navigator.of(sheetContext).pop(''),
                    ),
                    for (final hex in colorOptions)
                      _SelectableColor(
                        key: ValueKey('wallet-color-$hex'),
                        color: themedWalletColor(hex, isDark: isDark),
                        selected: sameWalletColor(_color, hex),
                        onTap: () => Navigator.of(sheetContext).pop(hex),
                      ),
                  ],
                ),
                AppGap.vM,
              ],
            ),
          ),
        );
      },
    );
    if (selected == null || !mounted) return;
    setState(() => _color = selected.isEmpty ? null : selected);
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _nameController.text.trim();
    final description = _descriptionController.text.trim();
    String? nameError;
    String? descriptionError;
    String? openingError;
    String? creditLimitError;

    if (name.isEmpty) {
      nameError = AppStrings.walletNameRequired;
    } else if (name.length > Wallet.maxNameLength) {
      nameError = AppStrings.walletNameTooLong;
    }
    if (description.length > Wallet.maxDescriptionLength) {
      descriptionError = AppStrings.descriptionTooLong;
    }
    final openingText = _openingController.text.trim();
    final openingBalance = openingText.isEmpty
        ? 0
        : parseAmountToMinorUnits(
            openingText,
            decimalDigits: _currency.decimalDigits,
            allowNegative: _type.isLiability,
          );
    if (openingBalance == null) {
      openingError = AppStrings.openingBalanceInvalid;
    } else if (!_type.isLiability && openingBalance < 0) {
      openingError = AppStrings.openingBalanceNegative;
    }

    var creditLimit = 0;
    if (_type.isLiability) {
      final creditLimitText = _creditLimitController.text.trim();
      if (creditLimitText.isEmpty) {
        creditLimitError = AppStrings.creditLimitRequired;
      } else {
        final parsedLimit = parseAmountToMinorUnits(
          creditLimitText,
          decimalDigits: _currency.decimalDigits,
        );
        if (parsedLimit == null || parsedLimit <= 0) {
          creditLimitError = AppStrings.creditLimitInvalid;
        } else {
          creditLimit = parsedLimit;
        }
      }
    }

    if (nameError != null ||
        descriptionError != null ||
        openingError != null ||
        creditLimitError != null) {
      setState(() {
        _nameError = nameError;
        _descriptionError = descriptionError;
        _openingError = openingError;
        _creditLimitError = creditLimitError;
        _generalError = null;
      });
      return;
    }

    final wallet = Wallet(
      id: _existing?.id,
      name: name,
      type: _type,
      openingBalance: openingBalance!,
      creditLimit: creditLimit,
      currencyCode: _currency.code,
      icon: _icon,
      color: _color,
      description: description.isEmpty ? null : description,
      includeInTotal: _includeInTotal,
      isActive: _existing?.isActive ?? true,
      createdAt: _existing?.createdAt,
      updatedAt: _existing?.updatedAt,
      deletedAt: _existing?.deletedAt,
    );

    setState(() {
      _saving = true;
      _nameError = null;
      _currencyError = null;
      _openingError = null;
      _creditLimitError = null;
      _descriptionError = null;
      _generalError = null;
    });

    final cubit = context.read<WalletCubit>();
    final success = _existing == null
        ? await cubit.create(wallet)
        : await cubit.update(wallet);
    if (!mounted) return;

    if (success) {
      setState(() => _saving = false);
      context.pop(wallet.id);
      return;
    }

    final message =
        walletStateError(cubit.state) ?? AppStrings.couldNotSaveWallet;
    final isDuplicate = message.toLowerCase().contains(
      AppStrings.duplicateNameFragment,
    );
    setState(() {
      _saving = false;
      if (isDuplicate) {
        _nameError = message;
      } else {
        _generalError = message;
      }
    });
    if (cubit.state is WalletError) {
      await cubit.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final title = _isEditing ? AppStrings.editWallet : AppStrings.addWallet;
    final lockedForHistory = _existing != null && (_history?.hasAny ?? false);
    final lockedForFlow = _lockedCurrency != null;
    final currencyLocked = lockedForHistory || lockedForFlow;
    final typeLocked = _existing != null && (_history?.hasAny ?? false);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: _loadingExisting
          ? const AppStateView(type: AppStateViewType.loading)
          : ListView(
              clipBehavior: Clip.none,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                AppDim.m,
                AppDim.s,
                AppDim.m,
                AppDim.l + MediaQuery.viewPaddingOf(context).bottom,
              ),
              children: [
                AppTextField(
                  controller: _nameController,
                  labelText: AppStrings.walletName,
                  hintText: AppStrings.walletNameHint,
                  errorText: _nameError,
                  maxLength: Wallet.maxNameLength,
                  counterText: '',
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) {
                    if (_nameError != null) setState(() => _nameError = null);
                  },
                ),
                AppGap.vM,
                AppDropdownField<WalletType>(
                  label: AppStrings.walletType,
                  value: _type,
                  helperText: typeLocked
                      ? AppStrings.typeLockedByHistory
                      : null,
                  items: {
                    for (final type in WalletType.values) type: type.label,
                  },
                  isItemEnabled: (type) =>
                      !(typeLocked &&
                          _existing != null &&
                          type.isLiability != _existing!.type.isLiability),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _type = value;
                      _openingError = null;
                      _creditLimitError = null;
                      if (!value.isLiability) {
                        _creditLimitController.clear();
                      }
                    });
                  },
                ),
                AppGap.vM,
                AppSelectField(
                  label: AppStrings.currency,
                  errorText: _currencyError,
                  helperText: lockedForHistory
                      ? AppStrings.currencyLockedByHistory
                      : lockedForFlow
                      ? AppStrings.currencyLockedForTransfer
                      : _initialCurrency != null
                      ? AppStrings.currencyPrefilledForTransfer
                      : null,
                  enabled: !currencyLocked,
                  onTap: _pickCurrency,
                  trailing: Icon(
                    currencyLocked
                        ? Icons.lock_outline_rounded
                        : Icons.chevron_right_rounded,
                    color: c.textSecondary,
                    size: AppDim.smallIconSize,
                  ),
                  child: Text(
                    AppStrings.currencyCodeName(_currency.code, _currency.name),
                    style: context.text.bodyMedium?.copyWith(
                      color: currencyLocked ? c.textDisabled : c.textPrimary,
                    ),
                  ),
                ),
                AppGap.vM,
                AppTextField(
                  controller: _openingController,
                  labelText: AppStrings.openingBalance,
                  hintText: AppStrings.amountHint,
                  prefixText: AppStrings.currencyPrefix(_currency.symbol),
                  errorText: _openingError,
                  helperText: _type.isLiability
                      ? AppStrings.creditCardOpeningBalanceHelp
                      : (_existing != null
                            ? AppStrings.openingBalanceHistoryNote
                            : null),
                  keyboardType: TextInputType.numberWithOptions(
                    decimal: true,
                    signed: _type.isLiability,
                  ),
                  onChanged: (_) {
                    if (_openingError != null) {
                      setState(() => _openingError = null);
                    }
                  },
                ),
                if (_type.isLiability) ...[
                  AppGap.vM,
                  AppTextField(
                    key: const ValueKey('wallet-credit-limit-field'),
                    controller: _creditLimitController,
                    labelText: AppStrings.creditLimit,
                    hintText: AppStrings.amountHint,
                    prefixText: AppStrings.currencyPrefix(_currency.symbol),
                    errorText: _creditLimitError,
                    helperText: AppStrings.availableCreditFormula,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) {
                      if (_creditLimitError != null) {
                        setState(() => _creditLimitError = null);
                      }
                    },
                  ),
                ],
                AppGap.vM,
                AppTextField(
                  controller: _descriptionController,
                  labelText: AppStrings.optional(AppStrings.description),
                  hintText: AppStrings.walletDescriptionHint,
                  errorText: _descriptionError,
                  maxLength: Wallet.maxDescriptionLength,
                  counterText: '',
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) {
                    if (_descriptionError != null) {
                      setState(() => _descriptionError = null);
                    }
                  },
                ),
                AppGap.vM,
                AppSectionLabel(AppStrings.icon),
                AppGap.vS,
                Row(
                  children: [
                    _IconPreview(
                      icon: _icon,
                      type: _type,
                      color:
                          themedWalletColor(_color, isDark: c.isDark) ??
                          _type.defaultColorFor(isDark: c.isDark),
                    ),
                    AppGap.hS,
                    Expanded(
                      child: AppButton.filled(
                        key: const ValueKey('wallet-icon-field'),
                        variant: AppButtonVariant.secondary,
                        onPressed: _pickIcon,
                        icon: Icons.grid_view_rounded,
                        label: _icon == null
                            ? AppStrings.defaultIconLabel(
                                walletIconOptions.entries
                                    .firstWhere(
                                      (entry) => entry.value == _type.icon,
                                      orElse: () =>
                                          walletIconOptions.entries.first,
                                    )
                                    .key,
                              )
                            : _icon!,
                      ),
                    ),
                  ],
                ),
                AppGap.vM,
                AppSectionLabel(AppStrings.color),
                AppGap.vS,
                Row(
                  children: [
                    Container(
                      width: AppDim.mediumButtonHeight,
                      height: AppDim.mediumButtonHeight,
                      decoration: BoxDecoration(
                        color:
                            themedWalletColor(_color, isDark: c.isDark) ??
                            _type.defaultColorFor(isDark: c.isDark),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: c.border,
                          width: AppDim.borderWidth,
                        ),
                      ),
                    ),
                    AppGap.hS,
                    Expanded(
                      child: AppButton.filled(
                        key: const ValueKey('wallet-color-field'),
                        variant: AppButtonVariant.secondary,
                        onPressed: _pickColor,
                        icon: Icons.palette_outlined,
                        label: _color ?? AppStrings.defaultOption,
                      ),
                    ),
                  ],
                ),
                AppGap.vM,
                WalletCard(
                  padding: EdgeInsets.symmetric(horizontal: AppDim.m),
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _includeInTotal,
                    onChanged: (value) =>
                        setState(() => _includeInTotal = value),
                    title: Text(
                      AppStrings.includeInTotal,
                      style: AppTextStyle.bodyStrong.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      AppStrings.includeInTotalSubtitle,
                      style: context.text.bodySmall,
                    ),
                  ),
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
            ),
    );
  }
}

class _IconPreview extends StatelessWidget {
  const _IconPreview({
    required this.icon,
    required this.type,
    required this.color,
  });

  final String? icon;
  final WalletType type;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: AppDim.mediumButtonHeight,
      height: AppDim.mediumButtonHeight,
      decoration: BoxDecoration(
        color: c.tint(color),
        borderRadius: BorderRadius.circular(AppDim.rL),
      ),
      child: Icon(
        icon == null ? type.icon : (walletIconOptions[icon] ?? type.icon),
        color: color,
        size: AppDim.mediumIconSize,
      ),
    );
  }
}

class _SelectableIcon extends StatelessWidget {
  const _SelectableIcon({
    super.key,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.label,
  });

  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final badgeSize = AppDim.m;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDim.rM),
        child: Stack(
          children: [
            Container(
              width: AppDim.xxl,
              height: AppDim.xxl,
              decoration: BoxDecoration(
                color: selected ? c.primary : c.surfaceVariant,
                borderRadius: BorderRadius.circular(AppDim.rM),
                border: Border.all(
                  color: selected ? c.primary : c.border,
                  width: selected
                      ? AppDim.emphasisBorderWidth
                      : AppDim.borderWidth,
                ),
              ),
              child: Icon(
                icon,
                color: selected ? c.onPrimary : c.textPrimary,
                size: AppDim.smallIconSize,
              ),
            ),
            if (selected)
              Positioned(
                top: AppDim.xxs,
                right: AppDim.xxs,
                child: Container(
                  width: badgeSize,
                  height: badgeSize,
                  decoration: BoxDecoration(
                    color: c.onPrimary,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: AppDim.miniIconSize,
                    color: c.primary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SelectableColor extends StatelessWidget {
  const _SelectableColor({
    super.key,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color? color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final badgeSize = AppDim.spacing20;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: AppDim.xxl,
          height: AppDim.xxl,
          padding: EdgeInsets.all(selected ? AppDim.xs : AppDim.xxs),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? c.primary : c.border,
              width: selected ? AppDim.emphasisBorderWidth : AppDim.borderWidth,
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color ?? c.surfaceVariant,
              shape: BoxShape.circle,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (color == null && !selected)
                  Icon(
                    Icons.block_rounded,
                    size: AppDim.smallIconSize,
                    color: c.textSecondary,
                  ),
                if (selected)
                  Container(
                    width: badgeSize,
                    height: badgeSize,
                    decoration: BoxDecoration(
                      color: c.onPrimary,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: c.primary,
                        width: AppDim.borderWidth,
                      ),
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: AppDim.miniIconSize,
                      color: c.primary,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
