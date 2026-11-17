/// Semua kegagalan jaringan dipetakan ke tipe ini, jadi repository dan layar
/// tidak perlu tahu soal dio atau kode status HTTP. `sealed` membuat `switch`
/// di UI diperiksa kelengkapannya oleh compiler.
///
/// [message] adalah teks dari server (berbahasa Inggris). Gunakan untuk log;
/// jangan ditampilkan mentah ke pengguna, kecuali kasus 422 aturan bisnis
/// (lihat failure_message.dart).
sealed class ApiFailure implements Exception {
  const ApiFailure({this.message, this.statusCode});

  final String? message;
  final int? statusCode;

  @override
  String toString() => '$runtimeType(status: $statusCode, message: $message)';
}

/// 422: validasi field atau aturan bisnis gagal. [fieldErrors] berisi
/// `namaField -> pesan` (kunci elemen daftar berbentuk `times[0].dayOfWeek`);
/// kosong untuk pelanggaran aturan bisnis yang tidak terkait field.
final class ValidationFailure extends ApiFailure {
  const ValidationFailure({
    super.message,
    super.statusCode,
    this.fieldErrors = const {},
  });

  final Map<String, String> fieldErrors;
}

/// 400: request tidak terbaca (JSON rusak, parameter query/path salah tipe).
/// Biasanya bug klien, bukan kesalahan pengguna.
final class BadRequestFailure extends ApiFailure {
  const BadRequestFailure({super.message, super.statusCode});
}

/// 401: token tidak ada, tidak valid, kedaluwarsa, atau kredensial login salah.
final class UnauthorizedFailure extends ApiFailure {
  const UnauthorizedFailure({super.message, super.statusCode});
}

/// 403: hanya dipakai backend untuk akun nonaktif saat login.
final class ForbiddenFailure extends ApiFailure {
  const ForbiddenFailure({super.message, super.statusCode});
}

/// 404: data tidak ada atau milik pengguna lain (sengaja tidak dibedakan).
final class NotFoundFailure extends ApiFailure {
  const NotFoundFailure({super.message, super.statusCode});
}

/// 409: konflik, mis. email sudah terdaftar. [fieldErrors] bisa terisi (`email`).
final class ConflictFailure extends ApiFailure {
  const ConflictFailure({
    super.message,
    super.statusCode,
    this.fieldErrors = const {},
  });

  final Map<String, String> fieldErrors;
}

/// 429: terlalu banyak percobaan. [retryAfter] dari header `Retry-After`
/// (detik); null kalau header tidak ada atau tidak terbaca.
final class RateLimitedFailure extends ApiFailure {
  const RateLimitedFailure({super.message, super.statusCode, this.retryAfter});

  final Duration? retryAfter;
}

/// Tidak ada respons dari server: timeout, tidak ada koneksi, sertifikat buruk.
final class NetworkFailure extends ApiFailure {
  const NetworkFailure({super.message});
}

/// 5xx, atau respons non-JSON dari perantara (mis. 502 dari proxy).
final class ServerFailure extends ApiFailure {
  const ServerFailure({super.message, super.statusCode});
}

/// Apa pun yang tidak masuk kategori di atas, termasuk respons sukses yang
/// bentuknya tidak sesuai kontrak (kesalahan parsing di klien).
final class UnknownFailure extends ApiFailure {
  const UnknownFailure({super.message, super.statusCode});
}