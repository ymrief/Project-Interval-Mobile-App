import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/page_response.dart';
import 'package:interval_app/core/network/patch_value.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/features/dashboard/data/dashboard_repository.dart';
import 'package:interval_app/features/medication/data/medication_repository.dart';
import 'package:interval_app/features/tracking/data/tracking_repository.dart';
import 'package:interval_app/features/tracking/domain/history_filter.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';
import 'package:interval_app/features/tracking/domain/medication_log.dart';
import 'package:interval_app/features/tracking/presentation/date_range_picker.dart';
import 'package:interval_app/l10n/app_localizations_id.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/dashboard_fixtures.dart';
import '../../helpers/fake_date_range_picker.dart';
import '../../helpers/medication_fixtures.dart';
import '../../helpers/tracking_fixtures.dart';

class _MockTrackingRepository extends Mock implements TrackingRepository {}

class _MockMedicationRepository extends Mock implements MedicationRepository {}

class _MockDashboardRepository extends Mock implements DashboardRepository {}

void main() {
  final l10n = AppLocalizationsId();
  late _MockTrackingRepository tracking;
  late _MockMedicationRepository meds;
  late _MockDashboardRepository dashboard;
  late FakeDateRangePicker picker;

  // Tanggal lokal hari ini: 2026-11-12 (13:00 UTC = 20:00 WIB).
  final last30 = DateRange(DateTime.utc(2026, 10, 14), DateTime.utc(2026, 11, 12));

  setUpAll(() {
    initTimeSupport();
    registerFallbackValue(last30);
    registerFallbackValue(const Keep<String>());
    registerFallbackValue(LogStatus.pending);
  });

  setUp(() {
    tracking = _MockTrackingRepository();
    meds = _MockMedicationRepository();
    dashboard = _MockDashboardRepository();
    picker = FakeDateRangePicker();
    when(() => dashboard.today()).thenAnswer((_) async => const []);
    when(() => dashboard.summary()).thenAnswer((_) async => fakeSummary());
  });

  PageResponse<MedicationLog> page(List<MedicationLog> items) => PageResponse(
    items: items,
    page: 0,
    size: 20,
    totalItems: items.length,
    totalPages: 1,
  );

  void stubList(List<MedicationLog> items) => when(
        () => tracking.list(
      page: any(named: 'page'),
      size: any(named: 'size'),
      range: any(named: 'range'),
      status: any(named: 'status'),
      medicationId: any(named: 'medicationId'),
    ),
  ).thenAnswer((_) async => page(items));

  Future<void> openHistory(WidgetTester tester) async {
    when(() => meds.list(page: any(named: 'page'), size: any(named: 'size'), active: any(named: 'active')))
        .thenAnswer((_) async => PageResponse(items: [fakeMedication()], page: 0, size: 100, totalItems: 1, totalPages: 1));
    await pumpAuthenticatedApp(
      tester,
      dashboardRepository: dashboard,
      overrides: [
        trackingRepositoryProvider.overrideWithValue(tracking),
        medicationRepositoryProvider.overrideWithValue(meds),
        dateRangePickerProvider.overrideWithValue(picker),
      ],
    );
    await tester.tap(find.byKey(const Key('home_history')));
    await tester.pumpAndSettle();
  }

  void verifyListed({DateRange? range, LogStatus? status, String? medicationId}) => verify(
        () => tracking.list(
      page: 0,
      size: 20,
      range: range ?? last30,
      status: status,
      medicationId: medicationId,
    ),
  ).called(1);

  group('daftar riwayat', () {
    testWidgets('menampilkan dosis dengan waktu zona profil, rentang eksplisit, dan total', (tester) async {
      stubList([
        fakeHistoryLog(id: 'l1', name: 'Paracetamol'),
        fakeHistoryLog(id: 'l2', name: 'Amoxicillin', status: LogStatus.missed, scheduledAt: DateTime.utc(2026, 11, 11, 1)),
      ]);
      await openHistory(tester);

      expect(find.text('Paracetamol'), findsOneWidget);
      expect(find.textContaining('12 Nov 2026 · 20:00'), findsOneWidget);
      expect(find.textContaining('11 Nov 2026 · 08:00'), findsOneWidget);
      expect(find.text(l10n.logStatusMissed), findsWidgets);
      expect(
        tester.widget<Text>(find.byKey(const Key('history_range_text'))).data,
        l10n.historyRangeText('14 Okt 2026', '12 Nov 2026'),
      );
      expect(find.text(l10n.historyTotal(2)), findsOneWidget);
      verifyListed();
    });

    testWidgets('kosong: pesan', (tester) async {
      stubList(const []);
      await openHistory(tester);

      expect(find.text(l10n.historyEmpty), findsOneWidget);
    });

    testWidgets('gagal memuat: pesan dan coba lagi', (tester) async {
      when(
            () => tracking.list(
          page: any(named: 'page'),
          size: any(named: 'size'),
          range: any(named: 'range'),
          status: any(named: 'status'),
          medicationId: any(named: 'medicationId'),
        ),
      ).thenAnswer((_) async => throw const NetworkFailure());
      await openHistory(tester);
      expect(find.text(l10n.failureNetwork), findsOneWidget);

      stubList([fakeHistoryLog()]);
      await tester.tap(find.text(l10n.commonRetry));
      await tester.pumpAndSettle();

      expect(find.text('Paracetamol'), findsOneWidget);
    });

    testWidgets('422 pada rentang: pesan rentang tidak valid', (tester) async {
      when(
            () => tracking.list(
          page: any(named: 'page'),
          size: any(named: 'size'),
          range: any(named: 'range'),
          status: any(named: 'status'),
          medicationId: any(named: 'medicationId'),
        ),
      ).thenAnswer(
            (_) async => throw const ValidationFailure(
          message: 'Invalid date range',
          fieldErrors: {'to': 'Date range must not exceed 366 days'},
        ),
      );
      await openHistory(tester);

      expect(find.text(l10n.historyRangeInvalid), findsOneWidget);
    });
  });

  group('filter', () {
    testWidgets('status: meminta status itu', (tester) async {
      stubList([fakeHistoryLog()]);
      await openHistory(tester);
      clearInteractions(tracking);

      await tester.tap(find.byKey(const Key('history_status_MISSED')));
      await tester.pumpAndSettle();

      verifyListed(status: LogStatus.missed);
    });

    testWidgets('preset 7 hari terakhir', (tester) async {
      stubList([fakeHistoryLog()]);
      await openHistory(tester);
      clearInteractions(tracking);

      await tester.tap(find.byKey(const Key('range_last7Days')));
      await tester.pumpAndSettle();

      verifyListed(range: DateRange(DateTime.utc(2026, 11, 6), DateTime.utc(2026, 11, 12)));
    });

    testWidgets('mendatang: menjangkau 2 hari ke depan (dosis yang belum waktunya)', (tester) async {
      stubList([fakeHistoryLog(status: LogStatus.pending)]);
      await openHistory(tester);
      clearInteractions(tracking);

      await tester.tap(find.byKey(const Key('range_upcoming')));
      await tester.pumpAndSettle();

      verifyListed(range: DateRange(DateTime.utc(2026, 11, 12), DateTime.utc(2026, 11, 14)));
    });

    testWidgets('rentang kustom yang sah diterapkan', (tester) async {
      stubList([fakeHistoryLog()]);
      final custom = DateRange(DateTime.utc(2026, 1, 1), DateTime.utc(2026, 3, 31));
      picker.result = custom;
      await openHistory(tester);
      clearInteractions(tracking);

      await tester.tap(find.byKey(const Key('range_custom')));
      await tester.pumpAndSettle();

      verifyListed(range: custom);
    });

    testWidgets('rentang lebih dari 366 hari ditolak tanpa memanggil server', (tester) async {
      stubList([fakeHistoryLog()]);
      picker.result = DateRange(DateTime.utc(2025, 1, 1), DateTime.utc(2026, 11, 12));
      await openHistory(tester);
      clearInteractions(tracking);

      await tester.tap(find.byKey(const Key('range_custom')));
      await tester.pumpAndSettle();

      expect(find.text(l10n.historyRangeTooLong), findsOneWidget);
      verifyNever(
            () => tracking.list(
          page: any(named: 'page'),
          size: any(named: 'size'),
          range: any(named: 'range'),
          status: any(named: 'status'),
          medicationId: any(named: 'medicationId'),
        ),
      );
    });

    testWidgets('obat: dialog memilih obat lalu memfilter', (tester) async {
      stubList([fakeHistoryLog()]);
      await openHistory(tester);
      clearInteractions(tracking);

      await tester.tap(find.byKey(const Key('history_medication')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('medication_option_m1')));
      await tester.pumpAndSettle();

      verifyListed(medicationId: 'm1');
      expect(find.text(l10n.historyMedicationLabel('Paracetamol')), findsOneWidget);
    });

    testWidgets('semua filter digabung dalam satu permintaan', (tester) async {
      stubList([fakeHistoryLog()]);
      await openHistory(tester);

      await tester.tap(find.byKey(const Key('history_status_SKIPPED')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('range_last7Days')));
      await tester.pumpAndSettle();
      clearInteractions(tracking);
      await tester.tap(find.byKey(const Key('history_medication')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('medication_option_m1')));
      await tester.pumpAndSettle();

      verifyListed(
        range: DateRange(DateTime.utc(2026, 11, 6), DateTime.utc(2026, 11, 12)),
        status: LogStatus.skipped,
        medicationId: 'm1',
      );
    });
  });

  group('detail dosis', () {
    Future<void> openDetail(WidgetTester tester, MedicationLog log) async {
      stubList([log]);
      when(() => tracking.get(log.id)).thenAnswer((_) async => log);
      await openHistory(tester);
      await tester.tap(find.byKey(Key('log_${log.id}')));
      await tester.pumpAndSettle();
    }

    MedicationLog Function(String id, LogStatus status) updated() =>
            (id, status) => fakeHistoryLog(id: id, status: status);

    testWidgets('PENDING: diminum dan lewati, tanpa batalkan', (tester) async {
      await openDetail(tester, fakeHistoryLog(status: LogStatus.pending));

      expect(find.byKey(const Key('log_action_TAKEN')), findsOneWidget);
      expect(find.byKey(const Key('log_action_SKIPPED')), findsOneWidget);
      expect(find.byKey(const Key('log_action_PENDING')), findsNothing);
    });

    testWidgets('TAKEN: lewati atau batalkan', (tester) async {
      await openDetail(tester, fakeHistoryLog(status: LogStatus.taken));

      expect(find.byKey(const Key('log_action_SKIPPED')), findsOneWidget);
      expect(
        find.descendant(of: find.byKey(const Key('log_action_PENDING')), matching: find.text(l10n.doseActionUndo)),
        findsOneWidget,
      );
    });

    testWidgets('MISSED: diminum terlambat atau lewati, TIDAK bisa kembali ke PENDING', (tester) async {
      await openDetail(tester, fakeHistoryLog(status: LogStatus.missed));

      expect(
        find.descendant(of: find.byKey(const Key('log_action_TAKEN')), matching: find.text(l10n.doseActionTakenLate)),
        findsOneWidget,
      );
      expect(find.byKey(const Key('log_action_SKIPPED')), findsOneWidget);
      expect(find.byKey(const Key('log_action_PENDING')), findsNothing);
    });

    testWidgets('CANCELLED: tanpa aksi dan catatan tidak bisa diubah', (tester) async {
      await openDetail(tester, fakeHistoryLog(status: LogStatus.cancelled, notes: 'Lama'));

      expect(find.byKey(const Key('log_cancelled_note')), findsOneWidget);
      expect(find.byKey(const Key('log_action_TAKEN')), findsNothing);
      expect(find.byKey(const Key('log_notes')), findsNothing);
      expect(find.byKey(const Key('log_notes_readonly')), findsOneWidget);
    });

    testWidgets('MISSED: catatan terkunci dengan penjelasan', (tester) async {
      await openDetail(tester, fakeHistoryLog(status: LogStatus.missed));

      expect(find.byKey(const Key('log_notes')), findsNothing);
      expect(find.byKey(const Key('log_notes_locked')), findsOneWidget);
    });

    testWidgets('menandai diminum terlambat mengirim TAKEN dan menyegarkan Beranda', (tester) async {
      final missed = fakeHistoryLog(status: LogStatus.missed);
      await openDetail(tester, missed);
      when(() => tracking.updateLog(any(), status: any(named: 'status'), notes: any(named: 'notes')))
          .thenAnswer((_) async => updated()('l1', LogStatus.taken));
      when(() => tracking.get('l1')).thenAnswer((_) async => updated()('l1', LogStatus.taken));
      clearInteractions(dashboard);

      await tester.tap(find.byKey(const Key('log_action_TAKEN')));
      await tester.pumpAndSettle();

      final captured = verify(
            () => tracking.updateLog('l1', status: captureAny(named: 'status'), notes: captureAny(named: 'notes')),
      ).captured;
      expect(captured[0], LogStatus.taken);
      expect(captured[1], isA<Keep<String>>());
      expect(find.text(l10n.logStatusUpdated), findsOneWidget);
      verify(() => dashboard.today()).called(greaterThanOrEqualTo(1)); // Beranda disegarkan
    });

    testWidgets('batalkan setelah batas MISSED: pesan server dipetakan', (tester) async {
      await openDetail(tester, fakeHistoryLog(status: LogStatus.taken));
      when(() => tracking.updateLog(any(), status: any(named: 'status'), notes: any(named: 'notes')))
          .thenAnswer(
            (_) async => throw const ValidationFailure(
          message: 'Invalid status transition',
          fieldErrors: {'status': 'Cannot revert to PENDING after the missed threshold has passed'},
        ),
      );

      await tester.tap(find.byKey(const Key('log_action_PENDING')));
      await tester.pumpAndSettle();

      expect(find.text(l10n.logStatusRejectedMissed), findsOneWidget);
      expect(
        find.descendant(of: find.byKey(const Key('log_status_chip')), matching: find.text(l10n.logStatusTaken)),
        findsOneWidget,
      );
    });

    testWidgets('mengisi catatan: mengirim status SAAT INI dan notes baru', (tester) async {
      await openDetail(tester, fakeHistoryLog(status: LogStatus.taken));
      when(() => tracking.updateLog(any(), status: any(named: 'status'), notes: any(named: 'notes')))
          .thenAnswer((_) async => fakeHistoryLog(notes: 'Sudah makan'));

      expect(
        tester.widget<FilledButton>(find.byKey(const Key('log_notes_save'))).onPressed,
        isNull, // belum ada perubahan
      );
      await tester.enterText(find.byKey(const Key('log_notes')), '  Sudah makan ');
      await tester.pump();
      await tester.tap(find.byKey(const Key('log_notes_save')));
      await tester.pumpAndSettle();

      final captured = verify(
            () => tracking.updateLog('l1', status: captureAny(named: 'status'), notes: captureAny(named: 'notes')),
      ).captured;
      expect(captured[0], LogStatus.taken); // status saat ini, bukan status baru
      expect(captured[1], isA<Assign<String>>());
      expect((captured[1] as Assign<String>).value, 'Sudah makan');
    });

    testWidgets('mengosongkan catatan mengirim Clear (null eksplisit)', (tester) async {
      await openDetail(tester, fakeHistoryLog(status: LogStatus.taken, notes: 'Lama'));
      when(() => tracking.updateLog(any(), status: any(named: 'status'), notes: any(named: 'notes')))
          .thenAnswer((_) async => fakeHistoryLog());

      await tester.enterText(find.byKey(const Key('log_notes')), '');
      await tester.pump();
      await tester.tap(find.byKey(const Key('log_notes_save')));
      await tester.pumpAndSettle();

      final captured = verify(
            () => tracking.updateLog('l1', status: captureAny(named: 'status'), notes: captureAny(named: 'notes')),
      ).captured;
      expect(captured[1], isA<Clear<String>>());
    });

    testWidgets('catatan lebih dari 5000 karakter ditolak di perangkat', (tester) async {
      await openDetail(tester, fakeHistoryLog(status: LogStatus.pending));

      await tester.enterText(find.byKey(const Key('log_notes')), 'a' * 5001);
      await tester.pump();
      await tester.tap(find.byKey(const Key('log_notes_save')));
      await tester.pumpAndSettle();

      expect(find.text(l10n.medicationTextTooLong), findsOneWidget);
      verifyNever(() => tracking.updateLog(any(), status: any(named: 'status'), notes: any(named: 'notes')));
    });

    testWidgets('status yang diubah di detail ikut berubah di daftar riwayat', (tester) async {
      await openDetail(tester, fakeHistoryLog(status: LogStatus.pending));
      when(() => tracking.updateLog(any(), status: any(named: 'status'), notes: any(named: 'notes')))
          .thenAnswer((_) async => updated()('l1', LogStatus.taken));
      when(() => tracking.get('l1')).thenAnswer((_) async => updated()('l1', LogStatus.taken));

      await tester.tap(find.byKey(const Key('log_action_TAKEN')));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: find.byKey(const Key('log_l1')), matching: find.text(l10n.logStatusTaken)),
        findsOneWidget,
      );
    });
  });
}