import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:interval_app/app/routes.dart';
import 'package:interval_app/core/widgets/error_view.dart';
import 'package:interval_app/features/medication/domain/medication.dart';
import 'package:interval_app/features/schedule/domain/schedule.dart';
import 'package:interval_app/features/schedule/presentation/schedule_providers.dart';
import 'package:interval_app/features/schedule/presentation/schedule_summary.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class ScheduleSection extends ConsumerWidget {
  const ScheduleSection({super.key, required this.medication});

  final Medication medication;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final schedules = ref.watch(schedulesForMedicationProvider(medication.id));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.schedulesTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        schedules.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => ErrorView(
            error: error,
            onRetry: () =>
                ref.invalidate(schedulesForMedicationProvider(medication.id)),
          ),
          data: (items) => items.isEmpty
              ? Text(l10n.schedulesEmpty, style: theme.textTheme.bodyMedium)
              : Column(
            children: [
              for (final s in items)
                _ScheduleTile(medicationId: medication.id, schedule: s),
            ],
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const Key('schedule_add'),
          icon: const Icon(Icons.add),
          label: Text(l10n.scheduleAdd),
          // Backend menolak jadwal baru untuk obat yang dijeda.
          onPressed: medication.isActive
              ? () => context.push(AppRoutes.scheduleNew(medication.id))
              : null,
        ),
        if (!medication.isActive) ...[
          const SizedBox(height: 4),
          Text(l10n.scheduleMedicationPausedNote, style: theme.textTheme.bodySmall),
        ],
      ],
    );
  }
}

class _ScheduleTile extends StatelessWidget {
  const _ScheduleTile({required this.medicationId, required this.schedule});

  final String medicationId;
  final Schedule schedule;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: ListTile(
        key: Key('schedule_${schedule.id}'),
        isThreeLine: true,
        title: Text(describeFrequency(l10n, schedule)),
        subtitle: Text(
          [
            ...describeTimes(l10n, schedule),
            describeDose(l10n, schedule.doseQuantity, schedule.doseUnit),
            describePeriod(l10n, schedule),
          ].join('\n'),
        ),
        trailing: schedule.isActive
            ? null
            : Chip(label: Text(l10n.schedulePausedBadge)),
        onTap: () =>
            context.push(AppRoutes.scheduleEdit(medicationId, schedule.id)),
      ),
    );
  }
}