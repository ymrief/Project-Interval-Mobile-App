import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/time/clock.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/core/time/timer_factory.dart';
import 'package:interval_app/features/auth/presentation/current_user.dart';
import 'package:interval_app/features/dashboard/data/dashboard_cache.dart';
import 'package:interval_app/features/dashboard/data/dashboard_repository.dart';
import 'package:interval_app/features/dashboard/domain/today_dose.dart';
import 'package:interval_app/features/dashboard/presentation/dashboard_controller.dart';
import 'package:interval_app/features/tracking/data/tracking_repository.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';
import 'package:interval_app/features/tracking/domain/medication_log.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/dashboard_fixtures.dart';
import '../../helpers/fake_timers.dart';
import '../../helpers/in_memory_dashboard_cache.dart';

class _MockDashboardRepository extends Mock implements DashboardRepository {}

class _MockTrackingRepository extends Mock implements TrackingRepository {}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  late _MockDashboardRepository dashboard;
  late _MockTrackingRepository tracking;
  late FakeTimers timers;
  late DateTime now;

  setUpAll(initTimeSupport);
  setUpAll(() => registerFallbackValue(LogStatus.pending));

  setUp(() {
    dashboard = _MockDashboardRepository();
    tracking = _MockTrackingRepository();
    timers = FakeTimers();
    now = DateTime.utc(2026, 11, 12, 13); // 20:00 WIB, tanggal lokal 2026-11-12
  });

  void stubDashboard({List<TodayDose>? doses}) {
    when(() => dashboard.today()).thenAnswer(
          (_) async => doses ?? [fakeDose(logId: 'l1'), fakeDose(logId: 'l2', name: 'Amoxicillin')],
    );
    when(() => dashboard.summary()).thenAnswer((_) async => fakeSummary());
  }

  ProviderContainer container({String? userId = 'u1'}) {
    final c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        // 1. Repository.
        dashboardRepositoryProvider.overrideWithValue(dashboard),
        trackingRepositoryProvider.overrideWithValue(tracking),

        // 2. Session & context pengguna.
        currentUserIdProvider.overrideWithValue(userId),
        currentTimezoneProvider.overrideWithValue(
          userId == null ? null : 'Asia/Jakarta',
        ),

        // 3. Cache / storage.
        dashboardCacheProvider.overrideWithValue(InMemoryDashboardCache()),

        // 4. Waktu & timer deterministik.
        clockProvider.overrideWithValue(() => now),
        timerFactoryProvider.overrideWithValue(timers.call),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  /// Menunggu pemuatan awal (berjalan sendiri setelah build) selesai.
  Future<DashboardState> loaded(ProviderContainer c) {
    final done = Completer<DashboardState>();
    c.listen<DashboardState>(dashboardProvider, (_, next) {
      if (!next.loading && !done.isCompleted) done.complete(next);
    }, fireImmediately: true);
    return done.future;
  }

  TodayDose doseOf(ProviderContainer c, String id) =>
      c.read(dashboardProvider).doses!.firstWhere((d) => d.logId == id);

  group('memuat', () {
    test('memuat dosis dan ringkasan sekaligus, dan mencatat tanggal lokal', () async {
      stubDashboard();
      final c = container();

      final state = await loaded(c);

      expect(state.doses!.map((d) => d.logId), ['l1', 'l2']);
      expect(state.summary!.todayTakenCount, 2);
      expect(state.date, '2026-11-12');
    });

    test('gagal memuat awal: error tercatat dan bisa dicoba lagi', () async {
      when(() => dashboard.today()).thenAnswer((_) async => throw const NetworkFailure());
      when(() => dashboard.summary()).thenAnswer((_) async => fakeSummary());
      final c = container();

      final failed = await loaded(c);
      expect(failed.error, isA<NetworkFailure>());
      expect(failed.hasData, isFalse);

      stubDashboard();
      await c.read(dashboardProvider.notifier).refresh();

      expect(c.read(dashboardProvider).error, isNull);
      expect(c.read(dashboardProvider).hasData, isTrue);
    });

    test('tanpa pengguna: tidak memuat apa pun', () async {
      final c = container(userId: null);

      c.read(dashboardProvider);
      await pumpEventQueue();

      verifyNever(() => dashboard.today());
      expect(c.read(dashboardProvider).hasData, isFalse);
    });
  });

  group('setStatus (optimistic update)', () {
    test('langsung berubah sebelum server menjawab, lalu ringkasan diambil ulang', () async {
      stubDashboard();
      final reply = Completer<MedicationLog>();
      when(() => tracking.setStatus('l1', LogStatus.taken)).thenAnswer((_) => reply.future);
      final c = container();
      await loaded(c);
      final notifier = c.read(dashboardProvider.notifier);

      final result = notifier.setStatus(doseOf(c, 'l1'), LogStatus.taken);

      // Server belum menjawab, tetapi tampilan sudah berubah.
      var state = c.read(dashboardProvider);
      expect(doseOf(c, 'l1').status, LogStatus.taken);
      expect(state.summary!.todayTakenCount, 3);
      expect(state.summary!.todayPendingCount, 2);
      expect(state.busy, {'l1'});

      reply.complete(fakeLog('l1', LogStatus.taken, actionAt: DateTime.utc(2026, 11, 12, 13, 5)));
      expect(await result, isNull);

      state = c.read(dashboardProvider);
      expect(state.busy, isEmpty);
      expect(doseOf(c, 'l1').actionAt, DateTime.utc(2026, 11, 12, 13, 5)); // dari server
      verify(() => dashboard.summary()).called(2); // awal + sesudah sukses
    });

    test('server menolak (422): dosis dan hitungan dikembalikan, lalu disinkronkan', () async {
      stubDashboard();
      when(() => tracking.setStatus('l1', LogStatus.pending)).thenAnswer(
            (_) async => throw const ValidationFailure(
          fieldErrors: {'status': 'Cannot revert to PENDING after the missed threshold has passed'},
        ),
      );
      stubDashboard(doses: [fakeDose(logId: 'l1', status: LogStatus.taken)]);
      final c = container();
      await loaded(c);
      final before = c.read(dashboardProvider).summary!;

      final failure = await c
          .read(dashboardProvider.notifier)
          .setStatus(doseOf(c, 'l1'), LogStatus.pending);

      expect(failure, isA<ValidationFailure>());
      expect(doseOf(c, 'l1').status, LogStatus.taken);
      expect(c.read(dashboardProvider).summary!.todayTakenCount, before.todayTakenCount);
      expect(c.read(dashboardProvider).busy, isEmpty);
      await pumpEventQueue();
      verify(() => dashboard.today()).called(2); // data disinkronkan ulang
    });

    test('jaringan putus: dikembalikan dan TIDAK memuat ulang', () async {
      stubDashboard();
      when(() => tracking.setStatus('l1', LogStatus.taken))
          .thenAnswer((_) async => throw const NetworkFailure());
      final c = container();
      await loaded(c);

      final failure = await c
          .read(dashboardProvider.notifier)
          .setStatus(doseOf(c, 'l1'), LogStatus.taken);

      expect(failure, isA<NetworkFailure>());
      expect(doseOf(c, 'l1').status, LogStatus.pending);
      await pumpEventQueue();
      verify(() => dashboard.today()).called(1);
    });

    test('ketukan ganda saat masih berjalan diabaikan', () async {
      stubDashboard();
      final reply = Completer<MedicationLog>();
      when(() => tracking.setStatus('l1', LogStatus.taken)).thenAnswer((_) => reply.future);
      final c = container();
      await loaded(c);
      final notifier = c.read(dashboardProvider.notifier);

      final first = notifier.setStatus(doseOf(c, 'l1'), LogStatus.taken);
      final second = await notifier.setStatus(doseOf(c, 'l1'), LogStatus.skipped);
      reply.complete(fakeLog('l1', LogStatus.taken));
      await first;

      expect(second, isNull);
      verify(() => tracking.setStatus('l1', any())).called(1);
    });

    test('status yang sama tidak memanggil server', () async {
      stubDashboard();
      final c = container();
      await loaded(c);

      await c.read(dashboardProvider.notifier).setStatus(doseOf(c, 'l1'), LogStatus.pending);

      verifyNever(() => tracking.setStatus(any(), any()));
    });

    test('dua dosis sekaligus: kegagalan satu tidak membatalkan yang lain', () async {
      stubDashboard();
      final slow = Completer<MedicationLog>();
      when(() => tracking.setStatus('l1', LogStatus.taken)).thenAnswer((_) => slow.future);
      when(() => tracking.setStatus('l2', LogStatus.skipped))
          .thenAnswer((_) async => throw const NetworkFailure());
      final c = container();
      await loaded(c);
      final notifier = c.read(dashboardProvider.notifier);

      final first = notifier.setStatus(doseOf(c, 'l1'), LogStatus.taken);
      await notifier.setStatus(doseOf(c, 'l2'), LogStatus.skipped); // gagal -> rollback

      expect(doseOf(c, 'l2').status, LogStatus.pending);
      expect(doseOf(c, 'l1').status, LogStatus.taken); // masih optimistik
      expect(c.read(dashboardProvider).busy, {'l1'});

      slow.complete(fakeLog('l1', LogStatus.taken));
      await first;
      expect(c.read(dashboardProvider).busy, isEmpty);
    });

    test('muat ulang di tengah permintaan tidak membuat dosis berkedip ke status lama', () async {
      stubDashboard(); // server masih menjawab PENDING
      final reply = Completer<MedicationLog>();
      when(() => tracking.setStatus('l1', LogStatus.taken)).thenAnswer((_) => reply.future);
      final c = container();
      await loaded(c);
      final notifier = c.read(dashboardProvider.notifier);

      final change = notifier.setStatus(doseOf(c, 'l1'), LogStatus.taken);
      await notifier.refresh();

      expect(doseOf(c, 'l1').status, LogStatus.taken);

      reply.complete(fakeLog('l1', LogStatus.taken));
      await change;
    });
  });

  group('muat ulang otomatis', () {
    Future<void> backgroundThenResume() async {
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        binding.handleAppLifecycleStateChanged(state);
      }
      await pumpEventQueue();
    }

    test('kembali ke foreground memuat ulang tanpa menghapus data lama', () async {
      stubDashboard();
      final c = container();
      await loaded(c);
      final seenLoading = <bool>[];
      c.listen<DashboardState>(dashboardProvider, (_, next) => seenLoading.add(next.loading));

      await backgroundThenResume();

      verify(() => dashboard.today()).called(2);
      expect(seenLoading, everyElement(isFalse)); // hari sama: data lama tetap tampil
      expect(c.read(dashboardProvider).hasData, isTrue);
    });

    test('timer tengah malam dijadwalkan di zona profil (+2 detik)', () async {
      now = DateTime.utc(2026, 11, 12, 16); // 23:00 WIB
      stubDashboard();
      final c = container();
      await loaded(c);

      expect(timers.active.duration, const Duration(hours: 1, seconds: 2));
    });

    test('tengah malam terlewati: memuat hari baru dari awal dan menjadwalkan ulang', () async {
      now = DateTime.utc(2026, 11, 12, 16, 59, 30);
      stubDashboard(doses: [fakeDose(logId: 'kemarin', name: 'Paracetamol')]);
      final c = container();
      await loaded(c);
      expect(c.read(dashboardProvider).date, '2026-11-12');

      // Melewati tengah malam WIB (17:00 UTC).
      now = DateTime.utc(2026, 11, 12, 17, 0, 3);
      stubDashboard(doses: [fakeDose(logId: 'hariIni', name: 'Amoxicillin')]);
      final seenDoses = <List<TodayDose>?>[];
      c.listen<DashboardState>(dashboardProvider, (_, next) => seenDoses.add(next.doses));

      timers.created.first.fire();
      await pumpEventQueue();

      final state = c.read(dashboardProvider);
      expect(state.date, '2026-11-13');
      expect(state.doses!.single.logId, 'hariIni');
      // Data kemarin dibuang lebih dulu, tidak ditampilkan sambil menunggu.
      expect(seenDoses.first, isNull);
      expect(timers.created.length, 2);
      expect(timers.active.duration, const Duration(hours: 23, minutes: 59, seconds: 59));
    });

    test('timer dibatalkan saat provider dibuang', () async {
      stubDashboard();
      final c = container();
      await loaded(c);
      final timer = timers.active;

      c.dispose();

      expect(timer.isActive, isFalse);
    });
  });
}