import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:interval_app/app/routes.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/widgets/error_view.dart';
import 'package:interval_app/core/widgets/loading_view.dart';
import 'package:interval_app/features/medication/domain/medication.dart';
import 'package:interval_app/features/medication/domain/medication_input.dart';
import 'package:interval_app/features/medication/presentation/dosage_form_label.dart';
import 'package:interval_app/features/medication/presentation/medication_error_messages.dart';
import 'package:interval_app/features/medication/presentation/medication_providers.dart';
import 'package:interval_app/features/medication/presentation/medication_validators.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Rute ubah: memakai detail yang sudah dimuat layar sebelumnya (provider masih
/// hidup karena layar detail ada di bawahnya), dan memuat sendiri bila dibuka
/// langsung.
class MedicationEditScreen extends ConsumerWidget {
  const MedicationEditScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(medicationDetailProvider(id)).when(
      loading: () => const Scaffold(body: LoadingView()),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(
          error: error,
          onRetry: () => ref.invalidate(medicationDetailProvider(id)),
        ),
      ),
      data: (medication) => MedicationFormScreen(medication: medication),
    );
  }
}

/// Form tambah (medication null) dan ubah (medication terisi).
class MedicationFormScreen extends ConsumerStatefulWidget {
  const MedicationFormScreen({super.key, this.medication});

  final Medication? medication;

  @override
  ConsumerState<MedicationFormScreen> createState() => _MedicationFormScreenState();
}

class _MedicationFormScreenState extends ConsumerState<MedicationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _dosage;
  late final TextEditingController _instructions;
  late final TextEditingController _notes;
  late final TextEditingController _imageUrl;
  late DosageForm _dosageForm;

  bool _saving = false;
  Map<String, String> _serverErrors = {};
  String? _generalError;

  bool get _isEdit => widget.medication != null;

  @override
  void initState() {
    super.initState();
    final m = widget.medication;
    _name = TextEditingController(text: m?.name ?? '');
    _dosage = TextEditingController(text: m?.dosage ?? '');
    _instructions = TextEditingController(text: m?.instructions ?? '');
    _notes = TextEditingController(text: m?.notes ?? '');
    _imageUrl = TextEditingController(text: m?.imageUrl ?? '');
    _dosageForm = m?.dosageForm ?? DosageForm.other;
  }

  @override
  void dispose() {
    _name.dispose();
    _dosage.dispose();
    _instructions.dispose();
    _notes.dispose();
    _imageUrl.dispose();
    super.dispose();
  }

  MedicationPatch _patch(Medication original) => buildMedicationPatch(
    original,
    name: _name.text,
    dosageForm: _dosageForm,
    dosage: _dosage.text,
    instructions: _instructions.text,
    notes: _notes.text,
    imageUrl: _imageUrl.text,
  );

  /// Ubah: hanya bila ada yang berubah. Tambah: bila nama sudah terisi.
  bool get _canSave {
    final original = widget.medication;
    return original != null
        ? !_patch(original).isEmpty
        : _name.text.trim().isNotEmpty;
  }

  void _onChanged(String field) => setState(() {
    _serverErrors = {..._serverErrors}..remove(field);
  });

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    // Diambil sebelum await agar tidak memakai ref/context setelah jeda.
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final actions = ref.read(medicationActionsProvider);
    final original = widget.medication;

    setState(() {
      _saving = true;
      _generalError = null;
      _serverErrors = {};
    });
    try {
      if (original != null) {
        await actions.update(original.id, _patch(original));
        messenger.showSnackBar(SnackBar(content: Text(l10n.medicationUpdated)));
        if (mounted) router.pop();
      } else {
        final created = await actions.create(
          NewMedication(
            name: _name.text,
            dosageForm: _dosageForm,
            dosage: _dosage.text,
            instructions: _instructions.text,
            notes: _notes.text,
            imageUrl: _imageUrl.text,
          ),
        );
        messenger.showSnackBar(SnackBar(content: Text(l10n.medicationCreated)));
        // Ke detail agar pengguna bisa langsung melanjutkan (jadwal di Tahap 6).
        if (mounted) router.pushReplacement(AppRoutes.medicationDetail(created.id));
      }
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      final errors = medicationFormErrors(l10n, failure);
      setState(() {
        _serverErrors = errors.fields;
        _generalError = errors.general;
      });
      _formKey.currentState?.validate(); // tampilkan pesan per field
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? l10n.medicationFormEditTitle : l10n.medicationFormCreateTitle),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('medication_name'),
                  controller: _name,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(labelText: l10n.medicationNameLabel),
                  onChanged: (_) => _onChanged('name'),
                  validator: (v) =>
                  validateMedicationName(l10n, v) ?? _serverErrors['name'],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('medication_dosage'),
                  controller: _dosage,
                  decoration: InputDecoration(labelText: l10n.medicationDosageFieldLabel),
                  onChanged: (_) => _onChanged('dosage'),
                  validator: (v) =>
                  validateMedicationDosage(l10n, v) ?? _serverErrors['dosage'],
                ),
                const SizedBox(height: 16),
                Text(l10n.medicationFormLabel, style: theme.textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final form in DosageForm.values)
                      ChoiceChip(
                        key: Key('dosage_form_${form.apiValue}'),
                        label: Text(form.label(l10n)),
                        selected: _dosageForm == form,
                        onSelected: (_) => setState(() {
                          _dosageForm = form;
                          _serverErrors = {..._serverErrors}..remove('dosageForm');
                        }),
                      ),
                  ],
                ),
                if (_serverErrors['dosageForm'] != null)
                  Text(
                    _serverErrors['dosageForm']!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('medication_instructions'),
                  controller: _instructions,
                  minLines: 2,
                  maxLines: 5,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(labelText: l10n.medicationInstructionsLabel),
                  onChanged: (_) => _onChanged('instructions'),
                  validator: (v) =>
                  validateMedicationLongText(l10n, v) ??
                      _serverErrors['instructions'],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('medication_notes'),
                  controller: _notes,
                  minLines: 2,
                  maxLines: 5,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(labelText: l10n.medicationNotesLabel),
                  onChanged: (_) => _onChanged('notes'),
                  validator: (v) =>
                  validateMedicationLongText(l10n, v) ?? _serverErrors['notes'],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('medication_image_url'),
                  controller: _imageUrl,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(labelText: l10n.medicationImageUrlLabel),
                  onChanged: (_) => _onChanged('imageUrl'),
                  validator: (v) =>
                  validateMedicationImageUrl(l10n, v) ?? _serverErrors['imageUrl'],
                ),
                if (_generalError != null) ...[
                  const SizedBox(height: 16),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _generalError!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  key: const Key('medication_save'),
                  onPressed: (_canSave && !_saving) ? _save : null,
                  child: _saving
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : Text(_isEdit ? l10n.medicationFormSave : l10n.medicationFormCreate),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}