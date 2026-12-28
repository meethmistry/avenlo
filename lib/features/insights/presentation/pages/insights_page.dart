import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/widgets/placeholder_page.dart';

class InsightsPage extends StatelessWidget {
  const InsightsPage({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderPage(
    title: AppStrings.analytics,
    icon: Icons.analytics_outlined,
    appBarIcon: Icons.analytics_rounded,
  );
}
