import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/app/app.dart';
import 'package:interval_app/core/config/env.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/storage/auth_tokens.dart';
import 'package:interval_app/core/storage/token_storage.dart';
import 'package:interval_app/core/time/clock.dart';
import 'package:interval_app/core/time/device_timezone.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/core/time/timer_factory.dart';
import 'package:interval_app/features/auth/data/auth_repository.dart';
import 'package:interval_app/features/auth/domain/user_profile.dart';
import 'package:interval_app/features/auth/presentation/login_screen.dart';
import 'package:interval_app/features/dashboard/data/dashboard_cache.dart';
import 'package:interval_app/features/user/data/user_repository.dart';
import 'package:interval_app/l10n/app_localizations_id.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:interval_app/features/dashboard/data/dashboard_repository.dart';
import 'package:interval_app/features/notification/application/device_registration.dart';
import 'package:interval_app/features/notification/application/push_messaging.dart';
import '../../../helpers/fake_push.dart';
import '../../../helpers/fake_repositories.dart';
import '../../../helpers/fake_timers.dart';
import '../../../helpers/in_memory_dashboard_cache.dart';
import '../../../helpers/in_memory_token_storage.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockUserRepository extends Mock implements UserRepository {}

const _jakarta = UserProfile(
  id: 'u1',
  fullName: 'Budi Santoso',
  email: 'budi@example.com',
  timezone: 'Asia/Jakarta',
);

UserProfile _with({String? fullName, String? timezone}) => UserProfile(
  id: _jakarta.id,
  fullName: fullName ?? _jakarta.fullName,
  email: _jakarta.email,
  timezone: timezone ?? _jakarta.timezone,
);

Future<void> _pumpApp(
    WidgetTester tester, {
      required AuthRepository authRepo,
      required UserRepository userRepo,
      String? deviceTimezone,
    }) async {
  // Layar tinggi supaya semua tombol terlihat tanpa menggulir.
  await tester.binding.setSurfaceSize(const Size(800, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  when(() => authRepo.fetchMe()).thenAnswer((_) async => _jakarta);

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        // Flavor prod: kartu dev tools tidak tampil.
        envProvider.overrideWithValue(
          const Env(flavor: Flavor.prod, baseUrl: 'http://x'),
        ),
        authTokenStoreProvider.overrideWithValue(
          AuthTokenStore(
            InMemoryTokenStorage(
              const AuthTokens(accessToken: 'a', refreshToken: 'r'),
            ),
          ),
        ),
        authRepositoryProvider.overrideWithValue(authRepo),
        userRepositoryProvider.overrideWithValue(userRepo),
        dashboardRepositoryProvider.overrideWithValue(EmptyDashboardRepository()),
        pushMessagingProvider.overrideWithValue(FakePushMessaging()),
        deviceRegistrationProvider.overrideWithValue(FakeDeviceRegistration()),
        timerFactoryProvider.overrideWithValue(FakeTimers().call),
        dashboardCacheProvider.overrideWithValue(InMemoryDashboardCache()),
        // 12 Nov 2026 13:00 UTC = 20:00 di Jakarta, 21:00 di Makassar.
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 11, 12, 13)),
        deviceTimezoneReaderProvider.overrideWithValue(() async => deviceTimezone),
      ],
      child: const IntervalApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openProfile(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('home_profile_button')));
  await tester.pumpAndSettle();
}

