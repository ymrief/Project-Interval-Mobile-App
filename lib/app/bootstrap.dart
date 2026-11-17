import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/app/app.dart';
import 'package:interval_app/core/config/env.dart';
import 'package:interval_app/core/time/time_utils.dart';

/// Titik masuk bersama untuk kedua flavor; yang berbeda hanya [env].
Future<void> bootstrap(Env env) async {
  WidgetsFlutterBinding.ensureInitialized();
  await initTimeSupport();
  runApp(
    ProviderScope(
      // Riverpod 3 mengulang otomatis provider yang gagal. Untuk aplikasi ini
      // pengulangan diam-diam tidak diinginkan: kegagalan harus tampil dengan
      // tombol "Coba lagi" yang dikendalikan pengguna.
      retry: (retryCount, error) => null,
      overrides: [envProvider.overrideWithValue(env)],
      child: const IntervalApp(),
    ),
  );
}