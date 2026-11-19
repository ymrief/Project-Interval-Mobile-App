import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/page_response.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/features/medication/data/medication_repository.dart';
import 'package:interval_app/features/tracking/data/tracking_repository.dart';
import 'package:interval_app/features/tracking/domain/adherence_report.dart';
import 'package:interval_app/features/tracking/domain/history_filter.dart';
import 'package:interval_app/features/tracking/presentation/date_range_picker.dart';
import 'package:interval_app/l10n/app_localizations_id.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/app_harness.dart';
import '../../helpers/fake_date_range_picker.dart';
import '../../helpers/medication_fixtures.dart';
import '../../helpers/tracking_fixtures.dart';

class _MockTrackingRepository extends Mock implements TrackingRepository {}

class _MockMedicationRepository extends Mock implements MedicationRepository {}

void main() {
  final l10n = AppLocalizationsId();
  late _MockTrackingRepository tracking;
  late _MockMedicationRepository meds;
  late FakeDateRangePicker picker;

  final last30 = DateRange(DateTime.utc(2026, 10, 14), DateTime.utc(2026, 11, 12));
  final last7 = DateRange(DateTime.utc(2026, 11, 6), DateTime.utc(2026, 11, 12));

  setUpAll(() {
    initTimeSupport();
    registerFallbackValue(last30);
  });

  setUp(() {
    tracking = _MockTrackingRepository();
    meds = _MockMedicationRepository();
    picker = FakeDateRangePicker();
  });

  void stubAdherence(AdherenceReport report) => when(
        () => tracking.adherence(
      range: any(named: 'range'),
      medicationId: any(named: 'medicationId'),
    ),
  ).thenAnswer((_) async => report);

  Future<void> openAdherence(WidgetTester tester) async {
    when(() => meds.list(page: any(named: 'page'), size: any(named: 'size'), active: any(named: 'active')))
        .thenAnswer((_) async => PageResponse(items: [fakeMedication()], page: 0, size: 100, totalItems: 1, totalPages: 1));
    await pumpAuthenticatedApp(
      tester,
      overrides: [
        trackingRepositoryProvider.overrideWithValue(tracking),
        medicationRepositoryProvider.overrideWithValue(meds),
        dateRangePickerProvider.overrideWithValue(picker),
      ],
    );
    await tester.tap(find.byKey(const Key('home_adherence')));
    await tester.pumpAndSettle();
  }

  Finder text(String key, String value) =>
      find.descendant(of: find.byKey(Key(key)), matching: find.text(value));

  testWidgets('menampilkan persentase, hitungan, dan rumusnya', (tester) async {
    stubAdherence(fakeReport());
    await openAdherence(tester);

    expect(find.byKey(const Key('adherence_percentage')), findsOneWidget);
    expect(find.text('86,67%'), findsOneWidget);
    expect(text('adherence_count_taken', '52'), findsOneWidget);
    expect(text('adherence_count_skipped', '3'), findsOneWidget);
    expect(text('adherence_count_missed', '5'), findsOneWidget);
    expect(text('adherence_count_pending', '0'), findsOneWidget);
    expect(find.text('${l10n.adherenceTotal}: 60'), findsOneWidget);
    expect(find.text(l10n.adherenceFormula), findsOneWidget);
    expect(find.byKey(const Key('adherence_distribution')), findsOneWidget);
  });

  testWidgets('persentase null tampil sebagai strip dan tanpa grafik sebaran', (tester) async {
    stubAdherence(fakeReport(total: 0, taken: 0, skipped: 0, missed: 0, percentage: null));
    await openAdherence(tester);

    expect(find.text(l10n.summaryNoValue), findsWidgets);
    expect(find.text('0%'), findsNothing);
    expect(find.byKey(const Key('adherence_no_data')), findsOneWidget);
    expect(find.byKey(const Key('adherence_distribution')), findsNothing);
    expect(find.byKey(const Key('trend_no_data')), findsOneWidget);
  });

  testWidgets('30 hari: satu panggilan untuk total dan satu per batang (10)', (tester) async {
    stubAdherence(fakeReport());
    await openAdherence(tester);

    // 1 panggilan total + 10 batang (30 hari / 3 hari per batang).
    final ranges = verify(
          () => tracking.adherence(range: captureAny(named: 'range'), medicationId: null),
    ).captured.cast<DateRange>();
    expect(ranges, hasLength(11)); // 1 total + 10 batang
    expect(ranges.where((r) => r == last30), hasLength(1));
    expect(find.byKey(const Key('trend_chart')), findsOneWidget);
    expect(find.byKey(const Key('trend_bar_9')), findsOneWidget);
    expect(find.byKey(const Key('trend_bar_10')), findsNothing);
  });

  testWidgets('tinggi batang tren sebanding dengan persentase', (tester) async {
    stubAdherence(fakeReport(percentage: 50));
    await openAdherence(tester);

    final bar = tester.getSize(find.byKey(const Key('trend_bar_0')));

    expect(bar.height, closeTo(60, 1)); // 50% dari tinggi 120
  });

  testWidgets('batang tanpa persentase (null) tidak digambar', (tester) async {
    stubAdherence(fakeReport(percentage: null));
    await openAdherence(tester);

    expect(find.byKey(const Key('trend_bar_0')), findsNothing);
  });

  testWidgets('7 hari terakhir: rentang dan 7 batang harian', (tester) async {
    stubAdherence(fakeReport());
    await openAdherence(tester);
    clearInteractions(tracking);

    await tester.tap(find.byKey(const Key('range_last7Days')));
    await tester.pumpAndSettle();

    final ranges = verify(
          () => tracking.adherence(range: captureAny(named: 'range'), medicationId: null),
    ).captured.cast<DateRange>();
    expect(ranges, hasLength(8)); // 1 total + 7 batang
    expect(ranges, contains(last7));
    expect(
      tester.widget<Text>(find.byKey(const Key('adherence_range_text'))).data,
      l10n.historyRangeText('6 Nov 2026', '12 Nov 2026'),
    );
  });

  testWidgets('rentang kustom lebih dari 366 hari ditolak', (tester) async {
    stubAdherence(fakeReport());
    picker.result = DateRange(DateTime.utc(2025, 1, 1), DateTime.utc(2026, 11, 12));
    await openAdherence(tester);
    clearInteractions(tracking);

    await tester.tap(find.byKey(const Key('range_custom')));
    await tester.pumpAndSettle();

    expect(find.text(l10n.historyRangeTooLong), findsOneWidget);
    verifyNever(() => tracking.adherence(range: any(named: 'range'), medicationId: any(named: 'medicationId')));
  });

  testWidgets('filter obat dikirim ke total DAN ke setiap batang', (tester) async {
    stubAdherence(fakeReport());
    await openAdherence(tester);
    clearInteractions(tracking);

    await tester.tap(find.byKey(const Key('adherence_medication')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('medication_option_m1')));
    await tester.pumpAndSettle();

    verify(() => tracking.adherence(range: any(named: 'range'), medicationId: 'm1')).called(11);
    verifyNever(() => tracking.adherence(range: any(named: 'range'), medicationId: null));
  });

  testWidgets('gagal memuat laporan: pesan dan coba lagi', (tester) async {
    when(() => tracking.adherence(range: any(named: 'range'), medicationId: any(named: 'medicationId')))
        .thenAnswer((_) async => throw const NetworkFailure());
    await openAdherence(tester);
    expect(find.text(l10n.failureNetwork), findsOneWidget);

    stubAdherence(fakeReport());
    await tester.tap(find.text(l10n.commonRetry).first);
    await tester.pumpAndSettle();

    expect(find.text('86,67%'), findsOneWidget);
  });
}