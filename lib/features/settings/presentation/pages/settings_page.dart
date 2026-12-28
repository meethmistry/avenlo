import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/features/settings/presentation/widgets/settings_group.dart';
import 'package:avenlo/features/settings/presentation/widgets/settings_section.dart';
import 'package:avenlo/features/settings/presentation/widgets/settings_tile.dart';
import 'package:avenlo/features/settings/presentation/widgets/theme_selector.dart';
import 'package:avenlo/shared/currency/cubit/currency_cubit.dart';
import 'package:avenlo/shared/currency/model/currency_model.dart';
import 'package:avenlo/shared/currency/widgets/currency_picker_dialog.dart';
import 'package:avenlo/features/settings/presentation/constants/settings_strings.dart';
import 'package:avenlo/shared/currency/constants/currency_strings.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.settings)),
      body: ListView(
        clipBehavior: Clip.none,
        padding: AppInsets.page(context, top: AppDim.m),
        children: [
          const SettingsSection(
            title: SettingsStrings.appearance,
            icon: Icons.palette_outlined,
            child: ThemeSelector(),
          ),
          AppGap.vL,

          SettingsSection(
            title: SettingsStrings.general,
            icon: Icons.tune_rounded,
            child: SettingsGroup(
              children: [
                BlocBuilder<CurrencyCubit, Currency?>(
                  builder: (context, currency) {
                    final selected = currency ?? Currency.usd;
                    return SettingsTile(
                      icon: Icons.payments_outlined,
                      title: AppStrings.currency,
                      subtitle: CurrencyStrings.currencySubtitle(
                        selected.code,
                        selected.name,
                      ),
                      trailing: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppDim.s,
                          vertical: AppDim.xxs,
                        ),
                        decoration: BoxDecoration(
                          color: c.primaryContainer,
                          borderRadius: BorderRadius.circular(AppDim.rS),
                        ),
                        child: Text(
                          CurrencyStrings.currencyTrailing(
                            selected.code,
                            selected.symbol,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyle.fieldLabel.copyWith(
                            color: c.onPrimaryContainer,
                          ),
                        ),
                      ),
                      onTap: () => showCurrencyDialog(
                        context,
                        mandatory: currency == null,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
