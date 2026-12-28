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
        ? AppStrings.activateWalletTitle(wallet.name)
        : AppStrings.deactivateWalletTitle(wallet.name),
    message: isActive
        ? AppStrings.activateWalletBody
        : AppStrings.deactivateWalletBody,
    confirmLabel: isActive ? AppStrings.activate : AppStrings.deactivate,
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
          ? AppStrings.walletActivated(wallet.name)
          : AppStrings.walletDeactivated(wallet.name),
    );
  } else {
    AppSnackBar.show(
      context,
      walletStateError(cubit.state) ?? AppStrings.couldNotUpdateWalletStatus,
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
        ? AppStrings.includeInTotalTitle(wallet.name)
        : AppStrings.excludeFromTotalTitle(wallet.name),
    message: includeInTotal
        ? AppStrings.includeInTotalBody
        : AppStrings.excludeFromTotalBody,
    confirmLabel: includeInTotal ? AppStrings.include : AppStrings.exclude,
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
          ? AppStrings.walletIncludedInTotal(wallet.name)
          : AppStrings.walletExcludedFromTotal(wallet.name),
    );
  } else {
    AppSnackBar.show(
      context,
      walletStateError(cubit.state) ?? AppStrings.couldNotUpdateInclusion,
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
          title: AppStrings.cannotDeleteWallet,
          message:
              '${wallet.isActive ? AppStrings.walletHasHistoryBody : AppStrings.walletHasHistoryInactiveBody}\n\n'
              '${AppStrings.linkedRecords(history.reason)}',
          actions: [
            AppDialogActions.negative(
              label: AppStrings.notNow,
              onPressed: () => Navigator.of(dialogContext).pop(false),
            ),
            if (wallet.isActive)
              AppDialogActions.positive(
                label: AppStrings.deactivate,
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
          ? AppStrings.walletDeactivated(wallet.name)
          : (walletStateError(cubit.state) ??
                AppStrings.couldNotDeactivateWallet),
      isError: !success,
    );
    return success
        ? WalletDeleteOutcome.deactivated
        : WalletDeleteOutcome.failed;
  }

  final confirmed = await showAppConfirmDialog(
    context,
    title: AppStrings.deleteWalletTitle,
    message: AppStrings.deleteWalletBody(wallet.name),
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
    AppSnackBar.show(context, AppStrings.walletDeleted(wallet.name));
    return WalletDeleteOutcome.deleted;
  }
  AppSnackBar.show(
    context,
    walletStateError(cubit.state) ?? AppStrings.couldNotDeleteWallet,
    isError: true,
  );
  return WalletDeleteOutcome.failed;
}
