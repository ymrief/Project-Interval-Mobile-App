import 'package:interval_app/l10n/app_localizations.dart';

// Batas mencerminkan backend (Bagian 5.4). Nama diperiksa setelah di-trim; teks
// opsional diperiksa apa adanya agar tidak lebih longgar dari server.
String? validateMedicationName(AppLocalizations l10n, String? value) {
  final name = (value ?? '').trim();
  return (name.isEmpty || name.length > 150) ? l10n.medicationNameInvalid : null;
}

String? validateMedicationDosage(AppLocalizations l10n, String? value) =>
    (value ?? '').length > 100 ? l10n.medicationDosageTooLong : null;

/// Untuk petunjuk dan catatan (maksimal 5000).
String? validateMedicationLongText(AppLocalizations l10n, String? value) =>
    (value ?? '').length > 5000 ? l10n.medicationTextTooLong : null;

/// Opsional; bila diisi harus diawali `http://` atau `https://` (maks 500).
String? validateMedicationImageUrl(AppLocalizations l10n, String? value) {
  final url = (value ?? '').trim();
  if (url.isEmpty) return null;
  final validScheme = url.startsWith('http://') || url.startsWith('https://');
  return (url.length > 500 || !validScheme) ? l10n.medicationImageUrlInvalid : null;
}