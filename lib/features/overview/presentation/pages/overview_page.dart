import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:avenlo/app/router/app_routes.dart';
import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/widgets/placeholder_page.dart';
import 'package:avenlo/shared/currency/cubit/currency_cubit.dart';
import 'package:avenlo/shared/currency/model/currency_model.dart';
import 'package:avenlo/shared/currency/widgets/currency_picker_dialog.dart';

/// Overview (Home) tab. Makes sure a currency is selected before the rest of
/// the app can be used.
class OverviewPage extends StatefulWidget {
  const OverviewPage({super.key});

  @override
  State<OverviewPage> createState() => _OverviewPageState();
}

class _OverviewPageState extends State<OverviewPage> {
  bool _currencyDialogOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ensureCurrencySelected();
    });
  }

  /// Opens a non-dismissible currency picker when no currency is stored yet.
  Future<void> _ensureCurrencySelected() async {
    if (_currencyDialogOpen || !mounted) return;
    if (context.read<CurrencyCubit>().state != null) return;

    _currencyDialogOpen = true;
    try {
      await showCurrencyDialog(context, mandatory: true);
    } finally {
      _currencyDialogOpen = false;
    }

    if (!mounted) return;
    if (context.read<CurrencyCubit>().state == null) {
      await _ensureCurrencySelected();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<CurrencyCubit, Currency?>(
      listenWhen: (_, current) => current == null,
      listener: (_, _) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _ensureCurrencySelected();
        });
      },
      child: PlaceholderPage(
        title: AppStrings.appName.toUpperCase(),
        icon: Icons.dashboard_outlined,
        actions: [
          IconButton(
            tooltip: AppStrings.settings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(AppRoutes.settings),
          ),
          SizedBox(width: AppDim.xs),
        ],
      ),
    );
  }
}
