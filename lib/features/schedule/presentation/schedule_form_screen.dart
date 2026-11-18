import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/failure_message.dart';
import 'package:interval_app/core/time/clock.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/core/widgets/error_view.dart';
import 'package:interval_app/core/widgets/loading_view.dart';
import 'package:interval_app/features/auth/presentation/current_user.dart';
import 'package:interval_app/features/medication/presentation/medication_providers.dart';
import 'package:interval_app/features/schedule/domain/clock_time.dart';
import 'package:interval_app/features/schedule/domain/schedule.dart';
import 'package:interval_app/features/schedule/domain/schedule_input.dart';
import 'package:interval_app/features/schedule/presentation/schedule_error_messages.dart';
import 'package:interval_app/features/schedule/presentation/schedule_pickers.dart';
import 'package:interval_app/features/schedule/presentation/schedule_providers.dart';
import 'package:interval_app/features/schedule/presentation/schedule_summary.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Rute tambah: memuat obatnya dulu untuk menentukan satuan dosis bawaan.
class ScheduleCreateScreen extends ConsumerWidget {
  const ScheduleCreateScreen({super.key, required this.medicationId});

  final String medicationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(medicationDetailProvider(medicationId)).when(
      loading: () => const Scaffold(body: LoadingView()),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(
          error: error,
          onRetry: () => ref.invalidate(medicationDetailProvider(medicationId)),
        ),
      ),
      data: (medication) => ScheduleFormScreen(
        medicationId: medicationId,
        defaultDoseUnit: DoseUnit.forDosageForm(medication.dosageForm),
      ),
    );
  }
}

/// Rute ubah: memuat jadwalnya dari server.
class ScheduleEditScreen extends ConsumerWidget {
  const ScheduleEditScreen({
    super.key,
    required this.medicationId,
    required this.scheduleId,
  });

  final String medicationId;
  final String scheduleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(scheduleDetailProvider(scheduleId)).when(
      loading: () => const Scaffold(body: LoadingView()),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(
          error: error,
          onRetry: () => ref.invalidate(scheduleDetailProvider(scheduleId)),
        ),
      ),
      data: (schedule) => ScheduleFormScreen(
        medicationId: schedule.medicationId,
        schedule: schedule,
      ),
    );
  }
}

/// Form tambah ([schedule] null) dan ubah ([schedule] terisi).
class ScheduleFormScreen extends ConsumerStatefulWidget {
  const ScheduleFormScreen({
    super.key,
    required this.medicationId,
    this.schedule,
    this.defaultDoseUnit = DoseUnit.other,
  });

  final String medicationId;
  final Schedule? schedule;
  final DoseUnit defaultDoseUnit;

  @override
  ConsumerState<ScheduleFormScreen> createState() => _ScheduleFormScreenState();
}

