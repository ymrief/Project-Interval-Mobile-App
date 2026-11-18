import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/features/schedule/domain/schedule.dart';
import 'package:interval_app/features/schedule/domain/schedule_input.dart';
import 'package:interval_app/l10n/app_localizations.dart';

extension DoseUnitLabel on DoseUnit {
  String label(AppLocalizations l10n) => switch (this) {
    DoseUnit.tablet => l10n.doseUnitTablet,
    DoseUnit.capsule => l10n.doseUnitCapsule,
    DoseUnit.ml => l10n.doseUnitMl,
    DoseUnit.drop => l10n.doseUnitDrop,
    DoseUnit.other => l10n.doseUnitOther,
  };
}

/// Contoh: `1 tablet`, `0,5 mL`.
String describeDose(AppLocalizations l10n, double quantity, DoseUnit unit) =>
    '${formatDoseQuantity(quantity)} ${unit.label(l10n)}';

String describeFrequency(AppLocalizations l10n, Schedule schedule) =>
    switch (schedule.frequencyType) {
      FrequencyType.daily => l10n.scheduleFrequencyDailyText,
      FrequencyType.weekly => l10n.scheduleFrequencyWeeklyText,
      FrequencyType.interval =>
          l10n.scheduleFrequencyIntervalText(schedule.intervalDays ?? 1),
    };

/// Harian dan interval: satu baris berisi semua jam (`08:00, 20:00`).
/// Mingguan: satu baris per jam (`Sen, Kam · 08:00`).
List<String> describeTimes(AppLocalizations l10n, Schedule schedule) {
  if (schedule.frequencyType == FrequencyType.weekly) {
    return [
      for (final entry in groupTimesIntoEntries(schedule.times))
        '${(entry.days.toList()..sort()).map(weekdayShortId).join(', ')}'
            ' · ${entry.time.format()}',
    ];
  }
  final times = schedule.times.map((t) => t.time.format()).toList()..sort();
  return [times.join(', ')];
}

/// `Mulai 11 Nov 2026` atau `Mulai 11 Nov 2026 · sampai 30 Nov 2026`.
String describePeriod(AppLocalizations l10n, Schedule schedule) {
  final start = l10n.scheduleStartsOn(formatDateShortId(schedule.startDate));
  final end = schedule.endDate;
  return end == null
      ? start
      : '$start · ${l10n.scheduleEndsOn(formatDateShortId(end))}';
}