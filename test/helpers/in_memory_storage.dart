import 'package:hydrated_bloc/hydrated_bloc.dart';

/// Simple in-memory [Storage] for tests that need HydratedCubit.
class InMemoryStorage implements Storage {
  InMemoryStorage([Map<String, dynamic>? initial])
      : _values = {...?initial};

  final Map<String, dynamic> _values;

  Map<String, dynamic> get values => Map.unmodifiable(_values);

  @override
  dynamic read(String key) => _values[key];

  @override
  Future<void> write(String key, dynamic value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }

  @override
  Future<void> clear() async {
    _values.clear();
  }

  @override
  Future<void> close() async {}
}
