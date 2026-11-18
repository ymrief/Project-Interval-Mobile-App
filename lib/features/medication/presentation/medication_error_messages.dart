import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/failure_message.dart';
import 'package:interval_app/core/network/form_errors.dart';
import 'package:interval_app/l10n/app_localizations.dart';

/// Pesan dipetakan dari NAMA field, bukan dari teks Inggris server.
FormErrors medicationFormErrors(AppLocalizations l10n, ApiFailure failure) {
  if (failure is ValidationFailure && failure.fieldErrors.isNotEmpty) {
    String? messageFor(String field) => switch (field) {
      'name' => l10n.medicationNameInvalid,
      'dosage' => l10n.medicationDosageTooLong,
      'dosageForm' => l10n.medicationFormInvalid,
      'instructions' || 'notes' => l10n.medicationTextTooLong,
      'imageUrl' => l10n.medicationImageUrlInvalid,
      _ => null,
    };
    final fields = <String, String>{
      for (final key in failure.fieldErrors.keys)
        if (messageFor(key) != null) key: messageFor(key)!,
    };
    return fields.isEmpty
        ? FormErrors(general: l10n.failureValidation)
        : FormErrors(fields: fields);
  }
  return FormErrors(general: failureMessage(l10n, failure));
}