import 'package:interval_app/features/tracking/domain/history_filter.dart';
import 'package:interval_app/features/tracking/presentation/date_range_picker.dart';
import 'package:material_ui/material_ui.dart';

class FakeDateRangePicker implements DateRangePicker {
  FakeDateRangePicker([this.result]);

  DateRange? result;
  int picks = 0;

  @override
  Future<DateRange?> pick(
      BuildContext context, {
        required DateRange initial,
        required DateTime first,
        required DateTime last,
      }) async {
    picks++;
    return result;
  }
}