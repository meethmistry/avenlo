import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../constants/app_insets.dart';
import '../extensions/context_ext.dart';

/// App-wide snackbar helper so feedback looks the same everywhere.
abstract class AppSnackBar {
  static void show(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final c = context.colors;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: c.surfaceElevated,
          elevation: AppDim.snackBarElevation,
          content: Row(
            children: [
              Icon(
                isError
                    ? Icons.error_outline_rounded
                    : Icons.check_circle_outline_rounded,
                size: AppDim.smallIconSize,
                color: isError ? c.iconError : c.success,
              ),
              AppGap.hS,
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }
}
