import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Pembuat timer sekali-jalan. Dibuat provider agar test bisa menggantinya dan
/// memicu callback secara manual tanpa menunggu waktu sungguhan.
typedef TimerFactory = Timer Function(Duration duration, void Function() callback);

final timerFactoryProvider = Provider<TimerFactory>((ref) => Timer.new);