import 'dart:convert';

import 'package:interval_app/l10n/app_localizations.dart';

// Aturan mencerminkan backend (Bagian 5.2) supaya kesalahan umum tertangkap di
// perangkat dan 422 dari server menjadi kasus langka.
final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? validateEmail(AppLocalizations l10n, String? value) {
  final email = (value ?? '').trim();
  if (email.isEmpty) return l10n.authValidationRequired;
  if (email.length > 150) return l10n.authValidationEmailTooLong;
  if (!_emailPattern.hasMatch(email)) return l10n.authValidationEmail;
  return null;
}

String? validateFullName(AppLocalizations l10n, String? value) {
  final length = (value ?? '').trim().length;
  if (length < 2 || length > 100) return l10n.authValidationFullName;
  return null;
}

/// Kata sandi baru: 8-72 karakter DAN maksimal 72 byte UTF-8 (backend memeriksa
/// byte, jadi karakter bukan-ASCII bisa melampaui batas lebih cepat).
String? validateNewPassword(AppLocalizations l10n, String? value) {
  final password = value ?? '';
  if (password.length < 8 ||
      password.length > 72 ||
      utf8.encode(password).length > 72) {
    return l10n.authValidationPassword;
  }
  return null;
}

/// Saat login hanya memeriksa terisi; aturan panjang sengaja tidak diterapkan
/// agar kata sandi lama yang valid di server tidak ditolak di klien.
String? validateRequired(AppLocalizations l10n, String? value) =>
    (value == null || value.isEmpty) ? l10n.authValidationRequired : null;