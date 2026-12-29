import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../constants/app_insets.dart';
import '../constants/app_strings.dart';
import '../extensions/context_ext.dart';
import '../theme/app_text_style.dart';
import '../utils/app_size.dart';
import 'app_button.dart';
import 'app_card.dart';
import 'app_icon_badge.dart';

/// Shared centered overlay panel for list filter sheets.
///
/// Renders the title, close action, scrollable filter groups and the shared
/// Reset / Apply footer. Callers provide the filter chip groups and own the
/// filter state.
class AppFilterSheet extends StatelessWidget {
  const AppFilterSheet({
    super.key,
    required this.title,
    required this.closeButtonKey,
    required this.resetButtonKey,
    required this.applyButtonKey,
    required this.resetLabel,
    required this.onClose,
    required this.onReset,
    required this.onApply,
    required this.groups,
  });

  final String title;
  final Key closeButtonKey;
  final Key resetButtonKey;
  final Key applyButtonKey;
  final String resetLabel;
  final VoidCallback onClose;
  final VoidCallback onReset;
  final VoidCallback onApply;
  final List<Widget> groups;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return SizedBox(
      width: AppSize.wp(AppDim.overlayWidthPercent),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: AppSize.hp(AppDim.sheetHeightPercent),
        ),
        child: AppCard(
          boxShadow: AppCard.floatingShadow(context),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: c.transparent,
            child: Padding(
              padding: AppInsets.allM,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: context.text.titleLarge?.copyWith(
                            fontWeight: AppTextStyle.weightBold,
                          ),
                        ),
                      ),
                      AppIconBadge(
                        key: closeButtonKey,
                        icon: Icons.close_rounded,
                        size: AppDim.smallIconButtonSize,
                        iconSize: AppDim.mediumIconSize,
                        circle: true,
                        tooltip: AppStrings.close,
                        onTap: onClose,
                      ),
                    ],
                  ),
                  AppGap.vXS,
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < groups.length; i++) ...[
                            if (i > 0) AppGap.vM,
                            groups[i],
                          ],
                        ],
                      ),
                    ),
                  ),
                  AppGap.vM,
                  Row(
                    children: [
                      Expanded(
                        child: AppButton.outlined(
                          key: resetButtonKey,
                          label: resetLabel,
                          variant: AppButtonVariant.secondary,
                          onPressed: onReset,
                        ),
                      ),
                      AppGap.hS,
                      Expanded(
                        child: AppButton.filled(
                          key: applyButtonKey,
                          label: AppStrings.apply,
                          onPressed: onApply,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
