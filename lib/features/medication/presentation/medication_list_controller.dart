import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/features/auth/presentation/current_user.dart';
import 'package:interval_app/features/medication/data/medication_repository.dart';
import 'package:interval_app/features/medication/domain/medication.dart';

enum MedicationFilter {
  all(null),
  active(true),
  paused(false);

  const MedicationFilter(this.activeParam);

  /// Nilai parameter `active` ke backend; null = tidak dikirim.
  final bool? activeParam;

  bool matches(Medication m) => activeParam == null || m.isActive == activeParam;
}

class MedicationListState {
  const MedicationListState({
    this.items = const [],
    this.filter = MedicationFilter.all,
    this.hasMore = false,
    this.loadingFirst = false,
    this.loadingMore = false,
    this.firstError,
    this.moreError,
    this.requestId = 0,
  });

  final List<Medication> items;
  final MedicationFilter filter;
  final bool hasMore;

  /// Memuat halaman pertama (awal, ganti filter, coba lagi): layar penuh.
  final bool loadingFirst;
  final bool loadingMore;

  /// Gagal memuat halaman pertama: layar penuh dengan tombol coba lagi.
  final ApiFailure? firstError;

  /// Gagal memuat lanjutan: baris di akhir daftar dengan tombol coba lagi.
  final ApiFailure? moreError;

  /// Penanda permintaan terbaru. Respons dari permintaan yang sudah usang
  /// (mis. filter diganti saat permintaan lama masih berjalan) diabaikan.
  final int requestId;

  MedicationListState copyWith({
    List<Medication>? items,
    bool? hasMore,
    bool? loadingFirst,
    bool? loadingMore,
    ApiFailure? firstError,
    bool clearFirstError = false,
    ApiFailure? moreError,
    bool clearMoreError = false,
    int? requestId,
  }) =>
      MedicationListState(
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

class MedicationListController extends Notifier<MedicationListState> {
  static const pageSize = 20;

  // static: tetap unik walau instance Notifier dibuat ulang saat provider dibangun ulang.
  static int _requestCounter = 0;

  @override
  MedicationListState build() {
    // Ganti pengguna (keluar atau masuk sebagai akun lain): bangun ulang dari nol.
    ref.watch(currentUserIdProvider);
    Future<void>.microtask(reload);
    return const MedicationListState(loadingFirst: true);
  }

  MedicationRepository get _repo => ref.read(medicationRepositoryProvider);

  /// Memuat halaman pertama dengan layar memuat (awal, coba lagi).
  Future<void> reload() async {
    await _loadFirst(silent: false);
  }

  /// Pull-to-refresh: daftar lama tetap tampil. Mengembalikan kegagalannya
  /// (bila ada) agar layar bisa menampilkan pesan tanpa membuang daftar.
  Future<ApiFailure?> refresh() => _loadFirst(silent: true);

  void setFilter(MedicationFilter filter) {
    if (filter == state.filter) return;
    state = MedicationListState(filter: filter, loadingFirst: true);
    reload();
  }

  Future<ApiFailure?> _loadFirst({required bool silent}) async {
    final id = ++_requestCounter;
    final filter = state.filter;
    state = silent
    // loadingMore dimatikan: respons lanjutan yang sedang berjalan akan
    // diabaikan sebagai usang, jangan sampai penandanya tertinggal.
        ? state.copyWith(requestId: id, loadingMore: false)
        : MedicationListState(filter: filter, loadingFirst: true, requestId: id);
    try {
      final page = await _repo.list(
        page: 0,
        size: pageSize,
        active: filter.activeParam,
      );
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

  /// Memuat halaman berikutnya. Tidak melakukan apa pun bila sedang memuat,
  /// sudah habis, atau lanjutan sebelumnya gagal (tunggu [retryLoadMore]).
  Future<void> loadMore() async {
    if (state.loadingFirst ||
        state.loadingMore ||
        !state.hasMore ||
        state.moreError != null) {
      return;
    }
    final id = state.requestId;
    // Halaman dihitung dari JUMLAH item yang sudah dimiliki, bukan dari penghitung
    // halaman. Setelah penghapusan atau jeda (item hilang dari daftar), `page+1`
    // akan melewatkan satu item; cara ini mengambil halaman yang memuat posisi
    // berikutnya (sebagian tumpang tindih, dibuang lewat dedupe di bawah).
    final page = state.items.length ~/ pageSize;
    state = state.copyWith(loadingMore: true);
    try {
      final result = await _repo.list(
        page: page,
        size: pageSize,
        active: state.filter.activeParam,
      );
      if (!ref.mounted || state.requestId != id) return;
      final known = {for (final m in state.items) m.id};
      final newItems = <Medication>[];

      for (final medication in result.items) {
        if (known.add(medication.id)) {
          newItems.add(medication);
        }
      }

      state = state.copyWith(
        items: [...state.items, ...newItems],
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

  /// Menyinkronkan hasil mutasi ke daftar tanpa memuat ulang (posisi gulir tetap):
  /// mengganti item yang ada, memasukkan obat baru di paling atas (urutan server
  /// adalah terbaru dulu), atau mengeluarkan item yang tidak lagi cocok filter.
  void upsert(Medication medication) {
    final index = state.items.indexWhere((m) => m.id == medication.id);
    final belongs = state.filter.matches(medication);
    final items = [...state.items];
    if (index >= 0) {
      if (belongs) {
        items[index] = medication;
      } else {
        items.removeAt(index);
      }
    } else if (belongs) {
      items.insert(0, medication);
    } else {
      return;
    }
    state = state.copyWith(items: items);
  }

  void remove(String id) {
    state = state.copyWith(items: [
      for (final m in state.items)
        if (m.id != id) m,
    ]);
  }
}

final medicationListProvider =
NotifierProvider<MedicationListController, MedicationListState>(
  MedicationListController.new,
);