import 'package:interval_app/core/network/patch_value.dart';
import 'package:interval_app/features/medication/domain/medication_input.dart';
import 'package:interval_app/features/tracking/domain/log_status.dart';

/// Status tujuan yang BOLEH ditawarkan dari [from] (tabel Bagian 4.2).
/// Apakah transisi ke PENDING masih diizinkan (batas MISSED 60 menit) ditentukan
/// server dengan jamnya, jadi tidak disaring di sini.
List<LogStatus> allowedTargets(LogStatus from) => switch (from) {
  LogStatus.pending => const [LogStatus.taken, LogStatus.skipped],
  LogStatus.taken => const [LogStatus.skipped, LogStatus.pending],
  LogStatus.skipped => const [LogStatus.taken, LogStatus.pending],
// MISSED tidak pernah kembali ke PENDING.
  LogStatus.missed => const [LogStatus.taken, LogStatus.skipped],
  LogStatus.cancelled => const [],
};

/// `status` wajib di PATCH dan hanya PENDING, TAKEN, SKIPPED yang boleh dikirim,
/// jadi catatan hanya bisa diubah pada tiga status itu (kirim status saat ini).
/// Pada MISSED dan CANCELLED, mengirim statusnya sendiri ditolak server.
bool canEditNotes(LogStatus status) =>
    status == LogStatus.pending ||
        status == LogStatus.taken ||
        status == LogStatus.skipped;

/// Semantik PATCH untuk catatan: tidak berubah = tidak dikirim, dikosongkan =
/// `null` eksplisit, diisi = nilainya (di-trim).
PatchValue<String> buildNotesPatch(String? original, String raw) {
  final after = blankToNull(raw);
  if (after == blankToNull(original)) return const Keep();
  return after == null ? const Clear() : Assign(after);
}