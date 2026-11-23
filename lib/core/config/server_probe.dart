import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ProbeResult {
  const ProbeResult({required this.reachable, required this.message});

  final bool reachable;
  final String message;
}

abstract interface class ServerProbe {
  Future<ProbeResult> check(String baseUrl);
}

/// Mencoba menyambung ke server. Jawaban HTTP APA PUN (termasuk 401) berarti
/// server terjangkau; yang diuji di sini adalah jaringannya, bukan login.
class DioServerProbe implements ServerProbe {
  const DioServerProbe();

  @override
  Future<ProbeResult> check(String baseUrl) async {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 4),
        sendTimeout: const Duration(seconds: 4),
        receiveTimeout: const Duration(seconds: 4),
        validateStatus: (_) => true, // 401 pun dianggap jawaban
      ),
    );
    try {
      final response = await dio.get<Object?>('/api/users/me');
      return ProbeResult(
        reachable: true,
        message: 'Terhubung. Server menjawab (kode ${response.statusCode}).',
      );
    } on DioException catch (e) {
      return ProbeResult(reachable: false, message: _explain(e));
    } finally {
      dio.close();
    }
  }

  String _explain(DioException e) => switch (e.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout =>
    'Tidak ada jawaban (waktu habis). Periksa: IP komputer benar, ponsel '
        'dan komputer di Wi-Fi yang sama, data seluler dimatikan, dan '
        'firewall mengizinkan port ini.',
    DioExceptionType.connectionError =>
    'Tidak bisa menyambung. Periksa: Docker berjalan dan port '
        'dipublikasikan ke 0.0.0.0, alamat dan port benar, dan firewall '
        'Windows mengizinkan koneksi masuk.',
    _ => 'Gagal: ${e.message ?? e.type.name}',
  };
}

final serverProbeProvider = Provider<ServerProbe>((ref) => const DioServerProbe());