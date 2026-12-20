import 'package:flutter/material.dart';

import '../../../core/extensions/context_ext.dart';

/// Circular currency symbol badge used in the picker preview and list rows.
class CurrencySymbolChip extends StatelessWidget {
  const CurrencySymbolChip({
    super.key,
    required this.symbol,
    required this.selected,
    this.size = 36,
  });

  final String symbol;
  final bool selected;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.2),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: selected ? c.primary : c.surface,
        shape: BoxShape.circle,
        border: selected ? null : Border.all(color: c.border),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          symbol,
          style: context.text.bodyMedium?.copyWith(
            color: selected ? c.onPrimary : c.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
