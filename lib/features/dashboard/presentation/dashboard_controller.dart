import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/time/clock.dart';
import 'package:interval_app/core/time/time_utils.dart';
import 'package:interval_app/core/time/timer_factory.dart';
import 'package:interval_app/features/auth/presentation/current_user.dart';
import 'package:interval_app/features/dashboard/data/dashboard_cache.dart';
import 'package:interval_app/features/dashboard/data/dashboard_repository.dart';
import 'package:interval_app/features/dashboard/domain/dashboard_summary.dart';
import 'package:interval_app/features/dashboard/domain/today_dose.dart';
import 'package:interval_app/features/tracking/data/tracking_repository.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';

class DashboardState {
  const DashboardState({
    this.doses,
    this.summary,
    this.loading = false,
    this.error,
    this.busy = const {},
    this.date,
    this.requestId = 0,
    this.stale = false,
    this.updatedAt,
  });

  /// Null = belum pernah termuat (atau hari baru sedang dimuat).
  final List<TodayDose>? doses;
  final DashboardSummary? summary;

  /// Memuat TANPA data untuk ditampilkan (awal, atau hari berganti).
  final bool loading;

  /// Gagal memuat tanpa data untuk ditampilkan. Kegagalan muat ulang saat sudah
  /// ada data tidak dicatat di sini: data lama tetap tampil dan [stale] menyala.
  final ApiFailure? error;

  /// Id log yang sedang diubah; tombolnya dinonaktifkan.
  final Set<String> busy;

  /// Tanggal lokal (`YYYY-MM-DD`, zona profil) saat data ini dimuat.
  final String? date;

  /// Penanda permintaan terbaru; respons dari permintaan usang diabaikan.
  final int requestId;

  /// Data yang tampil BELUM dikonfirmasi pemuatan terakhir: berasal dari cache,
  /// atau muat ulang terakhir gagal. Layar menampilkan penanda dan waktunya.
  final bool stale;

  /// Kapan data ini terakhir dikonfirmasi server (atau waktu cache disimpan).
  final DateTime? updatedAt;

  bool get hasData => doses != null && summary != null;

  DashboardState copyWith({
    List<TodayDose>? doses,
    DashboardSummary? summary,
    bool? loading,
    ApiFailure? error,
    bool clearError = false,
    Set<String>? busy,
    String? date,
    int? requestId,
    bool? stale,
    DateTime? updatedAt,
  }) =>
      DashboardState(
        doses: doses ?? this.doses,
        summary: summary ?? this.summary,
        loading: loading ?? this.loading,
        error: clearError ? null : (error ?? this.error),
        busy: busy ?? this.busy,
        date: date ?? this.date,
        requestId: requestId ?? this.requestId,
        stale: stale ?? this.stale,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}

/// Dosis hari ini, ringkasan, dan perubahan status dengan optimistic update.
///
/// Dimuat ulang saat: aplikasi kembali ke foreground, tengah malam lokal
/// (zona profil), pengguna atau zona waktu profil berganti, dan setelah jadwal
/// atau obat berubah (lewat [refresh]). Salinan terakhir disimpan di cache lokal
/// sehingga data tetap terlihat saat jaringan tidak ada.
class DashboardController extends Notifier<DashboardState> {
  // static: tetap unik walau instance Notifier dibuat ulang saat provider dibangun ulang.
  static int _requestCounter = 0;

  @override
  DashboardState build() {
    // Berganti pengguna atau zona waktu: bangun ulang dari nol. Zona waktu
    // memengaruhi "hari ini" dan backend menghitung ulang occurrence-nya.
    final userId = ref.watch(currentUserIdProvider);
    final timezone = ref.watch(currentTimezoneProvider);
    if (userId == null || timezone == null) return const DashboardState();

    // Kembali dari background: data bisa sudah basi, atau hari sudah berganti.
    final lifecycle = AppLifecycleListener(onResume: () => unawaited(refresh()));

    Timer? midnight;
    void scheduleMidnight() {
      // +2 detik agar callback pasti jatuh SETELAH batas hari.
      final wait = untilNextLocalMidnight(
        timezone,
        nowUtc: ref.read(clockProvider)(),
      ) +
          const Duration(seconds: 2);
      midnight = ref.read(timerFactoryProvider)(wait, () {
        unawaited(refresh());
        scheduleMidnight();
      });
    }

    scheduleMidnight();
    ref.onDispose(() {
      lifecycle.dispose();
      midnight?.cancel();
    });

    Future<void>.microtask(() => _load(silent: false));
    return const DashboardState(loading: true);
  }

