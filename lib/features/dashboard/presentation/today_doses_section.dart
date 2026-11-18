import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/features/auth/presentation/current_user.dart';
import 'package:interval_app/features/dashboard/domain/today_dose.dart';
import 'package:interval_app/features/dashboard/presentation/dashboard_providers.dart';
import 'package:interval_app/features/schedule/presentation/schedule_summary.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class TodayDosesSection extends ConsumerWidget {
  const TodayDosesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final doses = ref.watch(todayDosesProvider);
    final timezone = ref.watch(currentTimezoneProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.todayDosesTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        doses.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => Row(
            children: [
              Expanded(child: Text(l10n.todayDosesFailed)),
              TextButton(
                onPressed: () => ref.invalidate(todayDosesProvider),
                child: Text(l10n.commonRetry),
              ),
            ],
          ),
          data: (items) => items.isEmpty || timezone == null
              ? Text(l10n.todayDosesEmpty)
              : Column(
            children: [
              for (final dose in items)
                _DoseTile(dose: dose, timezone: timezone),
            ],
          ),
        ),
      ],
    );
  }
}

class _DoseTile extends StatelessWidget {
  const _DoseTile({required this.dose, required this.timezone});

  final TodayDose dose;
  final String timezone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final time = formatTimeId(inZone(dose.scheduledAt, timezone));
    return Card(
      child: ListTile(
        key: Key('today_dose_${dose.logId}'),
        leading: Text(time, style: Theme.of(context).textTheme.titleMedium),
        title: Text(dose.medicationName),
        subtitle: Text(describeDose(l10n, dose.doseQuantity, dose.doseUnit)),
        trailing: Chip(label: Text(_statusLabel(l10n, dose.status))),
      ),
    );
  }

  String _statusLabel(AppLocalizations l10n, LogStatus status) => switch (status) {
    LogStatus.pending => l10n.logStatusPending,
    LogStatus.taken => l10n.logStatusTaken,
    LogStatus.skipped => l10n.logStatusSkipped,
    LogStatus.missed => l10n.logStatusMissed,
    LogStatus.cancelled => l10n.logStatusCancelled,
  };
}