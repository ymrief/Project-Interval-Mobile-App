import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:interval_app/app/routes.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/failure_message.dart';
import 'package:interval_app/core/time/clock.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/core/widgets/empty_view.dart';
import 'package:interval_app/core/widgets/error_view.dart';
import 'package:interval_app/features/auth/presentation/current_user.dart';
import 'package:interval_app/features/schedule/presentation/schedule_summary.dart';
import 'package:interval_app/features/tracking/domain/history_filter.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';
import 'package:interval_app/features/tracking/domain/medication_log.dart';
import 'package:interval_app/features/tracking/presentation/date_range_picker.dart';
import 'package:interval_app/features/tracking/presentation/history_controller.dart';
import 'package:interval_app/features/tracking/presentation/log_status_label.dart';
import 'package:interval_app/features/tracking/presentation/medication_filter.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:interval_app/app/theme/status_colors.dart';
import 'package:interval_app/app/theme/tokens.dart';
import 'package:interval_app/features/tracking/presentation/status_chip.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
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

  void _maybeLoadMore() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.extentAfter < 300) {
      ref.read(historyListProvider.notifier).loadMore();
    }
  }

  DateTime _today() {
    final now = nowInZone(
      ref.read(currentTimezoneProvider) ?? 'Asia/Jakarta',
      nowUtc: ref.read(clockProvider)(),
    );
    return DateTime.utc(now.year, now.month, now.day);
  }

  Future<void> _pickCustomRange(HistoryListState state) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(historyListProvider.notifier);
    final today = _today();

    final picked = await ref.read(dateRangePickerProvider).pick(
      context,
      initial: state.range ?? rangeForPreset(RangePreset.last30Days, today),
      first: DateTime.utc(2020),
      last: shiftDays(today, 365),
    );
    if (picked == null || !mounted) return;
    if (!picked.withinLimit) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.historyRangeTooLong)));
      return;
    }
    controller.setFilter(state.filter.withPreset(RangePreset.custom, custom: picked));
  }

  Future<void> _refresh() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final failure = await ref.read(historyListProvider.notifier).refresh();
    if (failure != null) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l10n, failure))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(historyListProvider);
    final controller = ref.read(historyListProvider.notifier);
    final timezone = ref.watch(currentTimezoneProvider) ?? 'Asia/Jakarta';

    // Halaman pertama bisa belum memenuhi layar: lanjutkan tanpa menunggu gulir.
    if (state.hasMore && !state.loadingMore && state.moreError == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _maybeLoadMore();
      });
    }

    final hasItems = state.items.isNotEmpty;
    final showFooter = state.loadingMore || state.moreError != null;
    final rows = hasItems ? state.items.length + (showFooter ? 1 : 0) : 1;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.historyTitle)),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView.builder(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: 1 + rows,
          itemBuilder: (context, index) {
            if (index == 0) return _filters(context, state, controller);
            if (!hasItems) return _placeholder(context, state, controller);
            final i = index - 1;
            if (i >= state.items.length) {
              return state.moreError != null
                  ? Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(child: Text(l10n.medicationsLoadMoreFailed)),
                    TextButton(
                      key: const Key('history_load_more_retry'),
                      onPressed: controller.retryLoadMore,
                      child: Text(l10n.commonRetry),
                    ),
                  ],
                ),
              )
                  : const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            return _LogTile(log: state.items[i], timezone: timezone);
          },
        ),
      ),
    );
  }

  Widget _filters(
      BuildContext context,
      HistoryListState state,
      HistoryListController controller,
      ) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final filter = state.filter;
    final range = state.range;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final (preset, label) in [
              (RangePreset.last30Days, l10n.historyRangeLast30),
              (RangePreset.last7Days, l10n.historyRangeLast7),
              (RangePreset.today, l10n.historyRangeToday),
              (RangePreset.upcoming, l10n.historyRangeUpcoming),
            ])
              ChoiceChip(
                key: Key('range_${preset.name}'),
                label: Text(label),
                selected: filter.preset == preset,
                onSelected: (_) => controller.setFilter(filter.withPreset(preset)),
              ),
            ChoiceChip(
              key: const Key('range_custom'),
              label: Text(l10n.historyRangeCustom),
              selected: filter.preset == RangePreset.custom,
              onSelected: (_) => _pickCustomRange(state),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              key: const Key('history_status_ALL'),
              label: Text(l10n.historyStatusAll),
              selected: filter.status == null,
              onSelected: (_) => controller.setFilter(filter.withStatus(null)),
            ),
            for (final status in LogStatus.values)
              ChoiceChip(
                key: Key('history_status_${status.apiValue}'),
                label: Text(status.label(l10n)),
                selected: filter.status == status,
                onSelected: (_) => controller.setFilter(filter.withStatus(status)),
              ),
          ],
        ),
        const SizedBox(height: 8),
        MedicationFilterButton(
          key: const Key('history_medication'),
          selectedId: filter.medicationId,
          onChanged: (id) => controller.setFilter(filter.withMedication(id)),
        ),
        const SizedBox(height: 8),
        if (range != null)
          Text(
            key: const Key('history_range_text'),
            l10n.historyRangeText(
              formatDateShortId(range.from),
              formatDateShortId(range.to),
            ),
            style: theme.textTheme.bodySmall,
          ),
        if (state.totalItems != null)
          Text(
            key: const Key('history_total'),
            l10n.historyTotal(state.totalItems!),
            style: theme.textTheme.bodySmall,
          ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _placeholder(
      BuildContext context,
      HistoryListState state,
      HistoryListController controller,
      ) {
    final l10n = AppLocalizations.of(context);
    if (state.loadingFirst) {
      return const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final error = state.firstError;
    if (error is ValidationFailure) {
      // 422 pada riwayat hampir pasti berarti rentang tanggal tidak diterima server.
      return EmptyView(icon: Icons.error_outline, message: l10n.historyRangeInvalid);
    }
    if (error != null) return ErrorView(error: error, onRetry: controller.reload);
    return EmptyView(icon: Icons.history, message: l10n.historyEmpty);
  }
}

class _LogTile extends StatelessWidget {
  const _LogTile({required this.log, required this.timezone});

  final MedicationLog log;
  final String timezone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = StatusColors.of(context).forStatus(log.status);
    final scheduled = inZone(log.scheduledAt, timezone);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('log_${log.id}'),
        onTap: () => context.push(AppRoutes.logDetail(log.id)),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 6, color: palette.accent),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(log.medicationName, style: theme.textTheme.titleMedium, maxLines: 2),
                          ),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${formatDateShortId(scheduled)} · ${formatTimeId(scheduled)}\n'
                            '${describeDose(l10n, log.doseQuantity, log.doseUnit)}',
                        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      StatusChip(status: log.status),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}