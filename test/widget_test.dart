import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/app/app.dart';
import 'package:interval_app/core/config/env.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/storage/token_storage.dart';
import 'package:interval_app/features/auth/data/auth_repository.dart';
import 'package:interval_app/features/auth/presentation/login_screen.dart';
import 'package:interval_app/l10n/app_localizations_id.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/in_memory_token_storage.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

Widget _app(AuthRepository repo) => ProviderScope(
  retry: (_, _) => null,
  overrides: [
    envProvider.overrideWithValue(
      const Env(flavor: Flavor.dev, baseUrl: 'http://10.0.2.2:8080'),
    ),
    authTokenStoreProvider.overrideWithValue(
      AuthTokenStore(InMemoryTokenStorage()),
    ),
    authRepositoryProvider.overrideWithValue(repo),
  ],
  child: const IntervalApp(),
);

void main() {
  final l10n = AppLocalizationsId();

  testWidgets('tanpa sesi tersimpan: aplikasi membuka layar login', (tester) async {
    await tester.pumpWidget(_app(_MockAuthRepository()));
    await tester.pumpAndSettle();

    expect(find.byType(LoginScreen), findsOneWidget);
  });

  testWidgets('kolom kosong ditolak di perangkat tanpa memanggil server', (tester) async {
    final repo = _MockAuthRepository();
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();

    expect(find.text(l10n.authValidationRequired), findsWidgets);
    verifyNever(
          () => repo.login(email: any(named: 'email'), password: any(named: 'password')),
    );
  });

  testWidgets('kredensial salah menampilkan pesan Indonesia', (tester) async {
    final repo = _MockAuthRepository();
    when(
          () => repo.login(email: any(named: 'email'), password: any(named: 'password')),
    ).thenAnswer((_) async => throw const UnauthorizedFailure());
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('login_email')), 'budi@example.com');
    await tester.enterText(find.byKey(const Key('login_password')), 'salah-sandi');
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();

    expect(find.text(l10n.authLoginInvalidCredentials), findsOneWidget);
  });

  testWidgets('429 menampilkan lama tunggu', (tester) async {
    final repo = _MockAuthRepository();
    when(
          () => repo.login(email: any(named: 'email'), password: any(named: 'password')),
    ).thenAnswer(
          (_) async => throw const RateLimitedFailure(retryAfter: Duration(seconds: 45)),
    );
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('login_email')), 'budi@example.com');
    await tester.enterText(find.byKey(const Key('login_password')), 'apa-saja');
    await tester.tap(find.byKey(const Key('login_submit')));
    await tester.pumpAndSettle();

    expect(find.textContaining('45'), findsOneWidget);
  });
}