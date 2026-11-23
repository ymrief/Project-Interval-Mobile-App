import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/config/server_probe.dart';

// DioServerProbe membuat Dio sendiri, jadi diuji lewat server lokal sungguhan
// pada port acak di komputer test (tanpa jaringan luar).
void main() {
  test('server menjawab 401: terjangkau', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) {
      request.response
        ..statusCode = 401
        ..headers.contentType = ContentType.json
        ..write(jsonEncode({'success': false, 'message': 'Unauthorized'}))
        ..close();
    });

    final result = await const DioServerProbe().check('http://127.0.0.1:${server.port}');

    expect(result.reachable, isTrue);
    expect(result.message, contains('401'));
  });

  test('port tertutup: tidak terjangkau dengan petunjuk yang bisa ditindaklanjuti', () async {
    // Ambil port bebas lalu tutup, sehingga tidak ada yang mendengarkan.
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final port = server.port;
    await server.close(force: true);

    final result = await const DioServerProbe().check('http://127.0.0.1:$port');

    expect(result.reachable, isFalse);
    expect(result.message, contains('Docker'));
    expect(result.message, contains('firewall'));
  });
}