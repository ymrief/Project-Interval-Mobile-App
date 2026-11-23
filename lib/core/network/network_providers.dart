import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/config/api_base_url.dart';
import 'package:interval_app/core/network/api_client.dart';
import 'package:interval_app/core/network/auth_interceptor.dart';
import 'package:interval_app/core/network/connectivity_interceptor.dart';
import 'package:interval_app/core/network/network_status.dart';
import 'package:interval_app/core/network/session_expired_signal.dart';
import 'package:interval_app/core/network/token_refresher.dart';
import 'package:interval_app/core/storage/token_storage.dart';

// Fungsi (bukan provider) supaya tiap Dio mendapat instance BaseOptions sendiri.
BaseOptions _baseOptions(String baseUrl) => BaseOptions(
  baseUrl: baseUrl,
  connectTimeout: const Duration(seconds: 10),
  sendTimeout: const Duration(seconds: 15),
  receiveTimeout: const Duration(seconds: 20),
  headers: {Headers.acceptHeader: Headers.jsonContentType},
);

final tokenRefresherProvider = Provider<TokenRefresher>((ref) {
  // Dio terpisah TANPA interceptor: refresh yang mendapat 401 tidak boleh
  // memicu refresh lagi.
  final bareDio = Dio(_baseOptions(ref.watch(apiBaseUrlProvider)));
  ref.onDispose(bareDio.close);
  return TokenRefresher(
    store: ref.watch(authTokenStoreProvider),
    client: ApiClient(bareDio),
    onSessionExpired: ref.watch(sessionExpiredSignalProvider).fire,
  );
});

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(_baseOptions(ref.watch(apiBaseUrlProvider)));
  dio.interceptors
  // Pertama, agar melihat hasil akhir setiap request (termasuk yang diulang
  // oleh AuthInterceptor setelah refresh).
    ..add(
      ConnectivityInterceptor(
            ({required online}) =>
            ref.read(networkOnlineProvider.notifier).report(online: online),
      ),
    )
    ..add(
      AuthInterceptor(
        dio: dio,
        store: ref.watch(authTokenStoreProvider),
        refresher: ref.watch(tokenRefresherProvider),
      ),
    );
  ref.onDispose(dio.close);
  return dio;
});

final apiClientProvider = Provider<ApiClient>(
      (ref) => ApiClient(ref.watch(dioProvider)),
);