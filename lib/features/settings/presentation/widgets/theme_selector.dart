import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_colors.dart';
import 'package:avenlo/core/utils/app_size.dart';
import 'package:avenlo/shared/appearance/cubit/theme_cubit.dart';

/// System / Light / Dark with a mini screen preview for each choice.
class ThemeSelector extends StatelessWidget {
  const ThemeSelector({super.key});

  static const _options = [
    (ThemeMode.system, AppStrings.themeSystem),
    (ThemeMode.light, AppStrings.themeLight),
    (ThemeMode.dark, AppStrings.themeDark),
  ];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeMode>(
      builder: (context, current) => Row(
        children: [
          for (var i = 0; i < _options.length; i++) ...[
            if (i > 0) AppGap.hS,
            Expanded(
              child: _ThemeCard(
                mode: _options[i].$1,
                label: _options[i].$2,
                selected: current == _options[i].$1,
                onTap: () {
                  HapticFeedback.selectionClick();
                  context.read<ThemeCubit>().setTheme(_options[i].$1);
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.mode,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final ThemeMode mode;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Semantics(
      button: true,
      selected: selected,
      label: AppStrings.themeSemantics(label),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: EdgeInsets.all(AppDim.s),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(AppDim.rM),
            border: Border.all(
              color: selected ? c.primary : c.border,
              width: selected ? 2 : 0,
            ),
          ),
          child: Column(
            children: [
              SizedBox(
                height: AppSize.h(84),
                child: _Preview(mode: mode),
              ),
              AppGap.vS,
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: AppDim.iconS,
                    color: selected ? c.textPrimary : c.textDisabled,
                  ),
                  SizedBox(width: AppDim.xs + 2),
                  Text(
                    label,
                    style: context.text.bodyMedium?.copyWith(
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? c.textPrimary : c.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fixed light / dark colors (independent of the current theme) so the
/// preview always shows what that option looks like.
class _Preview extends StatelessWidget {
  const _Preview({required this.mode});

  final ThemeMode mode;

  static const _light = _MiniScreen(
    background: AppColors.lightBackground,
    foreground: AppColors.lightPrimary,
    border: AppColors.lightBorder,
  );
  static const _dark = _MiniScreen(
    background: AppColors.darkBackground,
    foreground: AppColors.darkPrimary,
    border: AppColors.darkBorder,
  );

  @override
  Widget build(BuildContext context) {
    switch (mode) {
      case ThemeMode.light:
        return _light;
      case ThemeMode.dark:
        return _dark;
      case ThemeMode.system:
        // Left half light, right half dark.
        return LayoutBuilder(
          builder: (context, box) => Stack(
            children: [
              _light,
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: box.maxWidth / 2,
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.centerRight,
                    minWidth: box.maxWidth,
                    maxWidth: box.maxWidth,
                    child: _dark,
                  ),
                ),
              ),
            ],
          ),
        );
    }
  }
}

class _MiniScreen extends StatelessWidget {
  const _MiniScreen({
    required this.background,
    required this.foreground,
    required this.border,
  });

  final Color background;
  final Color foreground;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppDim.s),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppDim.rM),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: foreground,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              // Fixed width: a Row gives unbounded width, so a
              // FractionallySizedBox here would crash the layout.
              Container(
                width: 28,
                height: 4,
                decoration: BoxDecoration(
                  color: foreground.withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Container(
            height: AppSize.h(22),
            decoration: BoxDecoration(
              color: foreground,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 7),
          _line(0.9, 4),
          const SizedBox(height: 5),
          _line(0.6, 4),
        ],
      ),
    );
  }

  Widget _line(double factor, double height) => FractionallySizedBox(
        widthFactor: factor,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: foreground.withValues(alpha: 0.28),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      );
}
