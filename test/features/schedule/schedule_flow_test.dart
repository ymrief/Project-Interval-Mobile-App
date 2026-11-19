import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/page_response.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/features/dashboard/data/dashboard_repository.dart';
import 'package:interval_app/features/dashboard/domain/today_dose.dart';
import 'package:interval_app/features/medication/data/medication_repository.dart';
import 'package:interval_app/features/medication/domain/medication.dart';
import 'package:interval_app/features/schedule/data/schedule_repository.dart';
import 'package:interval_app/features/schedule/domain/clock_time.dart';
import 'package:interval_app/features/schedule/domain/schedule.dart';
import 'package:interval_app/features/schedule/domain/schedule_input.dart';
import 'package:interval_app/features/schedule/presentation/schedule_pickers.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';
import 'package:interval_app/l10n/app_localizations_id.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import '../../helpers/dashboard_fixtures.dart';
import '../../helpers/app_harness.dart';
import '../../helpers/fake_schedule_pickers.dart';
import '../../helpers/medication_fixtures.dart';
import '../../helpers/schedule_fixtures.dart';

class _MockMedicationRepository extends Mock implements MedicationRepository {}

class _MockScheduleRepository extends Mock implements ScheduleRepository {}

class _MockDashboardRepository extends Mock implements DashboardRepository {}

