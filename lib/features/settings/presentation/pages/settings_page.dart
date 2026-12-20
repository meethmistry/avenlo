import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/features/settings/presentation/widgets/settings_group.dart';
import 'package:avenlo/features/settings/presentation/widgets/settings_section.dart';
import 'package:avenlo/features/settings/presentation/widgets/settings_tile.dart';
import 'package:avenlo/features/settings/presentation/widgets/theme_selector.dart';
import 'package:avenlo/shared/currency/cubit/currency_cubit.dart';
import 'package:avenlo/shared/currency/model/currency_model.dart';
import 'package:avenlo/shared/currency/widgets/currency_picker_dialog.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.settings)),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppDim.m,
          AppDim.s,
          AppDim.m,
          AppDim.l + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          const SettingsSection(
            title: AppStrings.appearance,
            child: ThemeSelector(),
          ),
          AppGap.vL,

          SettingsSection(
            title: AppStrings.general,
            child: SettingsGroup(
              children: [
                BlocBuilder<CurrencyCubit, Currency?>(
                  builder: (context, currency) {
                    final selected = currency ?? Currency.usd;
                    return SettingsTile(
                      icon: Icons.payments_outlined,
                      title: AppStrings.currency,
                      subtitle: '${selected.code}  ${selected.name}',
                      trailing: Text(
                        '${selected.code}  ${selected.symbol}',
                        style: context.text.bodySmall?.copyWith(
                          color: c.textSecondary,
                          fontWeight: FontWeight.w600,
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
