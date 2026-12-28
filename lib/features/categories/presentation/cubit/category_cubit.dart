import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/category_model.dart';
import '../../data/repositories/category_repository.dart';
import 'category_state.dart';

class CategoryCubit extends Cubit<CategoryState> {
  CategoryCubit(this._repository) : super(const CategoryInitial());

  final CategoryRepository _repository;
  CategoryType? _typeFilter;
  String? _parentFilter;
  bool _includeInactive = false;

  Future<void> load({
    CategoryType? type,
    String? parentId,
    bool includeInactive = false,
  }) async {
    _typeFilter = type;
    _parentFilter = parentId;
    _includeInactive = includeInactive;
    emit(const CategoryLoading());
    try {
      final categories = await _repository.getAll(
        type: type,
        parentId: parentId,
        includeInactive: includeInactive,
      );
      emit(CategoryLoaded(categories));
    } catch (error) {
      emit(CategoryError(error.toString()));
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

  Future<bool> _mutate(Future<void> Function() action) async {
    try {
      await action();
      await load(
        type: _typeFilter,
        parentId: _parentFilter,
        includeInactive: _includeInactive,
      );
      return true;
    } catch (error) {
      emit(CategoryError(error.toString()));
      return false;
    }
  }
}
