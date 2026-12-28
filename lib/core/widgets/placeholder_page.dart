import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../constants/app_insets.dart';
import '../constants/app_strings.dart';
import '../extensions/context_ext.dart';
import 'app_page_app_bar.dart';

/// Temporary body for tabs that are not built yet. Delete when real pages exist.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({
    super.key,
    required this.title,
    required this.icon,
    this.actions,
    this.appBarIcon,
  });

  final String title;
  final IconData icon;

  /// Optional AppBar actions (e.g. the settings button on Overview).
  final List<Widget>? actions;

  /// When set, uses the shared tab app bar with this badge icon.
  final IconData? appBarIcon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: appBarIcon == null
          ? AppBar(title: Text(title), actions: actions)
          : AppPageAppBar(
              title: title,
              icon: appBarIcon!,
              actions: actions ?? const <Widget>[],
            ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: AppDim.extraLargeIconSize, color: c.iconDisabled),
            AppGap.vM,
            Text(AppStrings.comingSoon(title), style: context.text.bodySmall),
          ],
        ),
      ),
    );
  }
}
