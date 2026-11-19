import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/failure_message.dart';
import 'package:interval_app/l10n/app_localizations.dart';

/// Pesan untuk kegagalan mengubah status dosis.
///
/// Ini SATU-SATUNYA tempat pesan dipilih dari teks server, bukan dari nama
/// field: semua penolakan transisi memakai kunci `status` yang sama dengan
/// alasan berbeda, sehingga nama field tidak cukup. Teks yang tidak dikenali
/// jatuh ke pesan umum, jadi perubahan redaksi di backend tidak merusak apa pun.
String logStatusFailureMessage(AppLocalizations l10n, ApiFailure failure) {
  if (failure is ValidationFailure) {
    final text = (failure.fieldErrors['status'] ?? failure.message ?? '').toLowerCase();
    if (text.contains('cancelled')) return l10n.logStatusRejectedCancelled;
    if (text.contains('missed')) return l10n.logStatusRejectedMissed;
    return l10n.logStatusRejected;
  }
  return failureMessage(l10n, failure);
}