void main() {
  final l10n = AppLocalizationsId();
  late _MockAuthRepository authRepo;
  late _MockUserRepository userRepo;

  setUpAll(initTimeSupport);

  setUp(() {
    authRepo = _MockAuthRepository();
    userRepo = _MockUserRepository();
  });

  void stubUpdate(UserProfile result) => when(
        () => userRepo.updateProfile(
      fullName: any(named: 'fullName'),
      timezone: any(named: 'timezone'),
    ),
  ).thenAnswer((_) async => result);

  group('profil', () {
    testWidgets('menampilkan data dan Simpan nonaktif sebelum ada perubahan', (tester) async {
      await _pumpApp(tester, authRepo: authRepo, userRepo: userRepo);
      await _openProfile(tester);

      expect(find.text('budi@example.com'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byKey(const Key('profile_save'))).onPressed,
        isNull,
      );
    });

    testWidgets('mengubah nama saja hanya mengirim fullName', (tester) async {
      stubUpdate(_with(fullName: 'Budi Baru'));
      await _pumpApp(tester, authRepo: authRepo, userRepo: userRepo);
      await _openProfile(tester);

      await tester.enterText(find.byKey(const Key('profile_name')), 'Budi Baru');
      await tester.pump();
      await tester.tap(find.byKey(const Key('profile_save')));
      await tester.pumpAndSettle();

      verify(() => userRepo.updateProfile(fullName: 'Budi Baru', timezone: null))
          .called(1);
      expect(find.text(l10n.profileSaved), findsOneWidget);
    });

    testWidgets('nama tidak valid ditolak di perangkat', (tester) async {
      await _pumpApp(tester, authRepo: authRepo, userRepo: userRepo);
      await _openProfile(tester);

      await tester.enterText(find.byKey(const Key('profile_name')), 'B');
      await tester.pump();
      await tester.tap(find.byKey(const Key('profile_save')));
      await tester.pumpAndSettle();

      expect(find.text(l10n.authValidationFullName), findsOneWidget);
      verifyNever(
            () => userRepo.updateProfile(
          fullName: any(named: 'fullName'),
          timezone: any(named: 'timezone'),
        ),
      );
    });

    testWidgets('mengganti zona waktu mengubah jam yang tampil', (tester) async {
      stubUpdate(_with(timezone: 'Asia/Makassar'));
      await _pumpApp(tester, authRepo: authRepo, userRepo: userRepo);
      await _openProfile(tester);
      expect(find.textContaining('20:00'), findsOneWidget); // Jakarta

      await tester.tap(find.byKey(const Key('profile_timezone')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('timezone_search')), 'makassar');
      await tester.pump();
      await tester.tap(find.text('Asia/Makassar'));
      await tester.pumpAndSettle();

      // Pratinjau langsung berubah, sebelum disimpan.
      expect(find.textContaining('21:00'), findsOneWidget);
      expect(find.text(l10n.profileTimezoneChangeNote), findsOneWidget);

      await tester.tap(find.byKey(const Key('profile_save')));
      await tester.pumpAndSettle();

      verify(() => userRepo.updateProfile(fullName: null, timezone: 'Asia/Makassar'))
          .called(1);
      expect(find.textContaining('21:00'), findsOneWidget);
      expect(find.text(l10n.profileTimezoneChangeNote), findsNothing);
    });

    testWidgets('server menolak zona waktu: pesan tampil di bawah zona', (tester) async {
      when(
            () => userRepo.updateProfile(
          fullName: any(named: 'fullName'),
          timezone: any(named: 'timezone'),
        ),
      ).thenAnswer(
            (_) async => throw const ValidationFailure(
          fieldErrors: {'timezone': 'Timezone is not a valid IANA zone id'},
        ),
      );
      await _pumpApp(tester, authRepo: authRepo, userRepo: userRepo);
      await _openProfile(tester);

      await tester.tap(find.byKey(const Key('profile_timezone')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Asia/Makassar'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile_save')));
      await tester.pumpAndSettle();

      expect(find.text(l10n.profileTimezoneRejected), findsOneWidget);
    });
  });

  group('banner zona waktu perangkat', () {
    testWidgets('muncul bila perangkat berbeda dari profil, lalu memperbarui', (tester) async {
      stubUpdate(_with(timezone: 'Asia/Makassar'));
      await _pumpApp(
        tester,
        authRepo: authRepo,
        userRepo: userRepo,
        deviceTimezone: 'Asia/Makassar',
      );

      expect(find.byKey(const Key('timezone_banner')), findsOneWidget);

      await tester.tap(find.byKey(const Key('timezone_banner_update')));
      await tester.pumpAndSettle();

      verify(() => userRepo.updateProfile(fullName: null, timezone: 'Asia/Makassar'))
          .called(1);
      expect(find.byKey(const Key('timezone_banner')), findsNothing);
    });

    testWidgets('tidak muncul bila zona sama', (tester) async {
      await _pumpApp(
        tester,
        authRepo: authRepo,
        userRepo: userRepo,
        deviceTimezone: 'Asia/Jakarta',
      );

      expect(find.byKey(const Key('timezone_banner')), findsNothing);
    });

    testWidgets('Abaikan menyembunyikan banner tanpa memanggil server', (tester) async {
      await _pumpApp(
        tester,
        authRepo: authRepo,
        userRepo: userRepo,
        deviceTimezone: 'Asia/Makassar',
      );

      await tester.tap(find.byKey(const Key('timezone_banner_dismiss')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('timezone_banner')), findsNothing);
      verifyNever(
            () => userRepo.updateProfile(
          fullName: any(named: 'fullName'),
          timezone: any(named: 'timezone'),
        ),
      );
    });
  });

  group('ganti kata sandi', () {
    Future<void> openChangePassword(WidgetTester tester) async {
      await _openProfile(tester);
      await tester.tap(find.byKey(const Key('profile_change_password')));
      await tester.pumpAndSettle();
    }

    testWidgets('konfirmasi tidak sama: ditolak tanpa memanggil server', (tester) async {
      await _pumpApp(tester, authRepo: authRepo, userRepo: userRepo);
      await openChangePassword(tester);

      await tester.enterText(find.byKey(const Key('password_current')), 'lama-12345');
      await tester.enterText(find.byKey(const Key('password_new')), 'baru-12345');
      await tester.enterText(find.byKey(const Key('password_confirm')), 'baru-99999');
      await tester.tap(find.byKey(const Key('password_submit')));
      await tester.pumpAndSettle();

      expect(find.text(l10n.passwordConfirmMismatch), findsOneWidget);
      verifyNever(
            () => userRepo.changePassword(
          currentPassword: any(named: 'currentPassword'),
          newPassword: any(named: 'newPassword'),
        ),
      );
    });

    testWidgets('berhasil: kembali ke profil dengan pesan', (tester) async {
      when(
            () => userRepo.changePassword(
          currentPassword: any(named: 'currentPassword'),
          newPassword: any(named: 'newPassword'),
        ),
      ).thenAnswer((_) async {});
      await _pumpApp(tester, authRepo: authRepo, userRepo: userRepo);
      await openChangePassword(tester);

      await tester.enterText(find.byKey(const Key('password_current')), 'lama-12345');
      await tester.enterText(find.byKey(const Key('password_new')), 'baru-12345');
      await tester.enterText(find.byKey(const Key('password_confirm')), 'baru-12345');
      await tester.tap(find.byKey(const Key('password_submit')));
      await tester.pumpAndSettle();

      verify(
            () => userRepo.changePassword(
          currentPassword: 'lama-12345',
          newPassword: 'baru-12345',
        ),
      ).called(1);
      expect(find.text(l10n.passwordChanged), findsOneWidget);
      expect(find.byKey(const Key('profile_save')), findsOneWidget);
    });

    testWidgets('kata sandi saat ini salah: pesan di bawah field', (tester) async {
      when(
            () => userRepo.changePassword(
          currentPassword: any(named: 'currentPassword'),
          newPassword: any(named: 'newPassword'),
        ),
      ).thenAnswer(
            (_) async => throw const ValidationFailure(
          fieldErrors: {'currentPassword': 'Password does not match'},
        ),
      );
      await _pumpApp(tester, authRepo: authRepo, userRepo: userRepo);
      await openChangePassword(tester);

      await tester.enterText(find.byKey(const Key('password_current')), 'salah-12345');
      await tester.enterText(find.byKey(const Key('password_new')), 'baru-12345');
      await tester.enterText(find.byKey(const Key('password_confirm')), 'baru-12345');
      await tester.tap(find.byKey(const Key('password_submit')));
      await tester.pumpAndSettle();

      expect(find.text(l10n.passwordCurrentIncorrect), findsOneWidget);
    });
  });

  group('keluar', () {
    testWidgets('keluar dari semua perangkat: konfirmasi lalu ke layar login', (tester) async {
      when(() => authRepo.logoutAll()).thenAnswer((_) async {});
      await _pumpApp(tester, authRepo: authRepo, userRepo: userRepo);
      await _openProfile(tester);

      await tester.tap(find.byKey(const Key('profile_logout_all')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('logout_all_confirm')));
      await tester.pumpAndSettle();

      verify(() => authRepo.logoutAll()).called(1);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('Batal pada konfirmasi tidak memanggil server', (tester) async {
      await _pumpApp(tester, authRepo: authRepo, userRepo: userRepo);
      await _openProfile(tester);

      await tester.tap(find.byKey(const Key('profile_logout_all')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.commonCancel));
      await tester.pumpAndSettle();

      verifyNever(() => authRepo.logoutAll());
      expect(find.byKey(const Key('profile_save')), findsOneWidget);
    });

    testWidgets('logout-all gagal: tetap masuk dan pesan tampil', (tester) async {
      when(() => authRepo.logoutAll()).thenAnswer((_) async => throw const NetworkFailure());
      await _pumpApp(tester, authRepo: authRepo, userRepo: userRepo);
      await _openProfile(tester);

      await tester.tap(find.byKey(const Key('profile_logout_all')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('logout_all_confirm')));
      await tester.pumpAndSettle();

      expect(find.text(l10n.failureNetwork), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
    });

    testWidgets('keluar biasa membawa ke layar login', (tester) async {
      when(() => authRepo.logout()).thenAnswer((_) async {});
      await _pumpApp(tester, authRepo: authRepo, userRepo: userRepo);
      await _openProfile(tester);

      await tester.tap(find.byKey(const Key('profile_logout')));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });
}