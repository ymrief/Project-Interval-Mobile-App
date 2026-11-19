/// `GET /api/medication-logs/adherence` (Bagian 5.6).
class AdherenceReport {
  const AdherenceReport({
    required this.totalScheduled,
    required this.taken,
    required this.skipped,
    required this.missed,
    required this.pending,
    this.adherencePercentage,
  });

  factory AdherenceReport.fromJson(Object? data) {
    final map = data as Map<String, dynamic>;
    return AdherenceReport(
      totalScheduled: (map['totalScheduled'] as num).toInt(),
      taken: (map['taken'] as num).toInt(),
      skipped: (map['skipped'] as num).toInt(),
      missed: (map['missed'] as num).toInt(),
      pending: (map['pending'] as num).toInt(),
      adherencePercentage: (map['adherencePercentage'] as num?)?.toDouble(),
    );
  }

  /// Semua dosis kecuali yang dibatalkan.
  final int totalScheduled;
  final int taken;
  final int skipped;
  final int missed;
  final int pending;

  /// taken / (taken + skipped + missed) x 100. NULL (bukan 0) bila penyebutnya 0.
  final double? adherencePercentage;
}