import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/app/app.dart';
import 'package:interval_app/core/config/env.dart';
import 'package:interval_app/core/storage/auth_tokens.dart';
import 'package:interval_app/core/storage/token_storage.dart';
import 'package:interval_app/core/time/clock.dart';
import 'package:interval_app/core/time/device_timezone.dart';
import 'package:interval_app/features/auth/data/auth_repository.dart';
import 'package:interval_app/features/auth/domain/user_profile.dart';
import 'package:interval_app/features/dashboard/data/dashboard_repository.dart';
import 'package:interval_app/features/notification/application/device_registration.dart';
import 'package:interval_app/features/notification/application/push_messaging.dart';
import 'package:interval_app/features/schedule/data/schedule_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:interval_app/core/time/timer_factory.dart';
import 'fake_push.dart';
import 'fake_timers.dart';
import 'fake_repositories.dart';
import 'in_memory_token_storage.dart';
import 'package:interval_app/features/dashboard/data/dashboard_cache.dart';
import 'in_memory_dashboard_cache.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

const testUser = UserProfile(
  id: 'u1',
  fullName: 'Budi Santoso',
  email: 'budi@example.com',
  timezone: 'Asia/Jakarta',
);

/// Memuat aplikasi penuh pada keadaan sudah masuk sebagai [testUser].
/// [overrides] menimpa bawaan, mis. repository tiruan fitur yang diuji.
Future<void> pumpAuthenticatedApp(
    WidgetTester tester, {
      DashboardRepository? dashboardRepository,
      ScheduleRepository? scheduleRepository,
      PushMessaging? push,
      DeviceRegistration? deviceRegistration,
      FakeTimers? timers,
      DashboardCache? dashboardCache,
      DateTime Function()? clock,
      List<Override> overrides = const [],
    }) async {
  // Layar tinggi supaya semua tombol terlihat tanpa menggulir.
  await tester.binding.setSurfaceSize(const Size(800, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final authRepo = MockAuthRepository();
  when(() => authRepo.fetchMe()).thenAnswer((_) async => testUser);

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
        // 1. Repository / Domain layer (auth wajib, sisanya fallback netral).
        authRepositoryProvider.overrideWithValue(authRepo),
        dashboardRepositoryProvider.overrideWithValue(
          dashboardRepository ?? EmptyDashboardRepository(),
        ),
        scheduleRepositoryProvider.overrideWithValue(
          scheduleRepository ?? EmptyScheduleRepository(),
        ),

        // 2. Platform & push messaging.
        pushMessagingProvider.overrideWithValue(push ?? FakePushMessaging()),
        deviceRegistrationProvider.overrideWithValue(
          deviceRegistration ?? FakeDeviceRegistration(),
        ),

        // 3. Cache / storage (tetap di memori agar tidak menyentuh storage asli).
        dashboardCacheProvider.overrideWithValue(
          dashboardCache ?? InMemoryDashboardCache(),
        ),

        // 4. Waktu, zona waktu, dan timer (deterministik untuk test).
        // 12 Nov 2026 13:00 UTC = 20:00 di Jakarta.
        clockProvider.overrideWithValue(() => DateTime.utc(2026, 11, 12, 13)),
        deviceTimezoneReaderProvider.overrideWithValue(() async => 'Asia/Jakarta'),
        // Timer tengah malam tidak boleh berjalan sungguhan di test.
        timerFactoryProvider.overrideWithValue((timers ?? FakeTimers()).call),
        ...overrides,
      ],
      child: const IntervalApp(),
    ),
  );
  await tester.pumpAndSettle();
}