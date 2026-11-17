import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/time/time_utils.dart';

void main() {
  setUpAll(initTimeSupport);

  group('parseApiDateTime', () {
    test('Asia/Jakarta mempertahankan 20:00', () {
      final t = parseApiDateTime('2026-11-12T20:00:00+07:00', 'Asia/Jakarta');

      expect(t.hour, 20);
      expect(t.day, 12);
    });

    test('Asia/Makassar menampilkan jam yang sama sebagai 21:00', () {
      final jakarta = parseApiDateTime(
        '2026-11-12T20:00:00+07:00',
        'Asia/Jakarta',
      );
      final makassar = parseApiDateTime(
        '2026-11-12T20:00:00+07:00',
        'Asia/Makassar',
      );

      expect(makassar.hour, 21);
      expect(makassar.isAtSameMomentAs(jakarta), isTrue);
    });

    test('pergantian hari mengikuti zona profil', () {
      final t = parseApiDateTime('2026-11-12T23:30:00+07:00', 'Asia/Makassar');

      expect(t.day, 13);
      expect(t.hour, 0);
      expect(t.minute, 30);
    });
  });

  group('todayInZone', () {
    test('sebelum tengah malam Jakarta masih hari yang sama', () {
      final now = DateTime.utc(2026, 11, 12, 16, 59);

      expect(todayInZone('Asia/Jakarta', nowUtc: now), '2026-11-12');
    });

    test('tepat tengah malam Jakarta sudah hari berikutnya', () {
      final now = DateTime.utc(2026, 11, 12, 17, 0);

      expect(todayInZone('Asia/Jakarta', nowUtc: now), '2026-11-13');
    });

    test('instan yang sama bisa jatuh di tanggal berbeda antar zona', () {
      final now = DateTime.utc(2026, 11, 12, 16, 30);

      expect(todayInZone('Asia/Jakarta', nowUtc: now), '2026-11-12');
      expect(todayInZone('Asia/Makassar', nowUtc: now), '2026-11-13');
    });
  });

  group('format', () {
    test('format mesin untuk dikirim ke backend', () {
      final t = parseApiDateTime('2026-11-12T20:00:00+07:00', 'Asia/Jakarta');

      expect(formatApiDate(t), '2026-11-12');
      expect(formatApiTime(8, 5), '08:05:00');
    });

    test('tanggal tanpa zona tidak bergeser', () {
      final d = parseApiDate('2026-11-12');

      expect(formatDateLongId(d), 'Kamis, 12 November 2026');
      expect(formatDateShortId(d), '12 Nov 2026');
    });

    test('jam Indonesia', () {
      final t = parseApiDateTime('2026-11-12T20:00:00+07:00', 'Asia/Jakarta');

      expect(formatTimeId(t), '20:00');
    });

    test('parseApiDate menolak format salah', () {
      expect(() => parseApiDate('12-11-2026x'), throwsFormatException);
    });
  });
}