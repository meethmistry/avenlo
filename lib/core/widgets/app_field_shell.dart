import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../constants/app_insets.dart';
import '../utils/app_focus.dart';
import 'app_field_error.dart';

/// Shared visual shell for tappable form fields.
///
/// Owns the tappable container, themed field decoration, helper/error
/// presentation, enabled appearance and optional trailing slot used by
/// `AppDropdownField` and `AppSelectField`.
class AppFieldShell extends StatefulWidget {
  const AppFieldShell({
    super.key,
    required this.label,
    required this.child,
    this.onTap,
    this.trailing,
    this.helperText,
    this.helperStyle,
    this.errorText,
    this.enabled = true,
    this.contentPadding,
    this.fillColor,
  });

  final String label;
  final Widget child;
  final VoidCallback? onTap;
  final Widget? trailing;
  final String? helperText;
  final TextStyle? helperStyle;
  final String? errorText;
  final bool enabled;
  final EdgeInsetsGeometry? contentPadding;
  final Color? fillColor;

  @override
  State<AppFieldShell> createState() => _AppFieldShellState();
}

class _AppFieldShellState extends State<AppFieldShell> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled && widget.onTap != null;

    return InkWell(
      onTap: active
          ? () {
              AppFocus.dismiss();
              widget.onTap!();
            }
          : null,
      onFocusChange: (focused) {
        if (focused != _focused) setState(() => _focused = focused);
      },
      canRequestFocus: active,
      borderRadius: BorderRadius.circular(AppDim.rM),
      child: InputDecorator(
        isFocused: _focused && active,
        decoration: InputDecoration(
          labelText: widget.label,
          helperText: widget.errorText == null ? widget.helperText : null,
          helperStyle: widget.helperStyle,
          error: widget.errorText == null
              ? null
              : AppFieldError(widget.errorText!),
          enabled: active,
          fillColor: widget.fillColor,
          contentPadding: widget.contentPadding,
        ),
        child: Row(
          children: [
            Expanded(child: widget.child),
            if (widget.trailing != null) ...[AppGap.hS, widget.trailing!],
          ],
        ),
      ),
    );
  }
}
