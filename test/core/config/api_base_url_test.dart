import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/config/api_base_url.dart';
import 'package:interval_app/core/config/env.dart';
import 'package:interval_app/core/network/network_providers.dart';

class _MemoryStore implements ApiBaseUrlStore {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String url) async => value = url;

  @override
  Future<void> clear() async => value = null;
}

void main() {
  group('normalizeBaseUrl', () {
    test('menerima alamat lengkap dan tanpa skema', () {
      expect(normalizeBaseUrl('http://192.168.1.23:8080'), 'http://192.168.1.23:8080');
      expect(normalizeBaseUrl('192.168.1.23:8080'), 'http://192.168.1.23:8080');
      expect(normalizeBaseUrl('  http://10.0.2.2:8080  '), 'http://10.0.2.2:8080');
    });

    test('membuang path, query, dan slash akhir', () {
      expect(normalizeBaseUrl('http://192.168.1.23:8080/'), 'http://192.168.1.23:8080');
      expect(normalizeBaseUrl('http://192.168.1.23:8080/api?x=1'), 'http://192.168.1.23:8080');
    });

    test('https dipertahankan', () {
      expect(normalizeBaseUrl('https://api.example.com'), 'https://api.example.com');
    });

    test('menolak yang tidak sah', () {
      expect(normalizeBaseUrl(''), isNull);
      expect(normalizeBaseUrl('   '), isNull);
      expect(normalizeBaseUrl('ftp://192.168.1.23'), isNull);
      expect(normalizeBaseUrl('http://'), isNull);
    });
  });

  group('ApiBaseUrlController', () {
    const dev = Env(flavor: Flavor.dev, baseUrl: 'http://10.0.2.2:8080');
    const prod = Env(flavor: Flavor.prod, baseUrl: 'https://api.interval.example');

    ProviderContainer container(Env env, _MemoryStore store, {String? saved}) {
      final c = ProviderContainer(
        overrides: [
          envProvider.overrideWithValue(env),
          apiBaseUrlStoreProvider.overrideWithValue(store),
          savedApiBaseUrlProvider.overrideWithValue(saved),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('tanpa nilai tersimpan: memakai alamat dari Env', () {
      final c = container(dev, _MemoryStore());

      expect(c.read(apiBaseUrlProvider), 'http://10.0.2.2:8080');
    });

    test('nilai tersimpan menang atas Env (dev)', () {
      final c = container(dev, _MemoryStore(), saved: 'http://192.168.1.23:8080');

      expect(c.read(apiBaseUrlProvider), 'http://192.168.1.23:8080');
    });

    test('save: dinormalkan, disimpan, dan dipakai Dio', () async {
      final store = _MemoryStore();
      final c = container(dev, store);

      final ok = await c.read(apiBaseUrlProvider.notifier).save('192.168.1.23:8080');

      expect(ok, isTrue);
      expect(store.value, 'http://192.168.1.23:8080');
      expect(c.read(apiBaseUrlProvider), 'http://192.168.1.23:8080');
      expect(c.read(dioProvider).options.baseUrl, 'http://192.168.1.23:8080');
    });

    test('save dengan alamat tidak sah ditolak dan tidak menyimpan apa pun', () async {
      final store = _MemoryStore();
      final c = container(dev, store);

      final ok = await c.read(apiBaseUrlProvider.notifier).save('ftp://x');

      expect(ok, isFalse);
      expect(store.value, isNull);
      expect(c.read(apiBaseUrlProvider), 'http://10.0.2.2:8080');
    });

    test('reset mengembalikan alamat dari Env dan menghapus nilai tersimpan', () async {
      final store = _MemoryStore()..value = 'http://192.168.1.23:8080';
      final c = container(dev, store, saved: 'http://192.168.1.23:8080');

      await c.read(apiBaseUrlProvider.notifier).reset();

      expect(store.value, isNull);
      expect(c.read(apiBaseUrlProvider), 'http://10.0.2.2:8080');
    });

    test('PROD: save ditolak dan alamat tidak pernah berubah', () async {
      final store = _MemoryStore();
      final c = container(prod, store);

      final ok = await c.read(apiBaseUrlProvider.notifier).save('http://192.168.1.23:8080');

      expect(ok, isFalse);
      expect(store.value, isNull);
      expect(c.read(apiBaseUrlProvider), 'https://api.interval.example');
    });
  });
}