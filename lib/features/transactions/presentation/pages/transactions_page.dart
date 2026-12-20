import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/widgets/placeholder_page.dart';

class TransactionsPage extends StatelessWidget {
  const TransactionsPage({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderPage(
        title: AppStrings.transactions,
        icon: Icons.receipt_long_outlined,
      );
}
