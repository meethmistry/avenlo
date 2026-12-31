import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/core/widgets/app_dialog.dart';
import 'package:avenlo/core/widgets/app_field_error.dart';
import 'package:avenlo/core/widgets/app_pickers.dart';
import 'package:avenlo/core/widgets/app_section_label.dart';
import 'package:avenlo/core/widgets/app_text_field.dart';
import 'package:avenlo/features/wallets/presentation/widgets/selectable_color.dart';
import 'package:avenlo/features/wallets/presentation/widgets/selectable_icon.dart';
import 'package:avenlo/shared/finance/category_visuals.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';

import '../../data/models/category_model.dart';
import '../../data/repositories/category_repository.dart';
import '../constants/category_strings.dart';
import '../cubit/category_cubit.dart';
import '../cubit/category_state.dart';
import 'category_dialogs.dart';

/// Opens the compact category dialog.
///
/// Without [parent], this creates/edits a main category and shows the optional
/// description field. With [parent], this creates/edits a subcategory under
/// that locked parent and hides the description field.
///
/// Returns the saved category id, or null when cancelled/failed.
Future<String?> showCategoryFormDialog(
  BuildContext context, {
  required CategoryType type,
  Category? category,
  Category? parent,
}) {
  final repository = context.read<CategoryRepository>();
  return showAppDialog<String>(
    context: context,
    builder: (_) => CategoryFormDialog(
      type: type,
      category: category,
      parent: parent,
      repository: repository,
    ),
  );
}

class CategoryFormDialog extends StatefulWidget {
  const CategoryFormDialog({
    super.key,
    required this.type,
    required this.repository,
    this.category,
    this.parent,
  });

  final CategoryType type;
  final CategoryRepository repository;
  final Category? category;
  final Category? parent;

  @override
  State<CategoryFormDialog> createState() => _CategoryFormDialogState();
}

class _CategoryFormDialogState extends State<CategoryFormDialog> {
  late final CategoryCubit _cubit;
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();

  String? _icon;
  String? _color;
  bool _saving = false;
  String? _nameError;
  String? _descriptionError;
  String? _generalError;

  Category? get _existing => widget.category;
  bool get _isEditing => _existing != null;
  bool get _isSubcategory => widget.parent != null;
  CategoryType get _type =>
      widget.parent?.type ?? _existing?.type ?? widget.type;

  String get _title {
    if (_isSubcategory) {
      return _isEditing
          ? CategoryStrings.editSubcategory
          : CategoryStrings.addSubcategory;
    }
    final isIncome = _type == CategoryType.income;
    if (_isEditing) {
      return isIncome
          ? CategoryStrings.editIncomeCategory
          : CategoryStrings.editExpenseCategory;
    }
    return isIncome
        ? CategoryStrings.addIncomeCategory
        : CategoryStrings.addExpenseCategory;
  }

