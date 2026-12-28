import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import '../../data/models/wallet_model.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';

class WalletIconPreview extends StatelessWidget {
  const WalletIconPreview({
    super.key,
    required this.icon,
    required this.type,
    required this.color,
  });

  final String? icon;
  final WalletType type;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: AppDim.mediumButtonHeight,
      height: AppDim.mediumButtonHeight,
      decoration: BoxDecoration(
        color: c.tint(color),
        borderRadius: BorderRadius.circular(AppDim.rL),
      ),
      child: Icon(
        icon == null ? type.icon : (walletIconOptions[icon] ?? type.icon),
        color: color,
        size: AppDim.mediumIconSize,
      ),
    );
  }
}
