import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_palette.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_card.dart';
import 'package:avenlo/shared/appearance/cubit/theme_cubit.dart';
import 'package:avenlo/features/settings/presentation/constants/settings_strings.dart';

/// System / Light / Dark with a mini screen preview for each choice.
class ThemeSelector extends StatelessWidget {
  const ThemeSelector({super.key});

  static const _options = [
    (ThemeMode.system, SettingsStrings.themeSystem),
    (ThemeMode.light, SettingsStrings.themeLight),
    (ThemeMode.dark, SettingsStrings.themeDark),
  ];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeMode>(
      builder: (context, current) => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < _options.length; i++) ...[
              if (i > 0) AppGap.hS,
              Expanded(
                child: _ThemeCard(
                  key: ValueKey('theme-option-${_options[i].$1.name}'),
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
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    super.key,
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
    final foreground = selected ? c.onPrimaryContainer : c.textPrimary;

    return Semantics(
      button: true,
      selected: selected,
      label: SettingsStrings.themeSemantics(label),
      child: AppCard(
        onTap: onTap,
        color: selected ? c.primaryContainer : null,
        padding: AppInsets.allS,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: AppDim.previewHeight,
              child: _Preview(mode: mode),
            ),
            AppGap.vS,
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: AppInsets.topXXS,
                  child: Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: AppDim.smallIconSize,
                    color: selected ? c.iconBrand : c.iconDisabled,
                  ),
                ),
                AppGap.hXS,
                Flexible(
                  child: Text(
                    label,
                    softWrap: true,
                    style: AppTextStyle.xs.copyWith(
                      fontWeight: selected
                          ? AppTextStyle.weightBold
                          : AppTextStyle.weightMedium,
                      color: foreground,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Fixed light / dark palettes (independent of the current theme) so the
/// preview always shows what that option looks like, using the same tokens as
/// the real app.
class _Preview extends StatelessWidget {
  const _Preview({required this.mode});

  final ThemeMode mode;

  static const _light = _MiniScreen(palette: AppPalette.light);
  static const _dark = _MiniScreen(palette: AppPalette.dark);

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
                width: box.maxWidth * AppDim.previewSplitRatio,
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
  const _MiniScreen({required this.palette});

  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppInsets.allS,
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(AppDim.rM),
        border: Border.all(color: palette.border, width: AppDim.borderWidth),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: AppDim.s,
                height: AppDim.s,
                decoration: BoxDecoration(
                  color: palette.primary,
                  shape: BoxShape.circle,
                ),
              ),
              AppGap.hXS,
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: AppDim.previewLineWidth,
                    height: AppDim.xs,
                    decoration: BoxDecoration(
                      color: palette.textSecondary.withValues(
                        alpha: AppPalette.alphaPreviewMuted,
                      ),
                      borderRadius: BorderRadius.circular(AppDim.xxs),
                    ),
                  ),
                ),
              ),
              Container(
                width: AppDim.xs,
                height: AppDim.xs,
                decoration: BoxDecoration(
                  color: palette.primaryContainer,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          AppGap.vXS,
          Container(
            height: AppDim.previewHeaderHeight,
            padding: AppInsets.hXS,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [palette.gradientStart, palette.gradientEnd],
              ),
              borderRadius: BorderRadius.circular(AppDim.rS),
            ),
            child: Row(
              children: [
                Container(
                  width: AppDim.previewLineWidth,
                  height: AppDim.xxs,
                  decoration: BoxDecoration(
                    color: palette.onGradient.withValues(
                      alpha: AppPalette.alphaPreviewStrong,
                    ),
                    borderRadius: BorderRadius.circular(AppDim.xxs),
                  ),
                ),
                const Spacer(),
                Container(
                  width: AppDim.xs,
                  height: AppDim.xs,
                  decoration: BoxDecoration(
                    color: palette.onGradient.withValues(
                      alpha: AppPalette.alphaDisabledSubtle,
                    ),
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),
          AppGap.vXS,
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _MiniTile(
                    surface: palette.surface,
                    border: palette.border,
                    accent: palette.primaryContainer,
                    line: palette.textSecondary,
                  ),
                ),
                AppGap.hXS,
                Expanded(
                  child: _MiniTile(
                    surface: palette.surface,
                    border: palette.border,
                    accent: palette.primary,
                    line: palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniTile extends StatelessWidget {
  const _MiniTile({
    required this.surface,
    required this.border,
    required this.accent,
    required this.line,
  });

  final Color surface;
  final Color border;
  final Color accent;
  final Color line;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppInsets.allXS,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(AppDim.rS),
        border: Border.all(color: border, width: AppDim.borderWidth),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: AppDim.s,
            height: AppDim.s,
            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
          ),
          AppGap.vXXS,
          FractionallySizedBox(
            widthFactor: AppDim.previewLineWidthFactor,
            child: Container(
              height: AppDim.xxs,
              decoration: BoxDecoration(
                color: line.withValues(alpha: AppPalette.alphaPreviewLine),
                borderRadius: BorderRadius.circular(AppDim.xxs),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
