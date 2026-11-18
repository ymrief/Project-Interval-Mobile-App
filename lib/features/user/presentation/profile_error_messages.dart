import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/failure_message.dart';
import 'package:interval_app/l10n/app_localizations.dart';

class FormErrors {
  const FormErrors({this.fields = const {}, this.general});

  /// Pesan per field untuk ditampilkan di bawah field yang bersangkutan.
  final Map<String, String> fields;

  /// Pesan umum bila tidak ada yang bisa dikaitkan ke field.
  final String? general;
}

/// Pesan dipetakan dari NAMA field, bukan dari teks Inggris server.
FormErrors updateProfileErrors(AppLocalizations l10n, ApiFailure failure) {
  if (failure is ValidationFailure && failure.fieldErrors.isNotEmpty) {
    final fields = <String, String>{
      if (failure.fieldErrors.containsKey('fullName'))
        'fullName': l10n.authValidationFullName,
      if (failure.fieldErrors.containsKey('timezone'))
        'timezone': l10n.profileTimezoneRejected,
    };
    return fields.isEmpty
        ? FormErrors(general: l10n.failureValidation)
        : FormErrors(fields: fields);
  }
  return FormErrors(general: failureMessage(l10n, failure));
}

/// `newPassword` punya dua sebab di server (panjang, dan sama dengan yang lama).
/// Keduanya sudah dicegah di klien, jadi sisanya cukup satu pesan yang mencakup
/// kedua aturan.
FormErrors changePasswordErrors(AppLocalizations l10n, ApiFailure failure) {
  if (failure is ValidationFailure && failure.fieldErrors.isNotEmpty) {
    final fields = <String, String>{
      if (failure.fieldErrors.containsKey('currentPassword'))
        'currentPassword': l10n.passwordCurrentIncorrect,
      if (failure.fieldErrors.containsKey('newPassword'))
        'newPassword': l10n.passwordNewRejected,
    };
    return fields.isEmpty
        ? FormErrors(general: l10n.failureValidation)
        : FormErrors(fields: fields);
  }
  return FormErrors(general: failureMessage(l10n, failure));
}