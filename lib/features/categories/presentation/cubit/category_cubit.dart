import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/category_exceptions.dart';
import '../../data/models/category_model.dart';
import '../../data/models/category_query.dart';
import '../../data/repositories/category_repository.dart';
import '../constants/category_strings.dart';
import 'category_state.dart';

String categoryErrorMessage(Object error) => switch (error) {
  CategoryValidationException(:final message) => message,
  CategoryNotFoundException(:final message) => message,
  CategoryDeletionNotAllowedException(:final message) => message,
  _ => CategoryStrings.genericError,
};

class CategoryCubit extends Cubit<CategoryState> {
  CategoryCubit(
    this._repository, {
    CategoryFilter initialFilter = const CategoryFilter(),
  }) : _filter = initialFilter,
       super(const CategoryInitial());

  final CategoryRepository _repository;
  CategoryType? _typeFilter;
  String? _parentFilter;
  bool _includeInactive = false;
  CategoryFilter _filter;
  int _loadSequence = 0;

  CategoryFilter get filter => _filter;
  bool get includeInactive => _includeInactive;

  Future<void> load({
    CategoryType? type,
    String? parentId,
    bool includeInactive = false,
  }) async {
    if (isClosed) return;
    _typeFilter = type;
    _parentFilter = parentId;
    _includeInactive = includeInactive;
    emit(const CategoryLoading());
    await _reload();
  }

  /// Reloads without flashing a full-screen loading state when data exists.
  Future<void> refresh() async {
    if (isClosed) return;
    if (state is CategoryLoaded) {
      await _reload();
    } else {
      await load(
        type: _typeFilter,
        parentId: _parentFilter,
        includeInactive: _includeInactive,
      );
    }
  }

  Future<void> _reload() async {
    final sequence = ++_loadSequence;
    try {
      final categories = await _repository.getAll(
        type: _typeFilter,
        parentId: _parentFilter,
        includeInactive: _includeInactive,
      );
      if (isClosed || sequence != _loadSequence) return;
      final usedIds = await _repository.getUsedCategoryIds();
      if (isClosed || sequence != _loadSequence) return;
      emit(
        CategoryLoaded(
          categories,
          filter: _filter,
          usedCategoryIds: usedIds,
        ),
      );
    } catch (error) {
      if (isClosed || sequence != _loadSequence) return;
      emit(CategoryError(categoryErrorMessage(error)));
    }
  }

  Future<bool> create(Category category) =>
      _mutate(() => _repository.create(category));

  Future<bool> update(Category category) =>
      _mutate(() => _repository.update(category));

  Future<bool> setActive(String id, {required bool isActive}) =>
      _mutate(() => _repository.setActive(id, isActive: isActive));

  Future<bool> delete(String id) => _mutate(() => _repository.delete(id));

  Future<Category?> fetchById(String id) => _repository.getById(id);

  Future<CategoryUsageInfo> usageInfo(String id) =>
      _repository.getUsageInfo(id);

  Future<bool> _mutate(Future<void> Function() action) async {
    if (isClosed) return false;
    final sequence = _loadSequence;
    try {
      await action();
      if (isClosed) return false;
      await _reload();
      return !isClosed && state is CategoryLoaded;
    } catch (error) {
      if (!isClosed && sequence == _loadSequence) {
        emit(CategoryError(categoryErrorMessage(error)));
      }
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // Search / filter (pure, no database query needed)
  // ---------------------------------------------------------------------------
  void setSearchQuery(String query) =>
      _setFilter(_filter.copyWith(query: query));

  void setStatusFilter(CategoryStatusFilter status) =>
      _setFilter(_filter.copyWith(status: status));

  void setSourceFilter(CategorySourceFilter source) =>
      _setFilter(_filter.copyWith(source: source));

  void setTypeFilter(CategoryType type) =>
      _setFilter(_filter.copyWith(type: type));

  void applyFilter(CategoryFilter filter) => _setFilter(filter);

  void clearFilters() => _setFilter(const CategoryFilter());

  void _setFilter(CategoryFilter filter) {
    _filter = filter;
    if (isClosed) return;
    final current = state;
    if (current is CategoryLoaded) {
      emit(current.copyWith(filter: filter));
    }
  }
}
