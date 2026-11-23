import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/app/app.dart';
import 'package:interval_app/core/config/api_base_url.dart';
import 'package:interval_app/core/config/env.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/features/notification/application/firebase_push_messaging.dart';
import 'package:interval_app/features/notification/application/flutter_local_notifier.dart';
import 'package:interval_app/features/notification/application/local_notifier.dart';
import 'package:interval_app/features/notification/application/push_messaging.dart';

/// Titik masuk bersama untuk kedua flavor; yang berbeda hanya [env].
Future<void> bootstrap(Env env) async {
  WidgetsFlutterBinding.ensureInitialized();
  await initTimeSupport();

  // Firebase boleh gagal (mis. google-services.json belum dipasang untuk flavor
  // ini): aplikasi tetap berjalan, hanya tanpa notifikasi push.
  var firebaseReady = false;
  try {
    await Firebase.initializeApp();
    firebaseReady = true;
  } on Object catch (e) {
    debugPrint('Firebase tidak aktif, notifikasi push dinonaktifkan: $e');
  }

  // Alamat server yang disimpan lewat dialog dev. Prod TIDAK pernah membacanya.
  final savedBaseUrl = env.isDev ? await SecureApiBaseUrlStore().read() : null;

  runApp(
    ProviderScope(
      // Riverpod 3 mengulang otomatis provider yang gagal. Untuk aplikasi ini
      // pengulangan diam-diam tidak diinginkan: kegagalan harus tampil dengan
      // tombol "Coba lagi" yang dikendalikan pengguna.
      retry: (retryCount, error) => null,
      overrides: [
        envProvider.overrideWithValue(env),
        savedApiBaseUrlProvider.overrideWithValue(savedBaseUrl),
        if (firebaseReady) pushMessagingProvider.overrideWithValue(FirebasePushMessaging()),
        if (firebaseReady) localNotifierProvider.overrideWithValue(FlutterLocalNotifier()),
      ],
      child: const IntervalApp(),
    ),
  );
}