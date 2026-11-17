// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appName => 'Interval';

  @override
  String envFlavorLabel(String flavor) {
    return 'Flavor: $flavor';
  }

  @override
  String envBaseUrlLabel(String url) {
    return 'Alamat server: $url';
  }

  @override
  String get commonLoading => 'Memuat…';

  @override
  String get commonRetry => 'Coba lagi';

  @override
  String get failureValidation =>
      'Data yang Anda isi belum valid. Periksa kembali isian Anda.';

  @override
  String get failureBadRequest =>
      'Permintaan tidak dapat diproses. Coba lagi nanti.';

  @override
  String get failureUnauthorized =>
      'Sesi Anda telah berakhir. Silakan masuk kembali.';

  @override
  String get failureForbidden =>
      'Anda tidak memiliki akses untuk tindakan ini.';

  @override
  String get failureNotFound => 'Data tidak ditemukan.';

  @override
  String get failureConflict => 'Data bertabrakan dengan data yang sudah ada.';

  @override
  String failureRateLimited(int seconds) {
    return 'Terlalu banyak percobaan. Coba lagi dalam $seconds detik.';
  }

  @override
  String get failureRateLimitedUnknownWait =>
      'Terlalu banyak percobaan. Coba lagi beberapa saat lagi.';

  @override
  String get failureNetwork =>
      'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';

  @override
  String get failureServer => 'Terjadi gangguan di server. Coba lagi nanti.';

  @override
  String get failureUnknown =>
      'Terjadi kesalahan yang tidak terduga. Coba lagi.';
}
