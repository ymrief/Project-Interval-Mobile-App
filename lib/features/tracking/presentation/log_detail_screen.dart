import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/core/widgets/error_view.dart';
import 'package:interval_app/core/widgets/loading_view.dart';
import 'package:interval_app/features/auth/presentation/current_user.dart';
import 'package:interval_app/features/medication/domain/medication_input.dart';
import 'package:interval_app/features/schedule/presentation/schedule_summary.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';
import 'package:interval_app/features/tracking/domain/log_transitions.dart';
import 'package:interval_app/features/tracking/domain/medication_log.dart';
import 'package:interval_app/features/tracking/presentation/log_status_label.dart';
import 'package:interval_app/features/tracking/presentation/log_status_messages.dart';
import 'package:interval_app/features/tracking/presentation/tracking_providers.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:interval_app/features/tracking/presentation/status_chip.dart';

class LogDetailScreen extends ConsumerWidget {
  const LogDetailScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final detail = ref.watch(logDetailProvider(id));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.logDetailTitle)),
      body: detail.when(
        loading: () => const LoadingView(),
        error: (error, _) => ErrorView(
          error: error,
          onRetry: () => ref.invalidate(logDetailProvider(id)),
        ),
        data: (log) => _LogDetailBody(key: ValueKey(log.id), log: log),
      ),
    );
  }
}

class _LogDetailBody extends ConsumerStatefulWidget {
  const _LogDetailBody({super.key, required this.log});

  final MedicationLog log;

  @override
  ConsumerState<_LogDetailBody> createState() => _LogDetailBodyState();
}

class _LogDetailBodyState extends ConsumerState<_LogDetailBody> {
  late final TextEditingController _notes;
  bool _busy = false;
  String? _notesError;

  @override
  void initState() {
    super.initState();
    _notes = TextEditingController(text: widget.log.notes ?? '');
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  bool get _notesChanged =>
      blankToNull(_notes.text) != blankToNull(widget.log.notes);

  Future<void> _change(LogStatus target) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(logActionsProvider);
    setState(() => _busy = true);
    try {
      await actions.setStatus(widget.log.id, target);
      messenger.showSnackBar(SnackBar(content: Text(l10n.logStatusUpdated)));
    } on ApiFailure catch (failure) {
      messenger.showSnackBar(
        SnackBar(content: Text(logStatusFailureMessage(l10n, failure))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveNotes() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(logActionsProvider);
    if (_notes.text.length > 5000) {
      setState(() => _notesError = l10n.medicationTextTooLong);
      return;
    }
    setState(() {
      _busy = true;
      _notesError = null;
    });
    try {
      await actions.saveNotes(
        widget.log.id,
        currentStatus: widget.log.status,
        notes: buildNotesPatch(widget.log.notes, _notes.text),
      );
      messenger.showSnackBar(SnackBar(content: Text(l10n.logNotesSaved)));
    } on ApiFailure catch (failure) {
      if (failure is ValidationFailure && failure.fieldErrors.containsKey('notes')) {
        if (mounted) setState(() => _notesError = l10n.medicationTextTooLong);
      } else {
        messenger.showSnackBar(
          SnackBar(content: Text(logStatusFailureMessage(l10n, failure))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _actionLabel(AppLocalizations l10n, LogStatus from, LogStatus target) =>
      switch (target) {
        LogStatus.taken =>
        from == LogStatus.missed ? l10n.doseActionTakenLate : l10n.doseActionTaken,
        LogStatus.skipped => l10n.doseActionSkip,
        LogStatus.pending => l10n.doseActionUndo,
        _ => target.label(l10n),
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final log = widget.log;
    final timezone = ref.watch(currentTimezoneProvider) ?? 'Asia/Jakarta';
    final scheduled = inZone(log.scheduledAt, timezone);
    final actionAt = log.actionAt == null ? null : inZone(log.actionAt!, timezone);
    final targets = allowedTargets(log.status);
    final editable = canEditNotes(log.status);

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(log.medicationName, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(describeDose(l10n, log.doseQuantity, log.doseUnit)),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: StatusChip(key: const Key('log_status_chip'), status: log.status),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.logScheduledAt(
            '${formatDateLongId(scheduled)}, ${formatTimeId(scheduled)}',
          ),
        ),
        if (actionAt != null)
          Text(
            l10n.logActionAt('${formatDateShortId(actionAt)} ${formatTimeId(actionAt)}'),
            style: theme.textTheme.bodySmall,
          ),
        const SizedBox(height: 16),
        if (targets.isEmpty)
          Text(l10n.logCancelledNote, key: const Key('log_cancelled_note'))
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final target in targets)
                FilledButton.tonal(
                  key: Key('log_action_${target.apiValue}'),
                  onPressed: _busy ? null : () => _change(target),
                  child: Text(_actionLabel(l10n, log.status, target)),
                ),
            ],
          ),
        const SizedBox(height: 24),
        Text(l10n.logNotesLabel, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        if (editable) ...[
          TextField(
            key: const Key('log_notes'),
            controller: _notes,
            minLines: 2,
            maxLines: 6,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(errorText: _notesError),
            onChanged: (_) => setState(() => _notesError = null),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              key: const Key('log_notes_save'),
              onPressed: (_notesChanged && !_busy) ? _saveNotes : null,
              child: Text(l10n.logNotesSave),
            ),
          ),
        ] else ...[
          if (log.notes != null) Text(log.notes!, key: const Key('log_notes_readonly')),
          if (log.status == LogStatus.missed) ...[
            const SizedBox(height: 4),
            Text(
              l10n.logNotesLockedMissed,
              key: const Key('log_notes_locked'),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ],
    );
  }
}