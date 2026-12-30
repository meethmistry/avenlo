import 'package:flutter/widgets.dart';

import 'package:avenlo/features/transactions/presentation/widgets/transaction_details_dialog.dart';
import 'package:avenlo/features/transfers/presentation/widgets/transfer_details_dialog.dart';

import 'wallet_activity.dart';

/// Opens the activity details dialog for [activity] using [accent].
Future<void> openActivityDetailsDialog(
  BuildContext context, {
  required WalletActivity activity,
  required Color accent,
}) {
  return activity.type.isTransfer
      ? showTransferDetailsDialog(
          context,
          transferId: activity.id,
          accent: accent,
        )
      : showTransactionDetailsDialog(
          context,
          transactionId: activity.id,
          accent: accent,
        );
}
