import 'package:flutter/material.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';

/// Holds ThemeMode (system / light / dark) and saves it automatically.
class ThemeCubit extends HydratedCubit<ThemeMode> {
  ThemeCubit() : super(ThemeMode.system);

  void setTheme(ThemeMode mode) => emit(mode);

  void toggle(Brightness current) =>
      emit(current == Brightness.dark ? ThemeMode.light : ThemeMode.dark);

  @override
  ThemeMode? fromJson(Map<String, dynamic> json) =>
      ThemeMode.values.elementAtOrNull(json['mode'] as int? ?? 0);

  @override
  Map<String, dynamic>? toJson(ThemeMode state) => {'mode': state.index};
}
