import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/app/app.dart';
import 'package:interval_app/core/config/env.dart';
import 'package:interval_app/core/time/time_utils.dart';

/// Titik masuk bersama untuk kedua flavor; yang berbeda hanya [env].
Future<void> bootstrap(Env env) async {
  WidgetsFlutterBinding.ensureInitialized();
  // Database timezone dan data format tanggal Indonesia harus siap sebelum
  // layar mana pun membaca waktu.
  await initTimeSupport();
  runApp(
    ProviderScope(
      overrides: [envProvider.overrideWithValue(env)],
      child: const IntervalApp(),
    ),
  );
}