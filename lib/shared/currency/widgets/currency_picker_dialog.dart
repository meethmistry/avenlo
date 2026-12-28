import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_insets.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/extensions/context_ext.dart';
import '../../../core/theme/app_text_style.dart';
import '../../../core/utils/app_size.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_section_label.dart';
import '../../../core/widgets/app_state_view.dart';
import '../../../core/widgets/app_text_field.dart';
import '../cubit/currency_cubit.dart';
import '../model/currency_model.dart';
import '../utils/currency_amount.dart';
import 'currency_symbol_chip.dart';
import 'package:avenlo/shared/currency/constants/currency_strings.dart';

/// Opens the currency picker.
///
/// When [mandatory] is true the dialog cannot be dismissed without choosing a
/// currency (no close button, no barrier/back dismissal).
///
/// When [availableBalances] is provided the picker lists only those currencies
/// and shows each currency's available balance in minor units. Without it the
/// full currency catalog is shown with no balances.
Future<void> showCurrencyDialog(
  BuildContext context, {
  bool mandatory = false,
  Map<String, int>? availableBalances,
}) {
  return showAppDialog<void>(
    context: context,
    barrierDismissible: !mandatory,
    builder: (_) => CurrencyPickerDialog(
      mandatory: mandatory,
      availableBalances: availableBalances,
    ),
  );
}

/// Opens the currency picker and returns the chosen currency without changing
/// the app-wide display currency. Used by per-wallet currency selection.
Future<Currency?> showCurrencySelectionDialog(
  BuildContext context, {
  Currency? initial,
}) {
  return showAppDialog<Currency>(
    context: context,
    builder: (_) =>
        CurrencyPickerDialog(initialCurrency: initial, applyToCubit: false),
  );
}

class CurrencyPickerDialog extends StatefulWidget {
  const CurrencyPickerDialog({
    super.key,
    this.mandatory = false,
    this.initialCurrency,
    this.applyToCubit = true,
    this.availableBalances,
  });

  final bool mandatory;
  final Currency? initialCurrency;
  final bool applyToCubit;

  /// Currency code -> available amount in minor units.
  ///
  /// When non-null the dialog shows only these currencies, with their
  /// available amounts, instead of the full catalog.
  final Map<String, int>? availableBalances;

  @override
  State<CurrencyPickerDialog> createState() => _CurrencyPickerDialogState();
}

class _CurrencyPickerDialogState extends State<CurrencyPickerDialog> {
  /// A large sample so grouping (1,23,456 vs 123,456) and decimals are visible.

  final _searchController = TextEditingController();
  late Currency _pending;
  String _query = '';
  bool _exitDialogOpen = false;

  @override
  void initState() {
    super.initState();
    final current =
        widget.initialCurrency ??
        (widget.applyToCubit ? context.read<CurrencyCubit>().state : null);
    if (_availableMode) {
      final available = _availableCurrencies;
      _pending = current != null && available.contains(current)
          ? current
          : available.isNotEmpty
          ? available.first
          : current ?? Currency.usd;
    } else {
      _pending = current ?? Currency.usd;
    }
  }

  bool get _availableMode => widget.availableBalances != null;

  List<Currency> get _availableCurrencies {
    final codes = widget.availableBalances!.keys.toList()..sort();
    return [for (final code in codes) Currency.fromCode(code)];
  }

