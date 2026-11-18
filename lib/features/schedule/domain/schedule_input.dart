import 'package:interval_app/core/network/patch_value.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/features/schedule/domain/clock_time.dart';
import 'package:interval_app/features/schedule/domain/schedule.dart';
import 'package:intl/intl.dart';

const maxScheduleTimes = 50;
const maxDoseQuantity = 999999.99;

// ---------------------------------------------------------------------------
// Dosis
// ---------------------------------------------------------------------------

final _dosePattern = RegExp(r'^\d{1,6}([.,]\d{1,2})?$');

/// Mengurai isian dosis ("0,5" atau "0.5"): > 0, maksimal 2 desimal, <= 999999,99.
/// Null bila tidak sah.
double? parseDoseQuantity(String raw) {
  final text = raw.trim();
  if (!_dosePattern.hasMatch(text)) return null;
  final value = double.parse(text.replaceAll(',', '.'));
  return (value > 0 && value <= maxDoseQuantity) ? value : null;
}

/// Bilangan bulat >= 1, atau null.
int? parseIntervalDays(String raw) {
  final value = int.tryParse(raw.trim());
  return (value != null && value >= 1) ? value : null;
}

/// `1`, `0,5`, `2,25` (koma desimal Indonesia, tanpa nol di belakang).
String formatDoseQuantity(double value) => NumberFormat('0.##', 'id').format(value);

// ---------------------------------------------------------------------------
// Entri jam (model form) dan baris `times` (model API)
// ---------------------------------------------------------------------------

/// Satu jam beserta hari-harinya. Pada WEEKLY, satu entri menghasilkan satu baris
/// API per hari terpilih; pada DAILY dan INTERVAL, [days] diabaikan.
class TimeEntry {
  const TimeEntry({required this.time, this.days = const {}});

  final ClockTime time;
  final Set<int> days;

  TimeEntry copyWith({ClockTime? time, Set<int>? days}) =>
      TimeEntry(time: time ?? this.time, days: days ?? this.days);
}

/// Hasil perataan: [rows] dikirim ke server, dan [owners] memetakan indeks baris
/// ke indeks entri. `owners` dipakai untuk menaruh error `times[i].field` dari
/// server pada entri yang benar.
class FlatTimes {
  const FlatTimes(this.rows, this.owners);

  final List<ScheduleTime> rows;
  final List<int> owners;
}

FlatTimes flattenTimeEntries(FrequencyType frequency, List<TimeEntry> entries) {
  final rows = <ScheduleTime>[];
  final owners = <int>[];
  for (var i = 0; i < entries.length; i++) {
    final entry = entries[i];
    if (frequency == FrequencyType.weekly) {
      for (final day in entry.days.toList()..sort()) {
        rows.add(ScheduleTime(time: entry.time, dayOfWeek: day));
        owners.add(i);
      }
    } else {
      rows.add(ScheduleTime(time: entry.time));
      owners.add(i);
    }
  }
  return FlatTimes(rows, owners);
}

/// Kebalikan [flattenTimeEntries]: baris dengan jam sama digabung menjadi satu
/// entri berisi hari-harinya. Terurut menurut jam.
List<TimeEntry> groupTimesIntoEntries(List<ScheduleTime> rows) {
  final days = <int, Set<int>>{};
  final times = <int, ClockTime>{};
  for (final row in rows) {
    final key = row.time.minutesOfDay;
    times[key] = row.time;
    final set = days.putIfAbsent(key, () => <int>{});
    if (row.dayOfWeek != null) set.add(row.dayOfWeek!);
  }
  final keys = days.keys.toList()..sort();
  return [for (final k in keys) TimeEntry(time: times[k]!, days: days[k]!)];
}

enum TimesIssue { empty, tooMany, duplicate, missingDay }

class TimesValidation {
  const TimesValidation({this.issue, this.badEntries = const {}});

  final TimesIssue? issue;

  /// Indeks entri yang bermasalah ([TimesIssue.missingDay], [TimesIssue.duplicate]).
  final Set<int> badEntries;

  bool get isValid => issue == null;
}

/// Mencerminkan aturan `times` backend (Bagian 5.5): minimal 1, maksimal 50,
/// tanpa duplikat, dan pada WEEKLY tiap entri butuh minimal satu hari.
TimesValidation validateTimeEntries(
    FrequencyType frequency,
    List<TimeEntry> entries,
    ) {
  if (frequency == FrequencyType.weekly) {
    final missing = {
      for (var i = 0; i < entries.length; i++)
        if (entries[i].days.isEmpty) i,
    };
    if (missing.isNotEmpty) {
      return TimesValidation(issue: TimesIssue.missingDay, badEntries: missing);
    }
  }
  final flat = flattenTimeEntries(frequency, entries);
  if (flat.rows.isEmpty) return const TimesValidation(issue: TimesIssue.empty);
  if (flat.rows.length > maxScheduleTimes) {
    return const TimesValidation(issue: TimesIssue.tooMany);
  }
  final seen = <int>{};
  final duplicates = <int>{};
  for (var i = 0; i < flat.rows.length; i++) {
    final row = flat.rows[i];
    final key = (row.dayOfWeek ?? 0) * 10000 + row.time.minutesOfDay;
    if (!seen.add(key)) duplicates.add(flat.owners[i]);
  }
  if (duplicates.isNotEmpty) {
    return TimesValidation(issue: TimesIssue.duplicate, badEntries: duplicates);
  }
  return const TimesValidation();
}

