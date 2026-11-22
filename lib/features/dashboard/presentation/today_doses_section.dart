import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/features/auth/presentation/current_user.dart';
import 'package:interval_app/features/dashboard/domain/today_dose.dart';
import 'package:interval_app/features/dashboard/presentation/dashboard_controller.dart';
import 'package:interval_app/features/schedule/presentation/schedule_summary.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';
import 'package:interval_app/features/tracking/presentation/log_status_messages.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class TodayDosesSection extends ConsumerWidget {
  const TodayDosesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = ref.watch(dashboardProvider);
    final timezone = ref.watch(currentTimezoneProvider);
    final doses = state.doses;

    Widget body;
    if (doses != null && timezone != null) {
      body = doses.isEmpty
          ? Text(l10n.todayDosesEmpty)
          : Column(
        children: [
          for (final dose in doses)
            _DoseTile(
              dose: dose,
              timezone: timezone,
              busy: state.busy.contains(dose.logId),
            ),
        ],
      );
    } else if (state.error != null) {
      body = Row(
        children: [
          Expanded(child: Text(l10n.todayDosesFailed)),
          TextButton(
            key: const Key('today_doses_retry'),
            onPressed: () => ref.read(dashboardProvider.notifier).refresh(),
            child: Text(l10n.commonRetry),
          ),
        ],
      );
    } else {
      body = const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    // Data dari cache, atau muat ulang terakhir gagal: jujur soal kapan datanya.
    final updatedAt = state.updatedAt;
    final staleNotice = (state.stale && updatedAt != null && timezone != null)
        ? Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        key: const Key('dashboard_stale_notice'),
        children: [
          const Icon(Icons.cloud_off_outlined, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.todayStaleNotice(formatTimeId(inZone(updatedAt, timezone))),
              style: theme.textTheme.bodySmall,
            ),
          ),
          TextButton(
            key: const Key('dashboard_stale_retry'),
            onPressed: () => ref.read(dashboardProvider.notifier).refresh(),
            child: Text(l10n.commonRetry),
          ),
        ],
      ),
    )
        : const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.todayDosesTitle, style: theme.textTheme.titleMedium),
        ),
        const SizedBox(height: 8),
        staleNotice,
        body,
      ],
    );
  }
}

class _DoseTile extends ConsumerWidget {
  const _DoseTile({required this.dose, required this.timezone, required this.busy});

  final TodayDose dose;
  final String timezone;
  final bool busy;

  Future<void> _change(BuildContext context, WidgetRef ref, LogStatus target) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final failure = await ref.read(dashboardProvider.notifier).setStatus(dose, target);
    if (failure != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(logStatusFailureMessage(l10n, failure))),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final time = formatTimeId(inZone(dose.scheduledAt, timezone));

    // Tombol yang berlaku menurut tabel transisi (Bagian 4.2). Apakah transisi
    // diizinkan di sisi waktu (batas MISSED) ditentukan server, bukan klien.
    final actions = switch (dose.status) {
      LogStatus.pending => [
        ('taken', l10n.doseActionTaken, LogStatus.taken),
        ('skip', l10n.doseActionSkip, LogStatus.skipped),
      ],
      LogStatus.taken || LogStatus.skipped => [
        ('undo', l10n.doseActionUndo, LogStatus.pending),
      ],
      LogStatus.missed => [
        ('taken', l10n.doseActionTakenLate, LogStatus.taken),
        ('skip', l10n.doseActionSkip, LogStatus.skipped),
      ],
      LogStatus.cancelled => <(String, String, LogStatus)>[],
    };

    return Card(
      key: Key('today_dose_${dose.logId}'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(time, style: theme.textTheme.titleMedium),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(dose.medicationName, style: theme.textTheme.titleSmall),
                      Text(describeDose(l10n, dose.doseQuantity, dose.doseUnit)),
                      if (dose.instructions != null)
                        Text(dose.instructions!, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                Chip(label: Text(_statusLabel(l10n, dose.status))),
              ],
            ),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final (name, label, target) in actions)
                    FilledButton.tonal(
                      key: Key('dose_${dose.logId}_$name'),
                      onPressed: busy ? null : () => _change(context, ref, target),
                      child: Text(label),
                    ),
                ],
              ),
            ],
          ],
        ),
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