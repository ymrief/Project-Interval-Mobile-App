import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/features/notification/application/device_registration.dart';
import 'package:interval_app/features/notification/application/dose_link_handler.dart';
import 'package:interval_app/features/notification/application/notification_coordinator.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fake_push.dart';

class _MockDeviceRegistration extends Mock implements DeviceRegistration {}

void main() {
  late FakePushMessaging push;
  late FakeLocalNotifier local;
  late _MockDeviceRegistration devices;
  late List<String> opened;
  late bool signedIn;

  setUp(() {
    push = FakePushMessaging();
    local = FakeLocalNotifier();
    devices = _MockDeviceRegistration();
    when(() => devices.sync()).thenAnswer((_) async {});
    opened = [];
    signedIn = true;
  });

  NotificationCoordinator coordinator() => NotificationCoordinator(
    push: push,
    local: local,
    devices: devices,
    isSignedIn: () => signedIn,
    openLog: opened.add,
  );

  group('start', () {
    test('menyiapkan notifikasi lokal', () async {
      await coordinator().start();

      expect(local.initialized, isTrue);
    });

    test('TERMINATED: notifikasi yang memulai aplikasi membuka dosisnya', () async {
      push.initial = reminder(logId: 'log-9');

      await coordinator().start();

      expect(opened, ['log-9']);
    });

    test('TERMINATED: tanpa medicationLogId tidak membuka apa pun', () async {
      push.initial = reminder(logId: null);

      await coordinator().start();

      expect(opened, isEmpty);
    });

    test('notifikasi lokal yang memulai aplikasi membuka dosisnya', () async {
      local.launch = 'log-3';

      await coordinator().start();

      expect(opened, ['log-3']);
    });
  });

  group('ketukan notifikasi', () {
    test('BACKGROUND: onMessageOpenedApp membuka dosis', () async {
      await coordinator().start();

      push.opened.add(reminder(logId: 'log-2'));
      await pumpEventQueue();

      expect(opened, ['log-2']);
    });

    test('FOREGROUND: ketukan notifikasi lokal membuka dosis', () async {
      await coordinator().start();

      local.taps.add('log-4');
      await pumpEventQueue();

      expect(opened, ['log-4']);
    });

    test('payload kosong diabaikan', () async {
      await coordinator().start();

      local.taps.add('');
      await pumpEventQueue();

      expect(opened, isEmpty);
    });
  });

  group('FOREGROUND', () {
    test('pesan FCM ditampilkan sendiri sebagai notifikasi lokal', () async {
      await coordinator().start();

      push.foreground.add(reminder());
      await pumpEventQueue();

      expect(local.shown, hasLength(1));
      expect(local.shown.single.body, 'Paracetamol, 1 tablet');
    });

    test('setelah keluar, pengingat tidak ditampilkan', () async {
      signedIn = false;
      await coordinator().start();

      push.foreground.add(reminder());
      await pumpEventQueue();

      expect(local.shown, isEmpty);
    });
  });

  group('pendaftaran perangkat', () {
    test('masuk: token didaftarkan', () async {
      final c = coordinator();
      await c.start();

      await c.onSignedIn();

      verify(() => devices.sync()).called(1);
    });

    test('token berganti: didaftarkan ulang', () async {
      final c = coordinator();
      await c.start();
      await c.onSignedIn();

      push.tokenRefresh.add('token-baru');
      await pumpEventQueue();

      verify(() => devices.sync()).called(2);
    });

    test('keluar: pergantian token tidak lagi didaftarkan', () async {
      final c = coordinator();
      await c.start();
      await c.onSignedIn();
      c.onSignedOut();

      push.tokenRefresh.add('token-baru');
      await pumpEventQueue();

      verify(() => devices.sync()).called(1);
    });

    test('masuk berulang tidak menumpuk pendengar token', () async {
      final c = coordinator();
      await c.start();
      await c.onSignedIn();
      await c.onSignedIn();

      push.tokenRefresh.add('token-baru');
      await pumpEventQueue();

      verify(() => devices.sync()).called(3); // 2 sinkron awal + 1 pergantian token
    });
  });

  test('setelah dispose, peristiwa diabaikan', () async {
    final c = coordinator();
    await c.start();
    c.dispose();

    push.opened.add(reminder(logId: 'log-5'));
    push.foreground.add(reminder());
    await pumpEventQueue();

    expect(opened, isEmpty);
    expect(local.shown, isEmpty);
  });

  group('DoseLinkHandler', () {
    late List<String> now;
    late List<String> afterStartup;
    late DoseLinkHandler handler;

    setUp(() {
      now = [];
      afterStartup = [];
      handler = DoseLinkHandler(openNow: now.add, openAfterStartup: afterStartup.add);
    });

    test('sudah masuk: dibuka langsung', () {
      handler.open('a', signedIn: true);

      expect(now, ['a']);
      expect(afterStartup, isEmpty);
    });

    test('belum masuk (cold start): ditahan lalu dibuka setelah masuk', () {
      handler.open('a', signedIn: false);
      expect(now, isEmpty);

      handler.onSignedIn();

      expect(afterStartup, ['a']);
    });

    test('hanya dibuka sekali', () {
      handler.open('a', signedIn: false);
      handler.onSignedIn();
      handler.onSignedIn();

      expect(afterStartup, ['a']);
    });

    test('sesi tidak pernah pulih: tujuan dibuang, tidak dibuka pada login berikutnya', () {
      handler.open('a', signedIn: false);
      handler.onSignedOut();

      handler.onSignedIn();

      expect(afterStartup, isEmpty);
    });

    test('tujuan terakhir yang menang', () {
      handler.open('a', signedIn: false);
      handler.open('b', signedIn: false);

      handler.onSignedIn();

      expect(afterStartup, ['b']);
    });
  });
}