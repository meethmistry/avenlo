import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../constants/app_insets.dart';
import '../constants/app_strings.dart';
import '../extensions/context_ext.dart';
import '../theme/app_palette.dart';
import '../utils/app_size.dart';
import 'app_button.dart';
import 'app_card.dart';
import 'app_icon_badge.dart';
import 'package:avenlo/core/theme/app_text_style.dart';

/// Shared button builders for dialog actions.
///
/// Dialog hierarchy is consistent across the app: positive actions are filled
/// (primary or destructive) while negative/dismiss actions are outlined using
/// the same secondary outline style as the filter overlay Reset button.
abstract final class AppDialogActions {
  static Widget negative({
    Key? key,
    required String label,
    VoidCallback? onPressed,
  }) {
    return AppButton.outlined(
      key: key,
      label: label,
      variant: AppButtonVariant.secondary,
      radius: AppDim.rM,
      onPressed: onPressed,
    );
  }

  static Widget positive({
    Key? key,
    required String label,
    VoidCallback? onPressed,
    bool destructive = false,
  }) {
    return AppButton.filled(
      key: key,
      label: label,
      destructive: destructive,
      radius: AppDim.rM,
      onPressed: onPressed,
    );
  }
}

/// Opens a dialog using the app's shared barrier / safe-area behavior.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  bool useSafeArea = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    useSafeArea: useSafeArea,
    barrierColor: context.colors.shadow.withValues(
      alpha: AppPalette.alphaBarrier,
    ),
    builder: builder,
  );
}

/// Standard confirmation dialog with a cancel action and a primary/destructive
/// action. Returns true only when the user confirms.
Future<bool> showAppConfirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  Widget? content,
  IconData? icon,
  Color? iconColor,
  Color? iconBackground,
  required String confirmLabel,
  String cancelLabel = AppStrings.cancel,
  bool destructive = false,
  bool barrierDismissible = true,
  bool showCloseButton = false,
  double? maxHeight,
}) async {
  final result = await showAppDialog<bool>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (dialogContext) {
      final c = dialogContext.colors;
      return AppDialog(
        icon:
            icon ??
            (destructive
                ? Icons.delete_outline_rounded
                : Icons.info_outline_rounded),
        iconColor: iconColor ?? (destructive ? c.iconError : c.iconBrand),
        iconBackground:
            iconBackground ?? (destructive ? c.errorBg : c.primaryContainer),
        title: title,
        message: message,
        content: content,
        showCloseButton: showCloseButton,
        maxHeight: maxHeight,
        actions: [
          AppDialogActions.negative(
            label: cancelLabel,
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          AppDialogActions.positive(
            label: confirmLabel,
            destructive: destructive,
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      );
    },
  );
  return result ?? false;
}

/// Fully customized app dialog shell. Supports simple title/message alerts as
/// well as fully custom content (e.g. currency picker) and action buttons.
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    this.title,
    this.subtitle,
    this.message,
    this.content,
    this.icon,
    this.iconColor,
    this.iconBackground,
    this.actions = const [],
    this.showCloseButton = false,
    this.onClose,
    this.contentPadding,
    this.maxWidth,
    this.maxHeight,
    this.height,
    this.insetPadding,
  });

  final String? title;
  final String? subtitle;
  final String? message;
  final Widget? content;
  final IconData? icon;
  final Color? iconColor;
  final Color? iconBackground;
  final List<Widget> actions;
  final bool showCloseButton;
  final VoidCallback? onClose;
  final EdgeInsetsGeometry? contentPadding;
  final double? maxWidth;
  final double? maxHeight;

  /// Fixed content height. When null the dialog shrink-wraps its content.
  final double? height;
  final EdgeInsets? insetPadding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final resolvedMaxHeight =
        maxHeight ?? AppSize.hp(AppDim.dialogHeightPercent);
    final hasHeader =
        icon != null || title != null || subtitle != null || showCloseButton;

    Widget? body;
    if (content != null) {
      body = Padding(
        padding:
            contentPadding ??
            EdgeInsets.fromLTRB(AppDim.l, AppDim.m, AppDim.l, 0),
        child: content,
      );
    } else if (message != null && message!.trim().isNotEmpty) {
      body = Padding(
        padding:
            contentPadding ??
            EdgeInsets.fromLTRB(AppDim.l, AppDim.s, AppDim.l, 0),
        child: SingleChildScrollView(
          child: Text(
            message!,
            style: context.text.bodyMedium?.copyWith(color: c.textSecondary),
          ),
        ),
      );
    }

    final dialogColumn = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasHeader)
          Padding(
            padding: EdgeInsets.fromLTRB(AppDim.m, AppDim.m, AppDim.m, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  AppIconBadge(
                    icon: icon!,
                    color: iconColor ?? c.iconBrand,
                    background: iconBackground ?? c.surfaceVariant,
                    size: AppDim.xxl,
                    iconSize: AppDim.smallIconSize,
                    circle: true,
                  ),
                  AppGap.hM,
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (title != null)
                        Text(
                          title!,
                          style: context.text.titleLarge?.copyWith(
                            fontWeight: AppTextStyle.weightBold,
                          ),
                        ),
                      if (subtitle != null) ...[
                        if (title != null) AppGap.vXXS,
                        Text(
                          subtitle!,
                          style: context.text.bodySmall?.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (showCloseButton) ...[
                  AppGap.hXS,
                  AppIconBadge(
                    icon: Icons.close_rounded,
                    size: AppDim.smallIconButtonSize,
                    iconSize: AppDim.mediumIconSize,
                    circle: true,
                    tooltip: AppStrings.close,
                    onTap: onClose ?? () => Navigator.of(context).pop(),
                  ),
                ],
              ],
            ),
          ),
        if (body != null) Flexible(fit: FlexFit.loose, child: body),
        if (actions.isNotEmpty)
          Padding(
            padding: AppInsets.allM,
            child: Row(
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) AppGap.hS,
                  Expanded(child: actions[i]),
                ],
              ],
            ),
          ),
      ],
    );

    return Dialog(
      insetPadding: insetPadding ?? AppInsets.dialog,
      backgroundColor: c.transparent,
      surfaceTintColor: c.transparent,
      shadowColor: c.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDim.rM),
        side: BorderSide.none,
      ),
      clipBehavior: Clip.none,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth ?? AppDim.maxContentWidth,
          maxHeight: resolvedMaxHeight,
        ),
        child: AppCard(
          color: c.surfaceElevated,
          boxShadow: AppCard.floatingShadow(context),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: c.transparent,
            child: height != null
                ? SizedBox(height: height, child: dialogColumn)
                : dialogColumn,
          ),
        ),
      ),
    );
  }
}
