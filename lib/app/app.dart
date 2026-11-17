import 'package:interval_app/app/env_info_screen.dart';
import 'package:interval_app/app/theme/app_theme.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class IntervalApp extends StatelessWidget {
  const IntervalApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Routing memakai go_router mulai Tahap 3; untuk sekarang satu layar saja.
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      locale: const Locale('id'),
      supportedLocales: AppLocalizations.supportedLocales,
      // Sengaja tidak memakai AppLocalizations.localizationsDelegates: daftar itu
      // masih memuat delegate Material/Cupertino lama dari flutter_localizations.
      // Di Flutter 3.50 delegate tersebut ada di material_ui.
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: const EnvInfoScreen(),
    );
  }
}