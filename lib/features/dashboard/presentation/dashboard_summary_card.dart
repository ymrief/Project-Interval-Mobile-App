import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/app/theme/status_colors.dart';
import 'package:interval_app/app/theme/tokens.dart';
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
    final colors = StatusColors.of(context);
    final scheduled = summary.todayScheduledCount;
    final taken = summary.todayTakenCount;

    return Card(
      key: const Key('summary_card'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(l10n.summaryTitle, style: theme.textTheme.titleMedium),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                _ProgressRing(taken: taken, scheduled: scheduled),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Text(
                    scheduled > 0 ? l10n.summaryProgress(taken, scheduled) : l10n.summaryNoDoses,
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            LayoutBuilder(
              builder: (context, constraints) {
                // Pada skala teks besar, 2 kolom agar angka dan label tidak sesak.
                final columns = MediaQuery.textScalerOf(context).scale(1) > 1.3 ? 2 : 4;
                final width = (constraints.maxWidth - AppSpacing.sm * (columns - 1)) / columns;
                Widget pill(String key, int value, String label, StatusPalette p) => SizedBox(
                  width: width,
                  child: _StatPill(key: Key(key), value: '$value', label: label, palette: p),
                );
                return Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    pill('summary_taken', taken, l10n.summaryTaken, colors.taken),
                    pill('summary_skipped', summary.todaySkippedCount, l10n.summarySkipped, colors.skipped),
                    pill('summary_pending', summary.todayPendingCount, l10n.summaryPending, colors.pending),
                    pill('summary_missed', summary.todayMissedCount, l10n.summaryMissed, colors.missed),
                  ],
                );
              },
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

/// Cincin kemajuan: bagian yang sudah diminum dari seluruh dosis hari ini.
class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.taken, required this.scheduled});

  final int taken;
  final int scheduled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final value = scheduled == 0 ? 0.0 : (taken / scheduled).clamp(0.0, 1.0);

    return SizedBox(
      width: 84,
      height: 84,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: value,
              strokeWidth: 9,
              strokeCap: StrokeCap.round,
              backgroundColor: scheme.surfaceContainerHighest,
              color: StatusColors.of(context).taken.accent,
              semanticsLabel: scheduled > 0 ? l10n.summaryProgress(taken, scheduled) : l10n.summaryNoDoses,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            // Teks di tengah tidak dibacakan ulang: cincinnya sudah punya label.
            child: ExcludeSemantics(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  scheduled == 0 ? '-' : '$taken/$scheduled',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({super.key, required this.value, required this.label, required this.palette});

  final String value;
  final String label;
  final StatusPalette palette;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md, horizontal: AppSpacing.sm),
      decoration: BoxDecoration(
        color: palette.container,
        borderRadius: BorderRadius.circular(AppRadius.tile),
      ),
      child: Column(
        children: [
          Text(value, style: theme.textTheme.headlineSmall?.copyWith(color: palette.onContainer)),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: palette.onContainer),
          ),
        ],
      ),
    );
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
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}