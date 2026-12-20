import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/extensions/context_ext.dart';

/// Small uppercase label + content.
class SettingsSection extends StatelessWidget {
  const SettingsSection({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: AppDim.xs),
          child: Text(
            title.toUpperCase(),
            style: context.text.labelSmall?.copyWith(letterSpacing: 0.8),
          ),
        ),
        AppGap.vS,
        child,
      ],
    );
  }
}
