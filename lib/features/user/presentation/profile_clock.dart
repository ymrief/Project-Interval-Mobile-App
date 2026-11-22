import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/time/clock.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/core/time/timer_factory.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Waktu sekarang di zona [timezone]. Bukti paling langsung bahwa zona waktu
/// profil memengaruhi jam yang tampil.
class ProfileClock extends ConsumerStatefulWidget {
  const ProfileClock({super.key, required this.timezone});

  final String timezone;

  @override
  ConsumerState<ProfileClock> createState() => _ProfileClockState();
}

class _ProfileClockState extends ConsumerState<ProfileClock> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  /// Satu pembangunan ulang per menit, tepat setelah pergantian menit. Jam hanya
  /// menampilkan menit, jadi detak yang lebih sering hanya memboroskan baterai.
  void _schedule() {
    final wait = untilNextMinute(ref.read(clockProvider)()) +
        const Duration(milliseconds: 500);
    _timer = ref.read(timerFactoryProvider)(wait, () {
      if (!mounted) return;
      setState(() {});
      _schedule();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    try {
      final now = nowInZone(widget.timezone, nowUtc: ref.read(clockProvider)());
      return Text(
        l10n.profileCurrentTime('${formatDateLongId(now)}, ${formatTimeId(now)}'),
        style: Theme.of(context).textTheme.bodyMedium,
      );
    } on Exception {
      // Nama zona tidak dikenal database lokal: lebih baik tidak menampilkan jam
      // daripada menampilkan jam yang salah.
      return const SizedBox.shrink();
    }
  }
}