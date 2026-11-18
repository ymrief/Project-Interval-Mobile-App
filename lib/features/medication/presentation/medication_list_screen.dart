import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:interval_app/app/routes.dart';
import 'package:interval_app/core/network/failure_message.dart';
import 'package:interval_app/core/widgets/empty_view.dart';
import 'package:interval_app/core/widgets/error_view.dart';
import 'package:interval_app/core/widgets/loading_view.dart';
import 'package:interval_app/features/medication/domain/medication.dart';
import 'package:interval_app/features/medication/presentation/dosage_form_label.dart';
import 'package:interval_app/features/medication/presentation/medication_list_controller.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class MedicationListScreen extends ConsumerStatefulWidget {
  const MedicationListScreen({super.key});

  @override
  ConsumerState<MedicationListScreen> createState() => _MedicationListScreenState();
}

class _MedicationListScreenState extends ConsumerState<MedicationListScreen> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_maybeLoadMore);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Memuat halaman berikutnya saat sisa gulir tinggal sedikit.
  void _maybeLoadMore() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.extentAfter < 300) {
      ref.read(medicationListProvider.notifier).loadMore();
    }
  }

  Future<void> _refresh() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final failure = await ref.read(medicationListProvider.notifier).refresh();
    if (failure != null) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l10n, failure))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(medicationListProvider);
    final controller = ref.read(medicationListProvider.notifier);

    // Halaman pertama bisa belum memenuhi layar (layar tinggi): lanjutkan
    // memuat tanpa menunggu pengguna menggulir.
    if (state.hasMore && !state.loadingMore && state.moreError == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _maybeLoadMore();
      });
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.medicationsTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('medication_add'),
        onPressed: () => context.push(AppRoutes.medicationNew),
        icon: const Icon(Icons.add),
        label: Text(l10n.medicationsAdd),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                children: [
                  for (final (filter, label) in [
                    (MedicationFilter.all, l10n.medicationsFilterAll),
                    (MedicationFilter.active, l10n.medicationsFilterActive),
                    (MedicationFilter.paused, l10n.medicationsFilterPaused),
                  ])
                    ChoiceChip(
                      key: Key('filter_${filter.name}'),
                      label: Text(label),
                      selected: state.filter == filter,
                      onSelected: (_) => controller.setFilter(filter),
                    ),
                ],
              ),
            ),
          ),
          Expanded(child: _body(context, state, controller)),
        ],
      ),
    );
  }

  Widget _body(
      BuildContext context,
      MedicationListState state,
      MedicationListController controller,
      ) {
    final l10n = AppLocalizations.of(context);

    if (state.loadingFirst) return const LoadingView();
    if (state.firstError != null) {
      return ErrorView(error: state.firstError!, onRetry: controller.reload);
    }
    if (state.items.isEmpty) {
      return EmptyView(
        icon: Icons.medication_outlined,
        message: switch (state.filter) {
          MedicationFilter.all => l10n.medicationsEmptyAll,
          MedicationFilter.active => l10n.medicationsEmptyActive,
          MedicationFilter.paused => l10n.medicationsEmptyPaused,
        },
      );
    }

    final showFooter = state.loadingMore || state.moreError != null;
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.builder(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        // Ruang di bawah agar item terakhir tidak tertutup tombol tambah.
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        itemCount: state.items.length + (showFooter ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= state.items.length) {
            return state.moreError != null
                ? _LoadMoreError(onRetry: controller.retryLoadMore)
                : const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          return _MedicationTile(medication: state.items[index]);
        },
      ),
    );
  }
}

class _MedicationTile extends StatelessWidget {
  const _MedicationTile({required this.medication});

  final Medication medication;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final subtitle = [
      if (medication.dosage != null) medication.dosage!,
      medication.dosageForm.label(l10n),
    ].join(' · ');

    return Card(
      child: ListTile(
        key: Key('medication_${medication.id}'),
        title: Text(medication.name),
        subtitle: Text(subtitle),
        trailing: medication.isActive
            ? null
            : Chip(label: Text(l10n.medicationPausedBadge)),
        onTap: () => context.push(AppRoutes.medicationDetail(medication.id)),
      ),
    );
  }
}

class _LoadMoreError extends StatelessWidget {
  const _LoadMoreError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(child: Text(l10n.medicationsLoadMoreFailed)),
          TextButton(
            key: const Key('medication_load_more_retry'),
            onPressed: onRetry,
            child: Text(l10n.commonRetry),
          ),
        ],
      ),
    );
  }
}