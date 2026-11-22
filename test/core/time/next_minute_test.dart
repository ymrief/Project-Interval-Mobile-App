import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/time/time_utils.dart';

void main() {
  test('tepat di awal menit: satu menit penuh', () {
    expect(untilNextMinute(DateTime.utc(2026, 11, 12, 13, 5)), const Duration(minutes: 1));
  });

  test('di tengah menit: sisa menit itu', () {
    expect(
      untilNextMinute(DateTime.utc(2026, 11, 12, 13, 5, 40)),
      const Duration(seconds: 20),
    );
  });

  test('milidetik ikut dihitung', () {
    expect(
      untilNextMinute(DateTime.utc(2026, 11, 12, 13, 5, 59, 500)),
      const Duration(milliseconds: 500),
    );
  });

  test('melewati pergantian jam dan hari', () {
    expect(
      untilNextMinute(DateTime.utc(2026, 11, 12, 23, 59, 30)),
      const Duration(seconds: 30),
    );
  });
}