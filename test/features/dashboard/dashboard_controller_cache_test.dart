import 'dart:async';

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
import 'package:mocktail/mocktail.dart';

import '../../helpers/dashboard_fixtures.dart';
import '../../helpers/fake_timers.dart';
import '../../helpers/in_memory_dashboard_cache.dart';

class _MockDashboardRepository extends Mock implements DashboardRepository {}

class _MockTrackingRepository extends Mock implements TrackingRepository {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockDashboardRepository dashboard;
  late _MockTrackingRepository tracking;
  late InMemoryDashboardCache cache;
  late FakeTimers timers;
  late DateTime now;

  setUpAll(initTimeSupport);

  setUp(() {
    dashboard = _MockDashboardRepository();
    tracking = _MockTrackingRepository();
    cache = InMemoryDashboardCache();
    timers = FakeTimers();
    now = DateTime.utc(2026, 11, 12, 13); // 20:00 WIB, tanggal lokal 2026-11-12
  });

  CachedDashboard cached({
    String userId = 'u1',
    String date = '2026-11-12',
    List<TodayDose>? doses,
  }) =>
      CachedDashboard(
        userId: userId,
        date: date,
        savedAt: DateTime.utc(2026, 11, 12, 12, 30),
        doses: doses ?? [fakeDose(logId: 'dari-cache', name: 'Dari cache')],
        summary: fakeSummary(taken: 9),
      );

  void stubServer({List<TodayDose>? doses}) {
    when(() => dashboard.today())
        .thenAnswer((_) async => doses ?? [fakeDose(logId: 'dari-server', name: 'Dari server')]);
    when(() => dashboard.summary()).thenAnswer((_) async => fakeSummary(taken: 2));
  }

  void stubServerDown() {
    when(() => dashboard.today()).thenAnswer((_) async => throw const NetworkFailure());
    when(() => dashboard.summary()).thenAnswer((_) async => fakeSummary());
  }

