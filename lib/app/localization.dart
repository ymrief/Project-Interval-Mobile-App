import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Satu sumber untuk daftar delegate, dipakai app.dart dan test widget agar
/// konfigurasinya tidak bisa menyimpang. Delegate Material/Cupertino dari
/// material_ui; AppLocalizations.localizationsDelegates sengaja tidak dipakai
/// karena masih memuat delegate lama dari flutter_localizations.
final List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  AppLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];