import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/features/dashboard/domain/dashboard_summary.dart';
import 'package:interval_app/features/dashboard/presentation/dashboard_controller.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class DashboardSummaryCard extends ConsumerWidget {
  const DashboardSummaryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(dashboardProvider.select((s) => s.summary));
    if (summary == null) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheduled = summary.todayScheduledCount;

    return Card(
      key: const Key('summary_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(l10n.summaryTitle, style: theme.textTheme.titleMedium),
            ),
            if (scheduled > 0) ...[
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: summary.todayTakenCount / scheduled,
                semanticsLabel: l10n.summaryProgress(summary.todayTakenCount, scheduled),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.summaryProgress(summary.todayTakenCount, scheduled),
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                _Stat(
                  key: const Key('summary_taken'),
                  value: '${summary.todayTakenCount}',
                  label: l10n.summaryTaken,
                ),
                _Stat(
                  key: const Key('summary_skipped'),
                  value: '${summary.todaySkippedCount}',
                  label: l10n.summarySkipped,
                ),
                _Stat(
                  key: const Key('summary_pending'),
                  value: '${summary.todayPendingCount}',
                  label: l10n.summaryPending,
                ),
                _Stat(
                  key: const Key('summary_missed'),
                  value: '${summary.todayMissedCount}',
                  label: l10n.summaryMissed,
                ),
              ],
            ),
            const Divider(height: 32),
            Row(
              children: [
                _Stat(
                  key: const Key('summary_weekly_adherence'),
                  value: _adherenceText(l10n, summary),
                  label: l10n.summaryWeeklyAdherence,
                ),
                _Stat(
                  key: const Key('summary_active_meds'),
                  value: '${summary.activeMedicationCount}',
                  label: l10n.summaryActiveMedications,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// NULL (belum ada dosis yang dihitung) tampil sebagai strip, BUKAN "0%".
  String _adherenceText(AppLocalizations l10n, DashboardSummary summary) {
    final value = summary.weeklyAdherencePercentage;
    if (value == null) return l10n.summaryNoValue;
    return '${NumberFormat('0.##', 'id').format(value)}%';
  }
}

class _Stat extends StatelessWidget {
  const _Stat({super.key, required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(value, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 2),
          Text(label, style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}