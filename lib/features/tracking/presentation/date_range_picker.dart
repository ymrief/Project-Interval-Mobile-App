import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/features/tracking/domain/history_filter.dart';
import 'package:material_ui/material_ui.dart';

abstract interface class DateRangePicker {
  /// Mengembalikan rentang tanggal (tengah malam UTC), atau null bila dibatalkan.
  Future<DateRange?> pick(
      BuildContext context, {
        required DateRange initial,
        required DateTime first,
        required DateTime last,
      });
}

class MaterialDateRangePicker implements DateRangePicker {
  const MaterialDateRangePicker();

  @override
  Future<DateRange?> pick(
      BuildContext context, {
        required DateRange initial,
        required DateTime first,
        required DateTime last,
      }) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: first,
      lastDate: last,
      initialDateRange: DateTimeRange(start: initial.from, end: initial.to),
    );
    if (picked == null) return null;
    return DateRange(
      DateTime.utc(picked.start.year, picked.start.month, picked.start.day),
      DateTime.utc(picked.end.year, picked.end.month, picked.end.day),
    );
  }
}

final dateRangePickerProvider = Provider<DateRangePicker>(
      (ref) => const MaterialDateRangePicker(),
);