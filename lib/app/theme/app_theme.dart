import 'package:material_ui/material_ui.dart';

/// Semua warna turunan dari satu seed color. Untuk mengganti branding nanti
/// cukup ubah file ini. Material 3 sudah menjadi bawaan, jadi tidak perlu diaktifkan.
class AppTheme {
  AppTheme._();

  static const _seed = Color(0xFF00796B);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) => ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: _seed, brightness: brightness),
  );
}