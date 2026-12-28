import 'package:flutter/material.dart';

import 'app_field_shell.dart';

/// Tappable form field used for pickers (date, wallet, currency, etc.) so
/// selectors share the same height, border, helper and error treatment.
class AppSelectField extends StatelessWidget {
  const AppSelectField({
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
  Widget build(BuildContext context) {
    return AppFieldShell(
      label: label,
      helperText: helperText,
      helperStyle: helperStyle,
      errorText: errorText,
      enabled: enabled,
      contentPadding: contentPadding,
      fillColor: fillColor,
      onTap: onTap,
      trailing: trailing,
      child: child,
    );
  }
}
