import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:avenlo/core/constants/app_dimensions.dart';
import 'package:avenlo/core/constants/app_insets.dart';
import 'package:avenlo/core/constants/app_strings.dart';
import 'package:avenlo/core/extensions/context_ext.dart';
import 'package:avenlo/core/theme/app_text_style.dart';
import 'package:avenlo/core/widgets/app_button.dart';
import 'package:avenlo/core/widgets/app_field_error.dart';
import 'package:avenlo/core/widgets/app_icon_badge.dart';
import 'package:avenlo/core/widgets/app_pickers.dart';
import 'package:avenlo/core/widgets/app_section_label.dart';
import 'package:avenlo/core/widgets/app_select_field.dart';
import 'package:avenlo/core/widgets/app_state_view.dart';
import 'package:avenlo/core/widgets/app_text_field.dart';
import 'package:avenlo/features/wallets/presentation/widgets/selectable_color.dart';
import 'package:avenlo/features/wallets/presentation/widgets/selectable_icon.dart';
import 'package:avenlo/shared/finance/category_visuals.dart';
import 'package:avenlo/shared/finance/wallet_visuals.dart';

import '../../data/models/category_exceptions.dart';
import '../../data/models/category_model.dart';
import '../../data/repositories/category_repository.dart';
import '../constants/category_strings.dart';
import '../cubit/category_cubit.dart';
import '../cubit/category_state.dart';
import '../widgets/category_dialogs.dart';
import '../widgets/category_type_chips.dart';

/// Add/edit category form. Each page owns its own [CategoryCubit].
class CategoryFormPage extends StatefulWidget {
  const CategoryFormPage({
    super.key,
    this.categoryId,
    this.initialCategory,
    this.initialType = CategoryType.expense,
    this.initialParentId,
    this.lockType = false,
  });

  final String? categoryId;
  final Category? initialCategory;
  final CategoryType initialType;
  final String? initialParentId;
  final bool lockType;

  @override
  State<CategoryFormPage> createState() => _CategoryFormPageState();
}

class _CategoryFormPageState extends State<CategoryFormPage> {
  late final CategoryCubit _cubit;
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();

  Category? _existing;
  CategoryUsageInfo? _usage;
  late CategoryType _type;
  String? _parentId;
  String? _icon;
  String? _color;

  bool _loadingExisting = false;
  bool _saving = false;
  String? _nameError;
  String? _parentError;
  String? _descriptionError;
  String? _generalError;

  bool get _isEditing => widget.categoryId != null;

