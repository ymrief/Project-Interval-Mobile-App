import 'package:interval_app/app/env_info_screen.dart';
import 'package:interval_app/app/localization.dart';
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
      localizationsDelegates: appLocalizationsDelegates,
      home: const EnvInfoScreen(),
    );
  }
}