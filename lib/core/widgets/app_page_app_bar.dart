import 'package:flutter/material.dart';

import '../constants/app_dimensions.dart';
import '../constants/app_insets.dart';
import '../extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';

/// Shared top app bar for the main tab pages (Transactions, Analytics, Wallet).
///
/// Matches the Overview logo style with a compact tinted icon badge, a single
/// bold page title and optional actions on the trailing edge.
class AppPageAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AppPageAppBar({
    super.key,
    this.title,
    required this.icon,
    this.actions = const <Widget>[],
  });

  final String? title;
  final IconData icon;
  final List<Widget> actions;

  @override
  Size get preferredSize => Size.fromHeight(AppDim.appBarHeight);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final badge = Container(
      width: AppDim.mediumBadgeSize,
      height: AppDim.mediumBadgeSize,
      decoration: BoxDecoration(
        color: c.primaryContainer,
        borderRadius: BorderRadius.circular(AppDim.rS),
      ),
      child: Icon(icon, color: c.iconBrand, size: AppDim.smallIconSize),
    );
    final pageTitle = title;
    return AppBar(
      automaticallyImplyLeading: false,
      toolbarHeight: AppDim.appBarHeight,
      titleSpacing: AppDim.m,
      title: pageTitle == null
          ? badge
          : Row(
              children: [
                badge,
                AppGap.hS,
                Expanded(
                  child: MediaQuery.withClampedTextScaling(
                    minScaleFactor: AppDim.textScaleMin,
                    maxScaleFactor: AppDim.textScaleMax,
                    child: Text(
                      pageTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleLarge?.copyWith(
                        fontWeight: AppTextStyle.weightBold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
      actions: [
        ...actions,
        if (actions.isNotEmpty) SizedBox(width: AppDim.m),
      ],
    );
  }
}
