import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/widgets/app_dialog.dart';
import 'package:avenlo/core/widgets/app_snack_bar.dart';

import '../../data/models/wallet_history.dart';
import '../../data/models/wallet_model.dart';
import '../cubit/wallet_cubit.dart';
import '../cubit/wallet_state.dart';
import 'package:avenlo/features/wallets/presentation/constants/wallet_strings.dart';

enum WalletDeleteOutcome { cancelled, deleted, deactivated, failed }

String? walletStateError(WalletState state) =>
    state is WalletError ? state.message : null;

Future<bool> confirmAndSetWalletActive(
  BuildContext context,
  Wallet wallet, {
  required bool isActive,
}) async {
  final confirmed = await showAppConfirmDialog(
    context,
    title: isActive
        ? WalletStrings.activateWalletTitle(wallet.name)
        : WalletStrings.deactivateWalletTitle(wallet.name),
    message: isActive
        ? WalletStrings.activateWalletBody
        : WalletStrings.deactivateWalletBody,
    confirmLabel: isActive ? WalletStrings.activate : WalletStrings.deactivate,
    icon: isActive
        ? Icons.play_circle_outline_rounded
        : Icons.pause_circle_outline_rounded,
  );
  if (!confirmed || !context.mounted) return false;

  final cubit = context.read<WalletCubit>();
  final success = await cubit.setActive(wallet.id, isActive: isActive);
  if (!context.mounted) return success;
  if (success) {
    AppSnackBar.show(
      context,
      isActive
          ? WalletStrings.walletActivated(wallet.name)
          : WalletStrings.walletDeactivated(wallet.name),
    );
  } else {
    AppSnackBar.show(
      context,
      walletStateError(cubit.state) ?? WalletStrings.couldNotUpdateWalletStatus,
      isError: true,
    );
  }
  return success;
}

/// Confirms and toggles whether [wallet] is counted in the total balance.
Future<bool> setWalletIncludedInTotal(
  BuildContext context,
  Wallet wallet, {
  required bool includeInTotal,
}) async {
  final confirmed = await showAppConfirmDialog(
    context,
    title: includeInTotal
        ? WalletStrings.includeInTotalTitle(wallet.name)
        : WalletStrings.excludeFromTotalTitle(wallet.name),
    message: includeInTotal
        ? WalletStrings.includeInTotalBody
        : WalletStrings.excludeFromTotalBody,
    confirmLabel: includeInTotal
        ? WalletStrings.include
        : WalletStrings.exclude,
    icon: includeInTotal
        ? Icons.add_circle_outline_rounded
        : Icons.remove_circle_outline_rounded,
  );
  if (!confirmed || !context.mounted) return false;

  final cubit = context.read<WalletCubit>();
  final success = await cubit.setIncludeInTotal(
    wallet.id,
    includeInTotal: includeInTotal,
  );
  if (!context.mounted) return success;
  if (success) {
    AppSnackBar.show(
      context,
      includeInTotal
          ? WalletStrings.walletIncludedInTotal(wallet.name)
          : WalletStrings.walletExcludedFromTotal(wallet.name),
    );
  } else {
    AppSnackBar.show(
      context,
      walletStateError(cubit.state) ?? WalletStrings.couldNotUpdateInclusion,
      isError: true,
    );
  }
  return success;
}

Future<WalletDeleteOutcome> confirmAndDeleteWallet(
  BuildContext context,
  Wallet wallet,
) async {
  final cubit = context.read<WalletCubit>();
  WalletHistoryInfo history;
  try {
    history = await cubit.historyInfo(wallet.id);
  } catch (error) {
    if (!context.mounted) return WalletDeleteOutcome.failed;
    AppSnackBar.show(context, error.toString(), isError: true);
    return WalletDeleteOutcome.failed;
  }
  if (!context.mounted) return WalletDeleteOutcome.cancelled;

  if (history.hasAny) {
    final deactivate = await showAppDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final c = dialogContext.colors;
        return AppDialog(
          icon: Icons.lock_outline_rounded,
          iconColor: c.warning,
          iconBackground: c.warningBg,
          title: WalletStrings.cannotDeleteWallet,
          message:
              '${wallet.isActive ? WalletStrings.walletHasHistoryBody : WalletStrings.walletHasHistoryInactiveBody}\n\n'
              '${WalletStrings.linkedRecords(history.reason)}',
          actions: [
            AppDialogActions.negative(
              label: WalletStrings.notNow,
              onPressed: () => Navigator.of(dialogContext).pop(false),
            ),
            if (wallet.isActive)
              AppDialogActions.positive(
                label: WalletStrings.deactivate,
                onPressed: () => Navigator.of(dialogContext).pop(true),
              ),
          ],
        );
      },
    );
    if (deactivate != true || !context.mounted) {
      return WalletDeleteOutcome.cancelled;
    }
    final success = await cubit.setActive(wallet.id, isActive: false);
    if (!context.mounted) {
      return success
          ? WalletDeleteOutcome.deactivated
          : WalletDeleteOutcome.failed;
    }
    AppSnackBar.show(
      context,
      success
          ? WalletStrings.walletDeactivated(wallet.name)
          : (walletStateError(cubit.state) ??
                WalletStrings.couldNotDeactivateWallet),
      isError: !success,
    );
    return success
        ? WalletDeleteOutcome.deactivated
        : WalletDeleteOutcome.failed;
  }

  final confirmed = await showAppConfirmDialog(
    context,
    title: WalletStrings.deleteWalletTitle,
    message: WalletStrings.deleteWalletBody(wallet.name),
    confirmLabel: AppStrings.delete,
    destructive: true,
  );
  if (!confirmed || !context.mounted) {
    return WalletDeleteOutcome.cancelled;
  }

  final success = await cubit.delete(wallet.id);
  if (!context.mounted) {
    return success ? WalletDeleteOutcome.deleted : WalletDeleteOutcome.failed;
  }
  if (success) {
    AppSnackBar.show(context, WalletStrings.walletDeleted(wallet.name));
    return WalletDeleteOutcome.deleted;
  }
  AppSnackBar.show(
    context,
    walletStateError(cubit.state) ?? WalletStrings.couldNotDeleteWallet,
    isError: true,
  );
  return WalletDeleteOutcome.failed;
}
