import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/features/medication/domain/medication.dart';
import 'package:interval_app/features/schedule/domain/clock_time.dart';
import 'package:interval_app/features/schedule/domain/schedule.dart';
import 'package:interval_app/features/schedule/presentation/schedule_summary.dart';
import 'package:interval_app/l10n/app_localizations_id.dart';

import '../../helpers/schedule_fixtures.dart';

void main() {
  final l10n = AppLocalizationsId();

  setUpAll(initTimeSupport);

  group('ClockTime', () {
    test('fromApi membaca HH:mm:ss dan HH:mm', () {
      expect(ClockTime.fromApi('08:05:00'), const ClockTime(8, 5));
      expect(ClockTime.fromApi('20:30'), const ClockTime(20, 30));
    });

    test('toApi dan format', () {
      expect(const ClockTime(8, 5).toApi(), '08:05:00');
      expect(const ClockTime(8, 5).format(), '08:05');
    });

    test('urutan dan plusHours melewati tengah malam', () {
      expect(const ClockTime(8, 0).compareTo(const ClockTime(20, 0)), isNegative);
      expect(const ClockTime(23, 30).plusHours(2), const ClockTime(1, 30));
    });
  });

  test('Schedule.fromJson membaca jadwal mingguan', () {
    final s = Schedule.fromJson({
      'id': 's9',
      'medicationId': 'm1',
      'frequencyType': 'WEEKLY',
      'intervalDays': null,
      'doseQuantity': 1.50,
      'doseUnit': 'ML',
      'startDate': '2026-11-11',
      'endDate': '2026-12-31',
      'isActive': true,
      'times': [
        {'id': 't1', 'scheduledTime': '08:00:00', 'dayOfWeek': 1},
        {'id': 't2', 'scheduledTime': '08:00:00', 'dayOfWeek': 4},
      ],
      'fieldBaru': 'diabaikan',
    });

    expect(s.frequencyType, FrequencyType.weekly);
    expect(s.doseQuantity, 1.5);
    expect(s.doseUnit, DoseUnit.ml);
    expect(s.startDate, DateTime.utc(2026, 11, 11));
    expect(s.endDate, DateTime.utc(2026, 12, 31));
    expect(s.times.map((t) => t.dayOfWeek), [1, 4]);
  });

  test('frekuensi tak dikenal dilaporkan sebagai kesalahan, bukan ditebak', () {
    expect(() => FrequencyType.fromApi('HOURLY'), throwsFormatException);
  });

  test('DoseUnit.forDosageForm mengikuti bentuk obat', () {
    expect(DoseUnit.forDosageForm(DosageForm.syrup), DoseUnit.ml);
    expect(DoseUnit.forDosageForm(DosageForm.drops), DoseUnit.drop);
    expect(DoseUnit.forDosageForm(DosageForm.tablet), DoseUnit.tablet);
  });

  group('ringkasan jadwal', () {
    test('frekuensi', () {
      expect(describeFrequency(l10n, fakeSchedule()), 'Setiap hari');
      expect(
        describeFrequency(
          l10n,
          fakeSchedule(frequencyType: FrequencyType.interval, intervalDays: 3),
        ),
        'Setiap 3 hari',
      );
      expect(
        describeFrequency(l10n, fakeSchedule(frequencyType: FrequencyType.weekly)),
        'Mingguan',
      );
    });

    test('jam harian digabung dalam satu baris', () {
      expect(describeTimes(l10n, fakeSchedule()), ['08:00, 20:00']);
    });

    test('jam mingguan: satu baris per jam dengan hari-harinya', () {
      final weekly = fakeSchedule(
        frequencyType: FrequencyType.weekly,
        times: [weeklyTime(8, 0, 1), weeklyTime(8, 0, 4), weeklyTime(20, 0, 2)],
      );

      expect(describeTimes(l10n, weekly), ['Sen, Kam · 08:00', 'Sel · 20:00']);
    });

    test('dosis', () {
      expect(describeDose(l10n, 1, DoseUnit.tablet), '1 tablet');
      expect(describeDose(l10n, 0.5, DoseUnit.ml), '0,5 mL');
    });

    test('periode', () {
      expect(describePeriod(l10n, fakeSchedule()), 'Mulai 11 Nov 2026');
      expect(
        describePeriod(l10n, fakeSchedule(endDate: DateTime.utc(2026, 11, 30))),
        'Mulai 11 Nov 2026 · sampai 30 Nov 2026',
      );
    });
  });

  test('nama hari: 1 = Senin ... 7 = Minggu', () {
    expect(weekdayShortId(1), 'Sen');
    expect(weekdayShortId(7), 'Min');
    expect(weekdayLongId(1), 'Senin');
    expect(weekdayLongId(7), 'Minggu');
  });
}