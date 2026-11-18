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
  String get commonCancel => 'Batal';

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

  @override
  String get authLoginTitle => 'Masuk';

  @override
  String get authRegisterTitle => 'Daftar';

  @override
  String get authEmailLabel => 'Email';

  @override
  String get authPasswordLabel => 'Kata sandi';

  @override
  String get authFullNameLabel => 'Nama lengkap';

  @override
  String get authLoginButton => 'Masuk';

  @override
  String get authRegisterButton => 'Daftar';

  @override
  String get authShowPassword => 'Tampilkan kata sandi';

  @override
  String get authHidePassword => 'Sembunyikan kata sandi';

  @override
  String get authGoToRegister => 'Belum punya akun? Daftar';

  @override
  String get authGoToLogin => 'Sudah punya akun? Masuk';

  @override
  String get authSessionExpired =>
      'Sesi Anda telah berakhir. Silakan masuk kembali.';

  @override
  String get authLoginInvalidCredentials => 'Email atau kata sandi salah.';

  @override
  String get authLoginDeactivated => 'Akun Anda sudah dinonaktifkan.';

  @override
  String get authRegisterCreatedSignInFailed =>
      'Akun berhasil dibuat, tetapi masuk otomatis gagal. Silakan masuk.';

  @override
  String get authEmailAlreadyRegistered => 'Email ini sudah terdaftar.';

  @override
  String get authValidationRequired => 'Wajib diisi.';

  @override
  String get authValidationEmail => 'Format email tidak valid.';

  @override
  String get authValidationEmailTooLong => 'Email maksimal 150 karakter.';

  @override
  String get authValidationFullName =>
      'Nama lengkap harus 2 sampai 100 karakter.';

  @override
  String get authValidationPassword => 'Kata sandi harus 8 sampai 72 karakter.';

  @override
  String get homeTitle => 'Beranda';

  @override
  String homeGreeting(String name) {
    return 'Halo, $name';
  }

  @override
  String homeTimezone(String timezone) {
    return 'Zona waktu: $timezone';
  }

  @override
  String get homeLogout => 'Keluar';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileEmailHint => 'Email tidak dapat diubah.';

  @override
  String get profileTimezoneLabel => 'Zona waktu';

  @override
  String get profileTimezoneChangeNote =>
      'Mengganti zona waktu akan menghitung ulang semua jadwal mendatang agar tetap pada jam setempat yang sama.';

  @override
  String get profileTimezoneRejected =>
      'Zona waktu ini tidak diterima server. Pilih zona lain.';

  @override
  String profileCurrentTime(String time) {
    return 'Waktu sekarang: $time';
  }

  @override
  String get profileSave => 'Simpan perubahan';

  @override
  String get profileSaved => 'Profil diperbarui.';

  @override
  String get profileChangePassword => 'Ganti kata sandi';

  @override
  String get profileLogout => 'Keluar';

  @override
  String get profileLogoutAll => 'Keluar dari semua perangkat';

  @override
  String get profileLogoutAllTitle => 'Keluar dari semua perangkat?';

  @override
  String get profileLogoutAllBody =>
      'Semua perangkat, termasuk perangkat ini, akan dikeluarkan dan harus masuk lagi.';

  @override
  String get profileLogoutAllConfirm => 'Keluar semua';

  @override
  String get timezonePickerTitle => 'Pilih zona waktu';

  @override
  String get timezoneSearchHint =>
      'Cari zona waktu (mis. Makassar, WIB, +08:00)';

  @override
  String get timezoneNoResults => 'Zona waktu tidak ditemukan.';

  @override
  String timezoneMismatchMessage(String device, String profile) {
    return 'Zona waktu perangkat Anda ($device) berbeda dari profil ($profile). Perbarui profil agar jadwal mengikuti waktu setempat?';
  }

  @override
  String get timezoneMismatchUpdate => 'Perbarui';

  @override
  String get timezoneMismatchDismiss => 'Abaikan';

  @override
  String get passwordChangeTitle => 'Ganti kata sandi';

  @override
  String get passwordChangeNote =>
      'Setelah kata sandi diganti, semua perangkat lain akan dikeluarkan dari akun Anda.';

  @override
  String get passwordCurrentLabel => 'Kata sandi saat ini';

  @override
  String get passwordNewLabel => 'Kata sandi baru';

  @override
  String get passwordConfirmLabel => 'Ulangi kata sandi baru';

  @override
  String get passwordChangeButton => 'Ganti kata sandi';

  @override
  String get passwordChanged =>
      'Kata sandi diubah. Perangkat lain telah dikeluarkan.';

  @override
  String get passwordCurrentIncorrect => 'Kata sandi saat ini salah.';

  @override
  String get passwordNewRejected =>
      'Kata sandi baru tidak dapat diterima. Gunakan 8 sampai 72 karakter dan berbeda dari yang lama.';

  @override
  String get passwordMustDiffer =>
      'Kata sandi baru harus berbeda dari yang lama.';

  @override
  String get passwordConfirmMismatch => 'Kata sandi tidak sama.';
}
