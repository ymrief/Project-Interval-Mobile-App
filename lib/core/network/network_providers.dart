import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/config/env.dart';
import 'package:interval_app/core/network/api_client.dart';

/// Tahap 3 menambahkan interceptor Bearer di sini. Refresh token memakai
/// instance Dio terpisah tanpa interceptor, agar tidak terjadi putaran tak berujung.
final dioProvider = Provider<Dio>((ref) {
  final env = ref.watch(envProvider);
  final dio = Dio(
    BaseOptions(
      baseUrl: env.baseUrl,
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      headers: {Headers.acceptHeader: Headers.jsonContentType},
    ),
  );
  ref.onDispose(dio.close);
  return dio;
});

final apiClientProvider = Provider<ApiClient>(
      (ref) => ApiClient(ref.watch(dioProvider)),
);