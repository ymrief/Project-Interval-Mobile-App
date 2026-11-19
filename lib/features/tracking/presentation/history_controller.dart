import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/time/clock.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/features/auth/presentation/current_user.dart';
import 'package:interval_app/features/tracking/data/tracking_repository.dart';
import 'package:interval_app/features/tracking/domain/history_filter.dart';
import 'package:interval_app/features/tracking/domain/medication_log.dart';

class HistoryListState {
  const HistoryListState({
    this.items = const [],
    this.filter = const HistoryFilter(),
    this.range,
    this.totalItems,
    this.hasMore = false,
    this.loadingFirst = false,
    this.loadingMore = false,
    this.firstError,
    this.moreError,
    this.requestId = 0,
  });

  final List<MedicationLog> items;
  final HistoryFilter filter;

  /// Rentang yang DIPAKAI hasil ini. Halaman lanjutan memakai rentang yang sama
  /// walau tengah malam terlewati di antaranya.
  final DateRange? range;

  /// Total dosis yang cocok dengan filter (dari server), untuk dicocokkan dengan Swagger.
  final int? totalItems;
  final bool hasMore;
  final bool loadingFirst;
  final bool loadingMore;
  final ApiFailure? firstError;
  final ApiFailure? moreError;

  /// Penanda permintaan terbaru; respons dari permintaan usang diabaikan.
  final int requestId;

  HistoryListState copyWith({
    List<MedicationLog>? items,
    DateRange? range,
    int? totalItems,
    bool? hasMore,
    bool? loadingFirst,
    bool? loadingMore,
    ApiFailure? firstError,
    bool clearFirstError = false,
    ApiFailure? moreError,
    bool clearMoreError = false,
    int? requestId,
  }) =>
      HistoryListState(
        items: items ?? this.items,
        filter: filter,
        range: range ?? this.range,
        totalItems: totalItems ?? this.totalItems,
        hasMore: hasMore ?? this.hasMore,
        loadingFirst: loadingFirst ?? this.loadingFirst,
        loadingMore: loadingMore ?? this.loadingMore,
        firstError: clearFirstError ? null : (firstError ?? this.firstError),
        moreError: clearMoreError ? null : (moreError ?? this.moreError),
        requestId: requestId ?? this.requestId,
      );
}

class HistoryListController extends Notifier<HistoryListState> {
  static const pageSize = 20;

  // static: tetap unik walau instance Notifier dibuat ulang saat provider dibangun ulang.
  static int _requestCounter = 0;

  @override
  HistoryListState build() {
    // Berganti pengguna atau zona waktu: bangun ulang dari nol. Zona waktu
    // menentukan "hari ini" dan karena itu rentang tanggalnya.
    ref.watch(currentUserIdProvider);
    final timezone = ref.watch(currentTimezoneProvider);
    if (timezone == null) return const HistoryListState();
    Future<void>.microtask(reload);
    return const HistoryListState(loadingFirst: true);
  }

  TrackingRepository get _repo => ref.read(trackingRepositoryProvider);

  DateTime _today() {
    final now = nowInZone(
      ref.read(currentTimezoneProvider)!,
      nowUtc: ref.read(clockProvider)(),
    );
    return DateTime.utc(now.year, now.month, now.day);
  }

  Future<void> reload() async {
    await _loadFirst(silent: false);
  }

  /// Pull-to-refresh: daftar lama tetap tampil. Mengembalikan kegagalannya.
  Future<ApiFailure?> refresh() => _loadFirst(silent: true);

  void setFilter(HistoryFilter filter) {
    state = HistoryListState(filter: filter, loadingFirst: true);
    reload();
  }

  Future<ApiFailure?> _loadFirst({required bool silent}) async {
    final id = ++_requestCounter;
    final filter = state.filter;
    final range = filter.rangeFor(_today());
    state = silent
        ? state.copyWith(requestId: id, loadingMore: false)
        : HistoryListState(filter: filter, range: range, loadingFirst: true, requestId: id);
    try {
      final page = await _repo.list(
        page: 0,
        size: pageSize,
        range: range,
        status: filter.status,
        medicationId: filter.medicationId,
      );
      if (!ref.mounted || state.requestId != id) return null;
      state = state.copyWith(
        items: page.items,
        range: range,
        totalItems: page.totalItems,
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
    final range = state.range;
    if (range == null ||
        state.loadingFirst ||
        state.loadingMore ||
        !state.hasMore ||
        state.moreError != null) {
      return;
    }
    final id = state.requestId;
    // Halaman dihitung dari JUMLAH item yang sudah dimiliki, bukan dari penghitung
    // halaman: item yang berpindah status keluar dari filter menggeser halaman
    // server, dan `page+1` akan melewatkan satu item. Sebagian tumpang tindih
    // dibuang lewat dedupe di bawah.
    final page = state.items.length ~/ pageSize;
    state = state.copyWith(loadingMore: true);
    try {
      final result = await _repo.list(
        page: page,
        size: pageSize,
        range: range, // rentang yang sama dengan halaman pertama
        status: state.filter.status,
        medicationId: state.filter.medicationId,
      );
      if (!ref.mounted || state.requestId != id) return;
      final known = {for (final log in state.items) log.id};
      state = state.copyWith(
        items: [...state.items, ...result.items.where((l) => !known.contains(l.id))],
        totalItems: result.totalItems,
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

  /// Menyinkronkan satu log yang baru diubah dari layar detail: mengganti di
  /// tempatnya, atau mengeluarkannya bila statusnya tidak lagi cocok filter.
  void upsert(MedicationLog log) {
    final index = state.items.indexWhere((l) => l.id == log.id);
    if (index < 0) return;
    final status = state.filter.status;
    final items = [...state.items];
    if (status == null || log.status == status) {
      items[index] = log;
      state = state.copyWith(items: items);
    } else {
      items.removeAt(index);
      final total = state.totalItems;
      state = state.copyWith(items: items, totalItems: total == null ? null : total - 1);
    }
  }
}

final historyListProvider =
NotifierProvider<HistoryListController, HistoryListState>(
  HistoryListController.new,
);