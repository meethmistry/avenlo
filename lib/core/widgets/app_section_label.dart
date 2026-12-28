import 'package:flutter/material.dart';

import '../extensions/context_ext.dart';
import '../theme/app_text_style.dart';

/// Uppercase section heading using the shared section label typography.
class AppSectionLabel extends StatelessWidget {
  const AppSectionLabel(this.label, {super.key, this.style});

  final String label;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Text(
      label.toUpperCase(),
      style:
          style ?? AppTextStyle.sectionLabel.copyWith(color: c.textSecondary),
    );
  }
}
