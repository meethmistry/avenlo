import 'package:hydrated_bloc/hydrated_bloc.dart';

/// Remembers whether the one-time onboarding has been completed or skipped.
class OnboardingCubit extends HydratedCubit<bool> {
  OnboardingCubit() : super(false);

  void complete() => emit(true);

  @override
  bool? fromJson(Map<String, dynamic> json) => json['seen'] as bool? ?? false;

  @override
  Map<String, dynamic>? toJson(bool state) => {'seen': state};
}
