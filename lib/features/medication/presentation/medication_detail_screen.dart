import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:interval_app/app/routes.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/failure_message.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/core/widgets/error_view.dart';
import 'package:interval_app/core/widgets/loading_view.dart';
import 'package:interval_app/features/auth/presentation/current_user.dart';
import 'package:interval_app/features/medication/domain/medication.dart';
import 'package:interval_app/features/medication/presentation/dosage_form_label.dart';
import 'package:interval_app/features/medication/presentation/medication_providers.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:interval_app/features/schedule/presentation/schedule_section.dart';

class MedicationDetailScreen extends ConsumerStatefulWidget {
  const MedicationDetailScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<MedicationDetailScreen> createState() => _MedicationDetailScreenState();
}

class _MedicationDetailScreenState extends ConsumerState<MedicationDetailScreen> {
  bool _busy = false;

  Future<void> _toggleActive(Medication medication) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(medicationActionsProvider);

    setState(() => _busy = true);
    try {
      await actions.setActive(medication.id, isActive: !medication.isActive);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            medication.isActive ? l10n.medicationPaused : l10n.medicationResumed,
          ),
        ),
      );
    } on ApiFailure catch (failure) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l10n, failure))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(Medication medication) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final actions = ref.read(medicationActionsProvider);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.medicationDeleteTitle),
        content: Text(l10n.medicationDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const Key('medication_delete_confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.medicationDeleteConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _busy = true);
    try {
      await actions.delete(medication.id);
      messenger.showSnackBar(SnackBar(content: Text(l10n.medicationDeleted)));
      if (mounted) router.pop();
    } on ApiFailure catch (failure) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l10n, failure))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final detail = ref.watch(medicationDetailProvider(widget.id));
    final medication = detail.hasValue ? detail.requireValue : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.medicationDetailTitle),
        actions: [
          if (medication != null)
            IconButton(
              key: const Key('medication_edit'),
              tooltip: l10n.medicationEdit,
              icon: const Icon(Icons.edit_outlined),
              onPressed: _busy
                  ? null
                  : () => context.push(AppRoutes.medicationEdit(medication.id)),
            ),
        ],
      ),
      body: detail.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(
          error: error,
          onRetry: () => ref.invalidate(medicationDetailProvider(widget.id)),
        ),
        data: (m) => _content(context, m),
      ),
    );
  }

  Widget _content(BuildContext context, Medication m) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final timezone = ref.watch(currentTimezoneProvider);
    final addedOn = timezone == null
        ? null
        : l10n.medicationCreatedAt(formatDateShortId(inZone(m.createdAt, timezone)));

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(m.name, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: Chip(
            key: const Key('medication_status'),
            label: Text(
              m.isActive ? l10n.medicationActiveBadge : l10n.medicationPausedBadge,
            ),
          ),
        ),
        if (addedOn != null) Text(addedOn, style: theme.textTheme.bodySmall),
        const SizedBox(height: 16),
        if (m.imageUrl != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              m.imageUrl!,
              height: 160,
              fit: BoxFit.cover,
              // URL dari pengguna bisa mati atau salah: tampilkan penanda, jangan crash.
              errorBuilder: (_, _, _) => const SizedBox(
                height: 160,
                child: Center(child: Icon(Icons.broken_image_outlined, size: 48)),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (m.dosage != null)
          _InfoRow(label: l10n.medicationDosageLabel, value: m.dosage!),
        _InfoRow(label: l10n.medicationFormLabel, value: m.dosageForm.label(l10n)),
        if (m.instructions != null)
          _InfoRow(label: l10n.medicationInstructionsLabel, value: m.instructions!),
        if (m.notes != null)
          _InfoRow(label: l10n.medicationNotesLabel, value: m.notes!),
        const SizedBox(height: 24),
        ScheduleSection(medication: m),
        const SizedBox(height: 24),
        FilledButton.tonal(
          key: const Key('medication_toggle_active'),
          onPressed: _busy ? null : () => _toggleActive(m),
          child: Text(m.isActive ? l10n.medicationPause : l10n.medicationResume),
        ),
        const SizedBox(height: 8),
        Text(l10n.medicationPauseNote, style: theme.textTheme.bodySmall),
        const SizedBox(height: 24),
        OutlinedButton(
          key: const Key('medication_delete'),
          style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.error),
          onPressed: _busy ? null : () => _delete(m),
          child: Text(l10n.medicationDelete),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: theme.textTheme.labelMedium),
          const SizedBox(height: 2),
          Text(value, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }
}