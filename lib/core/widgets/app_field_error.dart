import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../constants/app_insets.dart';
import '../extensions/context_ext.dart';
import '../theme/app_text_style.dart';

/// Consistent inline validation message used by every form field.
class AppFieldError extends StatelessWidget {
  const AppFieldError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.only(top: AppDim.xxs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: AppDim.xxs),
            child: Icon(
              Icons.error_outline_rounded,
              size: AppDim.miniIconSize,
              color: c.iconError,
            ),
          ),
          AppGap.hXS,
          Expanded(
            child: Text(
              message,
              style: AppTextStyle.fieldError.copyWith(color: c.error),
            ),
          ),
        ],
      ),
    );
  }
}

/// Form-level error banner for submit failures and general validation issues.
class AppFormError extends StatelessWidget {
  const AppFormError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: AppDim.s + AppDim.xxs,
        vertical: AppDim.s,
      ),
      decoration: BoxDecoration(
        color: c.errorBg,
        borderRadius: BorderRadius.circular(AppDim.rM),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: AppDim.smallIconSize,
            color: c.iconError,
          ),
          AppGap.hS,
          Expanded(
            child: Text(
              message,
              style: AppTextStyle.formError.copyWith(color: c.error),
            ),
          ),
        ],
      ),
    );
  }
}
