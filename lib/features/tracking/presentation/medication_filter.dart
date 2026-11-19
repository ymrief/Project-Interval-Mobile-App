import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/features/auth/presentation/current_user.dart';
import 'package:interval_app/features/medication/data/medication_repository.dart';
import 'package:interval_app/features/medication/domain/medication.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Obat untuk pilihan filter: halaman pertama dengan ukuran maksimal (100),
/// termasuk yang dijeda. Pengguna dengan lebih dari 100 obat hanya melihat 100
/// pertama (terbaru dulu).
final medicationOptionsProvider = FutureProvider.autoDispose<List<Medication>>((ref) async {
  ref.watch(currentUserIdProvider);
  final page = await ref.watch(medicationRepositoryProvider).list(page: 0, size: 100);
  return page.items;
});

/// Hasil dialog; [id] null berarti "semua obat". Dialog dibatalkan = null.
class MedicationChoice {
  const MedicationChoice(this.id);

  final String? id;
}

/// Tombol filter obat yang memuat daftar obat saat dibuka.
class MedicationFilterButton extends ConsumerWidget {
  const MedicationFilterButton({
    super.key,
    required this.selectedId,
    required this.onChanged,
  });

  final String? selectedId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final options = ref.watch(medicationOptionsProvider).value;

    String label;
    if (selectedId == null) {
      label = l10n.historyMedicationAll;
    } else {
      final name = options?.where((m) => m.id == selectedId).firstOrNull?.name;
      label = l10n.historyMedicationLabel(name ?? l10n.historyMedicationUnknown);
    }

    return OutlinedButton.icon(
      icon: const Icon(Icons.medication_outlined),
      label: Text(label, overflow: TextOverflow.ellipsis),
      onPressed: () async {
        final choice = await showDialog<MedicationChoice>(
          context: context,
          builder: (_) => _MedicationDialog(selectedId: selectedId),
        );
        if (choice != null) onChanged(choice.id);
      },
    );
  }
}

class _MedicationDialog extends ConsumerWidget {
  const _MedicationDialog({required this.selectedId});

  final String? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final options = ref.watch(medicationOptionsProvider);

    return SimpleDialog(
      title: Text(l10n.historyMedicationPick),
      children: [
        SimpleDialogOption(
          key: const Key('medication_option_all'),
          onPressed: () => Navigator.of(context).pop(const MedicationChoice(null)),
          child: Text(
            l10n.historyMedicationAll,
            style: selectedId == null ? const TextStyle(fontWeight: FontWeight.bold) : null,
          ),
        ),
        ...options.when(
          loading: () => const [
            Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
          ],
          error: (_, _) => [
            Padding(padding: const EdgeInsets.all(16), child: Text(l10n.failureUnknown)),
          ],
          data: (medications) => [
            for (final m in medications)
              SimpleDialogOption(
                key: Key('medication_option_${m.id}'),
                onPressed: () => Navigator.of(context).pop(MedicationChoice(m.id)),
                child: Text(
                  m.name,
                  style: m.id == selectedId ? const TextStyle(fontWeight: FontWeight.bold) : null,
                ),
              ),
          ],
        ),
      ],
    );
  }
}