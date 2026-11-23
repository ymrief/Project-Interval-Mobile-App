import 'package:interval_app/features/tracking/domain/log_status.dart';
import 'package:material_ui/material_ui.dart';

@immutable
class StatusPalette {
  const StatusPalette({
    required this.accent,
    required this.container,
    required this.onContainer,
  });

  /// Warna kuat: strip, ikon, titik.
  final Color accent;

  /// Latar lembut untuk lencana dan kotak hitungan.
  final Color container;

  /// Teks di atas [container] (kontras terjaga).
  final Color onContainer;

  static StatusPalette lerp(StatusPalette a, StatusPalette b, double t) => StatusPalette(
    accent: Color.lerp(a.accent, b.accent, t)!,
    container: Color.lerp(a.container, b.container, t)!,
    onContainer: Color.lerp(a.onContainer, b.onContainer, t)!,
  );
}

/// Warna status dosis yang sama di seluruh aplikasi (Beranda, riwayat, detail).
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.taken,
    required this.skipped,
    required this.missed,
    required this.pending,
    required this.cancelled,
  });

  final StatusPalette taken;
  final StatusPalette skipped;
  final StatusPalette missed;
  final StatusPalette pending;
  final StatusPalette cancelled;

  static const light = StatusColors(
    taken: StatusPalette(accent: Color(0xFF2E7D32), container: Color(0xFFDDF1DE), onContainer: Color(0xFF1B5E20)),
    skipped: StatusPalette(accent: Color(0xFFB26A00), container: Color(0xFFFFEFD2), onContainer: Color(0xFF7A4A00)),
    missed: StatusPalette(accent: Color(0xFFBA1A1A), container: Color(0xFFFFDAD6), onContainer: Color(0xFF93000A)),
    pending: StatusPalette(accent: Color(0xFF0F766E), container: Color(0xFFD6F0EC), onContainer: Color(0xFF00504A)),
    cancelled: StatusPalette(accent: Color(0xFF6F7977), container: Color(0xFFE1E4E3), onContainer: Color(0xFF3F4947)),
  );

  static const dark = StatusColors(
    taken: StatusPalette(accent: Color(0xFF81C784), container: Color(0xFF1E3A20), onContainer: Color(0xFFC8E6C9)),
    skipped: StatusPalette(accent: Color(0xFFFFB74D), container: Color(0xFF4A3200), onContainer: Color(0xFFFFE0B2)),
    missed: StatusPalette(accent: Color(0xFFFFB4AB), container: Color(0xFF5C1A16), onContainer: Color(0xFFFFDAD6)),
    pending: StatusPalette(accent: Color(0xFF4DB6AC), container: Color(0xFF00403B), onContainer: Color(0xFFA8EDE5)),
    cancelled: StatusPalette(accent: Color(0xFFA0AAA8), container: Color(0xFF2E3534), onContainer: Color(0xFFD5DBD9)),
  );

  StatusPalette forStatus(LogStatus status) => switch (status) {
    LogStatus.taken => taken,
    LogStatus.skipped => skipped,
    LogStatus.missed => missed,
    LogStatus.pending => pending,
    LogStatus.cancelled => cancelled,
  };

  /// Aman dipakai di mana pun: bila tema tidak memuat ekstensi (mis. test yang
  /// memakai MaterialApp polos), jatuh ke palet bawaan sesuai terang atau gelap.
  static StatusColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<StatusColors>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  StatusColors copyWith({
    StatusPalette? taken,
    StatusPalette? skipped,
    StatusPalette? missed,
    StatusPalette? pending,
    StatusPalette? cancelled,
  }) =>
      StatusColors(
        taken: taken ?? this.taken,
        skipped: skipped ?? this.skipped,
        missed: missed ?? this.missed,
        pending: pending ?? this.pending,
        cancelled: cancelled ?? this.cancelled,
      );

  @override
  StatusColors lerp(ThemeExtension<StatusColors>? other, double t) {
    if (other is! StatusColors) return this;
    return StatusColors(
      taken: StatusPalette.lerp(taken, other.taken, t),
      skipped: StatusPalette.lerp(skipped, other.skipped, t),
      missed: StatusPalette.lerp(missed, other.missed, t),
      pending: StatusPalette.lerp(pending, other.pending, t),
      cancelled: StatusPalette.lerp(cancelled, other.cancelled, t),
    );
  }
}