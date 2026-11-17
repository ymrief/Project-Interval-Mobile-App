import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/failure_message.dart';
import 'package:interval_app/l10n/app_localizations.dart';

/// Di layar login, 401 berarti kredensial salah dan 403 berarti akun nonaktif
/// (Bagian 5.2); selebihnya memakai pesan umum.
String loginErrorMessage(AppLocalizations l10n, ApiFailure failure) =>
    switch (failure) {
      UnauthorizedFailure() => l10n.authLoginInvalidCredentials,
      ForbiddenFailure() => l10n.authLoginDeactivated,
      _ => failureMessage(l10n, failure),
    };

class RegisterErrors {
  const RegisterErrors({this.fields = const {}, this.general});

  /// Pesan per field (`fullName`, `email`, `password`) untuk ditampilkan di bawah field.
  final Map<String, String> fields;

  /// Pesan umum bila tidak ada yang bisa dikaitkan ke field.
  final String? general;
}

/// Pesan per field dipetakan dari NAMA field, bukan dari teks Inggris server,
/// jadi tidak rusak kalau redaksi pesan backend berubah.
RegisterErrors registerErrors(AppLocalizations l10n, ApiFailure failure) {
  switch (failure) {
    case ConflictFailure():
    // Pada pendaftaran, 409 berarti email sudah terdaftar.
      return RegisterErrors(fields: {'email': l10n.authEmailAlreadyRegistered});
    case ValidationFailure(:final fieldErrors) when fieldErrors.isNotEmpty:
      final fields = <String, String>{
        if (fieldErrors.containsKey('fullName'))
          'fullName': l10n.authValidationFullName,
        if (fieldErrors.containsKey('email')) 'email': l10n.authValidationEmail,
        if (fieldErrors.containsKey('password'))
          'password': l10n.authValidationPassword,
      };
      return fields.isEmpty
          ? RegisterErrors(general: l10n.failureValidation)
          : RegisterErrors(fields: fields);
    default:
      return RegisterErrors(general: failureMessage(l10n, failure));
  }
}