import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_colors.dart';
import 'package:avenlo/core/theme/app_palette.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/utils/app_size.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/core/widgets/app_icon_badge.dart';

import 'expandable_detail_text.dart';

/// Label/value pair displayed inside [ActivityDetailsDialog].
@immutable
class ActivityDetailRow {
  const ActivityDetailRow({required this.label, required this.value});

  final String label;
  final String value;
}

/// Shared modal dialog shell for transaction and transfer details.
///
/// The [accent] colors the header and description/note boxes. Callers pick it
/// from the context the activity was opened from: semantic colors from the
/// global transactions tab, the wallet color from a wallet, or the category
/// color from a category.
class ActivityDetailsDialog extends StatefulWidget {
  const ActivityDetailsDialog({
    super.key,
    required this.typeLabel,
    required this.title,
    required this.amount,
    required this.icon,
    required this.accent,
    required this.details,
    required this.editLabel,
    required this.deleteLabel,
    required this.onEdit,
    required this.onDelete,
    this.description,
    this.note,
    this.isDeleting = false,
    this.descriptionToggleKey,
    this.noteToggleKey,
  });

  final String typeLabel;
  final String title;
  final String amount;
  final IconData icon;
  final Color accent;
  final List<ActivityDetailRow> details;
  final String editLabel;
  final String deleteLabel;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final String? description;
  final String? note;
  final bool isDeleting;
  final Key? descriptionToggleKey;
  final Key? noteToggleKey;

  @override
  State<ActivityDetailsDialog> createState() => _ActivityDetailsDialogState();
}

class _ActivityDetailsDialogState extends State<ActivityDetailsDialog> {
  bool _descriptionExpanded = false;
  bool _noteExpanded = false;

