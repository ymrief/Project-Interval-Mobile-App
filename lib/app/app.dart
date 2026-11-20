import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/app/localization.dart';
import 'package:interval_app/app/router.dart';
import 'package:interval_app/app/theme/app_theme.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:interval_app/features/notification/application/notification_coordinator.dart';

class IntervalApp extends ConsumerWidget {
  const IntervalApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Memulai koordinasi notifikasi (FCM, notifikasi lokal, pendaftaran perangkat).
    ref.watch(notificationCoordinatorProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      locale: const Locale('id'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      routerConfig: ref.watch(routerProvider),
    );
  }
}