import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/features/dashboard/data/dashboard_cache.dart';
import 'package:interval_app/features/dashboard/domain/dashboard_summary.dart';
import 'package:interval_app/features/dashboard/domain/today_dose.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';

import '../../helpers/dashboard_fixtures.dart';

void main() {
  test('TodayDose: toJson lalu fromJson mengembalikan nilai yang sama', () {
    final dose = fakeDose(
      logId: 'l1',
      status: LogStatus.taken,
      actionAt: DateTime.utc(2026, 11, 12, 13, 5),
      instructions: 'Diminum setelah makan',
    );

    final back = TodayDose.fromJson(jsonDecode(jsonEncode(dose.toJson())));

    expect(back.logId, 'l1');
    expect(back.status, LogStatus.taken);
    expect(back.scheduledAt, dose.scheduledAt);
    expect(back.actionAt, DateTime.utc(2026, 11, 12, 13, 5));
    expect(back.instructions, 'Diminum setelah makan');
    expect(back.doseUnit, dose.doseUnit);
  });

  test('DashboardSummary: persentase null tetap null setelah roundtrip', () {
    final summary = fakeSummary(weekly: null);

    final back = DashboardSummary.fromJson(jsonDecode(jsonEncode(summary.toJson())));

    expect(back.weeklyAdherencePercentage, isNull);
    expect(back.todayTakenCount, summary.todayTakenCount);
  });

  group('CachedDashboard', () {
    final cached = CachedDashboard(
      userId: 'u1',
      date: '2026-11-12',
      savedAt: DateTime.utc(2026, 11, 12, 13),
      doses: [fakeDose(logId: 'l1'), fakeDose(logId: 'l2', status: LogStatus.missed)],
      summary: fakeSummary(),
    );

    test('roundtrip', () {
      final back = CachedDashboard.fromJson(jsonDecode(jsonEncode(cached.toJson())));

      expect(back.userId, 'u1');
      expect(back.date, '2026-11-12');
      expect(back.savedAt, DateTime.utc(2026, 11, 12, 13));
      expect(back.doses.map((d) => d.logId), ['l1', 'l2']);
      expect(back.doses[1].status, LogStatus.missed);
    });

    test('sah hanya untuk pengguna dan hari yang sama', () {
      expect(cached.isValidFor(userId: 'u1', date: '2026-11-12'), isTrue);
      expect(cached.isValidFor(userId: 'u2', date: '2026-11-12'), isFalse);
      expect(cached.isValidFor(userId: 'u1', date: '2026-11-13'), isFalse);
    });
  });
}