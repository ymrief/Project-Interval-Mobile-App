// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appName => 'Interval';

  @override
  String envFlavorLabel(String flavor) {
    return 'Flavor: $flavor';
  }

  @override
  String envBaseUrlLabel(String url) {
    return 'Alamat server: $url';
  }

  @override
  String get commonLoading => 'Memuat…';

  @override
  String get commonRetry => 'Coba lagi';

  @override
  String get commonCancel => 'Batal';

  @override
  String get failureValidation =>
      'Data yang Anda isi belum valid. Periksa kembali isian Anda.';

  @override
  String get failureBadRequest =>
      'Permintaan tidak dapat diproses. Coba lagi nanti.';

  @override
  String get failureUnauthorized =>
      'Sesi Anda telah berakhir. Silakan masuk kembali.';

  @override
  String get failureForbidden =>
      'Anda tidak memiliki akses untuk tindakan ini.';

  @override
  String get failureNotFound => 'Data tidak ditemukan.';

  @override
  String get failureConflict => 'Data bertabrakan dengan data yang sudah ada.';

  @override
  String failureRateLimited(int seconds) {
    return 'Terlalu banyak percobaan. Coba lagi dalam $seconds detik.';
  }

  @override
  String get failureRateLimitedUnknownWait =>
      'Terlalu banyak percobaan. Coba lagi beberapa saat lagi.';

  @override
  String get failureNetwork =>
      'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';

  @override
  String get failureServer => 'Terjadi gangguan di server. Coba lagi nanti.';

  @override
  String get failureUnknown =>
      'Terjadi kesalahan yang tidak terduga. Coba lagi.';

  @override
  String get authLoginTitle => 'Masuk';

  @override
  String get authRegisterTitle => 'Daftar';

  @override
  String get authEmailLabel => 'Email';

  @override
  String get authPasswordLabel => 'Kata sandi';

  @override
  String get authFullNameLabel => 'Nama lengkap';

  @override
  String get authLoginButton => 'Masuk';

  @override
  String get authRegisterButton => 'Daftar';

  @override
  String get authShowPassword => 'Tampilkan kata sandi';

  @override
  String get authHidePassword => 'Sembunyikan kata sandi';

  @override
  String get authGoToRegister => 'Belum punya akun? Daftar';

  @override
  String get authGoToLogin => 'Sudah punya akun? Masuk';

  @override
  String get authSessionExpired =>
      'Sesi Anda telah berakhir. Silakan masuk kembali.';

  @override
  String get authLoginInvalidCredentials => 'Email atau kata sandi salah.';

  @override
  String get authLoginDeactivated => 'Akun Anda sudah dinonaktifkan.';

  @override
  String get authRegisterCreatedSignInFailed =>
      'Akun berhasil dibuat, tetapi masuk otomatis gagal. Silakan masuk.';

  @override
  String get authEmailAlreadyRegistered => 'Email ini sudah terdaftar.';

  @override
  String get authValidationRequired => 'Wajib diisi.';

  @override
  String get authValidationEmail => 'Format email tidak valid.';

  @override
  String get authValidationEmailTooLong => 'Email maksimal 150 karakter.';

  @override
  String get authValidationFullName =>
      'Nama lengkap harus 2 sampai 100 karakter.';

  @override
  String get authValidationPassword => 'Kata sandi harus 8 sampai 72 karakter.';

  @override
  String get homeTitle => 'Beranda';

  @override
  String homeGreeting(String name) {
    return 'Halo, $name';
  }

  @override
  String homeTimezone(String timezone) {
    return 'Zona waktu: $timezone';
  }

  @override
  String get homeLogout => 'Keluar';

  @override
  String get homeMedications => 'Obat saya';

  @override
  String get profileTitle => 'Profil';

  @override
  String get profileEmailHint => 'Email tidak dapat diubah.';

  @override
  String get profileTimezoneLabel => 'Zona waktu';

  @override
  String get profileTimezoneChangeNote =>
      'Mengganti zona waktu akan menghitung ulang semua jadwal mendatang agar tetap pada jam setempat yang sama.';

  @override
  String get profileTimezoneRejected =>
      'Zona waktu ini tidak diterima server. Pilih zona lain.';

  @override
  String profileCurrentTime(String time) {
    return 'Waktu sekarang: $time';
  }

  @override
  String get profileSave => 'Simpan perubahan';

  @override
  String get profileSaved => 'Profil diperbarui.';

  @override
  String get profileChangePassword => 'Ganti kata sandi';

  @override
  String get profileLogout => 'Keluar';

  @override
  String get profileLogoutAll => 'Keluar dari semua perangkat';

  @override
  String get profileLogoutAllTitle => 'Keluar dari semua perangkat?';

  @override
  String get profileLogoutAllBody =>
      'Semua perangkat, termasuk perangkat ini, akan dikeluarkan dan harus masuk lagi.';

  @override
  String get profileLogoutAllConfirm => 'Keluar semua';

  @override
  String get timezonePickerTitle => 'Pilih zona waktu';

  @override
  String get timezoneSearchHint =>
      'Cari zona waktu (mis. Makassar, WIB, +08:00)';

  @override
  String get timezoneNoResults => 'Zona waktu tidak ditemukan.';

  @override
  String timezoneMismatchMessage(String device, String profile) {
    return 'Zona waktu perangkat Anda ($device) berbeda dari profil ($profile). Perbarui profil agar jadwal mengikuti waktu setempat?';
  }

  @override
  String get timezoneMismatchUpdate => 'Perbarui';

  @override
  String get timezoneMismatchDismiss => 'Abaikan';

  @override
  String get passwordChangeTitle => 'Ganti kata sandi';

  @override
  String get passwordChangeNote =>
      'Setelah kata sandi diganti, semua perangkat lain akan dikeluarkan dari akun Anda.';

  @override
  String get passwordCurrentLabel => 'Kata sandi saat ini';

  @override
  String get passwordNewLabel => 'Kata sandi baru';

  @override
  String get passwordConfirmLabel => 'Ulangi kata sandi baru';

  @override
  String get passwordChangeButton => 'Ganti kata sandi';

  @override
  String get passwordChanged =>
      'Kata sandi diubah. Perangkat lain telah dikeluarkan.';

  @override
  String get passwordCurrentIncorrect => 'Kata sandi saat ini salah.';

  @override
  String get passwordNewRejected =>
      'Kata sandi baru tidak dapat diterima. Gunakan 8 sampai 72 karakter dan berbeda dari yang lama.';

  @override
  String get passwordMustDiffer =>
      'Kata sandi baru harus berbeda dari yang lama.';

  @override
  String get passwordConfirmMismatch => 'Kata sandi tidak sama.';

  @override
  String get medicationsTitle => 'Obat';

  @override
  String get medicationsFilterAll => 'Semua';

  @override
  String get medicationsFilterActive => 'Aktif';

  @override
  String get medicationsFilterPaused => 'Dijeda';

  @override
  String get medicationsEmptyAll =>
      'Belum ada obat. Ketuk \"Tambah obat\" untuk memulai.';

  @override
  String get medicationsEmptyActive => 'Tidak ada obat yang aktif.';

  @override
  String get medicationsEmptyPaused => 'Tidak ada obat yang dijeda.';

  @override
  String get medicationsAdd => 'Tambah obat';

  @override
  String get medicationsLoadMoreFailed => 'Gagal memuat lebih banyak.';

  @override
  String get medicationPausedBadge => 'Dijeda';

  @override
  String get medicationActiveBadge => 'Aktif';

  @override
  String get medicationDetailTitle => 'Detail obat';

  @override
  String medicationCreatedAt(String date) {
    return 'Ditambahkan $date';
  }

  @override
  String get medicationEdit => 'Ubah';

  @override
  String get medicationPause => 'Jeda obat';

  @override
  String get medicationResume => 'Lanjutkan obat';

  @override
  String get medicationPauseNote =>
      'Menjeda membatalkan pengingat mendatang. Melanjutkan menghidupkannya kembali.';

  @override
  String get medicationPaused => 'Obat dijeda.';

  @override
  String get medicationResumed => 'Obat dilanjutkan.';

  @override
  String get medicationDelete => 'Hapus obat';

  @override
  String get medicationDeleteTitle => 'Hapus obat ini?';

  @override
  String get medicationDeleteBody =>
      'Obat dan semua jadwalnya akan dihapus, dan pengingat mendatang dibatalkan. Riwayat konsumsi tetap tersimpan.';

  @override
  String get medicationDeleteConfirm => 'Hapus';

  @override
  String get medicationDeleted => 'Obat dihapus.';

  @override
  String get medicationDosageLabel => 'Dosis';

  @override
  String get medicationFormLabel => 'Bentuk obat';

  @override
  String get medicationInstructionsLabel => 'Petunjuk penggunaan';

  @override
  String get medicationNotesLabel => 'Catatan';

  @override
  String get medicationFormCreateTitle => 'Tambah obat';

  @override
  String get medicationFormEditTitle => 'Ubah obat';

  @override
  String get medicationNameLabel => 'Nama obat';

  @override
  String get medicationDosageFieldLabel => 'Dosis (mis. 500 mg)';

  @override
  String get medicationImageUrlLabel => 'URL gambar (opsional)';

  @override
  String get medicationFormCreate => 'Tambah';

  @override
  String get medicationFormSave => 'Simpan perubahan';

  @override
  String get medicationCreated => 'Obat ditambahkan.';

  @override
  String get medicationUpdated => 'Obat diperbarui.';

  @override
  String get medicationNameInvalid =>
      'Nama obat wajib diisi, maksimal 150 karakter.';

  @override
  String get medicationDosageTooLong => 'Dosis maksimal 100 karakter.';

  @override
  String get medicationTextTooLong => 'Maksimal 5000 karakter.';

  @override
  String get medicationImageUrlInvalid =>
      'URL gambar harus diawali http:// atau https:// dan maksimal 500 karakter.';

  @override
  String get medicationFormInvalid => 'Bentuk obat tidak dikenal.';

  @override
  String get dosageFormTablet => 'Tablet';

  @override
  String get dosageFormCapsule => 'Kapsul';

  @override
  String get dosageFormSyrup => 'Sirup';

  @override
  String get dosageFormDrops => 'Tetes';

  @override
  String get dosageFormOther => 'Lainnya';

  @override
  String get doseUnitTablet => 'tablet';

  @override
  String get doseUnitCapsule => 'kapsul';

  @override
  String get doseUnitMl => 'mL';

  @override
  String get doseUnitDrop => 'tetes';

  @override
  String get doseUnitOther => 'satuan';

  @override
  String get logStatusPending => 'Belum diminum';

  @override
  String get logStatusTaken => 'Diminum';

  @override
  String get logStatusSkipped => 'Dilewati';

  @override
  String get logStatusMissed => 'Terlewat';

  @override
  String get logStatusCancelled => 'Dibatalkan';

  @override
  String get todayDosesTitle => 'Dosis hari ini';

  @override
  String get todayDosesEmpty => 'Belum ada dosis untuk hari ini.';

  @override
  String get todayDosesFailed => 'Gagal memuat dosis hari ini.';

  @override
  String get schedulesTitle => 'Jadwal';

  @override
  String get schedulesEmpty => 'Belum ada jadwal untuk obat ini.';

  @override
  String get scheduleAdd => 'Tambah jadwal';

  @override
  String get scheduleMedicationPausedNote =>
      'Obat sedang dijeda. Lanjutkan obat untuk menambah jadwal baru.';

  @override
  String get schedulePausedBadge => 'Dijeda';

  @override
  String get scheduleFrequencyDailyText => 'Setiap hari';

  @override
  String get scheduleFrequencyWeeklyText => 'Mingguan';

  @override
  String scheduleFrequencyIntervalText(int days) {
    return 'Setiap $days hari';
  }

  @override
  String scheduleStartsOn(String date) {
    return 'Mulai $date';
  }

  @override
  String scheduleEndsOn(String date) {
    return 'sampai $date';
  }

  @override
  String get scheduleFormCreateTitle => 'Tambah jadwal';

  @override
  String get scheduleFormEditTitle => 'Ubah jadwal';

  @override
  String get scheduleFrequencyLabel => 'Frekuensi';

  @override
  String get scheduleFrequencyDaily => 'Harian';

  @override
  String get scheduleFrequencyWeekly => 'Mingguan';

  @override
  String get scheduleFrequencyInterval => 'Tiap beberapa hari';

  @override
  String get scheduleIntervalLabel => 'Setiap berapa hari';

  @override
  String get scheduleDoseLabel => 'Jumlah dosis';

  @override
  String get scheduleDoseUnitLabel => 'Satuan';

  @override
  String get scheduleStartDate => 'Tanggal mulai';

  @override
  String get scheduleStartDateLocked => 'Tanggal mulai tidak dapat diubah.';

  @override
  String get scheduleEndDate => 'Tanggal selesai (opsional)';

  @override
  String get scheduleNoEndDate => 'Tanpa tanggal selesai';

  @override
  String get scheduleClearEndDate => 'Hapus tanggal selesai';

  @override
  String get scheduleTimesLabel => 'Jam minum';

  @override
  String get scheduleAddTime => 'Tambah jam';

  @override
  String get scheduleRemoveTime => 'Hapus jam';

  @override
  String get scheduleSave => 'Simpan perubahan';

  @override
  String get scheduleCreateButton => 'Simpan jadwal';

  @override
  String get scheduleCreated => 'Jadwal ditambahkan.';

  @override
  String get scheduleUpdated => 'Jadwal diperbarui.';

  @override
  String get schedulePause => 'Jeda jadwal';

  @override
  String get scheduleResume => 'Lanjutkan jadwal';

  @override
  String get schedulePaused => 'Jadwal dijeda.';

  @override
  String get scheduleResumed => 'Jadwal dilanjutkan.';

  @override
  String get scheduleDelete => 'Hapus jadwal';

  @override
  String get scheduleDeleteTitle => 'Hapus jadwal ini?';

  @override
  String get scheduleDeleteBody =>
      'Pengingat mendatang dari jadwal ini akan dibatalkan. Riwayat konsumsi tetap tersimpan.';

  @override
  String get scheduleDeleteConfirm => 'Hapus';

  @override
  String get scheduleDeleted => 'Jadwal dihapus.';

  @override
  String get scheduleDoseInvalid =>
      'Jumlah dosis harus lebih dari 0, maksimal 2 angka desimal, dan tidak lebih dari 999999,99.';

  @override
  String get scheduleIntervalInvalid =>
      'Isi dengan angka bulat, minimal 1 hari.';

  @override
  String get scheduleEndBeforeStart =>
      'Tanggal selesai tidak boleh sebelum tanggal mulai.';

  @override
  String get scheduleStartDateInvalid => 'Tanggal mulai tidak valid.';

  @override
  String get scheduleDoseUnitInvalid => 'Satuan dosis tidak dikenal.';

  @override
  String get scheduleFrequencyInvalid => 'Frekuensi tidak valid.';

  @override
  String get scheduleMedicationPaused =>
      'Obat sedang dijeda. Lanjutkan obat sebelum menambah jadwal.';

  @override
  String get scheduleTimesEmpty => 'Tambahkan minimal satu jam.';

  @override
  String get scheduleTimesTooMany => 'Maksimal 50 jam per jadwal.';

  @override
  String get scheduleTimesInvalid =>
      'Daftar jam tidak valid: minimal satu jam, maksimal 50, dan tidak boleh ada yang sama.';

  @override
  String get scheduleTimeDuplicate => 'Sama dengan entri jam lain.';

  @override
  String get scheduleDayRequired => 'Pilih minimal satu hari.';

  @override
  String get scheduleTimeInvalid => 'Jam tidak valid.';

  @override
  String get scheduleDayInvalid => 'Hari tidak valid.';

  @override
  String get summaryTitle => 'Ringkasan hari ini';

  @override
  String summaryProgress(int taken, int scheduled) {
    return '$taken dari $scheduled dosis sudah diminum';
  }

  @override
  String get summaryTaken => 'Diminum';

  @override
  String get summarySkipped => 'Dilewati';

  @override
  String get summaryPending => 'Belum';

  @override
  String get summaryMissed => 'Terlewat';

  @override
  String get summaryWeeklyAdherence => 'Kepatuhan 7 hari';

  @override
  String get summaryActiveMedications => 'Obat aktif';

  @override
  String get summaryNoValue => '-';

  @override
  String get doseActionTaken => 'Diminum';

  @override
  String get doseActionTakenLate => 'Diminum terlambat';

  @override
  String get doseActionSkip => 'Lewati';

  @override
  String get doseActionUndo => 'Batalkan';

  @override
  String get logStatusRejected => 'Status dosis tidak dapat diubah.';

  @override
  String get logStatusRejectedMissed =>
      'Dosis ini sudah melewati batas waktu, sehingga tidak bisa dikembalikan ke belum diminum.';

  @override
  String get logStatusRejectedCancelled =>
      'Dosis ini sudah dibatalkan dan tidak bisa diubah.';

  @override
  String get homeHistory => 'Riwayat dosis';

  @override
  String get homeAdherence => 'Kepatuhan';

  @override
  String get historyTitle => 'Riwayat';

  @override
  String historyTotal(int count) {
    return '$count dosis';
  }

  @override
  String get historyEmpty => 'Tidak ada dosis pada filter ini.';

  @override
  String get historyRangeLast30 => '30 hari terakhir';

  @override
  String get historyRangeLast7 => '7 hari terakhir';

  @override
  String get historyRangeToday => 'Hari ini';

  @override
  String get historyRangeUpcoming => 'Mendatang (2 hari)';

  @override
  String get historyRangeCustom => 'Pilih tanggal…';

  @override
  String historyRangeText(String from, String to) {
    return '$from – $to';
  }

  @override
  String get historyRangeTooLong => 'Rentang tanggal maksimal 366 hari.';

  @override
  String get historyRangeInvalid =>
      'Rentang tanggal tidak diterima. Pilih rentang lain.';

  @override
  String get historyStatusAll => 'Semua status';

  @override
  String get historyMedicationAll => 'Semua obat';

  @override
  String historyMedicationLabel(String name) {
    return 'Obat: $name';
  }

  @override
  String get historyMedicationPick => 'Pilih obat';

  @override
  String get historyMedicationUnknown => 'terpilih';

  @override
  String get logDetailTitle => 'Detail dosis';

  @override
  String logScheduledAt(String time) {
    return 'Dijadwalkan: $time';
  }

  @override
  String logActionAt(String time) {
    return 'Dicatat: $time';
  }

  @override
  String get logNotesLabel => 'Catatan';

  @override
  String get logNotesSave => 'Simpan catatan';

  @override
  String get logNotesSaved => 'Catatan disimpan.';

  @override
  String get logNotesLockedMissed =>
      'Tandai dosis ini (diminum terlambat atau dilewati) untuk menambah atau mengubah catatan.';

  @override
  String get logCancelledNote =>
      'Dosis ini dibatalkan karena jadwal atau obat berubah, sehingga tidak bisa diubah.';

  @override
  String get logStatusUpdated => 'Status diperbarui.';

  @override
  String get adherenceTitle => 'Kepatuhan';

  @override
  String get adherenceHeadline => 'Kepatuhan';

  @override
  String get adherenceFormula =>
      'Kepatuhan = diminum ÷ (diminum + dilewati + terlewat). Dosis yang belum diminum dan yang dibatalkan tidak dihitung.';

  @override
  String get adherenceTotal => 'Total dijadwalkan';

  @override
  String get adherenceNoData =>
      'Belum ada dosis yang dihitung pada rentang ini.';

  @override
  String get adherenceDistribution => 'Sebaran status';

  @override
  String get adherenceTrend => 'Kepatuhan per periode';

  @override
  String adherenceTrendBucket(int days) {
    return 'Setiap batang = $days hari (angka di atas batang dalam persen)';
  }

  @override
  String get adherenceTrendFailed => 'Gagal memuat grafik per periode.';

  @override
  String get profileNotifications => 'Notifikasi';

  @override
  String get notificationSettingsTitle => 'Pengaturan notifikasi';

  @override
  String get notificationHistoryTitle => 'Riwayat notifikasi';

  @override
  String get notificationHistoryEmpty => 'Belum ada notifikasi.';

  @override
  String get prefEnabled => 'Notifikasi pengingat';

  @override
  String get prefEnabledSubtitle =>
      'Terima pengingat saat waktunya minum obat.';

  @override
  String get prefSound => 'Suara';

  @override
  String get prefSoundNote =>
      'Berlaku untuk notifikasi saat aplikasi terbuka. Di Android 8 ke atas, suara notifikasi saat aplikasi tertutup mengikuti pengaturan sistem.';

  @override
  String get prefReminderBefore => 'Pengingat lebih awal';

  @override
  String get prefReminderOnTime => 'Tepat waktu saja';

  @override
  String prefReminderMinutes(int minutes) {
    return '$minutes menit sebelumnya';
  }

  @override
  String get prefReminderCustom => 'Menit sebelumnya (0 sampai 1440)';

  @override
  String get prefReminderApply => 'Terapkan';

  @override
  String get prefReminderInvalid => 'Isi dengan angka bulat 0 sampai 1440.';

  @override
  String get permissionTitle => 'Izin notifikasi';

  @override
  String get permissionGranted => 'Izin notifikasi sudah diberikan.';

  @override
  String get permissionNotDetermined => 'Izin notifikasi belum diberikan.';

  @override
  String get permissionDenied =>
      'Izin notifikasi ditolak. Aktifkan lewat Pengaturan > Aplikasi > Interval > Notifikasi.';

  @override
  String get permissionUnavailable =>
      'Notifikasi tidak tersedia di build ini (Firebase belum dikonfigurasi).';

  @override
  String get permissionEnable => 'Aktifkan notifikasi';

  @override
  String get homePermissionTitle => 'Aktifkan notifikasi';

  @override
  String get homePermissionBody =>
      'Izinkan notifikasi agar Anda diingatkan tepat waktu saat waktunya minum obat.';

  @override
  String get notificationTypeReminder => 'Waktunya minum obat';

  @override
  String get notificationTypePre => 'Sebentar lagi waktunya minum obat';

  @override
  String get notificationTypeMissed => 'Dosis terlewat';

  @override
  String get notificationTypeUnknown => 'Notifikasi';

  @override
  String get deliveryQueued => 'Antre';

  @override
  String get deliverySent => 'Terkirim';

  @override
  String get deliveryFailed => 'Gagal';

  @override
  String get commonClose => 'Tutup';

  @override
  String get offlineBanner =>
      'Tidak dapat terhubung ke server. Data yang tampil mungkin belum terbaru.';

  @override
  String todayStaleNotice(String time) {
    return 'Menampilkan data tersimpan (terakhir diperbarui $time).';
  }

  @override
  String get summaryNoDoses => 'Belum ada dosis dijadwalkan hari ini.';
}
