import 'package:flutter/material.dart';

import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/widgets/app_dialog.dart';
import 'package:avenlo/core/widgets/app_snack_bar.dart';

import '../../data/models/category_model.dart';
import '../constants/category_strings.dart';
import '../cubit/category_cubit.dart';
import '../cubit/category_state.dart';

enum CategoryDeleteOutcome { cancelled, deleted, failed }

String? categoryStateError(CategoryState state) =>
    state is CategoryError ? state.message : null;

Future<bool> confirmAndSetCategoryActive(
  BuildContext context,
  Category category, {
  required CategoryCubit cubit,
  required bool isActive,
  bool hasChildren = false,
}) async {
  final title = isActive
      ? CategoryStrings.activateCategoryTitle(category.name)
      : CategoryStrings.deactivateCategoryTitle(category.name);
  final confirmed = await showAppConfirmDialog(
    context,
    title: title,
    message: isActive ? CategoryStrings.activateCategoryBody : null,
    content: !isActive && hasChildren
        ? Builder(
            builder: (dialogContext) {
              final c = dialogContext.colors;
              final style = dialogContext.text.bodyMedium?.copyWith(
                color: c.textSecondary,
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(CategoryStrings.deactivateCategoryBody, style: style),
                  const SizedBox(height: 8),
                  Text(
                    CategoryStrings.deactivateCategoryParentBody,
                    style: style,
                  ),
                ],
              );
            },
          )
        : null,
    confirmLabel: isActive
        ? CategoryStrings.activate
        : CategoryStrings.deactivate,
    icon: isActive
        ? Icons.play_circle_outline_rounded
        : Icons.pause_circle_outline_rounded,
  );
  if (!confirmed || !context.mounted) return false;

  final success = await cubit.setActive(category.id, isActive: isActive);
  if (success) {
    if (context.mounted) {
      AppSnackBar.show(
        context,
        isActive
            ? CategoryStrings.categoryActivated(category.name)
            : CategoryStrings.categoryDeactivated(category.name),
      );
    }
    return true;
  }

  final message =
      categoryStateError(cubit.state) ??
      CategoryStrings.couldNotUpdateCategoryStatus;
  if (context.mounted) {
    AppSnackBar.show(context, message, isError: true);
  }
  await cubit.refresh();
  return false;
}

Future<CategoryDeleteOutcome> confirmAndDeleteCategory(
  BuildContext context,
  Category category, {
  required CategoryCubit cubit,
}) async {
  final confirmed = await showAppConfirmDialog(
    context,
    title: CategoryStrings.deleteCategoryTitle(category.name),
    message: CategoryStrings.deleteCategoryBody,
    confirmLabel: AppStrings.delete,
    destructive: true,
  );
  if (!confirmed || !context.mounted) {
    return CategoryDeleteOutcome.cancelled;
  }

  final success = await cubit.delete(category.id);
  if (success) {
    if (context.mounted) {
      AppSnackBar.show(context, CategoryStrings.categoryDeleted(category.name));
    }
    return CategoryDeleteOutcome.deleted;
  }

  final message =
      categoryStateError(cubit.state) ?? CategoryStrings.couldNotDeleteCategory;
  if (context.mounted) {
    AppSnackBar.show(context, message, isError: true);
  }
  await cubit.refresh();
  return CategoryDeleteOutcome.failed;
}