  bool get _canApply => !_availableMode || _availableCurrencies.isNotEmpty;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Back on the first-time mandatory dialog asks before leaving the app.
  Future<void> _confirmExitApp() async {
    if (_exitDialogOpen) return;
    _exitDialogOpen = true;
    try {
      final shouldExit = await showAppDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          final c = dialogContext.colors;
          return PopScope(
            // Back pressed again while this dialog is visible closes the app.
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (didPop) return;
              SystemNavigator.pop();
            },
            child: AppDialog(
              icon: Icons.exit_to_app_rounded,
              iconColor: c.error,
              iconBackground: c.errorBg,
              title: AppStrings.exitAppTitle,
              message: AppStrings.exitAppMessage,
              actions: [
                AppDialogActions.negative(
                  label: AppStrings.no,
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                ),
                AppDialogActions.positive(
                  label: AppStrings.exit,
                  destructive: true,
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                ),
              ],
            ),
          );
        },
      );
      if (shouldExit == true) {
        await SystemNavigator.pop();
      }
    } finally {
      _exitDialogOpen = false;
    }
  }

  /// Rows are either a String (section header) or a Currency.
  List<Object> get _rows {
    final q = _query.trim().toLowerCase();
    final source = _availableMode ? _availableCurrencies : Currency.all;

    if (q.isNotEmpty) {
      return source
          .where(
            (e) =>
                e.name.toLowerCase().contains(q) ||
                e.code.toLowerCase().contains(q) ||
                e.symbol.toLowerCase().contains(q),
          )
          .toList();
    }

    if (_availableMode) return source;

    final popular = Currency.popularCodes.map(Currency.fromCode).toList();
    final rest = Currency.all.where((e) => !popular.contains(e));
    return [
      CurrencyStrings.currencyPopular,
      ...popular,
      CurrencyStrings.currencyAll,
      ...rest,
    ];
  }

  void _select(Currency item) {
    HapticFeedback.selectionClick();
    setState(() => _pending = item);
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
  }

  void _apply() {
    if (widget.applyToCubit) {
      context.read<CurrencyCubit>().setCurrency(_pending);
    }
    Navigator.pop(context, _pending);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final height = AppSize.hp(
      AppDim.pickerHeightPercent,
    ).clamp(AppDim.dialogMinHeight, AppDim.dialogMaxHeight);
    final rows = _rows;
    final balances = widget.availableBalances;
    final isEmptyAvailable = _availableMode && _availableCurrencies.isEmpty;

    return PopScope(
      canPop: !widget.mandatory,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _confirmExitApp();
      },
      child: AppDialog(
        title: CurrencyStrings.selectCurrency,
        subtitle: _availableMode
            ? CurrencyStrings.currencyCount(balances!.length)
            : null,
        showCloseButton: !widget.mandatory,
        height: height,
        maxHeight: height,
        contentPadding: EdgeInsets.zero,
        actions: [
          AppDialogActions.positive(
            label: CurrencyStrings.applyCurrency(_pending.code),
            onPressed: _canApply ? _apply : null,
          ),
        ],
        content: Column(
          children: [
            AppGap.vS,
            // ── First-time requirement banner ───────────────────
            if (widget.mandatory) ...[
              Padding(
                padding: AppInsets.hM,
                child: AppCard(
                  color: c.infoBg,
                  padding: AppInsets.allS,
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
                        child: Text(
                          CurrencyStrings.currencyRequiredMessage,
                          style: context.text.bodySmall?.copyWith(
                            color: c.textPrimary,
                            fontWeight: AppTextStyle.weightMedium,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              AppGap.vS,
            ],

            // ── Search ─────────────────────────────────────────
            Padding(
              padding: AppInsets.hM,
              child: AppTextField(
                key: const ValueKey('currency-picker-search'),
                controller: _searchController,
                onChanged: (v) => setState(() => _query = v),
                textInputAction: TextInputAction.search,
                hintText: CurrencyStrings.searchCurrencyHint,
                prefixIcon: Icons.search_rounded,
                border: AppTextField.borderless,
                focusedBorder: AppTextField.focusBorder(context),
                suffixIcon: _query.isEmpty ? null : Icons.close_rounded,
                onSuffixTap: _clearSearch,
              ),
            ),
            AppGap.vS,

            // ── List ───────────────────────────────────────────
            Expanded(
              child: rows.isEmpty
                  ? Center(
                      child: AppStateView(
                        type: AppStateViewType.empty,
                        description: isEmptyAvailable
                            ? CurrencyStrings.noCurrencyBalance
                            : CurrencyStrings.noCurrencyFound,
                        descriptionStyle: context.text.bodySmall,
                        descriptionTextAlign: TextAlign.start,
                      ),
                    )
                  : ListView.builder(
                      key: const ValueKey('currency-picker-list'),
                      padding: AppInsets.hM,
                      itemCount: rows.length,
                      itemBuilder: (context, i) {
                        final row = rows[i];
                        if (row is String) {
                          return Padding(
                            padding: EdgeInsets.fromLTRB(
                              AppDim.s,
                              AppDim.xs,
                              AppDim.s,
                              AppDim.xs,
                            ),
                            child: AppSectionLabel(
                              row,
                              style: AppTextStyle.sectionLabel.copyWith(
                                color: c.textSecondary,
                                fontWeight: AppTextStyle.weightBold,
                              ),
                            ),
                          );
                        }
                        final item = row as Currency;
                        return _CurrencyTile(
                          currency: item,
                          selected: item == _pending,
                          availableBalance: balances?[item.code],
                          onTap: () => _select(item),
                        );
                      },
                    ),
            ),

            // ── Divider above the shared dialog actions ────────
            const Divider(height: AppDim.borderWidth),
          ],
        ),
      ),
    );
  }
}

class _CurrencyTile extends StatelessWidget {
  const _CurrencyTile({
    required this.currency,
    required this.selected,
    required this.onTap,
    this.availableBalance,
  });

  final Currency currency;
  final bool selected;
  final VoidCallback onTap;

  /// Available amount in minor units when the picker shows wallet balances.
  final int? availableBalance;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final balance = availableBalance;
    return Padding(
      padding: AppInsets.bottomXS,
      child: Material(
        color: selected ? c.surfaceVariant : c.transparent,
        borderRadius: BorderRadius.circular(AppDim.rM),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDim.rM),
          onTap: onTap,
          child: Padding(
            padding: AppInsets.allS,
            child: Row(
              children: [
                CurrencySymbolChip(
                  symbol: currency.symbol,
                  selected: selected,
                  size: AppDim.largeBadgeSize,
                ),
                AppGap.hS,
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        currency.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyle.bodyStrong.copyWith(
                          color: c.textPrimary,
                        ),
                      ),
                      Text(
                        currency.code,
                        style: context.text.labelSmall?.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (balance != null) ...[
                  AppGap.hS,
                  Flexible(
                    flex: 2,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        formatMinorUnits(balance, currency),
                        maxLines: 1,
                        style: AppTextStyle.bodyStrong.copyWith(
                          color: c.textPrimary,
                          fontWeight: AppTextStyle.weightBold,
                        ),
                      ),
                    ),
                  ),
                ],
                if (selected) ...[
                  AppGap.hXS,
                  Icon(
                    Icons.check_circle_rounded,
                    color: c.primary,
                    size: AppDim.smallIconSize,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
