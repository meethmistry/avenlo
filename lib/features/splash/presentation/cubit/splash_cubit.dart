import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:avenlo/core/constants/app_motion.dart';

enum SplashStatus { loading, ready }

class SplashCubit extends Cubit<SplashStatus> {
  SplashCubit() : super(SplashStatus.loading);

  /// Single source of truth: the loader animation uses the same duration.
  static const duration = AppMotion.splashHold;

  /// Add real startup work here later (open database, read settings, ...)
  /// and run it with Future.wait([...]).
  Future<void> start() async {
    await Future.delayed(duration);
    if (!isClosed) emit(SplashStatus.ready);
  }
}
