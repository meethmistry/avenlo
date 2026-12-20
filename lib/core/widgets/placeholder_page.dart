import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../constants/app_insets.dart';
import '../constants/app_strings.dart';
import '../extensions/context_ext.dart';

/// Temporary body for tabs that are not built yet. Delete when real pages exist.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({
    super.key,
    required this.title,
    required this.icon,
    this.actions,
  });

  final String title;
  final IconData icon;

  /// Optional AppBar actions (e.g. the settings button on Overview).
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: AppDim.iconL * 1.5, color: c.textDisabled),
            AppGap.vM,
            Text(AppStrings.comingSoon(title), style: context.text.bodySmall),
          ],
        ),
      ),
    );
  }
}
