import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/extensions/context_ext.dart';
import '../../../core/utils/app_size.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../cubit/currency_cubit.dart';
import '../model/currency_model.dart';
import 'currency_symbol_chip.dart';

/// Opens the currency picker.
///
/// When [mandatory] is true the dialog cannot be dismissed without choosing a
/// currency (no close button, no barrier/back dismissal).
Future<void> showCurrencyDialog(
  BuildContext context, {
  bool mandatory = false,
}) {
  return showDialog<void>(
    context: context,
    barrierDismissible: !mandatory,
    builder: (_) => CurrencyPickerDialog(mandatory: mandatory),
  );
}

class CurrencyPickerDialog extends StatefulWidget {
  const CurrencyPickerDialog({super.key, this.mandatory = false});

  final bool mandatory;

  @override
  State<CurrencyPickerDialog> createState() => _CurrencyPickerDialogState();
}

class _CurrencyPickerDialogState extends State<CurrencyPickerDialog> {
  /// A large sample so grouping (1,23,456 vs 123,456) and decimals are visible.
  static const _sampleAmount = 123456.78;

  final _searchController = TextEditingController();
  late Currency _pending;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _pending = context.read<CurrencyCubit>().state ?? Currency.usd;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Rows are either a String (section header) or a Currency.
  List<Object> get _rows {
    final q = _query.trim().toLowerCase();

    if (q.isNotEmpty) {
      return Currency.all
          .where(
            (e) =>
                e.name.toLowerCase().contains(q) ||
                e.code.toLowerCase().contains(q) ||
                e.symbol.toLowerCase().contains(q),
          )
          .toList();
    }

    final popular = Currency.popularCodes.map(Currency.fromCode).toList();
    final rest = Currency.all.where((e) => !popular.contains(e));
    return [
      AppStrings.currencyPopular,
      ...popular,
      AppStrings.currencyAll,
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
    context.read<CurrencyCubit>().setCurrency(_pending);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final size = MediaQuery.sizeOf(context);
    final height = (size.height * 0.72).clamp(400.0, 620.0);
    final rows = _rows;

    return PopScope(
      canPop: !widget.mandatory,
      child: Dialog(
        insetPadding: EdgeInsets.symmetric(
          horizontal: AppDim.m,
          vertical: AppDim.l,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDim.rXL),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 420, maxHeight: height),
          child: SizedBox(
            height: height,
            child: Column(
              children: [
                // ── Header ─────────────────────────────────────────
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppDim.m,
                    AppDim.m,
                    AppDim.m,
                    AppDim.s,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.selectCurrency,
                              style: context.text.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              AppStrings.chooseCurrencySubtitle,
                              style: context.text.bodySmall?.copyWith(
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!widget.mandatory) ...[
                        SizedBox(width: AppDim.s),
                        IconButton(
                          tooltip: AppStrings.close,
                          onPressed: () => Navigator.pop(context),
                          style: IconButton.styleFrom(
                            backgroundColor: c.surfaceVariant,
                            foregroundColor: c.textPrimary,
                            fixedSize: Size.square(36),
                            padding: EdgeInsets.zero,
                            minimumSize: Size.square(36),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                      ],
                    ],
                  ),
                ),

                // ── Live preview of the pending choice ─────────────
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppDim.m),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(AppDim.s + 4),
                    decoration: BoxDecoration(
                      color: c.surfaceVariant,
                      borderRadius: BorderRadius.circular(AppDim.rM),
                    ),
                    child: Row(
                      children: [
                        CurrencySymbolChip(
                          symbol: _pending.symbol,
                          selected: true,
                          size: 40,
                        ),
                        SizedBox(width: AppDim.s + 2),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _pending.format(_sampleAmount),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.text.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                '${_pending.name}  ·  ${_pending.code}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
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
                ),
                SizedBox(height: AppDim.s),

                // ── Search ─────────────────────────────────────────
                Padding(
                  padding: EdgeInsets.fromLTRB(AppDim.m, 0, AppDim.m, AppDim.s),
                  child: AppTextField(
                    controller: _searchController,
                    onChanged: (v) => setState(() => _query = v),
                    textInputAction: TextInputAction.search,
                    hintText: AppStrings.searchCurrencyHint,
                    prefixIcon: Icons.search_rounded,
                    prefixIconSize: 20,
                    suffixIcon: _query.isEmpty ? null : Icons.close_rounded,
                    suffixIconSize: 18,
                    onSuffixTap: _clearSearch,
                    isDense: true,
                    filled: true,
                    fillColor: c.surface,
                    borderRadius: AppDim.rM,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: AppDim.s + 4,
                      vertical: AppSize.h(11),
                    ),
                    prefixIconConstraints: BoxConstraints(
                      minWidth: AppSize.w(40),
                      minHeight: AppSize.w(40),
                    ),
                    suffixIconConstraints: BoxConstraints(
                      minWidth: AppSize.w(40),
                      minHeight: AppSize.w(40),
                    ),
                  ),
                ),

                // ── List ───────────────────────────────────────────
                Expanded(
                  child: rows.isEmpty
                      ? Center(
                          child: Text(
                            AppStrings.noCurrencyFound,
                            style: context.text.bodySmall,
                          ),
                        )
                      : ListView.builder(
                          padding: EdgeInsets.fromLTRB(
                            AppDim.s,
                            0,
                            AppDim.s,
                            AppDim.xs,
                          ),
                          itemCount: rows.length,
                          itemBuilder: (context, i) {
                            final row = rows[i];
                            if (row is String) {
                              return Padding(
                                padding: EdgeInsets.fromLTRB(
                                  8,
                                  AppDim.s + 2,
                                  8,
                                  AppDim.xs,
                                ),
                                child: Text(
                                  row.toUpperCase(),
                                  style: context.text.labelSmall?.copyWith(
                                    color: c.textSecondary,
                                    letterSpacing: 0.9,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              );
                            }
                            final item = row as Currency;
                            return _CurrencyTile(
                              currency: item,
                              selected: item == _pending,
                              onTap: () => _select(item),
                            );
                          },
                        ),
                ),

                // ── Actions ────────────────────────────────────────
                const Divider(height: 1),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppDim.m,
                    AppDim.s + 2,
                    AppDim.m,
                    AppDim.m,
                  ),
                  child: AppButton.filled(
                    label: AppStrings.applyCurrency(_pending.code),
                    height: AppSize.h(44),
                    onPressed: _apply,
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

class _CurrencyTile extends StatelessWidget {
  const _CurrencyTile({
    required this.currency,
    required this.selected,
    required this.onTap,
  });

  final Currency currency;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: AppSize.h(1)),
      child: Material(
        color: selected ? c.surfaceVariant : Colors.transparent,
        borderRadius: BorderRadius.circular(AppDim.rM),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDim.rM),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppDim.s + 2,
              vertical: AppSize.h(7),
            ),
            child: Row(
              children: [
                CurrencySymbolChip(
                  symbol: currency.symbol,
                  selected: selected,
                  size: 34,
                ),
                SizedBox(width: AppDim.s + 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        currency.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        currency.code,
                        style: context.text.labelSmall?.copyWith(
                          color: c.textSecondary,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected) ...[
                  SizedBox(width: AppDim.xs),
                  Icon(
                    Icons.check_circle_rounded,
                    color: c.primary,
                    size: AppDim.iconS,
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
