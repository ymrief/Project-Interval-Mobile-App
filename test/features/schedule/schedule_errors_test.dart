import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/features/schedule/presentation/schedule_error_messages.dart';
import 'package:interval_app/l10n/app_localizations_id.dart';

void main() {
  final l10n = AppLocalizationsId();

  ScheduleErrors map(Map<String, String> errors, {List<int> owners = const []}) =>
      scheduleFormErrors(
        l10n,
        ValidationFailure(fieldErrors: errors),
        rowOwners: owners,
      );

  test('kunci times[i].field dipetakan ke ENTRI pemilik baris, bukan ke baris', () {
    // Entri 0 = 2 baris (indeks 0, 1); entri 1 = 1 baris (indeks 2).
    final errors = map(
      {'times[2].dayOfWeek': 'Day of week is required for WEEKLY schedules'},
      owners: const [0, 0, 1],
    );

    expect(errors.entryErrors, {1: l10n.scheduleDayInvalid});
    expect(errors.times, isNull);
  });

  test('scheduledTime dipetakan ke pesan jam', () {
    final errors = map(
      {'times[0].scheduledTime': 'Scheduled time is required'},
      owners: const [0],
    );

    expect(errors.entryErrors[0], l10n.scheduleTimeInvalid);
  });

  test('beberapa baris dari entri yang sama menghasilkan satu pesan', () {
    final errors = map(
      {
        'times[0].dayOfWeek': 'x',
        'times[1].dayOfWeek': 'x',
      },
      owners: const [0, 0],
    );

    expect(errors.entryErrors, {0: l10n.scheduleDayInvalid});
  });

  test('indeks baris di luar jangkauan menjadi error daftar jam', () {
    final errors = map({'times[9].dayOfWeek': 'x'}, owners: const [0]);

    expect(errors.entryErrors, isEmpty);
    expect(errors.times, l10n.scheduleTimesInvalid);
  });

  test('kunci times (tanpa indeks) menjadi error daftar jam', () {
    final errors = map({'times': 'Duplicate times are not allowed'});

    expect(errors.times, l10n.scheduleTimesInvalid);
  });

  test('field inline dipetakan dari namanya', () {
    final errors = map({
      'doseQuantity': 'Dose quantity must be greater than 0',
      'intervalDays': 'Interval days must be at least 1 for INTERVAL schedules',
      'endDate': 'End date must not be earlier than start date',
    });

    expect(errors.fields['doseQuantity'], l10n.scheduleDoseInvalid);
    expect(errors.fields['intervalDays'], l10n.scheduleIntervalInvalid);
    expect(errors.fields['endDate'], l10n.scheduleEndBeforeStart);
  });

  test('semua pelanggaran sekaligus dipetakan bersama-sama', () {
    final errors = map(
      {
        'doseQuantity': 'x',
        'endDate': 'x',
        'times[1].scheduledTime': 'x',
        'times': 'x',
      },
      owners: const [0, 1],
    );

    expect(errors.fields.keys, containsAll(['doseQuantity', 'endDate']));
    expect(errors.entryErrors, {1: l10n.scheduleTimeInvalid});
    expect(errors.times, l10n.scheduleTimesInvalid);
  });

  test('kunci tanpa tempat inline masuk ke pesan umum', () {
    final errors = map({
      'medicationId': 'Medication is not active',
      'startDate': 'Start date cannot be changed',
    });

    expect(errors.general, contains(l10n.scheduleMedicationPaused));
    expect(errors.general, contains(l10n.scheduleStartDateInvalid));
  });

  test('kunci tak dikenal menjadi pesan validasi umum', () {
    final errors = map({'lainnya': 'x'});

    expect(errors.general, l10n.failureValidation);
  });

  test('kegagalan non-422 menjadi pesan umum', () {
    final errors = scheduleFormErrors(
      l10n,
      const NetworkFailure(),
      rowOwners: const [],
    );

    expect(errors.general, l10n.failureNetwork);
  });
}