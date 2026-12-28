import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/features/settings/presentation/widgets/settings_tile.dart';

/// Rounded card that stacks tiles with dividers. Uses Material so the tile
/// ripples are visible.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppCard(
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: c.transparent,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                Divider(
                  height: AppDim.borderWidth,
                  thickness: AppDim.borderWidth,
                  color: c.divider,
                  indent:
                      SettingsTile.horizontalPadding +
                      SettingsTile.badgeSize +
                      SettingsTile.contentGap,
                  endIndent: SettingsTile.horizontalPadding,
                ),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}
