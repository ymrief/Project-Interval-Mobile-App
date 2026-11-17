import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/app/app.dart';
import 'package:interval_app/core/config/env.dart';

/// Titik masuk bersama untuk kedua flavor; yang berbeda hanya [env].
Future<void> bootstrap(Env env) async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ProviderScope(
      overrides: [envProvider.overrideWithValue(env)],
      child: const IntervalApp(),
    ),
  );
}