  @override
  void initState() {
    super.initState();
    _cubit = CategoryCubit(context.read<CategoryRepository>());
    _type = widget.initialType;
    _parentId = widget.initialParentId;
    final initial = widget.initialCategory;
    if (initial != null) {
      _applyExisting(initial);
    } else {
      _loadingExisting = _isEditing;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadInitial();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _cubit.close();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    if (!mounted) return;
    final loadFuture = _cubit.load(includeInactive: true);
    if (!_isEditing) {
      await loadFuture;
      return;
    }

    if (_existing == null) {
      try {
        final category = await _cubit.fetchById(widget.categoryId!);
        if (!mounted) return;
        if (category == null) {
          context.pop();
          return;
        }
        setState(() => _applyExisting(category));
      } catch (error) {
        if (mounted) {
          setState(() => _generalError = categoryErrorMessage(error));
        }
      } finally {
        if (mounted) setState(() => _loadingExisting = false);
      }
    }

    try {
      final usage = await _cubit.usageInfo(widget.categoryId!);
      if (mounted) setState(() => _usage = usage);
    } catch (_) {
      // Parent/type locks are also enforced by the repository on save.
    }
    await loadFuture;
  }

  void _applyExisting(Category category) {
    _existing = category;
    _type = category.type;
    _parentId = category.parentId;
    _icon = category.icon;
    _color = category.color;
    _nameController.text = category.name;
    _descriptionController.text = category.description ?? '';
  }

  bool get _hasChildren => (_usage?.childCount ?? 0) > 0;

  bool get _typeLocked {
    if (widget.lockType) return true;
    if (_existing == null) return false;
    if (_usage == null) return true;
    return _usage!.isUsed || _usage!.childCount > 0;
  }

  bool get _showTypeLockedHelper {
    if (widget.lockType) return true;
    if (_existing == null) return false;
    return (_usage?.isUsed ?? false) || (_usage?.childCount ?? 0) > 0;
  }

  bool get _parentLocked => _isEditing && (_hasChildren || _usage == null);

  Color _effectiveColor(BuildContext context) {
    final c = context.colors;
    final key = _color ?? categoryDefaultColorKey(_type);
    return themedWalletColor(key, isDark: c.isDark) ??
        parseWalletColor(key) ??
        c.primary;
  }

  IconData get _effectiveIcon =>
      _icon == null ? Icons.category_outlined : categoryIconOptions[_icon] ??
          Icons.category_outlined;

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
    final colorOptions = <String>[...walletColorHexOptions];
    final savedColor = parseWalletColor(_color);
    if (savedColor != null &&
        !colorOptions.any((hex) => sameWalletColor(hex, _color))) {
      colorOptions.insert(0, colorToWalletHex(savedColor));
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
                    for (final hex in colorOptions)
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

  Future<void> _pickParent() async {
    if (_parentLocked) return;
    final state = _cubit.state;
    final all = state is CategoryLoaded
        ? state.categories
        : const <Category>[];
    final options = all
        .where(
          (category) =>
              category.parentId == null &&
              category.isActive &&
              category.type == _type &&
              category.id != _existing?.id,
        )
        .toList(growable: false);

    final selected = await showAppBottomSheet<String>(
      context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDim.rM)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: AppInsets.sheetContent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  CategoryStrings.parentCategory,
                  style: sheetContext.text.titleLarge?.copyWith(
                    fontWeight: AppTextStyle.weightBold,
                  ),
                ),
                AppGap.vM,
                _ParentOption(
                  key: const ValueKey('category-parent-option-none'),
                  label: CategoryStrings.parentNone,
                  icon: Icons.folder_outlined,
                  selected: _parentId == null,
                  onTap: () => Navigator.of(sheetContext).pop(''),
                ),
                for (final option in options) ...[
                  AppGap.vXS,
                  _ParentOption(
                    key: ValueKey('category-parent-option-${option.id}'),
                    label: option.name,
                    icon: categoryIconFor(option),
                    iconColor: categoryColorFor(
                      option,
                      isDark: sheetContext.isDark,
                    ),
                    selected: _parentId == option.id,
                    onTap: () => Navigator.of(sheetContext).pop(option.id),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
    if (selected == null || !mounted) return;
    setState(() {
      _parentId = selected.isEmpty ? null : selected;
      _parentError = null;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _nameController.text.trim();
    final description = _descriptionController.text.trim();
    String? nameError;
    String? descriptionError;

    if (name.isEmpty) {
      nameError = CategoryStrings.nameRequired;
    } else if (name.length > Category.maxNameLength) {
      nameError = CategoryStrings.nameTooLong;
    }
    if (description.length > Category.maxDescriptionLength) {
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

    final category = Category(
      id: _existing?.id,
      name: name,
      type: _type,
      icon: _icon,
      color: _color,
      description: description.isEmpty ? null : description,
      parentId: _parentId,
      isDefault: _existing?.isDefault ?? false,
      isActive: _existing?.isActive ?? true,
      sortOrder: _existing?.sortOrder ?? 0,
      createdAt: _existing?.createdAt,
      updatedAt: _existing?.updatedAt,
    );

    setState(() {
      _saving = true;
      _nameError = null;
      _parentError = null;
      _descriptionError = null;
      _generalError = null;
    });

    final success = _existing == null
        ? await _cubit.create(category)
        : await _cubit.update(category);
    if (!mounted) return;

    if (success) {
      setState(() => _saving = false);
      context.pop(category.id);
      return;
    }

    final message =
        categoryStateError(_cubit.state) ?? CategoryStrings.couldNotSaveCategory;
    setState(() {
      _saving = false;
      if (message == CategoryStrings.duplicateName ||
          message == CategoryStrings.nameRequired ||
          message == CategoryStrings.nameTooLong) {
        _nameError = message;
      } else if (message == CategoryStrings.parentNotFound ||
          message == CategoryStrings.selfParent ||
          message == CategoryStrings.parentMustBeMain ||
          message == CategoryStrings.maxTwoLevels ||
          message == CategoryStrings.categoryWithChildrenCannotMove ||
          message == CategoryStrings.parentTypeMismatch) {
        _parentError = message;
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
    final title = _isEditing
        ? CategoryStrings.editCategory
        : CategoryStrings.addCategory;

    return BlocProvider<CategoryCubit>.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(title: Text(title)),
        body: _loadingExisting
            ? const AppStateView(type: AppStateViewType.loading)
            : ListView(
                clipBehavior: Clip.none,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: AppInsets.page(context),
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
                  AppGap.vM,
                  CategoryTypeChips(
                    keyPrefix: 'category-form-type',
                    selected: _type,
                    onChanged: _typeLocked
                        ? null
                        : (type) {
                            setState(() {
                              _type = type;
                              _parentId = null;
                              _parentError = null;
                              _generalError = null;
                            });
                          },
                  ),
                  if (_showTypeLockedHelper) ...[
                    AppGap.vXS,
                    Text(
                      CategoryStrings.typeLocked,
                      style: context.text.bodySmall?.copyWith(
                        color: context.colors.textSecondary,
                      ),
                    ),
                  ],
                  AppGap.vM,
                  BlocBuilder<CategoryCubit, CategoryState>(
                    builder: (context, state) {
                      final all = state is CategoryLoaded
                          ? state.categories
                          : const <Category>[];
                      Category? selectedParent;
                      if (_parentId != null) {
                        for (final category in all) {
                          if (category.id == _parentId) {
                            selectedParent = category;
                            break;
                          }
                        }
                      }
                      final parentLabel = _parentId == null
                          ? CategoryStrings.parentNone
                          : (selectedParent?.name ?? CategoryStrings.parentNone);
                      final c = context.colors;
                      return AppSelectField(
                        key: const ValueKey('category-parent-field'),
                        label: CategoryStrings.parentCategory,
                        enabled: !_parentLocked,
                        onTap: _parentLocked ? null : _pickParent,
                        errorText: _parentError,
                        helperText: _isEditing && _hasChildren
                            ? CategoryStrings.parentLockedWithChildren
                            : null,
                        trailing: Icon(
                          _parentLocked
                              ? Icons.lock_outline_rounded
                              : Icons.chevron_right_rounded,
                          color: c.textSecondary,
                          size: AppDim.smallIconSize,
                        ),
                        child: Text(
                          parentLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.bodyMedium?.copyWith(
                            color: _parentLocked
                                ? c.textDisabled
                                : c.textPrimary,
                            fontWeight: AppTextStyle.weightMedium,
                          ),
                        ),
                      );
                    },
                  ),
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
                  AppGap.vM,
                  const AppSectionLabel(CategoryStrings.icon),
                  AppGap.vS,
                  Row(
                    children: [
                      Container(
                        width: AppDim.mediumButtonHeight,
                        height: AppDim.mediumButtonHeight,
                        decoration: BoxDecoration(
                          color: context.colors.tint(
                            _effectiveColor(context),
                          ),
                          borderRadius: BorderRadius.circular(AppDim.rL),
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
                          onPressed: _pickIcon,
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
                      Builder(
                        builder: (context) {
                          final c = context.colors;
                          return Container(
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
                          );
                        },
                      ),
                      AppGap.hS,
                      Expanded(
                        child: AppButton.filled(
                          key: const ValueKey('category-color-field'),
                          variant: AppButtonVariant.secondary,
                          onPressed: _pickColor,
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
                  AppGap.vL,
                  AppButton.filled(
                    key: const ValueKey('category-save-button'),
                    label: AppStrings.save,
                    isLoading: _saving,
                    onPressed: _saving ? null : _save,
                  ),
                ],
              ),
      ),
    );
  }
}

class _ParentOption extends StatelessWidget {
  const _ParentOption({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.iconColor,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final foreground = selected ? c.onPrimaryContainer : c.textPrimary;
    final color = iconColor ?? c.iconBrand;
    return Material(
      color: selected ? c.primaryContainer : c.transparent,
      borderRadius: BorderRadius.circular(AppDim.rM),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppDim.m,
            vertical: AppDim.s,
          ),
          child: Row(
            children: [
              AppIconBadge(
                icon: icon,
                color: selected ? c.onPrimary : color,
                background: selected ? c.primary : c.tint(color),
                size: AppDim.mediumBadgeSize,
                borderRadius: AppDim.rM,
              ),
              AppGap.hS,
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodyMedium?.copyWith(
                    color: foreground,
                    fontWeight: selected
                        ? AppTextStyle.weightSemiBold
                        : AppTextStyle.weightMedium,
                  ),
                ),
              ),
              if (selected) ...[
                AppGap.hS,
                Icon(
                  Icons.check_rounded,
                  size: AppDim.smallIconSize,
                  color: c.iconOnPrimaryContainer,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
