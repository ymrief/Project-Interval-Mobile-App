import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/network/patch_value.dart';
import 'package:interval_app/features/tracking/domain/adherence_report.dart';
import 'package:interval_app/features/tracking/domain/history_filter.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';
import 'package:interval_app/features/tracking/domain/log_transitions.dart';

void main() {
  final today = DateTime.utc(2026, 11, 12);

  group('rangeForPreset', () {
    test('30 hari terakhir: hari ini dikurangi 29 sampai hari ini (30 hari)', () {
      final range = rangeForPreset(RangePreset.last30Days, today);

      expect(range.from, DateTime.utc(2026, 10, 14));
      expect(range.to, today);
      expect(range.days, 30);
    });

    test('7 hari terakhir', () {
      final range = rangeForPreset(RangePreset.last7Days, today);

      expect(range, DateRange(DateTime.utc(2026, 11, 6), today));
      expect(range.days, 7);
    });

    test('hari ini', () {
      expect(rangeForPreset(RangePreset.today, today), DateRange(today, today));
    });

    test('mendatang: sampai 2 hari ke depan', () {
      expect(
        rangeForPreset(RangePreset.upcoming, today),
        DateRange(today, DateTime.utc(2026, 11, 14)),
      );
    });

    test('kustom memakai rentang pilihan pengguna', () {
      final custom = DateRange(DateTime.utc(2026, 1, 1), DateTime.utc(2026, 3, 1));

      expect(rangeForPreset(RangePreset.custom, today, custom: custom), custom);
    });

    test('melintasi batas bulan dan tahun', () {
      final range = rangeForPreset(RangePreset.last7Days, DateTime.utc(2027, 1, 3));

      expect(range.from, DateTime.utc(2026, 12, 28));
    });
  });

  group('DateRange', () {
    test('days menghitung kedua ujung', () {
      expect(DateRange(today, today).days, 1);
    });

    test('batas 366 hari', () {
      final from = DateTime.utc(2026, 1, 1);

      expect(DateRange(from, shiftDays(from, 365)).withinLimit, isTrue); // 366 hari
      expect(DateRange(from, shiftDays(from, 366)).withinLimit, isFalse); // 367 hari
    });
  });

  group('bucketRanges', () {
    void expectCovers(DateRange range, List<DateRange> buckets) {
      expect(buckets.first.from, range.from);
      expect(buckets.last.to, range.to);
      for (var i = 0; i < buckets.length - 1; i++) {
        expect(buckets[i + 1].from, shiftDays(buckets[i].to, 1)); // tanpa celah
      }
      expect(buckets.fold<int>(0, (sum, b) => sum + b.days), range.days);
    }

    test('7 hari: satu batang per hari', () {
      final range = rangeForPreset(RangePreset.last7Days, today);

      final buckets = bucketRanges(range);

      expect(buckets, hasLength(7));
      expectCovers(range, buckets);
    });

    test('30 hari: 10 batang, masing-masing 3 hari', () {
      final range = rangeForPreset(RangePreset.last30Days, today);

      final buckets = bucketRanges(range);

      expect(buckets, hasLength(10));
      expect(buckets.every((b) => b.days == 3), isTrue);
      expectCovers(range, buckets);
    });

    test('366 hari: paling banyak 12 batang, yang terakhir lebih pendek', () {
      final from = DateTime.utc(2026, 1, 1);
      final range = DateRange(from, shiftDays(from, 365));

      final buckets = bucketRanges(range);

      expect(buckets, hasLength(12));
      expect(buckets.first.days, 31);
      expect(buckets.last.days, 25);
      expectCovers(range, buckets);
    });

    test('satu hari: satu batang', () {
      expect(bucketRanges(DateRange(today, today)), hasLength(1));
    });
  });

  group('allowedTargets (tabel Bagian 4.2)', () {
    test('PENDING: diminum atau dilewati', () {
      expect(allowedTargets(LogStatus.pending), [LogStatus.taken, LogStatus.skipped]);
    });

    test('TAKEN dan SKIPPED: bisa ditukar atau dibatalkan', () {
      expect(allowedTargets(LogStatus.taken), [LogStatus.skipped, LogStatus.pending]);
      expect(allowedTargets(LogStatus.skipped), [LogStatus.taken, LogStatus.pending]);
    });

    test('MISSED tidak pernah kembali ke PENDING', () {
      expect(allowedTargets(LogStatus.missed), [LogStatus.taken, LogStatus.skipped]);
      expect(allowedTargets(LogStatus.missed), isNot(contains(LogStatus.pending)));
    });

    test('CANCELLED tidak bisa diubah', () {
      expect(allowedTargets(LogStatus.cancelled), isEmpty);
    });
  });

  test('catatan hanya bisa diubah pada PENDING, TAKEN, SKIPPED', () {
    expect(canEditNotes(LogStatus.pending), isTrue);
    expect(canEditNotes(LogStatus.taken), isTrue);
    expect(canEditNotes(LogStatus.skipped), isTrue);
    expect(canEditNotes(LogStatus.missed), isFalse);
    expect(canEditNotes(LogStatus.cancelled), isFalse);
  });

  group('buildNotesPatch', () {
    test('tidak berubah: Keep', () {
      expect(buildNotesPatch('Sudah makan', 'Sudah makan'), isA<Keep<String>>());
      expect(buildNotesPatch('Sudah makan', '  Sudah makan '), isA<Keep<String>>());
      expect(buildNotesPatch(null, '   '), isA<Keep<String>>());
    });

    test('dikosongkan: Clear (null eksplisit)', () {
      expect(buildNotesPatch('Sudah makan', ''), isA<Clear<String>>());
      expect(buildNotesPatch('Sudah makan', '   '), isA<Clear<String>>());
    });

    test('diisi atau diubah: Assign dengan nilai di-trim', () {
      final patch = buildNotesPatch(null, '  Pusing  ');

      expect(patch, isA<Assign<String>>());
      expect((patch as Assign<String>).value, 'Pusing');
    });
  });

  test('AdherenceReport.fromJson: persentase null tetap null', () {
    final report = AdherenceReport.fromJson({
      'totalScheduled': 0,
      'taken': 0,
      'skipped': 0,
      'missed': 0,
      'pending': 0,
      'adherencePercentage': null,
    });

    expect(report.adherencePercentage, isNull);
    expect(report.totalScheduled, 0);
  });
}