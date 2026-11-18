import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/storage/auth_tokens.dart';
import 'package:interval_app/core/storage/token_storage.dart';
import 'package:interval_app/features/auth/data/auth_repository.dart';
import 'package:interval_app/features/auth/domain/session_state.dart';
import 'package:interval_app/features/auth/domain/user_profile.dart';
import 'package:interval_app/features/auth/presentation/session_controller.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/in_memory_token_storage.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

const _user = UserProfile(
  id: 'u1',
  fullName: 'Budi',
  email: 'budi@example.com',
  timezone: 'Asia/Jakarta',
);
const _tokens = AuthTokens(accessToken: 'a', refreshToken: 'r');

Future<(ProviderContainer, AuthTokenStore)> _authenticated(
    AuthRepository repo,
    ) async {
  when(() => repo.fetchMe()).thenAnswer((_) async => _user);
  final store = AuthTokenStore(InMemoryTokenStorage(_tokens));
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      authRepositoryProvider.overrideWithValue(repo),
      authTokenStoreProvider.overrideWithValue(store),
    ],
  );
  addTearDown(container.dispose);

  final done = Completer<void>();
  container.listen<SessionState>(sessionProvider, (_, next) {
    if (next is SessionAuthenticated && !done.isCompleted) done.complete();
  }, fireImmediately: true);
  await done.future;
  return (container, store);
}

void main() {
  late _MockAuthRepository repo;

  setUp(() => repo = _MockAuthRepository());

  test('updateUser memperbarui profil di memori', () async {
    final (container, _) = await _authenticated(repo);
    const updated = UserProfile(
      id: 'u1',
      fullName: 'Budi Baru',
      email: 'budi@example.com',
      timezone: 'Asia/Makassar',
    );

    container.read(sessionProvider.notifier).updateUser(updated);

    expect(
      container.read(sessionProvider),
      isA<SessionAuthenticated>().having((s) => s.user, 'user', updated),
    );
  });

  test('signOutEverywhere berhasil: token dihapus dan keluar', () async {
    when(() => repo.logoutAll()).thenAnswer((_) async {});
    final (container, store) = await _authenticated(repo);

    await container.read(sessionProvider.notifier).signOutEverywhere();

    expect(store.current, isNull);
    expect(
      container.read(sessionProvider),
      isA<SessionUnauthenticated>().having((s) => s.expired, 'expired', false),
    );
  });

  test('signOutEverywhere gagal: kegagalan dilempar dan sesi dipertahankan', () async {
    when(() => repo.logoutAll()).thenAnswer((_) async => throw const NetworkFailure());
    final (container, store) = await _authenticated(repo);

    await expectLater(
      container.read(sessionProvider.notifier).signOutEverywhere(),
      throwsA(isA<NetworkFailure>()),
    );

    expect(store.current, _tokens);
    expect(container.read(sessionProvider), isA<SessionAuthenticated>());
  });
}