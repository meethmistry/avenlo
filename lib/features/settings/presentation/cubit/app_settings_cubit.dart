import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/settings_repository.dart';
import 'app_settings_state.dart';

class AppSettingsCubit extends Cubit<AppSettingsState> {
  AppSettingsCubit(this._repository) : super(const AppSettingsInitial());

  final SettingsRepository _repository;

  Future<void> load() async {
    emit(const AppSettingsLoading());
    try {
      final settings = await _repository.getAll();
      emit(
        AppSettingsLoaded({
          for (final setting in settings) setting.key: setting.value,
        }),
      );
    } catch (error) {
      emit(AppSettingsError(error.toString()));
    }
  }

  Future<bool> setValue(String key, String value) =>
      _mutate(() => _repository.set(key, value));

  Future<bool> setMany(Map<String, String> values) =>
      _mutate(() => _repository.setMany(values));

  Future<bool> delete(String key) => _mutate(() => _repository.delete(key));

  Future<bool> _mutate(Future<void> Function() action) async {
    try {
      await action();
      await load();
      return true;
    } catch (error) {
      emit(AppSettingsError(error.toString()));
      return false;
    }
  }
}
