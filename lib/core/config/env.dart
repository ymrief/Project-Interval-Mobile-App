import 'package:flutter_riverpod/flutter_riverpod.dart';

enum Flavor { dev, prod }

/// Konfigurasi per flavor. Dibuat const agar tidak bisa berubah saat aplikasi berjalan.
class Env {
  const Env({required this.flavor, required this.baseUrl});

  final Flavor flavor;
  final String baseUrl;

  // Hanya dev yang boleh menimpa base URL lewat --dart-define=API_BASE_URL=...
  // karena alamat perangkat fisik berbeda-beda (IP LAN atau localhost via adb
  // reverse). Prod sengaja tetap supaya build rilis tidak bisa salah arah.
  static const dev = Env(
    flavor: Flavor.dev,
    baseUrl: String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'http://10.0.2.2:8080', // alamat host dari emulator Android
    ),
  );

  // TODO: ganti dengan alamat server produksi yang sebenarnya (wajib HTTPS).
  static const prod = Env(flavor: Flavor.prod, baseUrl: 'https://api.interval.example');

  bool get isDev => flavor == Flavor.dev;
  String get appName => isDev ? 'Interval Dev' : 'Interval';
}

/// Di-override di bootstrap(). Kalau terbaca tanpa override, itu bug, jadi gagal keras.
final envProvider = Provider<Env>(
      (ref) => throw UnimplementedError('envProvider harus di-override di bootstrap()'),
);