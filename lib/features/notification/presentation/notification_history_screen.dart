import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:interval_app/app/routes.dart';
import 'package:interval_app/core/network/failure_message.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/core/widgets/empty_view.dart';
import 'package:interval_app/core/widgets/error_view.dart';
import 'package:interval_app/features/auth/presentation/current_user.dart';
import 'package:interval_app/features/notification/domain/notification_models.dart';
import 'package:interval_app/features/notification/presentation/notification_providers.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class NotificationHistoryScreen extends ConsumerStatefulWidget {
  const NotificationHistoryScreen({super.key});

  @override
  ConsumerState<NotificationHistoryScreen> createState() =>
      _NotificationHistoryScreenState();
}

class _NotificationHistoryScreenState
    extends ConsumerState<NotificationHistoryScreen> {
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
      ref.read(notificationHistoryProvider.notifier).loadMore();
    }
  }

  Future<void> _refresh() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final failure = await ref.read(notificationHistoryProvider.notifier).refresh();
    if (failure != null) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l10n, failure))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(notificationHistoryProvider);
    final controller = ref.read(notificationHistoryProvider.notifier);
    final timezone = ref.watch(currentTimezoneProvider) ?? 'Asia/Jakarta';

    if (state.hasMore && !state.loadingMore && state.moreError == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _maybeLoadMore();
      });
    }

    final hasItems = state.items.isNotEmpty;
    final showFooter = state.loadingMore || state.moreError != null;
    final rows = hasItems ? state.items.length + (showFooter ? 1 : 0) : 1;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.notificationHistoryTitle)),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView.builder(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: 1 + rows,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      key: const Key('delivery_ALL'),
                      label: Text(l10n.historyStatusAll),
                      selected: state.filter == null,
                      onSelected: (_) => controller.setFilter(null),
                    ),
                    for (final status in DeliveryStatus.values)
                      ChoiceChip(
                        key: Key('delivery_${status.apiValue}'),
                        label: Text(_deliveryLabel(l10n, status)),
                        selected: state.filter == status,
                        onSelected: (_) => controller.setFilter(status),
                      ),
                  ],
                ),
              );
            }
            if (!hasItems) {
              if (state.loadingFirst) {
                return const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final error = state.firstError;
              if (error != null) {
                return ErrorView(error: error, onRetry: controller.reload);
              }
              return EmptyView(
                icon: Icons.notifications_none,
                message: l10n.notificationHistoryEmpty,
              );
            }
            final i = index - 1;
            if (i >= state.items.length) {
              return state.moreError != null
                  ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(child: Text(l10n.medicationsLoadMoreFailed)),
                  TextButton(
                    key: const Key('notification_load_more_retry'),
                    onPressed: controller.retryLoadMore,
                    child: Text(l10n.commonRetry),
                  ),
                ],
              )
                  : const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            return _HistoryTile(item: state.items[i], timezone: timezone);
          },
        ),
      ),
    );
  }
}

String _deliveryLabel(AppLocalizations l10n, DeliveryStatus status) => switch (status) {
  DeliveryStatus.queued => l10n.deliveryQueued,
  DeliveryStatus.sent => l10n.deliverySent,
  DeliveryStatus.failed => l10n.deliveryFailed,
};

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.item, required this.timezone});

  final NotificationHistoryItem item;
  final String timezone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final when = inZone(item.sentAt ?? item.createdAt, timezone);
    final title = switch (item.type) {
      NotificationType.medicationReminder => l10n.notificationTypeReminder,
      NotificationType.preReminder => l10n.notificationTypePre,
      NotificationType.missedAlert => l10n.notificationTypeMissed,
      NotificationType.unknown => l10n.notificationTypeUnknown,
    };
    final logId = item.medicationLogId;

    return Card(
      child: ListTile(
        key: Key('notification_${item.id}'),
        isThreeLine: item.errorMessage != null,
        title: Text(title),
        subtitle: Text(
          '${formatDateShortId(when)} · ${formatTimeId(when)}'
              '${item.errorMessage != null ? '\n${item.errorMessage}' : ''}',
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Chip(
          label: Text(_deliveryLabel(l10n, item.deliveryStatus)),
          backgroundColor: item.deliveryStatus == DeliveryStatus.failed
              ? theme.colorScheme.errorContainer
              : null,
        ),
        // Dosis yang sudah dihapus permanen tidak punya layar tujuan.
        onTap: logId == null ? null : () => context.push(AppRoutes.logDetail(logId)),
      ),
    );
  }
}