  DashboardRepository get _dashboard => ref.read(dashboardRepositoryProvider);

  String _todayLocal() => todayInZone(
    ref.read(currentTimezoneProvider)!,
    nowUtc: ref.read(clockProvider)(),
  );

  /// Memuat ulang. Bila datanya masih untuk hari yang sama, data lama tetap
  /// tampil selama memuat. Bila hari sudah berganti, data lama (milik kemarin)
  /// dibuang dan layar memuat dari awal. Mengembalikan kegagalan (bila ada)
  /// agar pull-to-refresh bisa menampilkan pesan.
  Future<ApiFailure?> refresh() {
    if (ref.read(currentTimezoneProvider) == null) return Future.value();
    final sameDay = state.hasData && state.date == _todayLocal();
    return _load(silent: sameDay);
  }

  Future<ApiFailure?> _load({required bool silent}) async {
    final id = ++_requestCounter;
    final date = _todayLocal();
    state = silent
        ? state.copyWith(requestId: id)
        : DashboardState(loading: true, requestId: id);

    // Pemuatan dari awal: tampilkan salinan terakhir lebih dulu (bila untuk
    // pengguna dan hari yang sama), baru konfirmasi ke server.
    if (!silent) {
      final cached = await _readCache(date);
      if (!ref.mounted || state.requestId != id) return null;
      if (cached != null) {
        state = state.copyWith(
          doses: cached.doses,
          summary: cached.summary,
          loading: false,
          date: date,
          stale: true,
          updatedAt: cached.savedAt,
        );
      }
    }

    try {
      final results = await Future.wait<Object>([
        _dashboard.today(),
        _dashboard.summary(),
      ]);
      if (!ref.mounted || state.requestId != id) return null;
      state = state.copyWith(
        doses: _keepOptimistic(results[0] as List<TodayDose>),
        summary: results[1] as DashboardSummary,
        loading: false,
        clearError: true,
        date: date,
        stale: false,
        updatedAt: ref.read(clockProvider)().toUtc(),
      );
      unawaited(_persist());
      return null;
    } on ApiFailure catch (failure) {
      if (!ref.mounted || state.requestId != id) return null;
      if (state.hasData) {
        // Ada data untuk ditampilkan (cache atau muat sebelumnya): jangan ganti
        // dengan layar error; tandai basi saja.
        state = state.copyWith(loading: false, stale: true);
      } else {
        state = state.copyWith(loading: false, error: failure);
      }
      return failure;
    }
  }

  Future<CachedDashboard?> _readCache(String date) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return null;
    try {
      final cached = await ref.read(dashboardCacheProvider).read();
      if (cached != null && cached.isValidFor(userId: userId, date: date)) {
        return cached;
      }
    } on Object {
      // Cache tidak terbaca = tidak ada cache.
    }
    return null;
  }

  /// Menyimpan keadaan yang SUDAH dikonfirmasi server. Perubahan optimistik yang
  /// belum dikonfirmasi tidak pernah disimpan: bila aplikasi tertutup di tengah
  /// permintaan, cache tidak boleh menyimpan status yang mungkin ditolak.
  Future<void> _persist() async {
    final userId = ref.read(currentUserIdProvider);
    final doses = state.doses;
    final summary = state.summary;
    final date = state.date;
    if (userId == null || doses == null || summary == null || date == null) return;
    if (state.busy.isNotEmpty) return;
    try {
      await ref.read(dashboardCacheProvider).write(
        CachedDashboard(
          userId: userId,
          date: date,
          savedAt: ref.read(clockProvider)().toUtc(),
          doses: doses,
          summary: summary,
        ),
      );
    } on Object {
      // Best effort.
    }
  }

