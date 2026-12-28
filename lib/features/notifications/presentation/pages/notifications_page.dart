import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/widgets/placeholder_page.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) => const PlaceholderPage(
    title: AppStrings.notifications,
    icon: Icons.notifications_none_rounded,
  );
}
