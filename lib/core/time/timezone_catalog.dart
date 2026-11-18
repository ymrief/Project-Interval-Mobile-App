import 'package:timezone/timezone.dart' as tz;

const _indonesiaAbbreviations = {
  'Asia/Jakarta': 'WIB',
  'Asia/Pontianak': 'WIB',
  'Asia/Makassar': 'WITA',
  'Asia/Jayapura': 'WIT',
};

// Hanya nama berbasis wilayah. Alias lama (US/Pacific), Etc/GMT±N, dan singkatan
// (EST5EDT) disaring supaya daftar bisa dipahami dan nama yang dikirim ke
// backend tidak aneh.
const _regionPrefixes = [
  'Africa/',
  'America/',
  'Antarctica/',
  'Arctic/',
  'Asia/',
  'Atlantic/',
  'Australia/',
  'Europe/',
  'Indian/',
  'Pacific/',
];

class TimezoneOption {
  const TimezoneOption({
    required this.id,
    required this.offset,
    this.abbreviation,
  });

  /// Nama IANA, persis yang dikirim ke backend.
  final String id;

  /// Selisih terhadap UTC PADA SAAT ini (memperhitungkan DST).
  final Duration offset;

  /// Singkatan lokal; saat ini hanya untuk zona Indonesia (WIB, WITA, WIT).
  final String? abbreviation;

  bool get isIndonesia => abbreviation != null;
  String get offsetLabel => formatUtcOffset(offset);
}

/// Contoh: `UTC+07:00`, `UTC-03:30`.
String formatUtcOffset(Duration offset) {
  final sign = offset.isNegative ? '-' : '+';
  final abs = offset.abs();
  final hours = abs.inHours.toString().padLeft(2, '0');
  final minutes = (abs.inMinutes % 60).toString().padLeft(2, '0');
  return 'UTC$sign$hours:$minutes';
}

/// Zona Indonesia di atas (urut WIB, WITA, WIT), sisanya urut abjad.
/// Database `timezone` harus sudah diinisialisasi (initTimeSupport).
List<TimezoneOption> buildTimezoneOptions(DateTime nowUtc) {
  final instant = nowUtc.toUtc();
  final options = <TimezoneOption>[
    for (final entry in tz.timeZoneDatabase.locations.entries)
      if (_regionPrefixes.any(entry.key.startsWith))
        TimezoneOption(
          id: entry.key,
          offset: tz.TZDateTime.from(instant, entry.value).timeZoneOffset,
          abbreviation: _indonesiaAbbreviations[entry.key],
        ),
  ];
  options.sort((a, b) {
    if (a.isIndonesia != b.isIndonesia) return a.isIndonesia ? -1 : 1;
    if (a.isIndonesia) {
      final byOffset = a.offset.compareTo(b.offset);
      if (byOffset != 0) return byOffset;
    }
    return a.id.compareTo(b.id);
  });
  return options;
}

String _normalize(String s) => s.trim().toLowerCase().replaceAll('_', ' ');

/// Mencari di nama, singkatan, dan label offset (mis. `makassar`, `wib`, `+08:00`).
List<TimezoneOption> filterTimezoneOptions(
    List<TimezoneOption> options,
    String query,
    ) {
  final q = _normalize(query);
  if (q.isEmpty) return options;
  return options
      .where(
        (o) =>
    _normalize(o.id).contains(q) ||
        (o.abbreviation != null && _normalize(o.abbreviation!).contains(q)) ||
        _normalize(o.offsetLabel).contains(q),
  )
      .toList();
}