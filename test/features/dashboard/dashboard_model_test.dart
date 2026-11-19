import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/features/dashboard/domain/dashboard_summary.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';

import '../../helpers/dashboard_fixtures.dart';

void main() {
  setUpAll(initTimeSupport);

  group('DashboardSummary', () {
    test('fromJson membaca semua field', () {
      final s = DashboardSummary.fromJson({
        'activeMedicationCount': 3,
        'todayScheduledCount': 6,
        'todayTakenCount': 2,
        'todaySkippedCount': 0,
        'todayPendingCount': 3,
        'todayMissedCount': 1,
        'weeklyAdherencePercentage': 80.00,
      });

      expect(s.todayTakenCount, 2);
      expect(s.weeklyAdherencePercentage, 80.0);
    });

    test('adherence null tetap null (bukan 0)', () {
      final s = DashboardSummary.fromJson({
        'activeMedicationCount': 0,
        'todayScheduledCount': 0,
        'todayTakenCount': 0,
        'todaySkippedCount': 0,
        'todayPendingCount': 0,
        'todayMissedCount': 0,
        'weeklyAdherencePercentage': null,
      });

      expect(s.weeklyAdherencePercentage, isNull);
    });

    test('moveDose: pending -> taken', () {
      final s = fakeSummary().moveDose(from: LogStatus.pending, to: LogStatus.taken);

      expect(s.todayTakenCount, 3);
      expect(s.todayPendingCount, 2);
      expect(s.todayScheduledCount, 6); // total tidak berubah
    });

    test('moveDose: missed -> taken (diminum terlambat)', () {
      final s = fakeSummary().moveDose(from: LogStatus.missed, to: LogStatus.taken);

      expect(s.todayMissedCount, 0);
      expect(s.todayTakenCount, 3);
    });

    test('moveDose dan kebalikannya mengembalikan hitungan semula', () {
      final original = fakeSummary();

      final back = original
          .moveDose(from: LogStatus.pending, to: LogStatus.skipped)
          .moveDose(from: LogStatus.skipped, to: LogStatus.pending);

      expect(back.todayTakenCount, original.todayTakenCount);
      expect(back.todaySkippedCount, original.todaySkippedCount);
      expect(back.todayPendingCount, original.todayPendingCount);
      expect(back.todayMissedCount, original.todayMissedCount);
    });

    test('moveDose tidak membuat hitungan negatif', () {
      final s = fakeSummary(pending: 0).moveDose(from: LogStatus.pending, to: LogStatus.taken);

      expect(s.todayPendingCount, 0);
    });

    test('moveDose tidak menyentuh adherence mingguan dan obat aktif', () {
      final s = fakeSummary(weekly: null)
          .moveDose(from: LogStatus.pending, to: LogStatus.taken);

      expect(s.weeklyAdherencePercentage, isNull);
      expect(s.activeMedicationCount, 3);
    });
  });

  group('untilNextLocalMidnight', () {
    test('menghitung sisa waktu di zona profil', () {
      // 16:30 UTC = 23:30 WIB.
      final wait = untilNextLocalMidnight(
        'Asia/Jakarta',
        nowUtc: DateTime.utc(2026, 11, 12, 16, 30),
      );

      expect(wait, const Duration(minutes: 30));
    });

    test('zona berbeda memberi sisa waktu berbeda pada instan yang sama', () {
      final now = DateTime.utc(2026, 11, 12, 16, 30);

      expect(untilNextLocalMidnight('Asia/Makassar', nowUtc: now), const Duration(hours: 23, minutes: 30));
    });

    test('tepat tengah malam: satu hari penuh berikutnya', () {
      final wait = untilNextLocalMidnight(
        'Asia/Jakarta',
        nowUtc: DateTime.utc(2026, 11, 12, 17),
      );

      expect(wait, const Duration(hours: 24));
    });

    test('hari DST berakhir berdurasi 25 jam (bukan 24 tetap)', () {
      // 1 Nov 2026: DST AS berakhir. 04:00 UTC = 00:00 EDT, tengah malam berikutnya
      // (2 Nov 00:00 EST = 05:00 UTC) adalah 25 jam kemudian.
      final wait = untilNextLocalMidnight(
        'America/New_York',
        nowUtc: DateTime.utc(2026, 11, 1, 4),
      );

      expect(wait, const Duration(hours: 25));
    });
  });
}