// ---------------------------------------------------------------------------
// Body create
// ---------------------------------------------------------------------------

/// Body `POST /api/medications/{id}/schedules`.
class NewSchedule {
  const NewSchedule({
    required this.frequencyType,
    this.intervalDays,
    required this.doseQuantity,
    required this.doseUnit,
    required this.startDate,
    this.endDate,
    required this.times,
  });

  final FrequencyType frequencyType;
  final int? intervalDays;
  final double doseQuantity;
  final DoseUnit doseUnit;
  final DateTime startDate;
  final DateTime? endDate;
  final List<ScheduleTime> times;

  Map<String, Object?> toJson() {
    final end = endDate;
    final interval = frequencyType == FrequencyType.interval ? intervalDays : null;
    return {
      'frequencyType': frequencyType.apiValue,
      // `intervalDays` harus kosong selain INTERVAL.
      'intervalDays': ?interval,
      'doseQuantity': doseQuantity,
      'doseUnit': doseUnit.apiValue,
      'startDate': formatApiDate(startDate),
      'endDate': ?(end == null ? null : formatApiDate(end)),
      'times': [for (final t in times) t.toJson()],
    };
  }
}

// ---------------------------------------------------------------------------
// Body PATCH
// ---------------------------------------------------------------------------

/// Body `PATCH /api/schedules/{id}`. `startDate` tidak ada di sini karena tidak
/// bisa diubah. [times] null = tidak dikirim; bila ada, menggantikan SELURUH daftar.
class SchedulePatch {
  const SchedulePatch({
    this.frequencyType,
    this.intervalDays = const Keep(),
    this.doseQuantity,
    this.doseUnit,
    this.endDate = const Keep(),
    this.isActive,
    this.times,
  });

  final FrequencyType? frequencyType;
  final PatchValue<int> intervalDays;
  final double? doseQuantity;
  final DoseUnit? doseUnit;

  /// Sudah berformat `YYYY-MM-DD`.
  final PatchValue<String> endDate;
  final bool? isActive;
  final List<ScheduleTime>? times;

  Map<String, Object?> toJson() {
    final json = <String, Object?>{
      'frequencyType': ?frequencyType?.apiValue,
      'doseQuantity': ?doseQuantity,
      'doseUnit': ?doseUnit?.apiValue,
      'isActive': ?isActive,
    };
    intervalDays.writeTo(json, 'intervalDays');
    endDate.writeTo(json, 'endDate');
    final rows = times;
    if (rows != null) json['times'] = [for (final t in rows) t.toJson()];
    return json;
  }

  bool get isEmpty => toJson().isEmpty;
}

bool _sameDate(DateTime? a, DateTime? b) =>
    (a == null && b == null) ||
        (a != null &&
            b != null &&
            a.year == b.year &&
            a.month == b.month &&
            a.day == b.day);

List<int> _timeKeys(List<ScheduleTime> rows) => [
  for (final r in rows) (r.dayOfWeek ?? 0) * 10000 + r.time.minutesOfDay,
]..sort();

bool _sameTimes(List<ScheduleTime> a, List<ScheduleTime> b) {
  final ka = _timeKeys(a);
  final kb = _timeKeys(b);
  if (ka.length != kb.length) return false;
  for (var i = 0; i < ka.length; i++) {
    if (ka[i] != kb[i]) return false;
  }
  return true;
}

/// Membandingkan isian form dengan jadwal aslinya dan menghasilkan PATCH minimal,
/// dengan aturan Bagian 5.5:
/// - `times` dikirim bila berubah, ATAU bila frekuensi beralih ke/dari WEEKLY
///   (server mewajibkannya); bila dikirim, ia menggantikan seluruh daftar.
/// - `intervalDays` hanya dikirim untuk INTERVAL. Beralih ke bukan-INTERVAL
///   dikosongkan server sendiri, jadi tidak dikirim.
/// - `endDate` dikosongkan dengan `null` eksplisit.
SchedulePatch buildSchedulePatch(
    Schedule original, {
      required FrequencyType frequencyType,
      required int? intervalDays,
      required double doseQuantity,
      required DoseUnit doseUnit,
      required DateTime? endDate,
      required List<TimeEntry> entries,
    }) {
  final rows = flattenTimeEntries(frequencyType, entries).rows;
  final crossesWeekly = (frequencyType == FrequencyType.weekly) !=
      (original.frequencyType == FrequencyType.weekly);
  final sendTimes = crossesWeekly || !_sameTimes(original.times, rows);

  PatchValue<int> interval = const Keep();
  if (frequencyType == FrequencyType.interval &&
      intervalDays != null &&
      intervalDays != original.intervalDays) {
    interval = Assign(intervalDays);
  }

  PatchValue<String> end = const Keep();
  if (!_sameDate(original.endDate, endDate)) {
    end = endDate == null ? const Clear() : Assign(formatApiDate(endDate));
  }

  return SchedulePatch(
    frequencyType:
    frequencyType != original.frequencyType ? frequencyType : null,
    intervalDays: interval,
    doseQuantity:
    (doseQuantity - original.doseQuantity).abs() >= 0.005 ? doseQuantity : null,
    doseUnit: doseUnit != original.doseUnit ? doseUnit : null,
    endDate: end,
    times: sendTimes ? rows : null,
  );
}