  @override
  void initState() {
    super.initState();
    _cubit = CategoryCubit(widget.repository);
    final existing = widget.category;
    if (existing != null) {
      _nameController.text = existing.name;
      _icon = existing.icon;
      _color = existing.color;
      if (!_isSubcategory) {
        _descriptionController.text = existing.description ?? '';
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _cubit.close();
    super.dispose();
  }

  Color _effectiveColor(BuildContext context) {
    final c = context.colors;
    final key = _color ?? categoryDefaultColorKey(_type);
    return themedWalletColor(key, isDark: c.isDark) ??
        parseWalletColor(key) ??
        c.primary;
  }

  IconData get _effectiveIcon =>
      categoryIconForKey(_icon) ?? Icons.category_outlined;

  Future<void> _pickIcon() async {
    final selected = await showAppBottomSheet<String>(
      context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDim.rM)),
      ),
      builder: (sheetContext) {
        final c = sheetContext.colors;
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: AppInsets.sheetContent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  CategoryStrings.selectIcon,
                  style: sheetContext.text.titleLarge?.copyWith(
                    fontWeight: AppTextStyle.weightBold,
                  ),
                ),
                AppGap.vM,
                Wrap(
                  spacing: AppDim.s,
                  runSpacing: AppDim.s,
                  children: [
                    SelectableIcon(
                      key: const ValueKey('category-icon-default'),
                      icon: Icons.auto_awesome_outlined,
                      label: CategoryStrings.defaultOption,
                      selected: _icon == null,
                      onTap: () => Navigator.of(sheetContext).pop(''),
                    ),
                    for (final entry in categoryIconOptions.entries)
                      SelectableIcon(
                        key: ValueKey('category-icon-${entry.key}'),
                        icon: entry.value,
                        selected: _icon == entry.key,
                        onTap: () => Navigator.of(sheetContext).pop(entry.key),
                      ),
                  ],
                ),
                AppGap.vS,
                Text(
                  CategoryStrings.defaultCategoryIconHelp,
                  style: sheetContext.text.bodySmall?.copyWith(
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (selected == null || !mounted) return;
    setState(() => _icon = selected.isEmpty ? null : selected);
  }

  Future<void> _pickColor() async {
    final hexOptions = <String>[...colorHexOptions];
    final savedColor = parseWalletColor(_color);
    if (savedColor != null &&
        !hexOptions.any((hex) => sameWalletColor(hex, _color))) {
      hexOptions.insert(0, colorToWalletHex(savedColor));
    }

    final selected = await showAppBottomSheet<String>(
      context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDim.rM)),
      ),
      builder: (sheetContext) {
        final isDark = sheetContext.colors.isDark;
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: AppInsets.sheetContent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  CategoryStrings.selectColor,
                  style: sheetContext.text.titleLarge?.copyWith(
                    fontWeight: AppTextStyle.weightBold,
                  ),
                ),
                AppGap.vM,
                Wrap(
                  spacing: AppDim.s,
                  runSpacing: AppDim.s,
                  children: [
                    SelectableColor(
                      key: const ValueKey('category-color-default'),
                      color: null,
                      selected: _color == null,
                      onTap: () => Navigator.of(sheetContext).pop(''),
                    ),
                    for (final hex in hexOptions)
                      SelectableColor(
                        key: ValueKey('category-color-$hex'),
                        color: themedWalletColor(hex, isDark: isDark),
                        selected: sameWalletColor(_color, hex),
                        onTap: () => Navigator.of(sheetContext).pop(hex),
                      ),
                  ],
                ),
                AppGap.vM,
              ],
            ),
          ),
        );
      },
    );
    if (selected == null || !mounted) return;
    setState(() => _color = selected.isEmpty ? null : selected);
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _nameController.text.trim();
    final description = _isSubcategory
        ? ''
        : _descriptionController.text.trim();
    String? nameError;
    String? descriptionError;

    if (name.isEmpty) {
      nameError = CategoryStrings.nameRequired;
    } else if (name.length > Category.maxNameLength) {
      nameError = CategoryStrings.nameTooLong;
    }
    if (!_isSubcategory && description.length > Category.maxDescriptionLength) {
      descriptionError = CategoryStrings.descriptionTooLong;
    }
    if (nameError != null || descriptionError != null) {
      setState(() {
        _nameError = nameError;
        _descriptionError = descriptionError;
        _generalError = null;
      });
      return;
    }

    setState(() {
      _saving = true;
      _nameError = null;
      _descriptionError = null;
      _generalError = null;
    });

    final existing = _existing;
    final parent = widget.parent;
    final resolvedDescription = _isSubcategory || description.isEmpty
        ? null
        : description;
    final category = existing == null
        ? Category(
            name: name,
            type: parent?.type ?? _type,
            icon: _icon,
            color: _color,
            description: resolvedDescription,
            parentId: parent?.id,
          )
        : existing.copyWith(
            name: name,
            icon: _icon,
            color: _color,
            description: resolvedDescription,
            parentId: parent?.id ?? existing.parentId,
          );
    final success = existing == null
        ? await _cubit.create(category)
        : await _cubit.update(category);
    if (!mounted) return;
    if (success) {
      Navigator.of(context).pop(category.id);
      return;
    }

    final message =
        categoryStateError(_cubit.state) ??
        CategoryStrings.couldNotSaveCategory;
    setState(() {
      _saving = false;
      if (message == CategoryStrings.descriptionTooLong) {
        _descriptionError = message;
      } else if (message == CategoryStrings.duplicateName ||
          message == CategoryStrings.nameRequired ||
          message == CategoryStrings.nameTooLong) {
        _nameError = message;
      } else {
        _generalError = message;
      }
    });
    if (_cubit.state is CategoryError) {
      await _cubit.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final parent = widget.parent;
    final headerIcon = parent == null
        ? _effectiveIcon
        : categoryIconFor(parent);
    final headerColor = parent == null
        ? _effectiveColor(context)
        : categoryColorFor(parent, isDark: c.isDark);
    return AppDialog(
      key: const ValueKey('category-form-dialog'),
      icon: headerIcon,
      iconColor: headerColor,
      iconBackground: c.tint(headerColor),
      iconCircle: false,
      title: _title,
      showCloseButton: true,
      onClose: () {
        if (!_saving) Navigator.of(context).pop();
      },
      contentPadding: AppInsets.dialogContent,
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              key: const ValueKey('category-name-field'),
              controller: _nameController,
              labelText: CategoryStrings.categoryName,
              hintText: CategoryStrings.categoryNameHint,
              errorText: _nameError,
              maxLength: Category.maxNameLength,
              counterText: '',
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              onChanged: (_) {
                if (_nameError != null) {
                  setState(() => _nameError = null);
                }
              },
            ),
            if (!_isSubcategory) ...[
              AppGap.vM,
              AppTextField(
                key: const ValueKey('category-description-field'),
                controller: _descriptionController,
                labelText: AppStrings.optional(AppStrings.description),
                hintText: CategoryStrings.categoryDescriptionHint,
                errorText: _descriptionError,
                maxLength: Category.maxDescriptionLength,
                counterText: '',
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) {
                  if (_descriptionError != null) {
                    setState(() => _descriptionError = null);
                  }
                },
              ),
            ],
            AppGap.vM,
            const AppSectionLabel(CategoryStrings.icon),
            AppGap.vS,
            Row(
              children: [
                Container(
                  key: const ValueKey('category-icon-preview'),
                  width: AppDim.mediumButtonHeight,
                  height: AppDim.mediumButtonHeight,
                  decoration: BoxDecoration(
                    color: c.tint(_effectiveColor(context)),
                    borderRadius: BorderRadius.circular(AppDim.rM),
                  ),
                  child: Icon(
                    _effectiveIcon,
                    color: _effectiveColor(context),
                    size: AppDim.mediumIconSize,
                  ),
                ),
                AppGap.hS,
                Expanded(
                  child: AppButton.filled(
                    key: const ValueKey('category-icon-field'),
                    variant: AppButtonVariant.secondary,
                    radius: AppDim.rM,
                    onPressed: _saving ? null : _pickIcon,
                    icon: Icons.grid_view_rounded,
                    label: _icon ?? CategoryStrings.defaultOption,
                  ),
                ),
              ],
            ),
            AppGap.vM,
            const AppSectionLabel(CategoryStrings.color),
            AppGap.vS,
            Row(
              children: [
                Container(
                  width: AppDim.mediumButtonHeight,
                  height: AppDim.mediumButtonHeight,
                  decoration: BoxDecoration(
                    color: _effectiveColor(context),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: c.border,
                      width: AppDim.borderWidth,
                    ),
                  ),
                ),
                AppGap.hS,
                Expanded(
                  child: AppButton.filled(
                    key: const ValueKey('category-color-field'),
                    variant: AppButtonVariant.secondary,
                    radius: AppDim.rM,
                    onPressed: _saving ? null : _pickColor,
                    icon: Icons.palette_outlined,
                    label: _color ?? CategoryStrings.defaultOption,
                  ),
                ),
              ],
            ),
            if (_generalError != null) ...[
              AppGap.vM,
              AppFormError(_generalError!),
            ],
          ],
        ),
      ),
      actions: [
        AppDialogActions.negative(
          key: const ValueKey('category-cancel-button'),
          label: AppStrings.cancel,
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
        ),
        AppButton.filled(
          key: const ValueKey('category-save-button'),
          label: AppStrings.save,
          radius: AppDim.rM,
          isLoading: _saving,
          onPressed: _saving ? null : _save,
        ),
      ],
    );
  }
}