  /// Dosis yang sedang diubah tetap memakai versi lokalnya, supaya muat ulang
  /// yang kebetulan mendarat di tengah permintaan tidak membuatnya berkedip
  /// kembali ke status lama.
  List<TodayDose> _keepOptimistic(List<TodayDose> fetched) {
    if (state.busy.isEmpty) return fetched;
    final local = {for (final d in state.doses ?? const <TodayDose>[]) d.logId: d};
    return [
      for (final d in fetched)
        state.busy.contains(d.logId) ? (local[d.logId] ?? d) : d,
    ];
  }

  /// Mengubah status dosis: tampilan langsung berubah (optimistic), lalu server
  /// dipanggil. Gagal: HANYA dosis ini yang dikembalikan, dan kegagalan
  /// dikembalikan agar layar menampilkan pesan. Sukses: null.
  Future<ApiFailure?> setStatus(TodayDose dose, LogStatus target) async {
    if (state.doses == null ||
        state.busy.contains(dose.logId) ||
        dose.status == target) {
      return null;
    }
    final previousStatus = dose.status;
    final previousActionAt = dose.actionAt;
    // Waktu perangkat hanya untuk tampilan sementara; server mengisi actionAt sebenarnya.
    final provisional =
    target == LogStatus.pending ? null : ref.read(clockProvider)().toUtc();

    _applyLocal(dose.logId, target, actionAt: provisional, busy: true);
    try {
      final log = await ref.read(trackingRepositoryProvider).setStatus(dose.logId, target);
      if (!ref.mounted) return null;
      _applyLocal(dose.logId, log.status, actionAt: log.actionAt, busy: false);
      unawaited(_persist());
      unawaited(_reloadSummary()); // adherence mingguan hanya diketahui server
      return null;
    } on ApiFailure catch (failure) {
      if (!ref.mounted) return failure;
      _applyLocal(dose.logId, previousStatus, actionAt: previousActionAt, busy: false);
      // Selain jaringan putus, data lokal mungkin sudah basi (mis. dosis baru
      // saja menjadi MISSED atau CANCELLED di server): sinkronkan.
      if (failure is! NetworkFailure) unawaited(refresh());
      return failure;
    }
  }

  /// Memindahkan satu dosis ke [status] dan menyesuaikan hitungan ringkasan
  /// sebesar selisihnya. Rollback adalah pemanggilan yang sama ke status
  /// sebelumnya, jadi hitungan kembali dengan sendirinya.
  void _applyLocal(
      String logId,
      LogStatus status, {
        DateTime? actionAt,
        required bool busy,
      }) {
    final busyIds = {...state.busy};
    if (busy) {
      busyIds.add(logId);
    } else {
      busyIds.remove(logId);
    }
    final doses = state.doses;
    final index = doses?.indexWhere((d) => d.logId == logId) ?? -1;
    if (doses == null || index < 0) {
      state = state.copyWith(busy: busyIds);
      return;
    }
    final old = doses[index];
    final updated = [...doses]..[index] = old.withStatus(status, actionAt);
    state = state.copyWith(
      doses: updated,
      summary: state.summary?.moveDose(from: old.status, to: status),
      busy: busyIds,
    );
  }

  Future<void> _reloadSummary() async {
    final id = state.requestId;
    try {
      final summary = await _dashboard.summary();
      // Muat penuh yang lebih baru sudah menggantikan ringkasan ini.
      if (!ref.mounted || state.requestId != id) return;
      state = state.copyWith(summary: summary);
      unawaited(_persist());
    } on ApiFailure {
      // Hitungan optimistik tetap; akan dikoreksi pada muat ulang berikutnya.
    }
  }
}

final dashboardProvider = NotifierProvider<DashboardController, DashboardState>(
  DashboardController.new,
);