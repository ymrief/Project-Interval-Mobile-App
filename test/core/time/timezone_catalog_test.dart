import 'package:flutter_test/flutter_test.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/core/time/timezone_catalog.dart';

void main() {
  setUpAll(initTimeSupport);

  // 12 Nov 2026, 13:00 UTC: sesudah DST Amerika Utara berakhir (1 Nov).
  final now = DateTime.utc(2026, 11, 12, 13);

  group('buildTimezoneOptions', () {
    test('zona Indonesia di atas, urut WIB, WITA, WIT', () {
      final ids = buildTimezoneOptions(now).take(4).map((o) => o.id);

      expect(ids, [
        'Asia/Jakarta',
        'Asia/Pontianak',
        'Asia/Makassar',
        'Asia/Jayapura',
      ]);
    });

    test('hanya zona berbasis wilayah', () {
      final options = buildTimezoneOptions(now);

      expect(options.any((o) => o.id == 'Asia/Tokyo'), isTrue);
      expect(options.any((o) => o.id.startsWith('Etc/')), isFalse);
    });

    test('offset dan singkatan', () {
      final byId = {for (final o in buildTimezoneOptions(now)) o.id: o};

      expect(byId['Asia/Jakarta']!.offset, const Duration(hours: 7));
      expect(byId['Asia/Jakarta']!.abbreviation, 'WIB');
      expect(byId['Asia/Makassar']!.offset, const Duration(hours: 8));
      expect(byId['Asia/Makassar']!.abbreviation, 'WITA');
      expect(byId['Asia/Jayapura']!.offset, const Duration(hours: 9));
      expect(byId['Asia/Jayapura']!.abbreviation, 'WIT');
    });

    test('offset memperhitungkan DST pada tanggal yang diberikan', () {
      final newYork = buildTimezoneOptions(now).firstWhere(
            (o) => o.id == 'America/New_York',
      );
      final summer = buildTimezoneOptions(DateTime.utc(2026, 7, 12, 13)).firstWhere(
            (o) => o.id == 'America/New_York',
      );

      expect(newYork.offset, const Duration(hours: -5));
      expect(summer.offset, const Duration(hours: -4));
    });
  });

  test('formatUtcOffset', () {
    expect(formatUtcOffset(const Duration(hours: 7)), 'UTC+07:00');
    expect(formatUtcOffset(const Duration(hours: -3, minutes: -30)), 'UTC-03:30');
    expect(formatUtcOffset(const Duration(hours: 5, minutes: 45)), 'UTC+05:45');
    expect(formatUtcOffset(Duration.zero), 'UTC+00:00');
  });

  group('filterTimezoneOptions', () {
    late List<TimezoneOption> all;

    setUp(() {
      all = buildTimezoneOptions(now);
    });

    List<String> ids(String query) =>
        filterTimezoneOptions(all, query).map((o) => o.id).toList();

    test('kueri kosong mengembalikan semua', () {
      expect(filterTimezoneOptions(all, '  ').length, all.length);
    });

    test('mencari berdasarkan nama, tanpa peka huruf besar', () {
      expect(ids('makassar'), contains('Asia/Makassar'));
    });

    test('spasi cocok dengan garis bawah', () {
      expect(ids('new york'), contains('America/New_York'));
    });

    test('mencari berdasarkan singkatan', () {
      expect(ids('wib'), containsAll(['Asia/Jakarta', 'Asia/Pontianak']));
    });

    test('mencari berdasarkan offset', () {
      expect(ids('+08:00'), contains('Asia/Makassar'));
    });

    test('tanpa hasil', () {
      expect(ids('zzzz-tidak-ada'), isEmpty);
    });
  });

  test('nowInZone mengikuti zona yang diminta', () {
    expect(nowInZone('Asia/Jakarta', nowUtc: now).hour, 20);
    expect(nowInZone('Asia/Makassar', nowUtc: now).hour, 21);
  });
}