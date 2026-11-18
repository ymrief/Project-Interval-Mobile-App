import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/timezone.dart' as tz;

typedef DeviceTimezoneReader = Future<String?> Function();

/// Nama IANA timezone perangkat, atau null kalau tidak terbaca atau tidak dikenal
/// database `timezone`. Null aman: backend memakai `Asia/Jakarta` bila
/// `timezone` tidak dikirim saat mendaftar.
Future<String?> readDeviceTimezone() async {
  try {
    final id = (await FlutterTimezone.getLocalTimezone()).identifier;
    return tz.timeZoneDatabase.locations.containsKey(id) ? id : null;
  } on Object {
    return null;
  }
}

/// Provider agar bisa di-override di test.
final deviceTimezoneReaderProvider = Provider<DeviceTimezoneReader>(
      (ref) => readDeviceTimezone,
);

/// Timezone perangkat saat ini. Di-invalidate saat aplikasi kembali ke
/// foreground, karena pengguna bisa mengubahnya di pengaturan sistem.
final deviceTimezoneProvider = FutureProvider<String?>(
      (ref) => ref.watch(deviceTimezoneReaderProvider)(),
);