void main() {
  final l10n = AppLocalizationsId();
  late _MockMedicationRepository meds;
  late _MockScheduleRepository schedules;
  late _MockDashboardRepository dashboard;

  setUpAll(() {
    initTimeSupport();
    registerFallbackValue(const SchedulePatch());
    registerFallbackValue(
      NewSchedule(
        frequencyType: FrequencyType.daily,
        doseQuantity: 1,
        doseUnit: DoseUnit.tablet,
        startDate: DateTime.utc(2026),
        times: const [],
      ),
    );
  });

  setUp(() {
    meds = _MockMedicationRepository();
    schedules = _MockScheduleRepository();
    dashboard = _MockDashboardRepository();
    when(() => dashboard.today()).thenAnswer((_) async => const []);
    when(() => dashboard.summary()).thenAnswer((_) async => fakeSummary());
  });

  /// Membuka detail obat [medication] dengan jadwal [existing].
  Future<void> openMedicationDetail(
      WidgetTester tester, {
        required Medication medication,
        List<Schedule> existing = const [],
        FakeSchedulePickers? pickers,
      }) async {
    when(() => meds.list(page: any(named: 'page'), size: any(named: 'size'), active: any(named: 'active')))
        .thenAnswer(
          (_) async => PageResponse(
        items: [medication],
        page: 0,
        size: 20,
        totalItems: 1,
        totalPages: 1,
      ),
    );
    when(() => meds.get(medication.id)).thenAnswer((_) async => medication);
    when(() => schedules.listForMedication(medication.id))
        .thenAnswer((_) async => existing);
    for (final s in existing) {
      when(() => schedules.get(s.id)).thenAnswer((_) async => s);
    }

    await pumpAuthenticatedApp(
      tester,
      dashboardRepository: dashboard,
      scheduleRepository: schedules,
      overrides: [
        medicationRepositoryProvider.overrideWithValue(meds),
        schedulePickersProvider.overrideWithValue(pickers ?? FakeSchedulePickers()),
      ],
    );
    await tester.tap(find.byKey(const Key('home_medications')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('medication_${medication.id}')));
    await tester.pumpAndSettle();
  }

  void stubCreate() => when(() => schedules.create(any(), any()))
      .thenAnswer((_) async => fakeSchedule());

  Map<String, Object?> capturedCreate() {
    final schedule = verify(() => schedules.create('m1', captureAny())).captured.single
    as NewSchedule;
    return schedule.toJson();
  }

  Map<String, Object?> capturedPatch() {
    final patch = verify(() => schedules.update('s1', captureAny())).captured.single
    as SchedulePatch;
    return patch.toJson();
  }

  group('daftar jadwal di detail obat', () {
    testWidgets('menampilkan ringkasan tiap jadwal', (tester) async {
      await openMedicationDetail(
        tester,
        medication: fakeMedication(),
        existing: [
          fakeSchedule(),
          fakeSchedule(
            id: 's2',
            frequencyType: FrequencyType.weekly,
            times: [weeklyTime(8, 0, 1), weeklyTime(8, 0, 4)],
          ),
        ],
      );

      expect(find.text('Setiap hari'), findsOneWidget);
      expect(find.textContaining('08:00, 20:00'), findsOneWidget);
      expect(find.textContaining('Sen, Kam · 08:00'), findsOneWidget);
    });

    testWidgets('tanpa jadwal: pesan kosong', (tester) async {
      await openMedicationDetail(tester, medication: fakeMedication());

      expect(find.text(l10n.schedulesEmpty), findsOneWidget);
    });

    testWidgets('obat dijeda: tombol tambah jadwal nonaktif', (tester) async {
      await openMedicationDetail(
        tester,
        medication: fakeMedication(isActive: false),
      );

      expect(
        tester.widget<OutlinedButton>(find.byKey(const Key('schedule_add'))).onPressed,
        isNull,
      );
      expect(find.text(l10n.scheduleMedicationPausedNote), findsOneWidget);
    });
  });

  group('membuat jadwal', () {
    Future<void> openCreateForm(WidgetTester tester, FakeSchedulePickers pickers) async {
      await openMedicationDetail(tester, medication: fakeMedication(), pickers: pickers);
      stubCreate();
      await tester.tap(find.byKey(const Key('schedule_add')));
      await tester.pumpAndSettle();
    }

    testWidgets('HARIAN: dua jam, satuan mengikuti bentuk obat, mulai hari ini', (tester) async {
      final pickers = FakeSchedulePickers(times: const [ClockTime(20, 0)]);
      await openCreateForm(tester, pickers);

      await tester.enterText(find.byKey(const Key('schedule_dose_quantity')), '2');
      await tester.tap(find.byKey(const Key('schedule_add_time')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('schedule_save')));
      await tester.pumpAndSettle();

      expect(capturedCreate(), {
        'frequencyType': 'DAILY',
        'doseQuantity': 2.0,
        'doseUnit': 'TABLET',
        'startDate': '2026-11-12', // hari ini menurut zona profil
        'times': [
          {'scheduledTime': '08:00:00'},
          {'scheduledTime': '20:00:00'},
        ],
      });
    });

    testWidgets('daftar dosis hari ini dimuat ulang setelah jadwal dibuat', (tester) async {
      await openCreateForm(tester, FakeSchedulePickers());
      clearInteractions(dashboard);
      when(() => dashboard.today()).thenAnswer(
            (_) async => [
          TodayDose(
            logId: 'l1',
            medicationName: 'Paracetamol',
            doseQuantity: 1,
            doseUnit: DoseUnit.tablet,
            scheduledAt: DateTime.utc(2026, 11, 12, 14), // 21:00 WIB
            status: LogStatus.pending,
          ),
        ],
      );

      await tester.tap(find.byKey(const Key('schedule_save')));
      await tester.pumpAndSettle();
      // Kembali ke Beranda (di bawah detail obat dan daftar obat).
      Navigator.of(tester.element(find.byType(Scaffold).last)).popUntil((r) => r.isFirst);
      await tester.pumpAndSettle();

      verify(() => dashboard.today()).called(greaterThanOrEqualTo(1));
      expect(find.text('21:00'), findsOneWidget);
      expect(find.text('Paracetamol'), findsOneWidget);
    });

    testWidgets('MINGGUAN: tanpa hari ditolak, lalu mengirim satu baris per hari', (tester) async {
      await openCreateForm(tester, FakeSchedulePickers());
      await tester.tap(find.byKey(const Key('frequency_WEEKLY')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('schedule_save')));
      await tester.pumpAndSettle();

      expect(find.text(l10n.scheduleDayRequired), findsOneWidget);
      verifyNever(() => schedules.create(any(), any()));

      await tester.tap(find.byKey(const Key('schedule_day_0_1')));
      await tester.tap(find.byKey(const Key('schedule_day_0_4')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('schedule_save')));
      await tester.pumpAndSettle();

      final body = capturedCreate();
      expect(body['frequencyType'], 'WEEKLY');
      expect(body['times'], [
        {'scheduledTime': '08:00:00', 'dayOfWeek': 1},
        {'scheduledTime': '08:00:00', 'dayOfWeek': 4},
      ]);
    });

    testWidgets('INTERVAL: wajib angka >= 1, lalu mengirim intervalDays', (tester) async {
      await openCreateForm(tester, FakeSchedulePickers());
      await tester.tap(find.byKey(const Key('frequency_INTERVAL')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('schedule_save')));
      await tester.pumpAndSettle();
      expect(find.text(l10n.scheduleIntervalInvalid), findsOneWidget);
      verifyNever(() => schedules.create(any(), any()));

      await tester.enterText(find.byKey(const Key('schedule_interval_days')), '3');
      await tester.pump();
      await tester.tap(find.byKey(const Key('schedule_save')));
      await tester.pumpAndSettle();

      final body = capturedCreate();
      expect(body['frequencyType'], 'INTERVAL');
      expect(body['intervalDays'], 3);
      expect((body['times']! as List).single, {'scheduledTime': '08:00:00'});
    });

    testWidgets('dosis tidak sah ditolak di perangkat', (tester) async {
      await openCreateForm(tester, FakeSchedulePickers());

      await tester.enterText(find.byKey(const Key('schedule_dose_quantity')), '0');
      await tester.tap(find.byKey(const Key('schedule_save')));
      await tester.pumpAndSettle();

      expect(find.text(l10n.scheduleDoseInvalid), findsOneWidget);
      verifyNever(() => schedules.create(any(), any()));
    });

    testWidgets('tanggal selesai sebelum tanggal mulai ditolak', (tester) async {
      final pickers = FakeSchedulePickers(date: DateTime.utc(2026, 11, 1));
      await openCreateForm(tester, pickers);

      await tester.tap(find.byKey(const Key('schedule_end_date')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('schedule_save')));
      await tester.pumpAndSettle();

      expect(find.text(l10n.scheduleEndBeforeStart), findsOneWidget);
      verifyNever(() => schedules.create(any(), any()));
    });

    testWidgets('jam yang sama ditolak sebagai duplikat', (tester) async {
      final pickers = FakeSchedulePickers(times: const [ClockTime(8, 0)]);
      await openCreateForm(tester, pickers);

      await tester.tap(find.byKey(const Key('schedule_add_time')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('schedule_save')));
      await tester.pumpAndSettle();

      expect(find.text(l10n.scheduleTimeDuplicate), findsOneWidget);
      verifyNever(() => schedules.create(any(), any()));
    });

    testWidgets('422: error baris dipetakan ke entri jam yang tepat', (tester) async {
      final pickers = FakeSchedulePickers(times: const [ClockTime(20, 0)]);
      await openCreateForm(tester, pickers);
      await tester.tap(find.byKey(const Key('frequency_WEEKLY')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('schedule_day_0_1')));
      await tester.tap(find.byKey(const Key('schedule_day_0_4')));
      await tester.tap(find.byKey(const Key('schedule_add_time'))); // entri 1 meniru hari entri 0
      await tester.pumpAndSettle();
      // Baris terkirim: [08:00 Sen, 08:00 Kam, 20:00 Sen, 20:00 Kam] -> baris 3 milik entri 1.
      when(() => schedules.create(any(), any())).thenAnswer(
            (_) async => throw const ValidationFailure(
          fieldErrors: {'times[3].dayOfWeek': 'Day of week is required for WEEKLY schedules'},
        ),
      );

      await tester.tap(find.byKey(const Key('schedule_save')));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('schedule_entry_1')),
          matching: find.text(l10n.scheduleDayInvalid),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('schedule_entry_0')),
          matching: find.text(l10n.scheduleDayInvalid),
        ),
        findsNothing,
      );
    });

    testWidgets('422 pada dosis tampil di bawah kolom dosis', (tester) async {
      await openCreateForm(tester, FakeSchedulePickers());
      when(() => schedules.create(any(), any())).thenAnswer(
            (_) async => throw const ValidationFailure(
          fieldErrors: {'doseQuantity': 'Dose quantity must be greater than 0'},
        ),
      );

      await tester.tap(find.byKey(const Key('schedule_save')));
      await tester.pumpAndSettle();

      expect(find.text(l10n.scheduleDoseInvalid), findsOneWidget);
    });
  });

  group('mengubah jadwal', () {
    Future<void> openEdit(
        WidgetTester tester, {
          required Schedule schedule,
          FakeSchedulePickers? pickers,
        }) async {
      await openMedicationDetail(
        tester,
        medication: fakeMedication(),
        existing: [schedule],
        pickers: pickers,
      );
      when(() => schedules.update(any(), any())).thenAnswer((_) async => schedule);
      await tester.tap(find.byKey(Key('schedule_${schedule.id}')));
      await tester.pumpAndSettle();
    }

    testWidgets('Simpan nonaktif sebelum ada perubahan', (tester) async {
      await openEdit(tester, schedule: fakeSchedule());

      expect(
        tester.widget<FilledButton>(find.byKey(const Key('schedule_save'))).onPressed,
        isNull,
      );
    });

    testWidgets('mengubah dosis saja hanya mengirim doseQuantity', (tester) async {
      await openEdit(tester, schedule: fakeSchedule());

      await tester.enterText(find.byKey(const Key('schedule_dose_quantity')), '2');
      await tester.pump();
      await tester.tap(find.byKey(const Key('schedule_save')));
      await tester.pumpAndSettle();

      expect(capturedPatch(), {'doseQuantity': 2.0});
    });

    testWidgets('tanggal mulai tidak bisa diubah', (tester) async {
      final pickers = FakeSchedulePickers(date: DateTime.utc(2026, 12, 1));
      await openEdit(tester, schedule: fakeSchedule(), pickers: pickers);

      expect(find.textContaining(l10n.scheduleStartDateLocked), findsOneWidget);
      await tester.tap(find.byKey(const Key('schedule_start_date')));
      await tester.pumpAndSettle();

      expect(pickers.datePicks, 0);
    });

    testWidgets('mengosongkan tanggal selesai mengirim null eksplisit', (tester) async {
      await openEdit(
        tester,
        schedule: fakeSchedule(endDate: DateTime.utc(2026, 12, 1)),
      );

      await tester.tap(find.byKey(const Key('schedule_end_date_clear')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('schedule_save')));
      await tester.pumpAndSettle();

      final body = capturedPatch();
      expect(body, {'endDate': null});
      expect(body.containsKey('endDate'), isTrue);
    });

    testWidgets('harian -> mingguan wajib mengirim frekuensi dan times', (tester) async {
      await openEdit(tester, schedule: fakeSchedule());

      await tester.tap(find.byKey(const Key('frequency_WEEKLY')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('schedule_day_0_1')));
      await tester.tap(find.byKey(const Key('schedule_day_1_1')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('schedule_save')));
      await tester.pumpAndSettle();

      final body = capturedPatch();
      expect(body['frequencyType'], 'WEEKLY');
      expect(body['times'], [
        {'scheduledTime': '08:00:00', 'dayOfWeek': 1},
        {'scheduledTime': '20:00:00', 'dayOfWeek': 1},
      ]);
    });

    testWidgets('harian -> interval tidak mengirim times', (tester) async {
      await openEdit(tester, schedule: fakeSchedule());

      await tester.tap(find.byKey(const Key('frequency_INTERVAL')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('schedule_interval_days')), '2');
      await tester.pump();
      await tester.tap(find.byKey(const Key('schedule_save')));
      await tester.pumpAndSettle();

      expect(capturedPatch(), {'frequencyType': 'INTERVAL', 'intervalDays': 2});
    });

    testWidgets('mengubah jam mengirim seluruh daftar times', (tester) async {
      final pickers = FakeSchedulePickers(times: const [ClockTime(9, 30)]);
      await openEdit(tester, schedule: fakeSchedule(), pickers: pickers);

      await tester.tap(find.byKey(const Key('schedule_time_0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('schedule_save')));
      await tester.pumpAndSettle();

      expect(capturedPatch(), {
        'times': [
          {'scheduledTime': '09:30:00'},
          {'scheduledTime': '20:00:00'},
        ],
      });
    });

    testWidgets('menjeda jadwal hanya mengirim isActive', (tester) async {
      await openEdit(tester, schedule: fakeSchedule());

      await tester.tap(find.byKey(const Key('schedule_toggle_active')));
      await tester.pumpAndSettle();

      expect(capturedPatch(), {'isActive': false});
    });

    testWidgets('menghapus jadwal: konfirmasi lalu kembali ke detail', (tester) async {
      await openEdit(tester, schedule: fakeSchedule());
      when(() => schedules.delete(any())).thenAnswer((_) async {});

      await tester.tap(find.byKey(const Key('schedule_delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('schedule_delete_confirm')));
      await tester.pumpAndSettle();

      verify(() => schedules.delete('s1')).called(1);
      expect(find.text(l10n.medicationDetailTitle), findsOneWidget);
    });

    testWidgets('Batal pada konfirmasi tidak menghapus', (tester) async {
      await openEdit(tester, schedule: fakeSchedule());

      await tester.tap(find.byKey(const Key('schedule_delete')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.commonCancel));
      await tester.pumpAndSettle();

      verifyNever(() => schedules.delete(any()));
    });
  });
}