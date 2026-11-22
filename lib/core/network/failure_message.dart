import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/l10n/app_localizations.dart';

/// Pesan berbahasa Indonesia untuk pengguna. Layar tertentu boleh menimpa
/// untuk kasus yang maknanya spesifik (mis. 401 saat login = kredensial salah).
String failureMessage(AppLocalizations l10n, Object error) {
  if (error is! ApiFailure) return l10n.failureUnknown;
  return switch (error) {
  // 422 tanpa error per field = pelanggaran aturan bisnis (mis. batas MISSED).
  // Backend menyarankan menampilkan pesan servernya apa adanya (Bagian 6.5).
    ValidationFailure(:final fieldErrors, :final message) =>
    fieldErrors.isEmpty && message != null && message.isNotEmpty
        ? message
        : l10n.failureValidation,
    BadRequestFailure() => l10n.failureBadRequest,
    UnauthorizedFailure() => l10n.failureUnauthorized,
    ForbiddenFailure() => l10n.failureForbidden,
    NotFoundFailure() => l10n.failureNotFound,
    ConflictFailure() => l10n.failureConflict,
    RateLimitedFailure(:final retryAfter) => retryAfter == null
        ? l10n.failureRateLimitedUnknownWait
        : l10n.failureRateLimited(retryAfter.inSeconds),
    NetworkFailure() => l10n.failureNetwork,
    ServerFailure() => l10n.failureServer,
    UnknownFailure() => l10n.failureUnknown,
  };
}

/// Apakah mengulang permintaan yang sama masuk akal. `404`, `401`, `403`, `409`,
/// `422`, dan `400` tidak akan berubah hasilnya dengan mengulang: tombol "Coba
/// lagi" untuk kasus itu hanya membingungkan.
bool isRetryable(Object error) => switch (error) {
  NetworkFailure() ||
  ServerFailure() ||
  RateLimitedFailure() ||
  UnknownFailure() =>
  true,
  ApiFailure() => false,
  _ => true,
};