  @override
  void didUpdateWidget(covariant ActivityDetailsDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.description != widget.description) {
      _descriptionExpanded = false;
    }
    if (oldWidget.note != widget.note) {
      _noteExpanded = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final description = widget.description?.trim() ?? '';
    final note = widget.note?.trim() ?? '';

    return Dialog(
      insetPadding: AppInsets.dialog,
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
          maxWidth: AppDim.maxContentWidth,
          maxHeight: AppSize.hp(AppDim.dialogHeightPercent),
        ),
        child: AppCard(
          color: c.surfaceElevated,
          borderRadiusGeometry: BorderRadius.circular(AppDim.rM),
          boxShadow: AppCard.floatingShadow(context),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: c.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _DetailsHeader(
                  typeLabel: widget.typeLabel,
                  title: widget.title,
                  amount: widget.amount,
                  icon: widget.icon,
                  accent: widget.accent,
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      AppDim.m,
                      AppDim.m,
                      AppDim.m,
                      AppDim.s,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < widget.details.length; i++) ...[
                          if (i > 0) SizedBox(height: AppDim.spacing12),
                          _ResponsiveDetailRow(row: widget.details[i]),
                        ],
                        if (description.isNotEmpty) ...[
                          AppGap.vM,
                          _ExpandableSection(
                            label: AppStrings.description,
                            text: description,
                            accent: widget.accent,
                            expanded: _descriptionExpanded,
                            toggleKey: widget.descriptionToggleKey,
                            onToggle: () => setState(
                              () =>
                                  _descriptionExpanded = !_descriptionExpanded,
                            ),
                          ),
                        ],
                        if (note.isNotEmpty) ...[
                          AppGap.vM,
                          _ExpandableSection(
                            label: AppStrings.notes,
                            text: note,
                            accent: widget.accent,
                            expanded: _noteExpanded,
                            toggleKey: widget.noteToggleKey,
                            onToggle: () =>
                                setState(() => _noteExpanded = !_noteExpanded),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                _DetailsActions(
                  editLabel: widget.editLabel,
                  deleteLabel: widget.deleteLabel,
                  onEdit: widget.onEdit,
                  onDelete: widget.onDelete,
                  isDeleting: widget.isDeleting,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailsHeader extends StatelessWidget {
  const _DetailsHeader({
    required this.typeLabel,
    required this.title,
    required this.amount,
    required this.icon,
    required this.accent,
  });

  final String typeLabel;
  final String title;
  final String amount;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final white = c.onGradient;
    final muted = white.withValues(alpha: AppPalette.alphaOnGradientMuted);
    final gradientEnd = Color.lerp(
      accent,
      AppColors.black,
      AppPalette.alphaGradientShade,
    )!;

    return Container(
      key: const ValueKey('activity-details-header'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [accent, gradientEnd],
        ),
      ),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            top: -AppDim.walletHeaderCircleSize / 2,
            right: -AppDim.walletHeaderCircleSize / 2,
            child: IgnorePointer(
              child: Container(
                width: AppDim.walletHeaderCircleSize,
                height: AppDim.walletHeaderCircleSize,
                decoration: BoxDecoration(
                  color: white.withValues(
                    alpha: AppPalette.alphaWalletHeaderCircle,
                  ),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          Padding(
            padding: AppInsets.allM,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppIconBadge(
                      icon: icon,
                      color: white,
                      background: white.withValues(
                        alpha: AppPalette.alphaWalletHeaderTile,
                      ),
                      size: AppDim.extraLargeBadgeSize,
                      iconSize: AppDim.compactIconSize,
                      borderRadius: AppDim.rM,
                    ),
                    AppGap.hS,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            typeLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyle.xxs.copyWith(
                              color: muted,
                              fontWeight: AppTextStyle.weightSemiBold,
                              height: AppTextStyle.lineHeightCompact,
                            ),
                          ),
                          AppGap.vXXS,
                          Text(
                            title,
                            key: const ValueKey('activity-details-title'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyle.s.copyWith(
                              color: white,
                              fontWeight: AppTextStyle.weightBold,
                              height: AppTextStyle.lineHeightSnug,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppGap.hXS,
                    AppIconBadge(
                      key: const ValueKey('activity-details-close'),
                      icon: Icons.close_rounded,
                      color: white,
                      background: white.withValues(
                        alpha: AppPalette.alphaWalletHeaderTile,
                      ),
                      size: AppDim.smallIconButtonSize,
                      iconSize: AppDim.mediumIconSize,
                      circle: true,
                      tooltip: AppStrings.close,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                AppGap.vM,
                Text(
                  amount,
                  key: const ValueKey('activity-details-amount'),
                  softWrap: true,
                  style: AppTextStyle.xxl.copyWith(color: white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResponsiveDetailRow extends StatelessWidget {
  const _ResponsiveDetailRow({required this.row});

  final ActivityDetailRow row;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final labelStyle = context.text.bodySmall?.copyWith(
      color: c.textSecondary,
      height: AppTextStyle.lineHeightBase,
    );
    final valueStyle = AppTextStyle.bodyStrong.copyWith(
      color: c.textPrimary,
      height: AppTextStyle.lineHeightBase,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final stack =
            constraints.maxWidth < 300 ||
            MediaQuery.textScalerOf(context).scale(1) >
                AppDim.largeTextScaleThreshold;
        if (stack) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(row.label, style: labelStyle),
              AppGap.vXXS,
              Text(row.value, style: valueStyle),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: AppDim.labelColumnWidth,
              child: Text(row.label, style: labelStyle),
            ),
            AppGap.hS,
            Expanded(child: Text(row.value, style: valueStyle)),
          ],
        );
      },
    );
  }
}

class _ExpandableSection extends StatelessWidget {
  const _ExpandableSection({
    required this.label,
    required this.text,
    required this.accent,
    required this.expanded,
    required this.onToggle,
    this.toggleKey,
  });

  final String label;
  final String text;
  final Color accent;
  final bool expanded;
  final VoidCallback onToggle;
  final Key? toggleKey;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: EdgeInsets.all(AppDim.spacing12),
      decoration: BoxDecoration(
        color: c.tint(accent),
        borderRadius: BorderRadius.circular(AppDim.rM),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyle.captionLabel.copyWith(
              color: c.textSecondary,
              letterSpacing: 0,
            ),
          ),
          AppGap.vXS,
          ExpandableDetailText(
            text: text,
            expanded: expanded,
            onToggle: onToggle,
            toggleKey: toggleKey,
          ),
        ],
      ),
    );
  }
}

class _DetailsActions extends StatelessWidget {
  const _DetailsActions({
    required this.editLabel,
    required this.deleteLabel,
    required this.onEdit,
    required this.onDelete,
    required this.isDeleting,
  });

  final String editLabel;
  final String deleteLabel;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool isDeleting;

  @override
  Widget build(BuildContext context) {
    final editButton = AppButton.outlined(
      label: editLabel,
      icon: Icons.edit_outlined,
      variant: AppButtonVariant.primary,
      radius: AppDim.rM,
      onPressed: isDeleting ? null : onEdit,
    );
    final deleteButton = AppButton.outlined(
      label: deleteLabel,
      icon: Icons.delete_outline_rounded,
      destructive: true,
      variant: AppButtonVariant.destructive,
      radius: AppDim.rM,
      isLoading: isDeleting,
      onPressed: isDeleting ? null : onDelete,
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(AppDim.m, AppDim.s, AppDim.m, AppDim.m),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stack =
              constraints.maxWidth < 300 ||
              MediaQuery.textScalerOf(context).scale(1) >
                  AppDim.largeTextScaleThreshold;
          if (stack) {
            return Column(children: [editButton, AppGap.vS, deleteButton]);
          }
          return Row(
            children: [
              Expanded(child: editButton),
              AppGap.hS,
              Expanded(child: deleteButton),
            ],
          );
        },
      ),
    );
  }
}
