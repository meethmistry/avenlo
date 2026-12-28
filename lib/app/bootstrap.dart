import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:path_provider/path_provider.dart';

import '../core/database/app_database.dart';
import '../core/utils/app_size.dart';

/// One-time startup work, kept out of [main] so it stays easy to read.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  AppSize.init(); // context-free, must run before the first theme build
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
  ]);

  await AppDatabase.instance.init();

  HydratedBloc.storage = await HydratedStorage.build(
    storageDirectory: HydratedStorageDirectory(
      (await getApplicationDocumentsDirectory()).path,
    ),
  );
}
