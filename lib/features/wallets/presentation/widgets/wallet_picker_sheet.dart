import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:avenlo/app/router/app_routes.dart';
import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/utils/app_size.dart';
import 'package:avenlo/core/widgets/app_field_action_button.dart';
import 'package:avenlo/core/widgets/app_pickers.dart';
import 'package:avenlo/core/widgets/app_section_label.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';
import 'package:avenlo/core/widgets/app_text_field.dart';

import '../../data/models/wallet_model.dart';
import '../cubit/wallet_cubit.dart';
import '../cubit/wallet_state.dart';
import 'wallet_visuals.dart';
import 'package:avenlo/core/theme/app_palette.dart';

const String _addWalletSentinel = '__avenlo_add_wallet__';

/// Opens the existing Add Wallet screen and refreshes the shared wallet list.
///
/// When [lockedCurrencyCode] is set the new wallet must use that currency.
/// When [initialCurrencyCode] is set it is preselected but remains editable.
Future<String?> openNewWalletPage(
  BuildContext context, {
  String? lockedCurrencyCode,
  String? initialCurrencyCode,
}) async {
  final locked = lockedCurrencyCode?.trim().toUpperCase();
  final initial = initialCurrencyCode?.trim().toUpperCase();
  final code = (locked != null && locked.isNotEmpty) ? locked : initial;
  final query = <String, String>{
    if (code != null && code.isNotEmpty) 'currency': code,
    if (locked != null && locked.isNotEmpty) 'lockCurrency': 'true',
  };
  final location = Uri(
    path: AppRoutes.walletNew,
    queryParameters: query.isEmpty ? null : query,
  ).toString();
  final createdId = await context.push<String>(location);
  if (createdId == null || !context.mounted) return null;
  await context.read<WalletCubit>().refresh();
  return createdId;
}

/// Opens a wallet selector. Returns the chosen or newly created wallet id.
///
/// When [currencyCode] is set only wallets in that currency are listed. When
/// [newWalletInitialCurrencyCode] is set, a newly created wallet starts with
/// that currency preselected but editable; otherwise it inherits
/// [currencyCode] when provided.
///
/// [groupByCurrency] groups wallets into currency sections and puts the
/// selected or [referenceCurrencyCode] section first. When
/// [referenceFieldLabel] is provided, other currency sections explain that
/// selecting one clears that field.
///
/// When [lockNewWalletCurrency] is true, a newly created wallet is locked to
/// [newWalletInitialCurrencyCode] (or [currencyCode] when omitted) instead of
/// only starting with that currency preselected.
///
/// [requireAlternative] never hides the currently selected wallet or filters
/// the eligible list. It only adds an explanatory empty state when that wallet
/// is visible but no other compatible wallet can be selected.
Future<String?> pickWallet(
  BuildContext context, {
  required String title,
  String? selectedWalletId,
  String? excludeWalletId,
  bool activeOnly = true,
  bool allowAdd = true,
  String? addButtonLabel,
  bool Function(Wallet wallet)? walletFilter,
  String? currencyCode,
  String? newWalletInitialCurrencyCode,
  bool lockNewWalletCurrency = false,
  bool groupByCurrency = false,
  String? referenceCurrencyCode,
  String? referenceFieldLabel,
  bool requireAlternative = false,
}) async {
  final normalizedCurrency = currencyCode?.trim().toUpperCase();
  final normalizedNewWalletCurrency = newWalletInitialCurrencyCode
      ?.trim()
      .toUpperCase();
  final normalizedReferenceCurrency = referenceCurrencyCode
      ?.trim()
      .toUpperCase();
  final result = await showAppBottomSheet<String>(
    context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppDim.rM)),
    ),
    builder: (_) => _WalletPickerSheet(
      title: title,
      selectedWalletId: selectedWalletId,
      excludeWalletId: excludeWalletId,
      activeOnly: activeOnly,
      allowAdd: allowAdd,
      addButtonLabel: addButtonLabel,
      walletFilter: walletFilter,
      currencyCode: normalizedCurrency,
      groupByCurrency: groupByCurrency,
      referenceCurrencyCode: normalizedReferenceCurrency,
      referenceFieldLabel: referenceFieldLabel,
      requireAlternative: requireAlternative,
    ),
  );
  if (result != _addWalletSentinel) return result;
  if (!context.mounted) return null;
  final newWalletCurrency = normalizedNewWalletCurrency ?? normalizedCurrency;
  return openNewWalletPage(
    context,
    lockedCurrencyCode: lockNewWalletCurrency ? newWalletCurrency : null,
    initialCurrencyCode: newWalletCurrency,
  );
}

