import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Panggil sekali saat startup (dan di setUpAll pada test yang memakai file ini).
/// Memakai database timezone lengkap (`latest.dart`), bukan `latest_10y`,
/// supaya hasilnya tidak salah untuk tanggal di luar rentang paket.
Future<void> initTimeSupport() async {
  tzdata.initializeTimeZones();
  await initializeDateFormatting('id');
}

/// Mengubah waktu dari API (ISO 8601 dengan offset, mis. `2026-11-12T20:00:00+07:00`)
/// menjadi waktu dinding di zona profil ([timeZoneName], nama IANA).
///
/// `DateTime.parse` menghasilkan instan UTC dan membuang offset asli, dan
/// `toLocal()` memakai zona perangkat, jadi konversi harus lewat `timezone`.
/// Melempar `LocationNotFoundException` kalau nama zona tidak dikenal.
tz.TZDateTime parseApiDateTime(String iso, String timeZoneName) {
  final instant = DateTime.parse(iso).toUtc();
  return tz.TZDateTime.from(instant, tz.getLocation(timeZoneName));
}

/// Tanggal tanpa zona (`YYYY-MM-DD`, mis. `startDate`). Dikembalikan sebagai
/// tengah malam UTC; hanya tahun, bulan, dan harinya yang bermakna, sehingga
/// tidak ada risiko bergeser hari karena zona atau DST.
DateTime parseApiDate(String value) {
  final parts = value.split('-');
  if (parts.length != 3) {
    throw FormatException('Tanggal harus berformat YYYY-MM-DD', value);
  }
  return DateTime.utc(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}

/// "Hari ini" menurut zona profil, sebagai `YYYY-MM-DD` untuk parameter query.
/// [nowUtc] hanya untuk test; produksi memakai jam perangkat.
String todayInZone(String timeZoneName, {DateTime? nowUtc}) {
  final now = tz.TZDateTime.from(
    (nowUtc ?? DateTime.now()).toUtc(),
    tz.getLocation(timeZoneName),
  );
  return formatApiDate(now);
}

/// Waktu sekarang (waktu dinding) di zona [timeZoneName]. [nowUtc] hanya untuk test.
tz.TZDateTime nowInZone(String timeZoneName, {DateTime? nowUtc}) =>
    tz.TZDateTime.from(
      (nowUtc ?? DateTime.now()).toUtc(),
      tz.getLocation(timeZoneName),
    );

/// Mengubah instan (mis. `createdAt` yang sudah di-parse) menjadi waktu dinding
/// di zona profil.
tz.TZDateTime inZone(DateTime instant, String timeZoneName) =>
    tz.TZDateTime.from(instant.toUtc(), tz.getLocation(timeZoneName));

// Format mesin memakai locale 'en_US' agar angkanya selalu ASCII.
final _apiDate = DateFormat('yyyy-MM-dd', 'en_US');

/// `YYYY-MM-DD` untuk dikirim ke backend.
String formatApiDate(DateTime date) => _apiDate.format(date);

/// `HH:mm:ss` untuk dikirim ke backend (klien tidak pernah mengirim timestamp).
String formatApiTime(int hour, int minute) =>
    '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}:00';

/// Contoh: `Kamis, 12 November 2026`.
String formatDateLongId(DateTime date) =>
    DateFormat('EEEE, d MMMM y', 'id').format(date);

/// Contoh: `12 Nov 2026`.
String formatDateShortId(DateTime date) =>
    DateFormat('d MMM y', 'id').format(date);

/// Contoh: `20:00`. Memakai titik dua agar tidak ambigu dengan angka desimal.
String formatTimeId(DateTime date) => DateFormat('HH:mm', 'id').format(date);

/// Nama hari: 1 = Senin ... 7 = Minggu (sama dengan `dayOfWeek` di API).
/// 2 Nov 2026 adalah hari Senin, dipakai sebagai acuan.
String weekdayShortId(int dayOfWeek) =>
    DateFormat('EEE', 'id').format(DateTime.utc(2026, 11, 1 + dayOfWeek));

String weekdayLongId(int dayOfWeek) =>
    DateFormat('EEEE', 'id').format(DateTime.utc(2026, 11, 1 + dayOfWeek));

/// Lama waktu sampai tengah malam LOKAL berikutnya di zona [timeZoneName].
/// Dihitung dengan aritmetika kalender zona itu (bukan 24 jam tetap), jadi hari
/// dengan perubahan DST menghasilkan 23 atau 25 jam. Tepat pada tengah malam
/// menghasilkan satu hari penuh berikutnya.
Duration untilNextLocalMidnight(String timeZoneName, {required DateTime nowUtc}) {
  final location = tz.getLocation(timeZoneName);
  final now = tz.TZDateTime.from(nowUtc.toUtc(), location);
  final nextMidnight = tz.TZDateTime(location, now.year, now.month, now.day + 1);
  return nextMidnight.difference(now);
}

/// Contoh: `12 Nov`.
String formatDayMonthId(DateTime date) => DateFormat('d MMM', 'id').format(date);

/// Lama waktu sampai awal menit berikutnya. Dipakai agar jam di layar hanya
/// "bangun" sekali per menit (bukan beberapa kali), menghemat baterai.
Duration untilNextMinute(DateTime now) {
  final utc = now.toUtc();
  final next = DateTime.utc(utc.year, utc.month, utc.day, utc.hour, utc.minute + 1);
  return next.difference(utc);
}