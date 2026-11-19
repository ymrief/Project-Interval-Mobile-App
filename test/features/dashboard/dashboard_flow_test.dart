import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/features/dashboard/data/dashboard_repository.dart';
import 'package:interval_app/features/dashboard/domain/today_dose.dart';
import 'package:interval_app/features/tracking/data/tracking_repository.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';
import 'package:interval_app/features/tracking/domain/medication_log.dart';
import 'package:interval_app/l10n/app_localizations_id.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/dashboard_fixtures.dart';
import '../../helpers/fake_timers.dart';

class _MockDashboardRepository extends Mock implements DashboardRepository {}

class _MockTrackingRepository extends Mock implements TrackingRepository {}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final l10n = AppLocalizationsId();

  late _MockDashboardRepository dashboard;
  late _MockTrackingRepository tracking;
  late FakeTimers timers;

  setUpAll(initTimeSupport);

  setUp(() {
    dashboard = _MockDashboardRepository();
    tracking = _MockTrackingRepository();
    timers = FakeTimers();
  });

  void stubDashboard({List<TodayDose>? doses, double? weekly = 80}) {
    when(() => dashboard.today()).thenAnswer(
          (_) async => doses ?? [fakeDose(logId: 'l1'), fakeDose(logId: 'l2', name: 'Amoxicillin', scheduledAt: DateTime.utc(2026, 11, 12, 14))],
    );
    when(() => dashboard.summary()).thenAnswer((_) async => fakeSummary(weekly: weekly));
  }

  Future<void> openHome(WidgetTester tester, {DateTime Function()? clock}) =>
      pumpAuthenticatedApp(
        tester,
        dashboardRepository: dashboard,
        timers: timers,
        clock: clock,
        overrides: [trackingRepositoryProvider.overrideWithValue(tracking)],
      );

  Finder inTile(String logId, Finder matching) =>
      find.descendant(of: find.byKey(Key('today_dose_$logId')), matching: matching);

  Finder stat(String key, String text) =>
      find.descendant(of: find.byKey(Key(key)), matching: find.text(text));

  group('ringkasan', () {
    testWidgets('menampilkan hitungan hari ini dan adherence mingguan', (tester) async {
      stubDashboard();
      await openHome(tester);

      expect(stat('summary_taken', '2'), findsOneWidget);
      expect(stat('summary_pending', '3'), findsOneWidget);
      expect(stat('summary_missed', '1'), findsOneWidget);
      expect(stat('summary_weekly_adherence', '80%'), findsOneWidget);
      expect(stat('summary_active_meds', '3'), findsOneWidget);
    });

    testWidgets('adherence null tampil sebagai strip, BUKAN 0%', (tester) async {
      stubDashboard(weekly: null);
      await openHome(tester);

      expect(stat('summary_weekly_adherence', l10n.summaryNoValue), findsOneWidget);
      expect(find.text('0%'), findsNothing);
    });
  });

  group('daftar dosis', () {
    testWidgets('menampilkan jam di zona profil, nama, dan dosis', (tester) async {
      stubDashboard();
      await openHome(tester);

      expect(inTile('l1', find.text('20:00')), findsOneWidget);
      expect(inTile('l2', find.text('21:00')), findsOneWidget);
      expect(inTile('l2', find.text('Amoxicillin')), findsOneWidget);
      expect(inTile('l1', find.text('1 tablet')), findsOneWidget);
    });

    testWidgets('kosong: pesan', (tester) async {
      stubDashboard(doses: const []);
      await openHome(tester);

      expect(find.text(l10n.todayDosesEmpty), findsOneWidget);
    });

    testWidgets('gagal memuat: pesan dan coba lagi', (tester) async {
      when(() => dashboard.today()).thenAnswer((_) async => throw const NetworkFailure());
      when(() => dashboard.summary()).thenAnswer((_) async => fakeSummary());
      await openHome(tester);

      expect(find.text(l10n.todayDosesFailed), findsOneWidget);

      stubDashboard();
      await tester.tap(find.byKey(const Key('today_doses_retry')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('today_dose_l1')), findsOneWidget);
    });

    testWidgets('tombol sesuai status: belum, diminum, terlewat', (tester) async {
      stubDashboard(
        doses: [
          fakeDose(logId: 'p', status: LogStatus.pending),
          fakeDose(logId: 't', status: LogStatus.taken),
          fakeDose(logId: 'm', status: LogStatus.missed),
        ],
      );
      await openHome(tester);

      expect(find.byKey(const Key('dose_p_taken')), findsOneWidget);
      expect(find.byKey(const Key('dose_p_skip')), findsOneWidget);
      expect(find.byKey(const Key('dose_t_undo')), findsOneWidget);
      expect(find.byKey(const Key('dose_t_taken')), findsNothing);
      expect(inTile('m', find.text(l10n.doseActionTakenLate)), findsOneWidget);
      expect(find.byKey(const Key('dose_m_skip')), findsOneWidget);
    });
  });

  group('aksi cepat', () {
    testWidgets('menandai diminum mengubah dosis DAN ringkasan sebelum server menjawab', (tester) async {
      stubDashboard();
      final reply = Completer<MedicationLog>();
      when(() => tracking.setStatus('l1', LogStatus.taken)).thenAnswer((_) => reply.future);
      await openHome(tester);

      await tester.tap(find.byKey(const Key('dose_l1_taken')));
      await tester.pump();

      expect(inTile('l1', find.text(l10n.logStatusTaken)), findsOneWidget);
      expect(find.byKey(const Key('dose_l1_undo')), findsOneWidget);
      expect(stat('summary_taken', '3'), findsOneWidget);
      expect(stat('summary_pending', '2'), findsOneWidget);

      reply.complete(fakeLog('l1', LogStatus.taken));
      await tester.pumpAndSettle();

      verify(() => dashboard.summary()).called(2);
    });

    testWidgets('gagal karena jaringan: dikembalikan dan pesan tampil', (tester) async {
      stubDashboard();
      when(() => tracking.setStatus('l1', LogStatus.taken))
          .thenAnswer((_) async => throw const NetworkFailure());
      await openHome(tester);

      await tester.tap(find.byKey(const Key('dose_l1_taken')));
      await tester.pumpAndSettle();

      expect(inTile('l1', find.text(l10n.logStatusPending)), findsOneWidget);
      expect(stat('summary_taken', '2'), findsOneWidget);
      expect(find.text(l10n.failureNetwork), findsOneWidget);
    });

    testWidgets('batalkan setelah batas MISSED: pesan server dipetakan, status dikembalikan', (tester) async {
      stubDashboard(doses: [fakeDose(logId: 'l1', status: LogStatus.taken)]);
      when(() => tracking.setStatus('l1', LogStatus.pending)).thenAnswer(
            (_) async => throw const ValidationFailure(
          message: 'Invalid status transition',
          fieldErrors: {'status': 'Cannot revert to PENDING after the missed threshold has passed'},
        ),
      );
      await openHome(tester);

      await tester.tap(find.byKey(const Key('dose_l1_undo')));
      await tester.pumpAndSettle();

      expect(find.text(l10n.logStatusRejectedMissed), findsOneWidget);
      expect(inTile('l1', find.text(l10n.logStatusTaken)), findsOneWidget);
    });

    testWidgets('lewati lalu batalkan: dua perubahan berurutan', (tester) async {
      stubDashboard();
      when(() => tracking.setStatus('l1', LogStatus.skipped))
          .thenAnswer((_) async => fakeLog('l1', LogStatus.skipped));
      when(() => tracking.setStatus('l1', LogStatus.pending))
          .thenAnswer((_) async => fakeLog('l1', LogStatus.pending));
      await openHome(tester);

      // Server sesudah dosis dilewati.
      when(() => dashboard.summary())
          .thenAnswer((_) async => fakeSummary(skipped: 1, pending: 2));
      await tester.tap(find.byKey(const Key('dose_l1_skip')));
      await tester.pumpAndSettle();
      expect(inTile('l1', find.text(l10n.logStatusSkipped)), findsOneWidget);
      expect(stat('summary_skipped', '1'), findsOneWidget);

      // Server sesudah dibatalkan.
      when(() => dashboard.summary()).thenAnswer((_) async => fakeSummary());
      await tester.tap(find.byKey(const Key('dose_l1_undo')));
      await tester.pumpAndSettle();
      expect(inTile('l1', find.text(l10n.logStatusPending)), findsOneWidget);
      expect(stat('summary_skipped', '0'), findsOneWidget);
    });

    testWidgets('dosis terlewat ditandai diminum terlambat', (tester) async {
      stubDashboard(doses: [fakeDose(logId: 'm', status: LogStatus.missed)]);
      when(() => tracking.setStatus('m', LogStatus.taken))
          .thenAnswer((_) async => fakeLog('m', LogStatus.taken));
      await openHome(tester);

      await tester.tap(find.byKey(const Key('dose_m_taken')));
      await tester.pumpAndSettle();

      verify(() => tracking.setStatus('m', LogStatus.taken)).called(1);
      expect(inTile('m', find.text(l10n.logStatusTaken)), findsOneWidget);
    });
  });

  group('muat ulang otomatis', () {
    testWidgets('kembali ke foreground memuat ulang dan menampilkan perubahan dari luar', (tester) async {
      stubDashboard();
      await openHome(tester);
      expect(inTile('l1', find.text(l10n.logStatusPending)), findsOneWidget);

      // Status diubah dari tempat lain (mis. perangkat lain) saat aplikasi di background.
      stubDashboard(doses: [fakeDose(logId: 'l1', status: LogStatus.taken)]);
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
      await tester.pumpAndSettle();

      verify(() => dashboard.today()).called(2);
      expect(inTile('l1', find.text(l10n.logStatusTaken)), findsOneWidget);
    });

    testWidgets('tengah malam lokal: daftar hari lama diganti daftar hari baru', (tester) async {
      var now = DateTime.utc(2026, 11, 12, 16, 59); // 23:59 WIB
      stubDashboard(doses: [fakeDose(logId: 'kemarin', name: 'Paracetamol')]);
      await openHome(tester, clock: () => now);
      expect(find.text('Paracetamol'), findsOneWidget);

      now = DateTime.utc(2026, 11, 12, 17, 0, 3); // lewat tengah malam WIB
      stubDashboard(
        doses: [
          fakeDose(
            logId: 'hariIni',
            name: 'Amoxicillin',
            scheduledAt: DateTime.utc(2026, 11, 13, 1), // 08:00 WIB tanggal 13
          ),
        ],
      );
      timers.active.fire();
      await tester.pumpAndSettle();

      expect(find.text('Paracetamol'), findsNothing);
      expect(find.text('Amoxicillin'), findsOneWidget);
      expect(inTile('hariIni', find.text('08:00')), findsOneWidget);
    });
  });
}