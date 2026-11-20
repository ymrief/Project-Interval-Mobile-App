import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/features/auth/presentation/current_user.dart';
import 'package:interval_app/features/notification/data/notification_repository.dart';
import 'package:interval_app/features/notification/domain/notification_models.dart';

final notificationPreferencesProvider =
FutureProvider.autoDispose<NotificationPreferences>((ref) {
  ref.watch(currentUserIdProvider);
  return ref.watch(notificationRepositoryProvider).getPreferences();
});

// ---------------------------------------------------------------------------
// Riwayat notifikasi (pola yang sama dengan daftar obat dan riwayat dosis)
// ---------------------------------------------------------------------------

class NotificationHistoryState {
  const NotificationHistoryState({
    this.items = const [],
    this.filter,
    this.hasMore = false,
    this.loadingFirst = false,
    this.loadingMore = false,
    this.firstError,
    this.moreError,
    this.requestId = 0,
  });

  final List<NotificationHistoryItem> items;

  /// Null = semua status pengiriman.
  final DeliveryStatus? filter;
  final bool hasMore;
  final bool loadingFirst;
  final bool loadingMore;
  final ApiFailure? firstError;
  final ApiFailure? moreError;
  final int requestId;

  NotificationHistoryState copyWith({
    List<NotificationHistoryItem>? items,
    bool? hasMore,
    bool? loadingFirst,
    bool? loadingMore,
    ApiFailure? firstError,
    bool clearFirstError = false,
    ApiFailure? moreError,
    bool clearMoreError = false,
    int? requestId,
  }) =>
      NotificationHistoryState(
        items: items ?? this.items,
        filter: filter,
        hasMore: hasMore ?? this.hasMore,
        loadingFirst: loadingFirst ?? this.loadingFirst,
        loadingMore: loadingMore ?? this.loadingMore,
        firstError: clearFirstError ? null : (firstError ?? this.firstError),
        moreError: clearMoreError ? null : (moreError ?? this.moreError),
        requestId: requestId ?? this.requestId,
      );
}

class NotificationHistoryController extends Notifier<NotificationHistoryState> {
  static const pageSize = 20;
  static int _requestCounter = 0;

  @override
  NotificationHistoryState build() {
    ref.watch(currentUserIdProvider);
    Future<void>.microtask(reload);
    return const NotificationHistoryState(loadingFirst: true);
  }

  NotificationRepository get _repo => ref.read(notificationRepositoryProvider);

  Future<void> reload() async {
    await _loadFirst(silent: false);
  }

  Future<ApiFailure?> refresh() => _loadFirst(silent: true);

  void setFilter(DeliveryStatus? filter) {
    state = NotificationHistoryState(filter: filter, loadingFirst: true);
    reload();
  }

  Future<ApiFailure?> _loadFirst({required bool silent}) async {
    final id = ++_requestCounter;
    final filter = state.filter;
    state = silent
        ? state.copyWith(requestId: id, loadingMore: false)
        : NotificationHistoryState(filter: filter, loadingFirst: true, requestId: id);
    try {
      final page = await _repo.history(page: 0, size: pageSize, deliveryStatus: filter);
      if (!ref.mounted || state.requestId != id) return null;
      state = state.copyWith(
        items: page.items,
        hasMore: page.hasNext,
        loadingFirst: false,
        loadingMore: false,
        clearFirstError: true,
        clearMoreError: true,
      );
      return null;
    } on ApiFailure catch (failure) {
      if (!ref.mounted || state.requestId != id) return null;
      if (silent) return failure;
      state = state.copyWith(loadingFirst: false, firstError: failure);
      return failure;
    }
  }

  Future<void> loadMore() async {
    if (state.loadingFirst ||
        state.loadingMore ||
        !state.hasMore ||
        state.moreError != null) {
      return;
    }
    final id = state.requestId;
    // Halaman dihitung dari jumlah item (bukan penghitung halaman) dan hasilnya
    // di-dedupe berdasarkan id, agar tidak ada yang terlewat bila daftar bergeser.
    final page = state.items.length ~/ pageSize;
    state = state.copyWith(loadingMore: true);
    try {
      final result = await _repo.history(
        page: page,
        size: pageSize,
        deliveryStatus: state.filter,
      );
      if (!ref.mounted || state.requestId != id) return;
      final known = {for (final item in state.items) item.id};
      state = state.copyWith(
        items: [...state.items, ...result.items.where((i) => !known.contains(i.id))],
        hasMore: result.hasNext,
        loadingMore: false,
      );
    } on ApiFailure catch (failure) {
      if (!ref.mounted || state.requestId != id) return;
      state = state.copyWith(loadingMore: false, moreError: failure);
    }
  }

  Future<void> retryLoadMore() {
    state = state.copyWith(clearMoreError: true);
    return loadMore();
  }
}

final notificationHistoryProvider =
NotifierProvider<NotificationHistoryController, NotificationHistoryState>(
  NotificationHistoryController.new,
);