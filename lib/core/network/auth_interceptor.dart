import 'package:dio/dio.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/token_refresher.dart';
import 'package:interval_app/core/storage/auth_tokens.dart';
import 'package:interval_app/core/storage/token_storage.dart';

/// Memasang Bearer, dan saat menerima 401 menjalankan refresh lalu mengulang
/// request satu kali.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this._dio,
    required this._store,
    required this._refresher,
  });

  final Dio _dio;
  final AuthTokenStore _store;
  final TokenRefresher _refresher;

  // Endpoint publik: tanpa Bearer, dan 401-nya berarti "kredensial salah",
  // bukan "token kedaluwarsa", jadi tidak boleh memicu refresh.
  static const _publicPaths = {
    '/api/auth/login',
    '/api/auth/register',
    '/api/auth/refresh',
  };
  static const _logoutPath = '/api/auth/logout';
  static const _retriedKey = 'authRetried';

  bool _isPublic(RequestOptions o) => _publicPaths.contains(o.path);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (!_isPublic(options)) {
      // Kalau refresh sedang berjalan, tunggu dulu daripada pasti mendapat 401
      // dengan token yang akan segera basi.
      final pending = _refresher.inFlight;
      if (pending != null) {
        try {
          await pending;
        } on Object {
          // Refresh gagal: lanjutkan; akibatnya ditangani di onError.
        }
      }
      final token = _store.current?.accessToken;
      if (token != null) options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final request = err.requestOptions;
    final retryable = err.response?.statusCode == 401 &&
        !_isPublic(request) &&
        request.extra[_retriedKey] != true;
    if (!retryable) return handler.next(err);

    AuthTokens? tokens;
    try {
      tokens = await _refresher.refreshAfterUnauthorized(_bearerOf(request));
    } on UnauthorizedFailure {
      return handler.next(err); // sesi berakhir: 401 asli sampai ke pemanggil
    } on ApiFailure catch (failure) {
      // Refresh gagal bukan karena token tidak sah (mis. tanpa jaringan).
      return handler.reject(
        DioException(
          requestOptions: request,
          type: DioExceptionType.unknown,
          error: failure,
        ),
      );
    }
    if (tokens == null) return handler.next(err); // memang tidak ada sesi

    request.extra[_retriedKey] = true; // cegah putaran tak berujung
    request.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
    if (request.path == _logoutPath) {
      // Body logout memuat refresh token. Setelah refresh, token di body itu
      // sudah diputar; ganti dengan yang baru agar logout mencabut sesi yang benar.
      request.data = {'refreshToken': tokens.refreshToken};
    }
    try {
      handler.resolve(await _dio.fetch<dynamic>(request));
    } on DioException catch (e) {
      handler.reject(e);
    }
  }

  String? _bearerOf(RequestOptions request) {
    final header = request.headers['Authorization'];
    if (header is String && header.startsWith('Bearer ')) {
      return header.substring('Bearer '.length);
    }
    return null;
  }
}