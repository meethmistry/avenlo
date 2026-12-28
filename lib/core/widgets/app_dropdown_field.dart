import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../constants/app_insets.dart';
import '../extensions/context_ext.dart';
import '../utils/app_focus.dart';
import 'app_card.dart';
import 'app_field_shell.dart';
import 'package:avenlo/core/theme/app_text_style.dart';

/// Reusable outlined dropdown field with the same medium height and error
/// treatment as [AppTextField].
///
/// The options menu is rendered in the root overlay aligned to the full field
/// width, using the shared card radius and floating shadow.
class AppDropdownField<T> extends StatefulWidget {
  const AppDropdownField({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    this.onChanged,
    this.hintText,
    this.helperText,
    this.errorText,
    this.enabled = true,
    this.isExpanded = true,
    this.isItemEnabled,
    this.contentPadding,
  });

  final String label;
  final T? value;

  /// Ordered value -> label pairs rendered in the dropdown menu.
  final Map<T, String> items;

  final ValueChanged<T?>? onChanged;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final bool enabled;
  final bool isExpanded;
  final bool Function(T value)? isItemEnabled;
  final EdgeInsetsGeometry? contentPadding;

  @override
  State<AppDropdownField<T>> createState() => _AppDropdownFieldState<T>();
}

class _AppDropdownFieldState<T> extends State<AppDropdownField<T>> {
  final _fieldKey = GlobalKey();
  final _tapRegionGroup = Object();
  OverlayEntry? _menuEntry;

  bool get _isOpen => _menuEntry != null;

  @override
  void dispose() {
    _removeMenu();
    super.dispose();
  }

  void _removeMenu({bool dismissFocus = false}) {
    _menuEntry?.remove();
    _menuEntry = null;
    if (dismissFocus) AppFocus.dismiss();
  }

  void _toggleMenu() {
    if (_isOpen) {
      _removeMenu();
    } else {
      _openMenu();
    }
  }

  void _openMenu() {
    AppFocus.dismiss();
    final fieldBox = _fieldKey.currentContext?.findRenderObject() as RenderBox?;
    final overlay = Overlay.of(context, rootOverlay: true);
    final overlayBox = overlay.context.findRenderObject() as RenderBox?;
    if (fieldBox == null || !fieldBox.hasSize || overlayBox == null) return;

    final fieldRect =
        fieldBox.localToGlobal(Offset.zero, ancestor: overlayBox) &
        fieldBox.size;
    final media = MediaQuery.of(context);
    final overlaySize = overlayBox.size;
    final gap = AppDim.xs;
    final availableBelow =
        overlaySize.height -
        fieldRect.bottom -
        gap -
        media.padding.bottom -
        AppDim.s;
    final availableAbove = fieldRect.top - gap - media.padding.top - AppDim.s;
    final showBelow = availableBelow >= availableAbove;
    final available = showBelow ? availableBelow : availableAbove;
    final menuHeight = math.max(
      AppDim.mediumButtonHeight,
      math.min(available, AppDim.dialogMaxHeight),
    );

    _menuEntry = OverlayEntry(
      builder: (overlayContext) => _DropdownMenuOverlay<T>(
        anchorRect: fieldRect,
        overlayHeight: overlaySize.height,
        showBelow: showBelow,
        maxHeight: menuHeight,
        tapRegionGroup: _tapRegionGroup,
        items: widget.items,
        value: widget.value,
        isItemEnabled: widget.isItemEnabled,
        onDismiss: () => _removeMenu(dismissFocus: true),
        onSelected: (value) {
          _removeMenu();
          AppFocus.dismiss();
          widget.onChanged?.call(value);
        },
      ),
    );
    overlay.insert(_menuEntry!);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final active = widget.enabled && widget.onChanged != null;
    final selectedLabel = widget.value == null
        ? null
        : widget.items[widget.value];
    final displayText = selectedLabel ?? widget.hintText;
    final hasValue = selectedLabel != null;

    return TapRegion(
      groupId: _tapRegionGroup,
      child: AppFieldShell(
        key: _fieldKey,
        label: widget.label,
        helperText: widget.helperText,
        errorText: widget.errorText,
        enabled: widget.enabled,
        contentPadding: widget.contentPadding,
        onTap: widget.onChanged == null ? null : _toggleMenu,
        trailing: Icon(
          Icons.expand_more_rounded,
          size: AppDim.smallIconSize,
          color: active ? c.iconSecondary : c.iconDisabled,
        ),
        child: Text(
          displayText ?? '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.text.bodyMedium?.copyWith(
            color: !active
                ? c.textDisabled
                : hasValue
                ? c.textPrimary
                : c.textDisabled,
            fontWeight: AppTextStyle.weightMedium,
          ),
        ),
      ),
    );
  }
}

class _DropdownMenuOverlay<T> extends StatelessWidget {
  const _DropdownMenuOverlay({
    required this.anchorRect,
    required this.overlayHeight,
    required this.showBelow,
    required this.maxHeight,
    required this.tapRegionGroup,
    required this.items,
    required this.value,
    required this.isItemEnabled,
    required this.onDismiss,
    required this.onSelected,
  });

  final Rect anchorRect;
  final double overlayHeight;
  final bool showBelow;
  final double maxHeight;
  final Object tapRegionGroup;
  final Map<T, String> items;
  final T? value;
  final bool Function(T value)? isItemEnabled;
  final VoidCallback onDismiss;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final gap = AppDim.xs;
    final entries = items.entries.toList(growable: false);

    // Only cover the menu itself so the page underneath can still scroll.
    // Taps outside the anchor + menu group dismiss the menu and clear focus.
    return Positioned(
      left: anchorRect.left,
      width: anchorRect.width,
      top: showBelow ? anchorRect.bottom + gap : null,
      bottom: showBelow ? null : overlayHeight - anchorRect.top + gap,
      child: TapRegion(
        groupId: tapRegionGroup,
        onTapOutside: (_) => onDismiss(),
        child: AppCard(
          color: c.surfaceElevated,
          boxShadow: AppCard.floatingShadow(context),
          clipBehavior: Clip.antiAlias,
          child: Material(
            type: MaterialType.transparency,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight),
              child: SingleChildScrollView(
                padding: AppInsets.allXS,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final entry in entries)
                      _DropdownMenuOption<T>(
                        label: entry.value,
                        selected: entry.key == value,
                        enabled: isItemEnabled?.call(entry.key) ?? true,
                        onTap: () => onSelected(entry.key),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DropdownMenuOption<T> extends StatelessWidget {
  const _DropdownMenuOption({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = !enabled
        ? c.textDisabled
        : selected
        ? c.onPrimaryContainer
        : c.textPrimary;
    final background = selected
        ? enabled
              ? c.primaryContainer
              : c.surfaceVariant
        : c.transparent;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: AppDim.xxs),
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(AppDim.rM),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppDim.m,
              vertical: AppDim.s,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodyMedium?.copyWith(
                      color: fg,
                      fontWeight: selected
                          ? AppTextStyle.weightSemiBold
                          : AppTextStyle.weightMedium,
                    ),
                  ),
                ),
                if (selected) ...[
                  AppGap.hS,
                  Icon(
                    Icons.check_rounded,
                    color: enabled ? c.iconOnPrimaryContainer : c.iconDisabled,
                    size: AppDim.smallIconSize,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
