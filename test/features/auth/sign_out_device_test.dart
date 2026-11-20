import 'dart:async';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/storage/auth_tokens.dart';
import 'package:interval_app/core/storage/token_storage.dart';
import 'package:interval_app/features/auth/data/auth_repository.dart';
import 'package:interval_app/features/auth/domain/session_state.dart';
import 'package:interval_app/features/auth/domain/user_profile.dart';
import 'package:interval_app/features/auth/presentation/session_controller.dart';
import 'package:interval_app/features/notification/application/device_registration.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/in_memory_token_storage.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockDeviceRegistration extends Mock implements DeviceRegistration {}

const _user = UserProfile(
  id: 'u1',
  fullName: 'Budi',
  email: 'budi@example.com',
  timezone: 'Asia/Jakarta',
);

void main() {
  late _MockAuthRepository repo;
  late _MockDeviceRegistration devices;

  setUp(() {
    repo = _MockAuthRepository();
    devices = _MockDeviceRegistration();
    when(() => repo.fetchMe()).thenAnswer((_) async => _user);
    when(() => repo.logout()).thenAnswer((_) async {});
    when(() => repo.logoutAll()).thenAnswer((_) async {});
    when(() => devices.unregister()).thenAnswer((_) async {});
    when(() => devices.sync()).thenAnswer((_) async {});
  });

  Future<ProviderContainer> signedIn() async {
    final c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(repo),
        authTokenStoreProvider.overrideWithValue(
          AuthTokenStore(
            InMemoryTokenStorage(const AuthTokens(accessToken: 'a', refreshToken: 'r')),
          ),
        ),
        deviceRegistrationProvider.overrideWithValue(devices),
      ],
    );
    addTearDown(c.dispose);
    final done = Completer<void>();
    c.listen<SessionState>(sessionProvider, (_, next) {
      if (next is SessionAuthenticated && !done.isCompleted) done.complete();
    }, fireImmediately: true);
    await done.future;
    return c;
  }

  test('keluar: perangkat dicabut SEBELUM sesi dicabut (butuh Bearer)', () async {
    final c = await signedIn();

    await c.read(sessionProvider.notifier).signOut();

    verifyInOrder([() => devices.unregister(), () => repo.logout()]);
    expect(c.read(sessionProvider), isA<SessionUnauthenticated>());
  });

  test('keluar tetap berhasil walau pencabutan perangkat melempar', () async {
    when(() => devices.unregister()).thenAnswer((_) async => throw StateError('gagal'));
    final c = await signedIn();

    await c.read(sessionProvider.notifier).signOut();

    verify(() => repo.logout()).called(1);
    expect(c.read(sessionProvider), isA<SessionUnauthenticated>());
  });

  test('keluar dari semua perangkat: perangkat ini dicabut lebih dulu', () async {
    final c = await signedIn();

    await c.read(sessionProvider.notifier).signOutEverywhere();

    verifyInOrder([() => devices.unregister(), () => repo.logoutAll()]);
    expect(c.read(sessionProvider), isA<SessionUnauthenticated>());
  });

  test('logout-all gagal: sesi tetap dan perangkat didaftarkan lagi', () async {
    when(() => repo.logoutAll()).thenAnswer((_) async => throw const NetworkFailure());
    final c = await signedIn();

    await expectLater(
      c.read(sessionProvider.notifier).signOutEverywhere(),
      throwsA(isA<NetworkFailure>()),
    );
    await pumpEventQueue();

    expect(c.read(sessionProvider), isA<SessionAuthenticated>());
    verify(() => devices.sync()).called(1);
  });

  test('keluar tetap berhasil walau pencabutan perangkat menggantung', () async {
    when(() => devices.unregister()).thenAnswer((_) => Completer<void>().future);
    final c = await signedIn();

    fakeAsync((async) {
      unawaited(c.read(sessionProvider.notifier).signOut());
      async.elapse(const Duration(seconds: 6));
      async.flushMicrotasks();
    });

    verify(() => repo.logout()).called(1);
    expect(c.read(sessionProvider), isA<SessionUnauthenticated>());
  });
}