class _ScheduleFormScreenState extends ConsumerState<ScheduleFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _dose;
  late final TextEditingController _interval;
  late FrequencyType _frequency;
  late DoseUnit _doseUnit;
  late DateTime _startDate;
  DateTime? _endDate;
  late List<TimeEntry> _entries;

  bool _saving = false;
  Map<String, String> _serverFields = {};
  Map<int, String> _entryErrors = {};
  String? _timesError;
  String? _endDateError;
  String? _general;

  bool get _isEdit => widget.schedule != null;

  @override
  void initState() {
    super.initState();
    final s = widget.schedule;
    _dose = TextEditingController(text: s == null ? '1' : formatDoseQuantity(s.doseQuantity));
    _interval = TextEditingController(text: s?.intervalDays?.toString() ?? '');
    _frequency = s?.frequencyType ?? FrequencyType.daily;
    _doseUnit = s?.doseUnit ?? widget.defaultDoseUnit;
    _startDate = s?.startDate ?? _today();
    _endDate = s?.endDate;
    _entries = s == null
        ? [const TimeEntry(time: ClockTime(8, 0))]
        : groupTimesIntoEntries(s.times);
  }

  @override
  void dispose() {
    _dose.dispose();
    _interval.dispose();
    super.dispose();
  }

  /// "Hari ini" menurut zona profil (bukan zona perangkat).
  DateTime _today() {
    final timezone = ref.read(currentTimezoneProvider) ?? 'Asia/Jakarta';
    final now = nowInZone(timezone, nowUtc: ref.read(clockProvider)());
    return DateTime.utc(now.year, now.month, now.day);
  }

  List<TimeEntry> _sorted(List<TimeEntry> entries) =>
      [...entries]..sort((a, b) => a.time.compareTo(b.time));

  void _clearErrors() {
    _serverFields = {};
    _entryErrors = {};
    _timesError = null;
    _endDateError = null;
    _general = null;
  }

  // -- Edit entri jam --------------------------------------------------------

  Future<void> _addTime() async {
    final pickers = ref.read(schedulePickersProvider);
    final initial =
    _entries.isEmpty ? const ClockTime(8, 0) : _entries.last.time.plusHours(1);
    final picked = await pickers.pickTime(context, initial);
    if (picked == null || !mounted) return;
    setState(() {
      // Entri baru memakai hari yang sama dengan entri terakhir (mingguan).
      final days = _entries.isEmpty ? <int>{} : {..._entries.last.days};
      _entries = _sorted([..._entries, TimeEntry(time: picked, days: days)]);
      _clearErrors();
    });
  }

  Future<void> _pickEntryTime(int index) async {
    final pickers = ref.read(schedulePickersProvider);
    final picked = await pickers.pickTime(context, _entries[index].time);
    if (picked == null || !mounted) return;
    setState(() {
      final updated = [..._entries];
      updated[index] = updated[index].copyWith(time: picked);
      _entries = _sorted(updated);
      _clearErrors();
    });
  }

  void _removeEntry(int index) => setState(() {
    _entries = [..._entries]..removeAt(index);
    _clearErrors();
  });

  void _toggleDay(int index, int day) => setState(() {
    final days = {..._entries[index].days};
    if (!days.add(day)) days.remove(day);
    final updated = [..._entries];
    updated[index] = updated[index].copyWith(days: days);
    _entries = updated;
    _clearErrors();
  });

  // -- Tanggal ---------------------------------------------------------------

  Future<void> _pickStartDate() async {
    final pickers = ref.read(schedulePickersProvider);
    final picked = await pickers.pickDate(
      context,
      initial: _startDate,
      first: DateTime.utc(2000),
      last: DateTime.utc(_startDate.year + 20, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _startDate = picked;
      _clearErrors();
    });
  }

  Future<void> _pickEndDate() async {
    final pickers = ref.read(schedulePickersProvider);
    final picked = await pickers.pickDate(
      context,
      initial: _endDate ?? _startDate,
      first: _startDate,
      last: DateTime.utc(_startDate.year + 20, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _endDate = picked;
      _clearErrors();
    });
  }

  // -- Validasi dan simpan ---------------------------------------------------

  /// Memeriksa seluruh form dan menampilkan kesalahannya. Mencerminkan aturan
  /// server; 422 tetap ditampilkan bila ada yang lolos.
  bool _validate() {
    final l10n = AppLocalizations.of(context);
    var ok = _formKey.currentState!.validate(); // dosis dan interval

    String? endError;
    final end = _endDate;
    if (end != null && end.isBefore(_startDate)) {
      endError = l10n.scheduleEndBeforeStart;
      ok = false;
    }

    final check = validateTimeEntries(_frequency, _entries);
    String? timesError;
    var entryErrors = <int, String>{};
    switch (check.issue) {
      case null:
        break;
      case TimesIssue.empty:
        timesError = l10n.scheduleTimesEmpty;
      case TimesIssue.tooMany:
        timesError = l10n.scheduleTimesTooMany;
      case TimesIssue.duplicate:
        entryErrors = {for (final i in check.badEntries) i: l10n.scheduleTimeDuplicate};
      case TimesIssue.missingDay:
        entryErrors = {for (final i in check.badEntries) i: l10n.scheduleDayRequired};
    }
    if (!check.isValid) ok = false;

    setState(() {
      _endDateError = endError;
      _timesError = timesError;
      _entryErrors = entryErrors;
    });
    return ok;
  }

  int? get _intervalDays =>
      _frequency == FrequencyType.interval ? parseIntervalDays(_interval.text) : null;

  SchedulePatch? _patch(Schedule original) {
    final dose = parseDoseQuantity(_dose.text);
    if (dose == null) return null;
    if (_frequency == FrequencyType.interval && _intervalDays == null) return null;
    return buildSchedulePatch(
      original,
      frequencyType: _frequency,
      intervalDays: _intervalDays,
      doseQuantity: dose,
      doseUnit: _doseUnit,
      endDate: _endDate,
      entries: _entries,
    );
  }

  /// Ubah: hanya bila ada yang berubah. Isian yang belum sah selalu boleh
  /// ditekan agar kesalahannya ditampilkan.
  bool get _canSave {
    final original = widget.schedule;
    if (original == null) return true;
    return _patch(original)?.isEmpty != true;
  }

  Future<void> _save() async {
    if (_saving || !_validate()) return;
    // Diambil sebelum await agar tidak memakai ref/context setelah jeda.
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final actions = ref.read(scheduleActionsProvider);
    final original = widget.schedule;
    final flat = flattenTimeEntries(_frequency, _entries);
    final dose = parseDoseQuantity(_dose.text)!;

    setState(() {
      _saving = true;
      _clearErrors();
    });
    try {
      if (original != null) {
        final patch = _patch(original)!;
        if (!patch.isEmpty) await actions.update(original.id, patch);
        messenger.showSnackBar(SnackBar(content: Text(l10n.scheduleUpdated)));
      } else {
        await actions.create(
          widget.medicationId,
          NewSchedule(
            frequencyType: _frequency,
            intervalDays: _intervalDays,
            doseQuantity: dose,
            doseUnit: _doseUnit,
            startDate: _startDate,
            endDate: _endDate,
            times: flat.rows,
          ),
        );
        messenger.showSnackBar(SnackBar(content: Text(l10n.scheduleCreated)));
      }
      if (mounted) router.pop();
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      final errors = scheduleFormErrors(l10n, failure, rowOwners: flat.owners);
      setState(() {
        _serverFields = errors.fields;
        _endDateError = errors.fields['endDate'];
        _entryErrors = errors.entryErrors;
        _timesError = errors.times;
        _general = errors.general;
      });
      _formKey.currentState?.validate(); // tampilkan pesan dosis dan interval
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _toggleActive(Schedule schedule) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(scheduleActionsProvider);
    setState(() => _saving = true);
    try {
      await actions.setActive(schedule.id, isActive: !schedule.isActive);
      messenger.showSnackBar(
        SnackBar(
          content: Text(schedule.isActive ? l10n.schedulePaused : l10n.scheduleResumed),
        ),
      );
    } on ApiFailure catch (failure) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l10n, failure))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete(Schedule schedule) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final actions = ref.read(scheduleActionsProvider);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.scheduleDeleteTitle),
        content: Text(l10n.scheduleDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const Key('schedule_delete_confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.scheduleDeleteConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _saving = true);
    try {
      await actions.delete(medicationId: widget.medicationId, id: schedule.id);
      messenger.showSnackBar(SnackBar(content: Text(l10n.scheduleDeleted)));
      if (mounted) router.pop();
    } on ApiFailure catch (failure) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l10n, failure))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // -- Tampilan --------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final errorStyle = TextStyle(color: theme.colorScheme.error);
    final schedule = widget.schedule;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? l10n.scheduleFormEditTitle : l10n.scheduleFormCreateTitle),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.scheduleFrequencyLabel, style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final (type, label) in [
                      (FrequencyType.daily, l10n.scheduleFrequencyDaily),
                      (FrequencyType.weekly, l10n.scheduleFrequencyWeekly),
                      (FrequencyType.interval, l10n.scheduleFrequencyInterval),
                    ])
                      ChoiceChip(
                        key: Key('frequency_${type.apiValue}'),
                        label: Text(label),
                        selected: _frequency == type,
                        onSelected: _saving
                            ? null
                            : (_) => setState(() {
                          _frequency = type;
                          _clearErrors();
                        }),
                      ),
                  ],
                ),
                if (_frequency == FrequencyType.interval) ...[
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('schedule_interval_days'),
                    controller: _interval,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: l10n.scheduleIntervalLabel),
                    onChanged: (_) => setState(() => _serverFields = {..._serverFields}..remove('intervalDays')),
                    validator: (v) => _frequency != FrequencyType.interval
                        ? null
                        : (parseIntervalDays(v ?? '') == null
                        ? l10n.scheduleIntervalInvalid
                        : _serverFields['intervalDays']),
                  ),
                ],
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('schedule_dose_quantity'),
                  controller: _dose,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: l10n.scheduleDoseLabel),
                  onChanged: (_) => setState(() => _serverFields = {..._serverFields}..remove('doseQuantity')),
                  validator: (v) => parseDoseQuantity(v ?? '') == null
                      ? l10n.scheduleDoseInvalid
                      : _serverFields['doseQuantity'],
                ),
                const SizedBox(height: 12),
                Text(l10n.scheduleDoseUnitLabel, style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final unit in DoseUnit.values)
                      ChoiceChip(
                        key: Key('dose_unit_${unit.apiValue}'),
                        label: Text(unit.label(l10n)),
                        selected: _doseUnit == unit,
                        onSelected: _saving ? null : (_) => setState(() => _doseUnit = unit),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                ListTile(
                  key: const Key('schedule_start_date'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event),
                  title: Text(l10n.scheduleStartDate),
                  subtitle: Text(
                    _isEdit
                        ? '${formatDateLongId(_startDate)}\n${l10n.scheduleStartDateLocked}'
                        : formatDateLongId(_startDate),
                  ),
                  isThreeLine: _isEdit,
                  // Tanggal mulai tidak bisa diubah setelah jadwal dibuat.
                  onTap: (_isEdit || _saving) ? null : _pickStartDate,
                ),
                ListTile(
                  key: const Key('schedule_end_date'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_busy),
                  title: Text(l10n.scheduleEndDate),
                  subtitle: Text(
                    _endDate == null
                        ? l10n.scheduleNoEndDate
                        : formatDateLongId(_endDate!),
                  ),
                  trailing: _endDate == null
                      ? null
                      : IconButton(
                    key: const Key('schedule_end_date_clear'),
                    tooltip: l10n.scheduleClearEndDate,
                    icon: const Icon(Icons.close),
                    onPressed: _saving
                        ? null
                        : () => setState(() {
                      _endDate = null;
                      _clearErrors();
                    }),
                  ),
                  onTap: _saving ? null : _pickEndDate,
                ),
                if (_endDateError != null) Text(_endDateError!, style: errorStyle),
                const SizedBox(height: 16),
                Text(l10n.scheduleTimesLabel, style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                for (var i = 0; i < _entries.length; i++) _entryCard(i, l10n, theme),
                if (_timesError != null) ...[
                  const SizedBox(height: 4),
                  Text(_timesError!, style: errorStyle),
                ],
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('schedule_add_time'),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.scheduleAddTime),
                  onPressed: _saving ? null : _addTime,
                ),
                if (_general != null) ...[
                  const SizedBox(height: 16),
                  Semantics(
                    liveRegion: true,
                    child: Text(_general!, style: errorStyle),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  key: const Key('schedule_save'),
                  onPressed: (_canSave && !_saving) ? _save : null,
                  child: _saving
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : Text(_isEdit ? l10n.scheduleSave : l10n.scheduleCreateButton),
                ),
                if (schedule != null) ...[
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 8),
                  FilledButton.tonal(
                    key: const Key('schedule_toggle_active'),
                    onPressed: _saving ? null : () => _toggleActive(schedule),
                    child: Text(schedule.isActive ? l10n.schedulePause : l10n.scheduleResume),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    key: const Key('schedule_delete'),
                    style: OutlinedButton.styleFrom(foregroundColor: theme.colorScheme.error),
                    onPressed: _saving ? null : () => _delete(schedule),
                    child: Text(l10n.scheduleDelete),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _entryCard(int index, AppLocalizations l10n, ThemeData theme) {
    final entry = _entries[index];
    return Card(
      key: Key('schedule_entry_$index'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: Key('schedule_time_$index'),
                    icon: const Icon(Icons.schedule),
                    label: Text(entry.time.format()),
                    onPressed: _saving ? null : () => _pickEntryTime(index),
                  ),
                ),
                if (_entries.length > 1)
                  IconButton(
                    key: Key('schedule_time_remove_$index'),
                    tooltip: l10n.scheduleRemoveTime,
                    icon: const Icon(Icons.close),
                    onPressed: _saving ? null : () => _removeEntry(index),
                  ),
              ],
            ),
            if (_frequency == FrequencyType.weekly) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (var day = 1; day <= 7; day++)
                    FilterChip(
                      key: Key('schedule_day_${index}_$day'),
                      label: Text(weekdayShortId(day)),
                      selected: entry.days.contains(day),
                      onSelected: _saving ? null : (_) => _toggleDay(index, day),
                    ),
                ],
              ),
            ],
            if (_entryErrors[index] != null) ...[
              const SizedBox(height: 4),
              Text(
                _entryErrors[index]!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}