  ProviderContainer container() {
    final c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        dashboardRepositoryProvider.overrideWithValue(dashboard),
        trackingRepositoryProvider.overrideWithValue(tracking),
        dashboardCacheProvider.overrideWithValue(cache),
        currentUserIdProvider.overrideWithValue('u1'),
        currentTimezoneProvider.overrideWithValue('Asia/Jakarta'),
        clockProvider.overrideWithValue(() => now),
        timerFactoryProvider.overrideWithValue(timers.call),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<DashboardState> loaded(ProviderContainer c) {
    final done = Completer<DashboardState>();
    c.listen<DashboardState>(dashboardProvider, (_, next) {
      if (!next.loading && !done.isCompleted) done.complete(next);
    }, fireImmediately: true);
    return done.future;
  }

  test('tanpa cache: memuat dari server dan menulis cache', () async {
    stubServer();
    final c = container();

    final state = await loaded(c);

    expect(state.stale, isFalse);
    expect(cache.value, isNotNull);
    expect(cache.value!.userId, 'u1');
    expect(cache.value!.date, '2026-11-12');
    expect(cache.value!.doses.single.logId, 'dari-server');
  });

  test('cache sah: tampil langsung (basi), lalu diganti data server', () async {
    cache.value = cached();
    final reply = Completer<List<TodayDose>>();
    when(() => dashboard.today()).thenAnswer((_) => reply.future);
    when(() => dashboard.summary()).thenAnswer((_) async => fakeSummary(taken: 2));
    final c = container();
    c.read(dashboardProvider);
    await pumpEventQueue();

    // Server belum menjawab, tetapi dosis dari cache sudah tampil.
    var state = c.read(dashboardProvider);
    expect(state.doses!.single.logId, 'dari-cache');
    expect(state.stale, isTrue);
    expect(state.updatedAt, DateTime.utc(2026, 11, 12, 12, 30));
    expect(state.loading, isFalse);

    reply.complete([fakeDose(logId: 'dari-server')]);
    await pumpEventQueue();

    state = c.read(dashboardProvider);
    expect(state.doses!.single.logId, 'dari-server');
    expect(state.stale, isFalse);
    expect(state.summary!.todayTakenCount, 2);
  });

  test('server gagal tetapi ada cache: data cache tetap tampil, tanpa layar error', () async {
    cache.value = cached();
    stubServerDown();
    final c = container();

    final state = await loaded(c);
    await pumpEventQueue();

    expect(c.read(dashboardProvider).doses!.single.logId, 'dari-cache');
    expect(c.read(dashboardProvider).stale, isTrue);
    expect(c.read(dashboardProvider).error, isNull);
    expect(state.hasData, isTrue);
  });

  test('server gagal dan tidak ada cache: layar error', () async {
    stubServerDown();
    final c = container();

    final state = await loaded(c);

    expect(state.error, isA<NetworkFailure>());
    expect(state.hasData, isFalse);
  });

  test('cache milik pengguna lain tidak pernah tampil', () async {
    cache.value = cached(userId: 'orang-lain');
    stubServer();
    final c = container();

    await loaded(c);

    expect(c.read(dashboardProvider).doses!.single.logId, 'dari-server');
  });

  test('cache hari kemarin diabaikan', () async {
    cache.value = cached(date: '2026-11-11');
    final reply = Completer<List<TodayDose>>();
    when(() => dashboard.today()).thenAnswer((_) => reply.future);
    when(() => dashboard.summary()).thenAnswer((_) async => fakeSummary());
    final c = container();
    c.read(dashboardProvider);
    await pumpEventQueue();

    expect(c.read(dashboardProvider).doses, isNull); // memuat dari awal, tanpa data kemarin
    expect(c.read(dashboardProvider).loading, isTrue);
    reply.complete(const []);
  });

  test('muat ulang yang gagal menandai data basi, yang berhasil menghapus tandanya', () async {
    stubServer();
    final c = container();
    await loaded(c);
    final notifier = c.read(dashboardProvider.notifier);

    stubServerDown();
    final failure = await notifier.refresh();
    expect(failure, isA<NetworkFailure>());
    expect(c.read(dashboardProvider).stale, isTrue);
    expect(c.read(dashboardProvider).doses!.single.logId, 'dari-server'); // tetap tampil

    stubServer(doses: [fakeDose(logId: 'segar')]);
    await notifier.refresh();
    expect(c.read(dashboardProvider).stale, isFalse);
    expect(c.read(dashboardProvider).doses!.single.logId, 'segar');
  });

  test('menandai dosis: cache ditulis dengan status BARU hanya setelah server mengonfirmasi', () async {
    stubServer(doses: [fakeDose(logId: 'l1')]);
    final reply = Completer<void>();
    when(() => tracking.setStatus('l1', LogStatus.taken)).thenAnswer((_) async {
      await reply.future;
      return fakeLog('l1', LogStatus.taken, actionAt: DateTime.utc(2026, 11, 12, 13, 5));
    });
    final c = container();
    await loaded(c);
    final writesBefore = cache.writes;

    final change = c
        .read(dashboardProvider.notifier)
        .setStatus(c.read(dashboardProvider).doses!.single, LogStatus.taken);
    await pumpEventQueue();

    // Perubahan optimistik belum boleh tersimpan.
    expect(cache.writes, writesBefore);
    expect(cache.value!.doses.single.status, LogStatus.pending);

    reply.complete();
    await change;
    await pumpEventQueue();

    expect(cache.value!.doses.single.status, LogStatus.taken);
  });

  test('setStatus gagal: cache tidak berubah', () async {
    stubServer(doses: [fakeDose(logId: 'l1')]);
    when(() => tracking.setStatus('l1', LogStatus.taken))
        .thenAnswer((_) async => throw const NetworkFailure());
    final c = container();
    await loaded(c);

    await c
        .read(dashboardProvider.notifier)
        .setStatus(c.read(dashboardProvider).doses!.single, LogStatus.taken);
    await pumpEventQueue();

    expect(cache.value!.doses.single.status, LogStatus.pending);
  });
}