import 'dart:convert';

/// Amplop respons backend: `{success, message, data, errors}`.
/// Respons 204 tidak punya body sama sekali, jadi hasilnya [empty].
class ApiEnvelope {
  const ApiEnvelope({
    this.success,
    this.message,
    this.data,
    this.errors = const {},
  });

  static const empty = ApiEnvelope();

  final bool? success;
  final String? message;
  final Object? data;

  /// Peta `namaField -> pesan`; kosong kalau `errors` null di respons.
  final Map<String, String> errors;

  /// Mengembalikan null kalau [body] bukan amplop: kosong, bukan JSON (mis. HTML
  /// dari proxy), atau JSON tanpa kunci `success`. Pemanggil memperlakukan null
  /// sebagai "respons tidak dikenali", bukan sebagai error parsing.
  static ApiEnvelope? tryParse(Object? body) {
    Object? json = body;
    if (json is String) {
      if (json.trim().isEmpty) return null;
      try {
        json = jsonDecode(json);
      } on FormatException {
        return null;
      }
    }
    if (json is! Map || !json.containsKey('success')) return null;

    final rawMessage = json['message'];
    final rawErrors = json['errors'];
    return ApiEnvelope(
      success: json['success'] is bool ? json['success'] as bool : null,
      message: rawMessage is String ? rawMessage : null,
      data: json['data'],
      errors: rawErrors is Map
          ? {for (final e in rawErrors.entries) e.key.toString(): '${e.value}'}
          : const {},
    );
  }
}