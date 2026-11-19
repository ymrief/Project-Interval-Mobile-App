import 'package:interval_app/features/tracking/domain/log_status.dart';
import 'package:interval_app/l10n/app_localizations.dart';

extension LogStatusLabel on LogStatus {
  String label(AppLocalizations l10n) => switch (this) {
    LogStatus.pending => l10n.logStatusPending,
    LogStatus.taken => l10n.logStatusTaken,
    LogStatus.skipped => l10n.logStatusSkipped,
    LogStatus.missed => l10n.logStatusMissed,
    LogStatus.cancelled => l10n.logStatusCancelled,
  };
}