sealed class AppSettingsState {
  const AppSettingsState();
}

final class AppSettingsInitial extends AppSettingsState {
  const AppSettingsInitial();
}

final class AppSettingsLoading extends AppSettingsState {
  const AppSettingsLoading();
}

final class AppSettingsLoaded extends AppSettingsState {
  const AppSettingsLoaded(this.values);

  final Map<String, String> values;

  String? operator [](String key) => values[key];
}

final class AppSettingsError extends AppSettingsState {
  const AppSettingsError(this.message);

  final String message;
}
