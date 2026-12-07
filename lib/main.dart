import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/config/supabase_config.dart';
import 'core/errors/app_failure.dart';

export 'app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? initializationError;
  try {
    await SupabaseConfig.initialize();
  } on AppFailure catch (failure) {
    initializationError = failure.message;
  } catch (error) {
    initializationError = ExceptionMapper.map(error).message;
  }

  runApp(BitacoraApp(initializationError: initializationError));
}
