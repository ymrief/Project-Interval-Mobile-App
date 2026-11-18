import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/features/schedule/domain/clock_time.dart';
import 'package:interval_app/features/schedule/domain/schedule.dart';
import 'package:interval_app/features/schedule/domain/schedule_input.dart';

import '../../helpers/schedule_fixtures.dart';

void main() {
  group('parseDoseQuantity', () {
    test('menerima titik atau koma desimal', () {
      expect(parseDoseQuantity('1'), 1.0);
      expect(parseDoseQuantity('0,5'), 0.5);
      expect(parseDoseQuantity('0.25'), 0.25);
      expect(parseDoseQuantity(' 2 '), 2.0);
      expect(parseDoseQuantity('999999,99'), 999999.99);
    });

    test('menolak nilai tidak sah', () {
      expect(parseDoseQuantity(''), isNull);
      expect(parseDoseQuantity('0'), isNull);
      expect(parseDoseQuantity('0,00'), isNull);
      expect(parseDoseQuantity('1,234'), isNull); // lebih dari 2 desimal
      expect(parseDoseQuantity('1000000'), isNull); // melebihi batas
      expect(parseDoseQuantity('-1'), isNull);
      expect(parseDoseQuantity('abc'), isNull);
    });
  });

  test('parseIntervalDays: bilangan bulat >= 1', () {
    expect(parseIntervalDays('3'), 3);
    expect(parseIntervalDays(' 1 '), 1);
    expect(parseIntervalDays('0'), isNull);
    expect(parseIntervalDays('-2'), isNull);
    expect(parseIntervalDays('1,5'), isNull);
    expect(parseIntervalDays(''), isNull);
  });

  test('formatDoseQuantity memakai koma desimal tanpa nol di belakang', () {
    expect(formatDoseQuantity(1), '1');
    expect(formatDoseQuantity(0.5), '0,5');
    expect(formatDoseQuantity(2.25), '2,25');
  });

  group('flattenTimeEntries', () {
    const morning = ClockTime(8, 0);
    const evening = ClockTime(20, 0);

    test('mingguan: satu baris per hari, dengan pemilik entri', () {
      final flat = flattenTimeEntries(FrequencyType.weekly, const [
        TimeEntry(time: morning, days: {4, 1}),
        TimeEntry(time: evening, days: {2}),
      ]);

      expect(
        [for (final r in flat.rows) (r.time.format(), r.dayOfWeek)],
        [('08:00', 1), ('08:00', 4), ('20:00', 2)],
      );
      expect(flat.owners, [0, 0, 1]);
    });

    test('harian dan interval: hari diabaikan', () {
      final flat = flattenTimeEntries(FrequencyType.daily, const [
        TimeEntry(time: morning, days: {1, 2}),
        TimeEntry(time: evening),
      ]);

      expect(flat.rows.map((r) => r.dayOfWeek), [null, null]);
      expect(flat.owners, [0, 1]);
    });
  });

  test('groupTimesIntoEntries menggabungkan jam yang sama dan mengurutkannya', () {
    final entries = groupTimesIntoEntries([
      weeklyTime(20, 0, 2),
      weeklyTime(8, 0, 4),
      weeklyTime(8, 0, 1),
    ]);

    expect(entries.map((e) => e.time.format()), ['08:00', '20:00']);
    expect(entries[0].days, {1, 4});
    expect(entries[1].days, {2});
  });

  group('validateTimeEntries', () {
    const t8 = ClockTime(8, 0);

    test('kosong', () {
      final result = validateTimeEntries(FrequencyType.daily, const []);

      expect(result.issue, TimesIssue.empty);
    });

    test('mingguan tanpa hari menandai entri yang bermasalah', () {
      final result = validateTimeEntries(FrequencyType.weekly, const [
        TimeEntry(time: t8, days: {1}),
        TimeEntry(time: ClockTime(9, 0)),
      ]);

      expect(result.issue, TimesIssue.missingDay);
      expect(result.badEntries, {1});
    });

    test('jam sama pada harian dianggap duplikat', () {
      final result = validateTimeEntries(FrequencyType.daily, const [
        TimeEntry(time: t8),
        TimeEntry(time: t8),
      ]);

      expect(result.issue, TimesIssue.duplicate);
      expect(result.badEntries, {1});
    });

    test('mingguan: jam sama tetapi hari berbeda tidak duplikat', () {
      final result = validateTimeEntries(FrequencyType.weekly, const [
        TimeEntry(time: t8, days: {1}),
        TimeEntry(time: t8, days: {2}),
      ]);

      expect(result.isValid, isTrue);
    });

    test('mingguan: jam dan hari yang sama di dua entri adalah duplikat', () {
      final result = validateTimeEntries(FrequencyType.weekly, const [
        TimeEntry(time: t8, days: {1, 4}),
        TimeEntry(time: t8, days: {4}),
      ]);

      expect(result.issue, TimesIssue.duplicate);
      expect(result.badEntries, {1});
    });

    test('lebih dari 50 baris ditolak', () {
      final entries = [
        for (var i = 0; i < 51; i++) TimeEntry(time: ClockTime(i ~/ 60, i % 60)),
      ];

      expect(validateTimeEntries(FrequencyType.daily, entries).issue, TimesIssue.tooMany);
    });

    test('tepat 50 baris diterima', () {
      final entries = [
        for (var i = 0; i < 50; i++) TimeEntry(time: ClockTime(i ~/ 60, i % 60)),
      ];

      expect(validateTimeEntries(FrequencyType.daily, entries).isValid, isTrue);
    });
  });

  group('NewSchedule.toJson', () {
    final start = DateTime.utc(2026, 11, 12);

    test('harian: tanpa intervalDays, endDate, dan dayOfWeek', () {
      final json = NewSchedule(
        frequencyType: FrequencyType.daily,
        intervalDays: 7, // harus diabaikan selain INTERVAL
        doseQuantity: 1,
        doseUnit: DoseUnit.tablet,
        startDate: start,
        times: const [
          ScheduleTime(time: ClockTime(8, 0)),
          ScheduleTime(time: ClockTime(20, 0)),
        ],
      ).toJson();

      expect(json, {
        'frequencyType': 'DAILY',
        'doseQuantity': 1.0,
        'doseUnit': 'TABLET',
        'startDate': '2026-11-12',
        'times': [
          {'scheduledTime': '08:00:00'},
          {'scheduledTime': '20:00:00'},
        ],
      });
    });

    test('mingguan: dayOfWeek per baris', () {
      final json = NewSchedule(
        frequencyType: FrequencyType.weekly,
        doseQuantity: 0.5,
        doseUnit: DoseUnit.ml,
        startDate: start,
        endDate: DateTime.utc(2026, 12, 31),
        times: [weeklyTime(8, 0, 1), weeklyTime(8, 0, 4)],
      ).toJson();

      expect(json['frequencyType'], 'WEEKLY');
      expect(json['endDate'], '2026-12-31');
      expect(json['doseQuantity'], 0.5);
      expect(json['times'], [
        {'scheduledTime': '08:00:00', 'dayOfWeek': 1},
        {'scheduledTime': '08:00:00', 'dayOfWeek': 4},
      ]);
    });

    test('interval: intervalDays dikirim', () {
      final json = NewSchedule(
        frequencyType: FrequencyType.interval,
        intervalDays: 3,
        doseQuantity: 1,
        doseUnit: DoseUnit.other,
        startDate: start,
        times: const [ScheduleTime(time: ClockTime(8, 0))],
      ).toJson();

      expect(json['intervalDays'], 3);
      expect(json['frequencyType'], 'INTERVAL');
    });
  });

  group('buildSchedulePatch', () {
    final daily = fakeSchedule(); // harian 08:00 dan 20:00, 1 tablet, tanpa selesai

    SchedulePatch patch(
        Schedule original, {
          FrequencyType? frequency,
          int? intervalDays,
          double? dose,
          DoseUnit? unit,
          DateTime? endDate,
          bool keepEndDate = true,
          List<TimeEntry>? entries,
        }) =>
        buildSchedulePatch(
          original,
          frequencyType: frequency ?? original.frequencyType,
          intervalDays: intervalDays ?? original.intervalDays,
          doseQuantity: dose ?? original.doseQuantity,
          doseUnit: unit ?? original.doseUnit,
          endDate: keepEndDate ? original.endDate : endDate,
          entries: entries ?? groupTimesIntoEntries(original.times),
        );

    test('tanpa perubahan: kosong', () {
      expect(patch(daily).isEmpty, isTrue);
    });

    test('startDate tidak pernah ikut dikirim', () {
      expect(patch(daily).toJson().containsKey('startDate'), isFalse);
    });

    test('dosis saja', () {
      expect(patch(daily, dose: 2).toJson(), {'doseQuantity': 2.0});
    });

    test('selisih dosis di bawah 0,005 tidak dianggap perubahan', () {
      expect(patch(daily, dose: 1.001).isEmpty, isTrue);
    });

    test('satuan saja', () {
      expect(patch(daily, unit: DoseUnit.ml).toJson(), {'doseUnit': 'ML'});
    });

    test('menetapkan tanggal selesai', () {
      final p = patch(daily, keepEndDate: false, endDate: DateTime.utc(2026, 12, 1));

      expect(p.toJson(), {'endDate': '2026-12-01'});
    });

    test('mengosongkan tanggal selesai mengirim null eksplisit', () {
      final withEnd = fakeSchedule(endDate: DateTime.utc(2026, 12, 1));

      final p = patch(withEnd, keepEndDate: false, endDate: null);

      expect(p.toJson(), {'endDate': null});
      expect(p.toJson().containsKey('endDate'), isTrue);
    });

    test('tanggal selesai tidak berubah: tidak dikirim', () {
      final withEnd = fakeSchedule(endDate: DateTime.utc(2026, 12, 1));

      expect(patch(withEnd).toJson().containsKey('endDate'), isFalse);
    });

    test('times dikirim hanya bila berubah, dan menggantikan seluruh daftar', () {
      final p = patch(
        daily,
        entries: const [
          TimeEntry(time: ClockTime(8, 0)),
          TimeEntry(time: ClockTime(12, 0)),
          TimeEntry(time: ClockTime(20, 0)),
        ],
      );

      expect(p.toJson()['times'], [
        {'scheduledTime': '08:00:00'},
        {'scheduledTime': '12:00:00'},
        {'scheduledTime': '20:00:00'},
      ]);
      expect(p.toJson().containsKey('frequencyType'), isFalse);
    });

    test('urutan entri tidak dianggap perubahan', () {
      final p = patch(
        daily,
        entries: const [
          TimeEntry(time: ClockTime(20, 0)),
          TimeEntry(time: ClockTime(8, 0)),
        ],
      );

      expect(p.isEmpty, isTrue);
    });

    test('harian -> mingguan: frekuensi DAN times wajib dikirim', () {
      final p = patch(
        daily,
        frequency: FrequencyType.weekly,
        entries: const [
          TimeEntry(time: ClockTime(8, 0), days: {1}),
          TimeEntry(time: ClockTime(20, 0), days: {1}),
        ],
      );

      expect(p.toJson()['frequencyType'], 'WEEKLY');
      expect(p.toJson()['times'], [
        {'scheduledTime': '08:00:00', 'dayOfWeek': 1},
        {'scheduledTime': '20:00:00', 'dayOfWeek': 1},
      ]);
    });

    test('mingguan -> harian: times wajib dikirim tanpa dayOfWeek', () {
      final weekly = fakeSchedule(
        frequencyType: FrequencyType.weekly,
        times: [weeklyTime(8, 0, 1)],
      );

      final p = patch(
        weekly,
        frequency: FrequencyType.daily,
        entries: groupTimesIntoEntries(weekly.times),
      );

      expect(p.toJson(), {
        'frequencyType': 'DAILY',
        'times': [
          {'scheduledTime': '08:00:00'},
        ],
      });
    });

    test('harian -> interval: tidak perlu times, intervalDays dikirim', () {
      final p = patch(daily, frequency: FrequencyType.interval, intervalDays: 3);

      expect(p.toJson(), {'frequencyType': 'INTERVAL', 'intervalDays': 3});
    });

    test('interval -> harian: intervalDays dikosongkan server, tidak dikirim', () {
      final interval = fakeSchedule(
        frequencyType: FrequencyType.interval,
        intervalDays: 3,
      );

      final p = patch(interval, frequency: FrequencyType.daily);

      expect(p.toJson(), {'frequencyType': 'DAILY'});
    });

    test('mengubah intervalDays saja', () {
      final interval = fakeSchedule(
        frequencyType: FrequencyType.interval,
        intervalDays: 3,
      );

      expect(patch(interval, intervalDays: 5).toJson(), {'intervalDays': 5});
    });

    test('menjeda hanya mengirim isActive', () {
      expect(const SchedulePatch(isActive: false).toJson(), {'isActive': false});
    });
  });
}