class _WalletPickerSheet extends StatefulWidget {
  const _WalletPickerSheet({
    required this.title,
    this.selectedWalletId,
    this.excludeWalletId,
    required this.activeOnly,
    required this.allowAdd,
    this.addButtonLabel,
    this.walletFilter,
    this.currencyCode,
    this.groupByCurrency = false,
    this.referenceCurrencyCode,
    this.referenceFieldLabel,
    this.requireAlternative = false,
  });

  final String title;
  final String? selectedWalletId;
  final String? excludeWalletId;
  final bool activeOnly;
  final bool allowAdd;
  final String? addButtonLabel;
  final bool Function(Wallet wallet)? walletFilter;
  final String? currencyCode;
  final bool groupByCurrency;
  final String? referenceCurrencyCode;
  final String? referenceFieldLabel;
  final bool requireAlternative;

  @override
  State<_WalletPickerSheet> createState() => _WalletPickerSheetState();
}

class _WalletPickerSheetState extends State<_WalletPickerSheet> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final media = MediaQuery.of(context);
    final keyboardInset = media.viewInsets.bottom;
    final availableHeight =
        media.size.height - keyboardInset - media.viewPadding.top;
    final maxHeight = math.max(
      0.0,
      math.min(AppSize.hp(AppDim.pickerHeightPercent), availableHeight),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Padding(
            padding: EdgeInsets.only(bottom: AppDim.m),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(AppDim.m, 0, AppDim.m, AppDim.s),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      widget.title,
                      textAlign: TextAlign.start,
                      style: context.text.titleLarge?.copyWith(
                        fontWeight: AppTextStyle.weightBold,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppDim.m),
                  child: Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          key: const ValueKey('wallet-picker-search'),
                          controller: _searchController,
                          onChanged: (value) => setState(() => _query = value),
                          textInputAction: TextInputAction.search,
                          hintText: AppStrings.searchWalletsHint,
                          prefixIcon: Icons.search_rounded,
                          border: AppTextField.borderless,
                          focusedBorder: AppTextField.focusBorder(context),
                          suffixIcon: _query.isEmpty
                              ? null
                              : Icons.close_rounded,
                          onSuffixTap: _clearSearch,
                        ),
                      ),
                      if (widget.allowAdd) ...[
                        AppGap.hS,
                        AppFieldActionButton(
                          key: const ValueKey('wallet-picker-add-button'),
                          icon: Icons.add_rounded,
                          tooltip:
                              widget.addButtonLabel ?? AppStrings.addNewWallet,
                          onPressed: () =>
                              Navigator.of(context).pop(_addWalletSentinel),
                        ),
                      ],
                    ],
                  ),
                ),
                AppGap.vS,
                Flexible(
                  child: BlocBuilder<WalletCubit, WalletState>(
                    builder: (context, state) {
                      if (state is WalletLoading || state is WalletInitial) {
                        return Padding(
                          padding: AppInsets.allL,
                          child: const AppStateView(
                            type: AppStateViewType.loading,
                            centered: false,
                          ),
                        );
                      }
                      if (state is WalletError) {
                        return Padding(
                          padding: AppInsets.allL,
                          child: AppStateView(
                            type: AppStateViewType.error,
                            description: state.message,
                            descriptionStyle: context.text.bodyMedium?.copyWith(
                              color: c.error,
                            ),
                            descriptionTextAlign: TextAlign.start,
                            crossAxisAlignment: CrossAxisAlignment.start,
                          ),
                        );
                      }
                      final loaded = state as WalletLoaded;
                      final query = _query.trim().toLowerCase();
                      final wallets =
                          loaded.wallets.where((wallet) {
                            if (wallet.isDeleted) return false;
                            if (wallet.id == widget.excludeWalletId) {
                              return false;
                            }
                            if (widget.activeOnly && !wallet.isActive) {
                              return false;
                            }
                            if (widget.currencyCode != null &&
                                wallet.currencyCode != widget.currencyCode) {
                              return false;
                            }
                            if (widget.walletFilter != null &&
                                !widget.walletFilter!(wallet)) {
                              return false;
                            }
                            if (query.isNotEmpty &&
                                !wallet.name.toLowerCase().contains(query)) {
                              return false;
                            }
                            return true;
                          }).toList()..sort(
                            (a, b) => a.name.toLowerCase().compareTo(
                              b.name.toLowerCase(),
                            ),
                          );

                      final hasSelectedWallet = wallets.any(
                        (wallet) => wallet.id == widget.selectedWalletId,
                      );
                      final hasAlternative =
                          !widget.requireAlternative ||
                          wallets.any(
                            (wallet) => wallet.id != widget.selectedWalletId,
                          );
                      final noAlternatives =
                          widget.requireAlternative &&
                          hasSelectedWallet &&
                          !hasAlternative;
                      if (wallets.isEmpty) {
                        return ListView(
                          shrinkWrap: true,
                          clipBehavior: Clip.hardEdge,
                          padding: EdgeInsets.symmetric(horizontal: AppDim.m),
                          children: [
                            Padding(
                              padding: EdgeInsets.symmetric(vertical: AppDim.l),
                              child: AppStateView(
                                type: AppStateViewType.empty,
                                description: query.isNotEmpty
                                    ? AppStrings.noWalletsFound
                                    : AppStrings.noActiveWallets,
                              ),
                            ),
                          ],
                        );
                      }

                      Widget walletTile(Wallet wallet) => Padding(
                        padding: EdgeInsets.only(bottom: AppDim.s),
                        child: _WalletOptionTile(
                          wallet: wallet,
                          balance: loaded.balanceFor(wallet.id),
                          selected: wallet.id == widget.selectedWalletId,
                          onTap: () => Navigator.of(context).pop(wallet.id),
                        ),
                      );

                      final children = <Widget>[];
                      if (widget.groupByCurrency) {
                        final selectedWallet = widget.selectedWalletId == null
                            ? null
                            : loaded.walletById(widget.selectedWalletId!);
                        final priorityCurrencies = <String>{
                          if (selectedWallet != null)
                            selectedWallet.currencyCode,
                          if (widget.referenceCurrencyCode != null)
                            widget.referenceCurrencyCode!,
                        }.toList();
                        final byCurrency = <String, List<Wallet>>{};
                        for (final wallet in wallets) {
                          byCurrency
                              .putIfAbsent(wallet.currencyCode, () => [])
                              .add(wallet);
                        }
                        final currencyCodes = byCurrency.keys.toList()
                          ..sort((a, b) {
                            final ai = priorityCurrencies.indexOf(a);
                            final bi = priorityCurrencies.indexOf(b);
                            if (ai != -1 || bi != -1) {
                              if (ai == -1) return 1;
                              if (bi == -1) return -1;
                              return ai.compareTo(bi);
                            }
                            return a.compareTo(b);
                          });
                        for (final code in currencyCodes) {
                          final groupWallets = byCurrency[code]!
                            ..sort((a, b) {
                              final aSelected = a.id == widget.selectedWalletId;
                              final bSelected = b.id == widget.selectedWalletId;
                              if (aSelected != bSelected) {
                                return aSelected ? -1 : 1;
                              }
                              return a.name.toLowerCase().compareTo(
                                b.name.toLowerCase(),
                              );
                            });
                          final isReference =
                              widget.referenceCurrencyCode != null &&
                              code == widget.referenceCurrencyCode;
                          final hasReference =
                              widget.referenceCurrencyCode != null &&
                              widget.referenceFieldLabel != null;
                          children.add(
                            _CurrencySectionHeader(
                              key: ValueKey('wallet-picker-currency-$code'),
                              currencyCode: code,
                              hint: !hasReference
                                  ? null
                                  : isReference
                                  ? AppStrings.pickerMatchesWallet(
                                      widget.referenceFieldLabel!,
                                    )
                                  : AppStrings.pickerClearsWallet(
                                      widget.referenceFieldLabel!,
                                    ),
                              isWarning: hasReference && !isReference,
                            ),
                          );
                          for (final wallet in groupWallets) {
                            children.add(walletTile(wallet));
                          }
                        }
                      } else {
                        for (final wallet in wallets) {
                          children.add(walletTile(wallet));
                        }
                      }
                      if (noAlternatives) {
                        children.add(
                          Padding(
                            padding: EdgeInsets.symmetric(vertical: AppDim.m),
                            child: AppStateView(
                              type: AppStateViewType.empty,
                              description: AppStrings.noCompatibleAlternatives,
                              compact: true,
                            ),
                          ),
                        );
                      }

                      return ListView(
                        shrinkWrap: true,
                        clipBehavior: Clip.hardEdge,
                        padding: EdgeInsets.symmetric(horizontal: AppDim.m),
                        children: children,
                      );
                    },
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

class _CurrencySectionHeader extends StatelessWidget {
  const _CurrencySectionHeader({
    super.key,
    required this.currencyCode,
    this.hint,
    this.isWarning = false,
  });

  final String currencyCode;
  final String? hint;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.only(top: AppDim.s, bottom: AppDim.xs),
      child: Row(
        children: [
          AppSectionLabel(currencyCode),
          if (hint != null) ...[
            AppGap.hS,
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (isWarning) ...[
                    Icon(
                      Icons.swap_horiz_rounded,
                      size: AppDim.miniIconSize,
                      color: c.warning,
                    ),
                    SizedBox(width: AppDim.xxs),
                  ],
                  Flexible(
                    child: Text(
                      hint!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: context.text.labelSmall?.copyWith(
                        color: isWarning ? c.warning : c.textSecondary,
                        fontWeight: AppTextStyle.weightSemiBold,
                        height: AppTextStyle.lineHeightCompact,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WalletOptionTile extends StatelessWidget {
  const _WalletOptionTile({
    required this.wallet,
    required this.balance,
    required this.selected,
    required this.onTap,
  });

  final Wallet wallet;
  final WalletBalance? balance;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final titleStyle = context.text.bodyLarge?.copyWith(
      fontWeight: AppTextStyle.weightBold,
      height: AppTextStyle.lineHeightLabel,
    );
    final subtitleStyle = context.text.bodySmall?.copyWith(
      color: c.textSecondary,
      height: AppTextStyle.lineHeightLabel,
    );
    final contentHeight = walletBadgeSizeForSummary(titleStyle, subtitleStyle);

    return WalletCard(
      color: selected ? c.surface : c.surfaceVariant,
      border: Border.all(
        color: selected ? c.primaryText : c.border,
        width: selected ? AppDim.emphasisBorderWidth : AppDim.borderWidth,
      ),
      boxShadow: selected && !c.isDark
          ? [
              BoxShadow(
                color: c.primary.withValues(alpha: AppPalette.alphaTintDark),
                blurRadius: AppDim.m,
                offset: Offset(0, AppDim.xs),
              ),
            ]
          : const [],
      onTap: onTap,
      child: Padding(
        // Vertical padding is 75% of the horizontal padding.
        padding: EdgeInsets.symmetric(
          horizontal: AppDim.m,
          vertical: AppDim.spacing12,
        ),
        child: Row(
          children: [
            WalletIconBadge(wallet: wallet, size: contentHeight),
            AppGap.hS,
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          wallet.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: titleStyle,
                        ),
                      ),
                      if (!wallet.isActive) ...[
                        AppGap.hXS,
                        walletStatusChip(context, isActive: false),
                      ],
                    ],
                  ),
                  Text(
                    AppStrings.walletMeta(
                      wallet.type.label,
                      wallet.currencyCode,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: subtitleStyle,
                  ),
                ],
              ),
            ),
            AppGap.hS,
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (wallet.type.isLiability)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        AppStrings.outstanding,
                        style: AppTextStyle.captionLabel.copyWith(
                          color: c.warning,
                        ),
                      ),
                    ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      formatWalletAmount(wallet, balance?.balance ?? 0),
                      style: AppTextStyle.amountSmall,
                    ),
                  ),
                  if (wallet.type.isLiability)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        AppStrings.availableCreditAmount(
                          formatWalletAmount(
                            wallet,
                            balance?.availableCredit ?? 0,
                          ),
                        ),
                        style: AppTextStyle.xxs.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (selected) ...[
              AppGap.hS,
              Icon(
                Icons.check_circle_rounded,
                color: c.primaryText,
                size: AppDim.smallIconSize,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
