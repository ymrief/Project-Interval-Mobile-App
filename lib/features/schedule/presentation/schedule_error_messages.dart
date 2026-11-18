import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/failure_message.dart';
import 'package:interval_app/l10n/app_localizations.dart';

class ScheduleErrors {
  const ScheduleErrors({
    this.fields = const {},
    this.entryErrors = const {},
    this.times,
    this.general,
  });

  /// Error inline: `doseQuantity`, `intervalDays`, `endDate`.
  final Map<String, String> fields;

  /// Error per ENTRI jam (indeks entri, bukan indeks baris API).
  final Map<int, String> entryErrors;

  /// Error daftar jam secara keseluruhan.
  final String? times;

  /// Pesan umum (kunci yang tidak punya tempat inline, atau kegagalan non-422).
  final String? general;
}

final _rowKey = RegExp(r'^times\[(\d+)\]\.(\w+)$');

/// Memetakan 422 dari server. Pesan dipilih dari NAMA field, bukan dari teks
/// Inggris server. Kunci `times[i].field` merujuk ke indeks BARIS yang dikirim;
/// [rowOwners] (dari `flattenTimeEntries`) menerjemahkannya ke entri jam yang tepat.
ScheduleErrors scheduleFormErrors(
    AppLocalizations l10n,
    ApiFailure failure, {
      required List<int> rowOwners,
    }) {
  if (failure is! ValidationFailure || failure.fieldErrors.isEmpty) {
    return ScheduleErrors(general: failureMessage(l10n, failure));
  }

  final fields = <String, String>{};
  final entryErrors = <int, String>{};
  final general = <String>[];
  String? times;

  for (final key in failure.fieldErrors.keys) {
    final row = _rowKey.firstMatch(key);
    if (row != null) {
      final index = int.parse(row.group(1)!);
      final owner = index < rowOwners.length ? rowOwners[index] : null;
      final message = switch (row.group(2)) {
        'scheduledTime' => l10n.scheduleTimeInvalid,
        'dayOfWeek' => l10n.scheduleDayInvalid,
        _ => null,
      };
      if (owner != null && message != null) {
        entryErrors.putIfAbsent(owner, () => message);
      } else {
        times ??= l10n.scheduleTimesInvalid;
      }
      continue;
    }
    switch (key) {
      case 'doseQuantity':
        fields[key] = l10n.scheduleDoseInvalid;
      case 'intervalDays':
        fields[key] = l10n.scheduleIntervalInvalid;
      case 'endDate':
        fields[key] = l10n.scheduleEndBeforeStart;
      case 'times':
        times ??= l10n.scheduleTimesInvalid;
      case 'startDate':
        general.add(l10n.scheduleStartDateInvalid);
      case 'doseUnit':
        general.add(l10n.scheduleDoseUnitInvalid);
      case 'frequencyType':
        general.add(l10n.scheduleFrequencyInvalid);
      case 'medicationId':
        general.add(l10n.scheduleMedicationPaused);
    }
  }

  if (fields.isEmpty && entryErrors.isEmpty && times == null && general.isEmpty) {
    return ScheduleErrors(general: l10n.failureValidation);
  }
  return ScheduleErrors(
    fields: fields,
    entryErrors: entryErrors,
    times: times,
    general: general.isEmpty ? null : general.join('\n'),
  );
}