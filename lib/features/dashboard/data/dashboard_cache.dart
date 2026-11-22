import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:interval_app/features/dashboard/domain/dashboard_summary.dart';
import 'package:interval_app/features/dashboard/domain/today_dose.dart';

/// Salinan terakhir dosis hari ini dan ringkasannya.
class CachedDashboard {
  const CachedDashboard({
    required this.userId,
    required this.date,
    required this.savedAt,
    required this.doses,
    required this.summary,
  });

  factory CachedDashboard.fromJson(Object? data) {
    final map = data as Map<String, dynamic>;
    return CachedDashboard(
      userId: map['userId'] as String,
      date: map['date'] as String,
      savedAt: DateTime.parse(map['savedAt'] as String),
      doses: [for (final d in map['doses'] as List<dynamic>) TodayDose.fromJson(d)],
      summary: DashboardSummary.fromJson(map['summary']),
    );
  }

  final String userId;

  /// Tanggal lokal (`YYYY-MM-DD`, zona profil) yang dicakup.
  final String date;
  final DateTime savedAt;
  final List<TodayDose> doses;
  final DashboardSummary summary;

  /// Dipakai hanya untuk pengguna yang sama DAN hari lokal yang sama. Cache
  /// kemarin atau milik akun lain tidak boleh pernah tampil.
  bool isValidFor({required String userId, required String date}) =>
      this.userId == userId && this.date == date;

  Map<String, Object?> toJson() => {
    'userId': userId,
    'date': date,
    'savedAt': savedAt.toUtc().toIso8601String(),
    'doses': [for (final d in doses) d.toJson()],
    'summary': summary.toJson(),
  };
}

abstract interface class DashboardCache {
  Future<CachedDashboard?> read();
  Future<void> write(CachedDashboard value);
  Future<void> clear();
}

/// Disimpan di penyimpanan aman (terenkripsi) karena ini data kesehatan.
/// Semua operasi best effort: cache yang rusak atau tidak terbaca sama dengan
/// tidak ada cache, bukan kegagalan.
class SecureDashboardCache implements DashboardCache {
  SecureDashboardCache([FlutterSecureStorage? storage])
      : _storage = storage ?? FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _key = 'cache.dashboard';

  @override
  Future<CachedDashboard?> read() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw == null) return null;
      return CachedDashboard.fromJson(jsonDecode(raw));
    } on Object catch (e) {
      debugPrint('Cache beranda tidak terbaca, dibuang: $e');
      await clear();
      return null;
    }
  }

  @override
  Future<void> write(CachedDashboard value) async {
    try {
      await _storage.write(key: _key, value: jsonEncode(value.toJson()));
    } on Object catch (e) {
      debugPrint('Gagal menulis cache beranda: $e');
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } on Object catch (e) {
      debugPrint('Gagal menghapus cache beranda: $e');
    }
  }
}

final dashboardCacheProvider = Provider<DashboardCache>(
      (ref) => SecureDashboardCache(),
);