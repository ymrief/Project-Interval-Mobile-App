import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/app/app.dart';
import 'package:interval_app/core/config/api_base_url.dart';
import 'package:interval_app/core/config/env.dart';
import 'package:interval_app/core/config/server_probe.dart';
import 'package:interval_app/core/storage/token_storage.dart';
import 'package:interval_app/core/network/network_providers.dart';
import 'package:interval_app/features/auth/presentation/login_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/in_memory_token_storage.dart';

class _MemoryStore implements ApiBaseUrlStore {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String url) async => value = url;

  @override
  Future<void> clear() async => value = null;
}

class _FakeProbe implements ServerProbe {
  _FakeProbe(this.result);

  ProbeResult result;
  String? checked;

  @override
  Future<ProbeResult> check(String baseUrl) async {
    checked = baseUrl;
    return result;
  }
}

void main() {
  Future<ProviderContainer> pumpLogin(
      WidgetTester tester, {
        required Env env,
        required _MemoryStore store,
        required _FakeProbe probe,
      }) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          envProvider.overrideWithValue(env),
          authTokenStoreProvider.overrideWithValue(AuthTokenStore(InMemoryTokenStorage())),
          apiBaseUrlStoreProvider.overrideWithValue(store),
          serverProbeProvider.overrideWithValue(probe),
        ],
        child: const IntervalApp(),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(IntervalApp)));
  }

  const dev = Env(flavor: Flavor.dev, baseUrl: 'http://10.0.2.2:8080');
  const prod = Env(flavor: Flavor.prod, baseUrl: 'https://api.interval.example');

  testWidgets('dev: tombol Server tampil di layar login dengan alamat saat ini', (tester) async {
    await pumpLogin(tester, env: dev, store: _MemoryStore(), probe: _FakeProbe(const ProbeResult(reachable: true, message: 'ok')));

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Server: http://10.0.2.2:8080'), findsOneWidget);
  });

  testWidgets('PROD: tidak ada tombol Server sama sekali', (tester) async {
    await pumpLogin(tester, env: prod, store: _MemoryStore(), probe: _FakeProbe(const ProbeResult(reachable: true, message: 'ok')));

    expect(find.byKey(const Key('server_address_button')), findsNothing);
  });

  testWidgets('uji koneksi menampilkan hasil untuk alamat yang sudah dinormalkan', (tester) async {
    final probe = _FakeProbe(const ProbeResult(reachable: false, message: 'Tidak bisa menyambung.'));
    await pumpLogin(tester, env: dev, store: _MemoryStore(), probe: probe);

    await tester.tap(find.byKey(const Key('server_address_button')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('server_url_field')), '192.168.1.23:8080');
    await tester.tap(find.byKey(const Key('server_probe_button')));
    await tester.pumpAndSettle();

    expect(probe.checked, 'http://192.168.1.23:8080');
    expect(find.text('Tidak bisa menyambung.'), findsOneWidget);
  });

  testWidgets('simpan: alamat dipakai Dio dan tampil di tombol', (tester) async {
    final store = _MemoryStore();
    final container = await pumpLogin(
      tester,
      env: dev,
      store: store,
      probe: _FakeProbe(const ProbeResult(reachable: true, message: 'ok')),
    );

    await tester.tap(find.byKey(const Key('server_address_button')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('server_url_field')), '192.168.1.23:8080');
    await tester.tap(find.byKey(const Key('server_save_button')));
    await tester.pumpAndSettle();

    expect(store.value, 'http://192.168.1.23:8080');
    expect(container.read(dioProvider).options.baseUrl, 'http://192.168.1.23:8080');
    expect(find.text('Server: http://192.168.1.23:8080'), findsOneWidget);
  });

  testWidgets('alamat tidak sah ditolak di dialog', (tester) async {
    final store = _MemoryStore();
    await pumpLogin(tester, env: dev, store: store, probe: _FakeProbe(const ProbeResult(reachable: true, message: 'ok')));

    await tester.tap(find.byKey(const Key('server_address_button')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('server_url_field')), 'ftp://x');
    await tester.tap(find.byKey(const Key('server_save_button')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Alamat tidak valid'), findsOneWidget);
    expect(store.value, isNull);
  });

  testWidgets('setel ulang kembali ke alamat bawaan', (tester) async {
    final store = _MemoryStore()..value = 'http://192.168.1.23:8080';
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          envProvider.overrideWithValue(dev),
          authTokenStoreProvider.overrideWithValue(AuthTokenStore(InMemoryTokenStorage())),
          apiBaseUrlStoreProvider.overrideWithValue(store),
          savedApiBaseUrlProvider.overrideWithValue('http://192.168.1.23:8080'),
        ],
        child: const IntervalApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('server_address_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('server_reset_button')));
    await tester.pumpAndSettle();

    expect(store.value, isNull);
    expect(find.text('Server: http://10.0.2.2:8080'), findsOneWidget);
  });
}