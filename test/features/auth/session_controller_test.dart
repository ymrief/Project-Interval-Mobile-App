import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/session_expired_signal.dart';
import 'package:interval_app/core/storage/auth_tokens.dart';
import 'package:interval_app/core/storage/token_storage.dart';
import 'package:interval_app/features/auth/data/auth_repository.dart';
import 'package:interval_app/features/auth/domain/session_state.dart';
import 'package:interval_app/features/auth/domain/user_profile.dart';
import 'package:interval_app/features/auth/presentation/session_controller.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/in_memory_token_storage.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

const _user = UserProfile(
  id: 'u1',
  fullName: 'Budi',
  email: 'budi@example.com',
  timezone: 'Asia/Jakarta',
);
const _tokens = AuthTokens(accessToken: 'a', refreshToken: 'r');

ProviderContainer _container(AuthRepository repo, AuthTokenStore store) {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      authRepositoryProvider.overrideWithValue(repo),
      authTokenStoreProvider.overrideWithValue(store),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

/// Menunggu sampai pemulihan sesi (yang berjalan sendiri setelah build) selesai.
Future<SessionState> _settled(ProviderContainer c) {
  final completer = Completer<SessionState>();
  c.listen<SessionState>(
    sessionProvider,
        (_, next) {
      if (next is! SessionLoading && !completer.isCompleted) {
        completer.complete(next);
      }
    },
    fireImmediately: true,
  );
  return completer.future;
}

void main() {
  late _MockAuthRepository repo;

  setUp(() => repo = _MockAuthRepository());

  group('memulihkan sesi saat mulai', () {
    test('tanpa token tersimpan: belum masuk dan tidak memanggil server', () async {
      final c = _container(repo, AuthTokenStore(InMemoryTokenStorage()));

      final state = await _settled(c);

      expect(
        state,
        isA<SessionUnauthenticated>().having((s) => s.expired, 'expired', false),
      );
      verifyNever(() => repo.fetchMe());
    });

    test('token sah: masuk dengan profil dari server', () async {
      when(() => repo.fetchMe()).thenAnswer((_) async => _user);
      final c = _container(repo, AuthTokenStore(InMemoryTokenStorage(_tokens)));

      final state = await _settled(c);

      expect(
        state,
        isA<SessionAuthenticated>().having((s) => s.user, 'user', _user),
      );
    });

    test('401: sesi dianggap berakhir', () async {
      when(() => repo.fetchMe()).thenAnswer((_) async => throw const UnauthorizedFailure());
      final c = _container(repo, AuthTokenStore(InMemoryTokenStorage(_tokens)));

      final state = await _settled(c);

      expect(
        state,
        isA<SessionUnauthenticated>().having((s) => s.expired, 'expired', true),
      );
    });

    test('jaringan putus: token dipertahankan dan bisa dicoba lagi', () async {
      when(() => repo.fetchMe()).thenAnswer((_) async => throw const NetworkFailure());
      final store = AuthTokenStore(InMemoryTokenStorage(_tokens));
      final c = _container(repo, store);

      expect(await _settled(c), isA<SessionRestoreFailed>());
      expect(store.current, _tokens);

      when(() => repo.fetchMe()).thenAnswer((_) async => _user);
      await c.read(sessionProvider.notifier).restore();

      expect(c.read(sessionProvider), isA<SessionAuthenticated>());
    });
  });

  group('masuk dan keluar', () {
    test('signIn lalu signOut', () async {
      when(() => repo.login(email: any(named: 'email'), password: any(named: 'password')))
          .thenAnswer((_) async => _user);
      when(() => repo.logout()).thenAnswer((_) async {});
      final c = _container(repo, AuthTokenStore(InMemoryTokenStorage()));
      await _settled(c);
      final notifier = c.read(sessionProvider.notifier);

      await notifier.signIn(email: 'budi@example.com', password: 'rahasia123');
      expect(c.read(sessionProvider), isA<SessionAuthenticated>());

      await notifier.signOut();
      expect(
        c.read(sessionProvider),
        isA<SessionUnauthenticated>().having((s) => s.expired, 'expired', false),
      );
      verify(() => repo.logout()).called(1);
    });

    test('sinyal sesi berakhir dari lapisan jaringan mengeluarkan pengguna', () async {
      when(() => repo.fetchMe()).thenAnswer((_) async => _user);
      final c = _container(repo, AuthTokenStore(InMemoryTokenStorage(_tokens)));
      await _settled(c);

      c.read(sessionExpiredSignalProvider).fire();

      expect(
        c.read(sessionProvider),
        isA<SessionUnauthenticated>().having((s) => s.expired, 'expired', true),
      );
    });
  });

  group('pendaftaran', () {
    void stubRegisterOk() => when(
          () => repo.register(
        fullName: any(named: 'fullName'),
        email: any(named: 'email'),
        password: any(named: 'password'),
        timezone: any(named: 'timezone'),
      ),
    ).thenAnswer((_) async => _user);

    test('berhasil dan langsung masuk', () async {
      stubRegisterOk();
      when(() => repo.login(email: any(named: 'email'), password: any(named: 'password')))
          .thenAnswer((_) async => _user);
      final c = _container(repo, AuthTokenStore(InMemoryTokenStorage()));
      await _settled(c);

      final outcome = await c.read(sessionProvider.notifier).register(
        fullName: 'Budi',
        email: 'budi@example.com',
        password: 'rahasia123',
      );

      expect(outcome, RegisterOutcome.signedIn);
      expect(c.read(sessionProvider), isA<SessionAuthenticated>());
    });

    test('akun dibuat tetapi masuk otomatis gagal', () async {
      stubRegisterOk();
      when(() => repo.login(email: any(named: 'email'), password: any(named: 'password')))
          .thenAnswer((_) async => throw const NetworkFailure());
      final c = _container(repo, AuthTokenStore(InMemoryTokenStorage()));
      await _settled(c);

      final outcome = await c.read(sessionProvider.notifier).register(
        fullName: 'Budi',
        email: 'budi@example.com',
        password: 'rahasia123',
      );

      expect(outcome, RegisterOutcome.accountCreatedOnly);
      expect(c.read(sessionProvider), isA<SessionUnauthenticated>());
    });

    test('pendaftaran ditolak: kegagalan diteruskan ke layar', () async {
      when(
            () => repo.register(
          fullName: any(named: 'fullName'),
          email: any(named: 'email'),
          password: any(named: 'password'),
          timezone: any(named: 'timezone'),
        ),
      ).thenAnswer((_) async => throw const ConflictFailure());
      final c = _container(repo, AuthTokenStore(InMemoryTokenStorage()));
      await _settled(c);

      await expectLater(
        c.read(sessionProvider.notifier).register(
          fullName: 'Budi',
          email: 'budi@example.com',
          password: 'rahasia123',
        ),
        throwsA(isA<ConflictFailure>()),
      );
    });
  });
}