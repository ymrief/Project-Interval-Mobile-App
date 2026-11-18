import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Sumber waktu "sekarang". Dibuat provider agar test bisa membekukan jam.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);