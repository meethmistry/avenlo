import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../constants/app_insets.dart';
import '../constants/app_strings.dart';
import '../extensions/context_ext.dart';
import 'app_button.dart';

enum AppStateViewType { loading, empty, error, notFound }

/// Shared loading / empty / error / not-found state content.
///
/// Renders the inner centered column (or loading indicator); pages keep their
/// own outer [Center], [Padding] and [AppCard] wrappers where needed so each
/// screen keeps its existing spacing and layout.
class AppStateView extends StatelessWidget {
  const AppStateView({
    super.key,
    required this.type,
    this.icon,
    this.iconSize,
    this.iconColor,
    this.title,
    this.titleStyle,
    this.description,
    this.descriptionStyle,
    this.descriptionTextAlign = TextAlign.center,
    this.onRetry,
    this.retryLabel = AppStrings.retry,
    this.retrySize = AppButtonSize.medium,
    this.actions = const [],
    this.compact = false,
    this.actionSpacing,
    this.centered = true,
    this.crossAxisAlignment = CrossAxisAlignment.center,
  });

  final AppStateViewType type;
  final IconData? icon;
  final double? iconSize;
  final Color? iconColor;
  final String? title;
  final TextStyle? titleStyle;
  final String? description;
  final TextStyle? descriptionStyle;
  final TextAlign? descriptionTextAlign;

  /// Optional retry callback. Adds an outlined retry button when provided.
  final VoidCallback? onRetry;
  final String retryLabel;
  final AppButtonSize retrySize;

  /// Optional custom action widgets rendered below the state text.
  final List<Widget> actions;

  /// Compact states use tighter spacing and are suitable for sheets/dialogs.
  final bool compact;

  /// Optional override for the gap before the actions.
  final double? actionSpacing;

  /// Centers the loading indicator (ignored by non-loading states).
  final bool centered;

  /// Horizontal alignment of the state column's children.
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    if (type == AppStateViewType.loading) {
      const indicator = CircularProgressIndicator();
      return centered ? Center(child: indicator) : indicator;
    }

    final resolvedIcon = icon == null
        ? null
        : Icon(
            icon,
            size: iconSize ?? AppDim.largeIconSize,
            color:
                iconColor ??
                (type == AppStateViewType.error ? c.iconError : c.iconDisabled),
          );

    final resolvedTitle = title == null
        ? null
        : Text(
            title!,
            textAlign: TextAlign.center,
            style: titleStyle ?? context.text.titleMedium,
          );

    final resolvedDescription = description == null
        ? null
        : Text(
            description!,
            textAlign: descriptionTextAlign,
            style:
                descriptionStyle ??
                context.text.bodyMedium?.copyWith(color: c.textSecondary),
          );

    final resolvedActions = <Widget>[
      ...actions,
      if (onRetry != null)
        AppButton.outlined(
          label: retryLabel,
          fullWidth: false,
          size: retrySize,
          onPressed: onRetry,
        ),
    ];

    final iconGap = compact ? AppGap.vS : AppGap.vM;
    final resolvedActionGap = actionSpacing == null
        ? (compact ? AppGap.vS : AppGap.vM)
        : SizedBox(height: actionSpacing!);

    final children = <Widget>[
      ?resolvedIcon,
      if (resolvedIcon != null &&
          (resolvedTitle != null || resolvedDescription != null))
        iconGap,
      ?resolvedTitle,
      if (resolvedTitle != null && resolvedDescription != null) AppGap.vXS,
      ?resolvedDescription,
      if (resolvedActions.isNotEmpty &&
          (resolvedIcon != null ||
              resolvedTitle != null ||
              resolvedDescription != null))
        resolvedActionGap,
      for (var i = 0; i < resolvedActions.length; i++) ...[
        if (i > 0) AppGap.vS,
        resolvedActions[i],
      ],
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: crossAxisAlignment,
      children: children,
    );
  }
}
