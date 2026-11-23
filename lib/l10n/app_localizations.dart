import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('id')];

  /// No description provided for @appName.
  ///
  /// In id, this message translates to:
  /// **'Interval'**
  String get appName;

  /// No description provided for @envFlavorLabel.
  ///
  /// In id, this message translates to:
  /// **'Flavor: {flavor}'**
  String envFlavorLabel(String flavor);

  /// No description provided for @envBaseUrlLabel.
  ///
  /// In id, this message translates to:
  /// **'Alamat server: {url}'**
  String envBaseUrlLabel(String url);

  /// No description provided for @commonLoading.
  ///
  /// In id, this message translates to:
  /// **'Memuat…'**
  String get commonLoading;

  /// No description provided for @commonRetry.
  ///
  /// In id, this message translates to:
  /// **'Coba lagi'**
  String get commonRetry;

  /// No description provided for @commonCancel.
  ///
  /// In id, this message translates to:
  /// **'Batal'**
  String get commonCancel;

  /// No description provided for @failureValidation.
  ///
  /// In id, this message translates to:
  /// **'Data yang Anda isi belum valid. Periksa kembali isian Anda.'**
  String get failureValidation;

  /// No description provided for @failureBadRequest.
  ///
  /// In id, this message translates to:
  /// **'Permintaan tidak dapat diproses. Coba lagi nanti.'**
  String get failureBadRequest;

  /// No description provided for @failureUnauthorized.
  ///
  /// In id, this message translates to:
  /// **'Sesi Anda telah berakhir. Silakan masuk kembali.'**
  String get failureUnauthorized;

  /// No description provided for @failureForbidden.
  ///
  /// In id, this message translates to:
  /// **'Anda tidak memiliki akses untuk tindakan ini.'**
  String get failureForbidden;

  /// No description provided for @failureNotFound.
  ///
  /// In id, this message translates to:
  /// **'Data tidak ditemukan.'**
  String get failureNotFound;

  /// No description provided for @failureConflict.
  ///
  /// In id, this message translates to:
  /// **'Data bertabrakan dengan data yang sudah ada.'**
  String get failureConflict;

  /// No description provided for @failureRateLimited.
  ///
  /// In id, this message translates to:
  /// **'Terlalu banyak percobaan. Coba lagi dalam {seconds} detik.'**
  String failureRateLimited(int seconds);

  /// No description provided for @failureRateLimitedUnknownWait.
  ///
  /// In id, this message translates to:
  /// **'Terlalu banyak percobaan. Coba lagi beberapa saat lagi.'**
  String get failureRateLimitedUnknownWait;

  /// No description provided for @failureNetwork.
  ///
  /// In id, this message translates to:
  /// **'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.'**
  String get failureNetwork;

  /// No description provided for @failureServer.
  ///
  /// In id, this message translates to:
  /// **'Terjadi gangguan di server. Coba lagi nanti.'**
  String get failureServer;

  /// No description provided for @failureUnknown.
  ///
  /// In id, this message translates to:
  /// **'Terjadi kesalahan yang tidak terduga. Coba lagi.'**
  String get failureUnknown;

  /// No description provided for @authLoginTitle.
  ///
  /// In id, this message translates to:
  /// **'Masuk'**
  String get authLoginTitle;

  /// No description provided for @authRegisterTitle.
  ///
  /// In id, this message translates to:
  /// **'Daftar'**
  String get authRegisterTitle;

  /// No description provided for @authEmailLabel.
  ///
  /// In id, this message translates to:
  /// **'Email'**
  String get authEmailLabel;

  /// No description provided for @authPasswordLabel.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi'**
  String get authPasswordLabel;

  /// No description provided for @authFullNameLabel.
  ///
  /// In id, this message translates to:
  /// **'Nama lengkap'**
  String get authFullNameLabel;

  /// No description provided for @authLoginButton.
  ///
  /// In id, this message translates to:
  /// **'Masuk'**
  String get authLoginButton;

  /// No description provided for @authRegisterButton.
  ///
  /// In id, this message translates to:
  /// **'Daftar'**
  String get authRegisterButton;

  /// No description provided for @authShowPassword.
  ///
  /// In id, this message translates to:
  /// **'Tampilkan kata sandi'**
  String get authShowPassword;

  /// No description provided for @authHidePassword.
  ///
  /// In id, this message translates to:
  /// **'Sembunyikan kata sandi'**
  String get authHidePassword;

  /// No description provided for @authGoToRegister.
  ///
  /// In id, this message translates to:
  /// **'Belum punya akun? Daftar'**
  String get authGoToRegister;

  /// No description provided for @authGoToLogin.
  ///
  /// In id, this message translates to:
  /// **'Sudah punya akun? Masuk'**
  String get authGoToLogin;

  /// No description provided for @authSessionExpired.
  ///
  /// In id, this message translates to:
  /// **'Sesi Anda telah berakhir. Silakan masuk kembali.'**
  String get authSessionExpired;

  /// No description provided for @authLoginInvalidCredentials.
  ///
  /// In id, this message translates to:
  /// **'Email atau kata sandi salah.'**
  String get authLoginInvalidCredentials;

  /// No description provided for @authLoginDeactivated.
  ///
  /// In id, this message translates to:
  /// **'Akun Anda sudah dinonaktifkan.'**
  String get authLoginDeactivated;

  /// No description provided for @authRegisterCreatedSignInFailed.
  ///
  /// In id, this message translates to:
  /// **'Akun berhasil dibuat, tetapi masuk otomatis gagal. Silakan masuk.'**
  String get authRegisterCreatedSignInFailed;

  /// No description provided for @authEmailAlreadyRegistered.
  ///
  /// In id, this message translates to:
  /// **'Email ini sudah terdaftar.'**
  String get authEmailAlreadyRegistered;

  /// No description provided for @authValidationRequired.
  ///
  /// In id, this message translates to:
  /// **'Wajib diisi.'**
  String get authValidationRequired;

  /// No description provided for @authValidationEmail.
  ///
  /// In id, this message translates to:
  /// **'Format email tidak valid.'**
  String get authValidationEmail;

  /// No description provided for @authValidationEmailTooLong.
  ///
  /// In id, this message translates to:
  /// **'Email maksimal 150 karakter.'**
  String get authValidationEmailTooLong;

  /// No description provided for @authValidationFullName.
  ///
  /// In id, this message translates to:
  /// **'Nama lengkap harus 2 sampai 100 karakter.'**
  String get authValidationFullName;

  /// No description provided for @authValidationPassword.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi harus 8 sampai 72 karakter.'**
  String get authValidationPassword;

  /// No description provided for @homeTitle.
  ///
  /// In id, this message translates to:
  /// **'Beranda'**
  String get homeTitle;

  /// No description provided for @homeGreeting.
  ///
  /// In id, this message translates to:
  /// **'Halo, {name}'**
  String homeGreeting(String name);

  /// No description provided for @homeTimezone.
  ///
  /// In id, this message translates to:
  /// **'Zona waktu: {timezone}'**
  String homeTimezone(String timezone);

  /// No description provided for @homeLogout.
  ///
  /// In id, this message translates to:
  /// **'Keluar'**
  String get homeLogout;

  /// No description provided for @homeMedications.
  ///
  /// In id, this message translates to:
  /// **'Obat saya'**
  String get homeMedications;

  /// No description provided for @profileTitle.
  ///
  /// In id, this message translates to:
  /// **'Profil'**
  String get profileTitle;

  /// No description provided for @profileEmailHint.
  ///
  /// In id, this message translates to:
  /// **'Email tidak dapat diubah.'**
  String get profileEmailHint;

  /// No description provided for @profileTimezoneLabel.
  ///
  /// In id, this message translates to:
  /// **'Zona waktu'**
  String get profileTimezoneLabel;

  /// No description provided for @profileTimezoneChangeNote.
  ///
  /// In id, this message translates to:
  /// **'Mengganti zona waktu akan menghitung ulang semua jadwal mendatang agar tetap pada jam setempat yang sama.'**
  String get profileTimezoneChangeNote;

  /// No description provided for @profileTimezoneRejected.
  ///
  /// In id, this message translates to:
  /// **'Zona waktu ini tidak diterima server. Pilih zona lain.'**
  String get profileTimezoneRejected;

  /// No description provided for @profileCurrentTime.
  ///
  /// In id, this message translates to:
  /// **'Waktu sekarang: {time}'**
  String profileCurrentTime(String time);

  /// No description provided for @profileSave.
  ///
  /// In id, this message translates to:
  /// **'Simpan perubahan'**
  String get profileSave;

  /// No description provided for @profileSaved.
  ///
  /// In id, this message translates to:
  /// **'Profil diperbarui.'**
  String get profileSaved;

  /// No description provided for @profileChangePassword.
  ///
  /// In id, this message translates to:
  /// **'Ganti kata sandi'**
  String get profileChangePassword;

  /// No description provided for @profileLogout.
  ///
  /// In id, this message translates to:
  /// **'Keluar'**
  String get profileLogout;

  /// No description provided for @profileLogoutAll.
  ///
  /// In id, this message translates to:
  /// **'Keluar dari semua perangkat'**
  String get profileLogoutAll;

  /// No description provided for @profileLogoutAllTitle.
  ///
  /// In id, this message translates to:
  /// **'Keluar dari semua perangkat?'**
  String get profileLogoutAllTitle;

  /// No description provided for @profileLogoutAllBody.
  ///
  /// In id, this message translates to:
  /// **'Semua perangkat, termasuk perangkat ini, akan dikeluarkan dan harus masuk lagi.'**
  String get profileLogoutAllBody;

  /// No description provided for @profileLogoutAllConfirm.
  ///
  /// In id, this message translates to:
  /// **'Keluar semua'**
  String get profileLogoutAllConfirm;

  /// No description provided for @timezonePickerTitle.
  ///
  /// In id, this message translates to:
  /// **'Pilih zona waktu'**
  String get timezonePickerTitle;

  /// No description provided for @timezoneSearchHint.
  ///
  /// In id, this message translates to:
  /// **'Cari zona waktu (mis. Makassar, WIB, +08:00)'**
  String get timezoneSearchHint;

  /// No description provided for @timezoneNoResults.
  ///
  /// In id, this message translates to:
  /// **'Zona waktu tidak ditemukan.'**
  String get timezoneNoResults;

  /// No description provided for @timezoneMismatchMessage.
  ///
  /// In id, this message translates to:
  /// **'Zona waktu perangkat Anda ({device}) berbeda dari profil ({profile}). Perbarui profil agar jadwal mengikuti waktu setempat?'**
  String timezoneMismatchMessage(String device, String profile);

  /// No description provided for @timezoneMismatchUpdate.
  ///
  /// In id, this message translates to:
  /// **'Perbarui'**
  String get timezoneMismatchUpdate;

  /// No description provided for @timezoneMismatchDismiss.
  ///
  /// In id, this message translates to:
  /// **'Abaikan'**
  String get timezoneMismatchDismiss;

  /// No description provided for @passwordChangeTitle.
  ///
  /// In id, this message translates to:
  /// **'Ganti kata sandi'**
  String get passwordChangeTitle;

  /// No description provided for @passwordChangeNote.
  ///
  /// In id, this message translates to:
  /// **'Setelah kata sandi diganti, semua perangkat lain akan dikeluarkan dari akun Anda.'**
  String get passwordChangeNote;

  /// No description provided for @passwordCurrentLabel.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi saat ini'**
  String get passwordCurrentLabel;

  /// No description provided for @passwordNewLabel.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi baru'**
  String get passwordNewLabel;

  /// No description provided for @passwordConfirmLabel.
  ///
  /// In id, this message translates to:
  /// **'Ulangi kata sandi baru'**
  String get passwordConfirmLabel;

  /// No description provided for @passwordChangeButton.
  ///
  /// In id, this message translates to:
  /// **'Ganti kata sandi'**
  String get passwordChangeButton;

  /// No description provided for @passwordChanged.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi diubah. Perangkat lain telah dikeluarkan.'**
  String get passwordChanged;

  /// No description provided for @passwordCurrentIncorrect.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi saat ini salah.'**
  String get passwordCurrentIncorrect;

  /// No description provided for @passwordNewRejected.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi baru tidak dapat diterima. Gunakan 8 sampai 72 karakter dan berbeda dari yang lama.'**
  String get passwordNewRejected;

  /// No description provided for @passwordMustDiffer.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi baru harus berbeda dari yang lama.'**
  String get passwordMustDiffer;

  /// No description provided for @passwordConfirmMismatch.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi tidak sama.'**
  String get passwordConfirmMismatch;

  /// No description provided for @medicationsTitle.
  ///
  /// In id, this message translates to:
  /// **'Obat'**
  String get medicationsTitle;

  /// No description provided for @medicationsFilterAll.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get medicationsFilterAll;

  /// No description provided for @medicationsFilterActive.
  ///
  /// In id, this message translates to:
  /// **'Aktif'**
  String get medicationsFilterActive;

  /// No description provided for @medicationsFilterPaused.
  ///
  /// In id, this message translates to:
  /// **'Dijeda'**
  String get medicationsFilterPaused;

  /// No description provided for @medicationsEmptyAll.
  ///
  /// In id, this message translates to:
  /// **'Belum ada obat. Ketuk \"Tambah obat\" untuk memulai.'**
  String get medicationsEmptyAll;

  /// No description provided for @medicationsEmptyActive.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada obat yang aktif.'**
  String get medicationsEmptyActive;

  /// No description provided for @medicationsEmptyPaused.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada obat yang dijeda.'**
  String get medicationsEmptyPaused;

  /// No description provided for @medicationsAdd.
  ///
  /// In id, this message translates to:
  /// **'Tambah obat'**
  String get medicationsAdd;

  /// No description provided for @medicationsLoadMoreFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal memuat lebih banyak.'**
  String get medicationsLoadMoreFailed;

  /// No description provided for @medicationPausedBadge.
  ///
  /// In id, this message translates to:
  /// **'Dijeda'**
  String get medicationPausedBadge;

  /// No description provided for @medicationActiveBadge.
  ///
  /// In id, this message translates to:
  /// **'Aktif'**
  String get medicationActiveBadge;

  /// No description provided for @medicationDetailTitle.
  ///
  /// In id, this message translates to:
  /// **'Detail obat'**
  String get medicationDetailTitle;

  /// No description provided for @medicationCreatedAt.
  ///
  /// In id, this message translates to:
  /// **'Ditambahkan {date}'**
  String medicationCreatedAt(String date);

  /// No description provided for @medicationEdit.
  ///
  /// In id, this message translates to:
  /// **'Ubah'**
  String get medicationEdit;

  /// No description provided for @medicationPause.
  ///
  /// In id, this message translates to:
  /// **'Jeda obat'**
  String get medicationPause;

  /// No description provided for @medicationResume.
  ///
  /// In id, this message translates to:
  /// **'Lanjutkan obat'**
  String get medicationResume;

  /// No description provided for @medicationPauseNote.
  ///
  /// In id, this message translates to:
  /// **'Menjeda membatalkan pengingat mendatang. Melanjutkan menghidupkannya kembali.'**
  String get medicationPauseNote;

  /// No description provided for @medicationPaused.
  ///
  /// In id, this message translates to:
  /// **'Obat dijeda.'**
  String get medicationPaused;

  /// No description provided for @medicationResumed.
  ///
  /// In id, this message translates to:
  /// **'Obat dilanjutkan.'**
  String get medicationResumed;

  /// No description provided for @medicationDelete.
  ///
  /// In id, this message translates to:
  /// **'Hapus obat'**
  String get medicationDelete;

  /// No description provided for @medicationDeleteTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus obat ini?'**
  String get medicationDeleteTitle;

  /// No description provided for @medicationDeleteBody.
  ///
  /// In id, this message translates to:
  /// **'Obat dan semua jadwalnya akan dihapus, dan pengingat mendatang dibatalkan. Riwayat konsumsi tetap tersimpan.'**
  String get medicationDeleteBody;

  /// No description provided for @medicationDeleteConfirm.
  ///
  /// In id, this message translates to:
  /// **'Hapus'**
  String get medicationDeleteConfirm;

  /// No description provided for @medicationDeleted.
  ///
  /// In id, this message translates to:
  /// **'Obat dihapus.'**
  String get medicationDeleted;

  /// No description provided for @medicationDosageLabel.
  ///
  /// In id, this message translates to:
  /// **'Dosis'**
  String get medicationDosageLabel;

  /// No description provided for @medicationFormLabel.
  ///
  /// In id, this message translates to:
  /// **'Bentuk obat'**
  String get medicationFormLabel;

  /// No description provided for @medicationInstructionsLabel.
  ///
  /// In id, this message translates to:
  /// **'Petunjuk penggunaan'**
  String get medicationInstructionsLabel;

  /// No description provided for @medicationNotesLabel.
  ///
  /// In id, this message translates to:
  /// **'Catatan'**
  String get medicationNotesLabel;

  /// No description provided for @medicationFormCreateTitle.
  ///
  /// In id, this message translates to:
  /// **'Tambah obat'**
  String get medicationFormCreateTitle;

  /// No description provided for @medicationFormEditTitle.
  ///
  /// In id, this message translates to:
  /// **'Ubah obat'**
  String get medicationFormEditTitle;

  /// No description provided for @medicationNameLabel.
  ///
  /// In id, this message translates to:
  /// **'Nama obat'**
  String get medicationNameLabel;

  /// No description provided for @medicationDosageFieldLabel.
  ///
  /// In id, this message translates to:
  /// **'Dosis (mis. 500 mg)'**
  String get medicationDosageFieldLabel;

  /// No description provided for @medicationImageUrlLabel.
  ///
  /// In id, this message translates to:
  /// **'URL gambar (opsional)'**
  String get medicationImageUrlLabel;

  /// No description provided for @medicationFormCreate.
  ///
  /// In id, this message translates to:
  /// **'Tambah'**
  String get medicationFormCreate;

  /// No description provided for @medicationFormSave.
  ///
  /// In id, this message translates to:
  /// **'Simpan perubahan'**
  String get medicationFormSave;

  /// No description provided for @medicationCreated.
  ///
  /// In id, this message translates to:
  /// **'Obat ditambahkan.'**
  String get medicationCreated;

  /// No description provided for @medicationUpdated.
  ///
  /// In id, this message translates to:
  /// **'Obat diperbarui.'**
  String get medicationUpdated;

  /// No description provided for @medicationNameInvalid.
  ///
  /// In id, this message translates to:
  /// **'Nama obat wajib diisi, maksimal 150 karakter.'**
  String get medicationNameInvalid;

  /// No description provided for @medicationDosageTooLong.
  ///
  /// In id, this message translates to:
  /// **'Dosis maksimal 100 karakter.'**
  String get medicationDosageTooLong;

  /// No description provided for @medicationTextTooLong.
  ///
  /// In id, this message translates to:
  /// **'Maksimal 5000 karakter.'**
  String get medicationTextTooLong;

  /// No description provided for @medicationImageUrlInvalid.
  ///
  /// In id, this message translates to:
  /// **'URL gambar harus diawali http:// atau https:// dan maksimal 500 karakter.'**
  String get medicationImageUrlInvalid;

  /// No description provided for @medicationFormInvalid.
  ///
  /// In id, this message translates to:
  /// **'Bentuk obat tidak dikenal.'**
  String get medicationFormInvalid;

  /// No description provided for @dosageFormTablet.
  ///
  /// In id, this message translates to:
  /// **'Tablet'**
  String get dosageFormTablet;

  /// No description provided for @dosageFormCapsule.
  ///
  /// In id, this message translates to:
  /// **'Kapsul'**
  String get dosageFormCapsule;

  /// No description provided for @dosageFormSyrup.
  ///
  /// In id, this message translates to:
  /// **'Sirup'**
  String get dosageFormSyrup;

  /// No description provided for @dosageFormDrops.
  ///
  /// In id, this message translates to:
  /// **'Tetes'**
  String get dosageFormDrops;

  /// No description provided for @dosageFormOther.
  ///
  /// In id, this message translates to:
  /// **'Lainnya'**
  String get dosageFormOther;

  /// No description provided for @doseUnitTablet.
  ///
  /// In id, this message translates to:
  /// **'tablet'**
  String get doseUnitTablet;

  /// No description provided for @doseUnitCapsule.
  ///
  /// In id, this message translates to:
  /// **'kapsul'**
  String get doseUnitCapsule;

  /// No description provided for @doseUnitMl.
  ///
  /// In id, this message translates to:
  /// **'mL'**
  String get doseUnitMl;

  /// No description provided for @doseUnitDrop.
  ///
  /// In id, this message translates to:
  /// **'tetes'**
  String get doseUnitDrop;

  /// No description provided for @doseUnitOther.
  ///
  /// In id, this message translates to:
  /// **'satuan'**
  String get doseUnitOther;

  /// No description provided for @logStatusPending.
  ///
  /// In id, this message translates to:
  /// **'Belum diminum'**
  String get logStatusPending;

  /// No description provided for @logStatusTaken.
  ///
  /// In id, this message translates to:
  /// **'Diminum'**
  String get logStatusTaken;

  /// No description provided for @logStatusSkipped.
  ///
  /// In id, this message translates to:
  /// **'Dilewati'**
  String get logStatusSkipped;

  /// No description provided for @logStatusMissed.
  ///
  /// In id, this message translates to:
  /// **'Terlewat'**
  String get logStatusMissed;

  /// No description provided for @logStatusCancelled.
  ///
  /// In id, this message translates to:
  /// **'Dibatalkan'**
  String get logStatusCancelled;

  /// No description provided for @todayDosesTitle.
  ///
  /// In id, this message translates to:
  /// **'Dosis hari ini'**
  String get todayDosesTitle;

  /// No description provided for @todayDosesEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada dosis untuk hari ini.'**
  String get todayDosesEmpty;

  /// No description provided for @todayDosesFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal memuat dosis hari ini.'**
  String get todayDosesFailed;

  /// No description provided for @schedulesTitle.
  ///
  /// In id, this message translates to:
  /// **'Jadwal'**
  String get schedulesTitle;

  /// No description provided for @schedulesEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada jadwal untuk obat ini.'**
  String get schedulesEmpty;

  /// No description provided for @scheduleAdd.
  ///
  /// In id, this message translates to:
  /// **'Tambah jadwal'**
  String get scheduleAdd;

  /// No description provided for @scheduleMedicationPausedNote.
  ///
  /// In id, this message translates to:
  /// **'Obat sedang dijeda. Lanjutkan obat untuk menambah jadwal baru.'**
  String get scheduleMedicationPausedNote;

  /// No description provided for @schedulePausedBadge.
  ///
  /// In id, this message translates to:
  /// **'Dijeda'**
  String get schedulePausedBadge;

  /// No description provided for @scheduleFrequencyDailyText.
  ///
  /// In id, this message translates to:
  /// **'Setiap hari'**
  String get scheduleFrequencyDailyText;

  /// No description provided for @scheduleFrequencyWeeklyText.
  ///
  /// In id, this message translates to:
  /// **'Mingguan'**
  String get scheduleFrequencyWeeklyText;

  /// No description provided for @scheduleFrequencyIntervalText.
  ///
  /// In id, this message translates to:
  /// **'Setiap {days} hari'**
  String scheduleFrequencyIntervalText(int days);

  /// No description provided for @scheduleStartsOn.
  ///
  /// In id, this message translates to:
  /// **'Mulai {date}'**
  String scheduleStartsOn(String date);

  /// No description provided for @scheduleEndsOn.
  ///
  /// In id, this message translates to:
  /// **'sampai {date}'**
  String scheduleEndsOn(String date);

  /// No description provided for @scheduleFormCreateTitle.
  ///
  /// In id, this message translates to:
  /// **'Tambah jadwal'**
  String get scheduleFormCreateTitle;

  /// No description provided for @scheduleFormEditTitle.
  ///
  /// In id, this message translates to:
  /// **'Ubah jadwal'**
  String get scheduleFormEditTitle;

  /// No description provided for @scheduleFrequencyLabel.
  ///
  /// In id, this message translates to:
  /// **'Frekuensi'**
  String get scheduleFrequencyLabel;

  /// No description provided for @scheduleFrequencyDaily.
  ///
  /// In id, this message translates to:
  /// **'Harian'**
  String get scheduleFrequencyDaily;

  /// No description provided for @scheduleFrequencyWeekly.
  ///
  /// In id, this message translates to:
  /// **'Mingguan'**
  String get scheduleFrequencyWeekly;

  /// No description provided for @scheduleFrequencyInterval.
  ///
  /// In id, this message translates to:
  /// **'Tiap beberapa hari'**
  String get scheduleFrequencyInterval;

  /// No description provided for @scheduleIntervalLabel.
  ///
  /// In id, this message translates to:
  /// **'Setiap berapa hari'**
  String get scheduleIntervalLabel;

  /// No description provided for @scheduleDoseLabel.
  ///
  /// In id, this message translates to:
  /// **'Jumlah dosis'**
  String get scheduleDoseLabel;

  /// No description provided for @scheduleDoseUnitLabel.
  ///
  /// In id, this message translates to:
  /// **'Satuan'**
  String get scheduleDoseUnitLabel;

  /// No description provided for @scheduleStartDate.
  ///
  /// In id, this message translates to:
  /// **'Tanggal mulai'**
  String get scheduleStartDate;

  /// No description provided for @scheduleStartDateLocked.
  ///
  /// In id, this message translates to:
  /// **'Tanggal mulai tidak dapat diubah.'**
  String get scheduleStartDateLocked;

  /// No description provided for @scheduleEndDate.
  ///
  /// In id, this message translates to:
  /// **'Tanggal selesai (opsional)'**
  String get scheduleEndDate;

  /// No description provided for @scheduleNoEndDate.
  ///
  /// In id, this message translates to:
  /// **'Tanpa tanggal selesai'**
  String get scheduleNoEndDate;

  /// No description provided for @scheduleClearEndDate.
  ///
  /// In id, this message translates to:
  /// **'Hapus tanggal selesai'**
  String get scheduleClearEndDate;

  /// No description provided for @scheduleTimesLabel.
  ///
  /// In id, this message translates to:
  /// **'Jam minum'**
  String get scheduleTimesLabel;

  /// No description provided for @scheduleAddTime.
  ///
  /// In id, this message translates to:
  /// **'Tambah jam'**
  String get scheduleAddTime;

  /// No description provided for @scheduleRemoveTime.
  ///
  /// In id, this message translates to:
  /// **'Hapus jam'**
  String get scheduleRemoveTime;

  /// No description provided for @scheduleSave.
  ///
  /// In id, this message translates to:
  /// **'Simpan perubahan'**
  String get scheduleSave;

  /// No description provided for @scheduleCreateButton.
  ///
  /// In id, this message translates to:
  /// **'Simpan jadwal'**
  String get scheduleCreateButton;

  /// No description provided for @scheduleCreated.
  ///
  /// In id, this message translates to:
  /// **'Jadwal ditambahkan.'**
  String get scheduleCreated;

  /// No description provided for @scheduleUpdated.
  ///
  /// In id, this message translates to:
  /// **'Jadwal diperbarui.'**
  String get scheduleUpdated;

  /// No description provided for @schedulePause.
  ///
  /// In id, this message translates to:
  /// **'Jeda jadwal'**
  String get schedulePause;

  /// No description provided for @scheduleResume.
  ///
  /// In id, this message translates to:
  /// **'Lanjutkan jadwal'**
  String get scheduleResume;

  /// No description provided for @schedulePaused.
  ///
  /// In id, this message translates to:
  /// **'Jadwal dijeda.'**
  String get schedulePaused;

  /// No description provided for @scheduleResumed.
  ///
  /// In id, this message translates to:
  /// **'Jadwal dilanjutkan.'**
  String get scheduleResumed;

  /// No description provided for @scheduleDelete.
  ///
  /// In id, this message translates to:
  /// **'Hapus jadwal'**
  String get scheduleDelete;

  /// No description provided for @scheduleDeleteTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus jadwal ini?'**
  String get scheduleDeleteTitle;

  /// No description provided for @scheduleDeleteBody.
  ///
  /// In id, this message translates to:
  /// **'Pengingat mendatang dari jadwal ini akan dibatalkan. Riwayat konsumsi tetap tersimpan.'**
  String get scheduleDeleteBody;

  /// No description provided for @scheduleDeleteConfirm.
  ///
  /// In id, this message translates to:
  /// **'Hapus'**
  String get scheduleDeleteConfirm;

  /// No description provided for @scheduleDeleted.
  ///
  /// In id, this message translates to:
  /// **'Jadwal dihapus.'**
  String get scheduleDeleted;

  /// No description provided for @scheduleDoseInvalid.
  ///
  /// In id, this message translates to:
  /// **'Jumlah dosis harus lebih dari 0, maksimal 2 angka desimal, dan tidak lebih dari 999999,99.'**
  String get scheduleDoseInvalid;

  /// No description provided for @scheduleIntervalInvalid.
  ///
  /// In id, this message translates to:
  /// **'Isi dengan angka bulat, minimal 1 hari.'**
  String get scheduleIntervalInvalid;

  /// No description provided for @scheduleEndBeforeStart.
  ///
  /// In id, this message translates to:
  /// **'Tanggal selesai tidak boleh sebelum tanggal mulai.'**
  String get scheduleEndBeforeStart;

  /// No description provided for @scheduleStartDateInvalid.
  ///
  /// In id, this message translates to:
  /// **'Tanggal mulai tidak valid.'**
  String get scheduleStartDateInvalid;

  /// No description provided for @scheduleDoseUnitInvalid.
  ///
  /// In id, this message translates to:
  /// **'Satuan dosis tidak dikenal.'**
  String get scheduleDoseUnitInvalid;

  /// No description provided for @scheduleFrequencyInvalid.
  ///
  /// In id, this message translates to:
  /// **'Frekuensi tidak valid.'**
  String get scheduleFrequencyInvalid;

  /// No description provided for @scheduleMedicationPaused.
  ///
  /// In id, this message translates to:
  /// **'Obat sedang dijeda. Lanjutkan obat sebelum menambah jadwal.'**
  String get scheduleMedicationPaused;

  /// No description provided for @scheduleTimesEmpty.
  ///
  /// In id, this message translates to:
  /// **'Tambahkan minimal satu jam.'**
  String get scheduleTimesEmpty;

  /// No description provided for @scheduleTimesTooMany.
  ///
  /// In id, this message translates to:
  /// **'Maksimal 50 jam per jadwal.'**
  String get scheduleTimesTooMany;

  /// No description provided for @scheduleTimesInvalid.
  ///
  /// In id, this message translates to:
  /// **'Daftar jam tidak valid: minimal satu jam, maksimal 50, dan tidak boleh ada yang sama.'**
  String get scheduleTimesInvalid;

  /// No description provided for @scheduleTimeDuplicate.
  ///
  /// In id, this message translates to:
  /// **'Sama dengan entri jam lain.'**
  String get scheduleTimeDuplicate;

  /// No description provided for @scheduleDayRequired.
  ///
  /// In id, this message translates to:
  /// **'Pilih minimal satu hari.'**
  String get scheduleDayRequired;

  /// No description provided for @scheduleTimeInvalid.
  ///
  /// In id, this message translates to:
  /// **'Jam tidak valid.'**
  String get scheduleTimeInvalid;

  /// No description provided for @scheduleDayInvalid.
  ///
  /// In id, this message translates to:
  /// **'Hari tidak valid.'**
  String get scheduleDayInvalid;

  /// No description provided for @summaryTitle.
  ///
  /// In id, this message translates to:
  /// **'Ringkasan hari ini'**
  String get summaryTitle;

  /// No description provided for @summaryProgress.
  ///
  /// In id, this message translates to:
  /// **'{taken} dari {scheduled} dosis sudah diminum'**
  String summaryProgress(int taken, int scheduled);

  /// No description provided for @summaryTaken.
  ///
  /// In id, this message translates to:
  /// **'Diminum'**
  String get summaryTaken;

  /// No description provided for @summarySkipped.
  ///
  /// In id, this message translates to:
  /// **'Dilewati'**
  String get summarySkipped;

  /// No description provided for @summaryPending.
  ///
  /// In id, this message translates to:
  /// **'Belum'**
  String get summaryPending;

  /// No description provided for @summaryMissed.
  ///
  /// In id, this message translates to:
  /// **'Terlewat'**
  String get summaryMissed;

  /// No description provided for @summaryWeeklyAdherence.
  ///
  /// In id, this message translates to:
  /// **'Kepatuhan 7 hari'**
  String get summaryWeeklyAdherence;

  /// No description provided for @summaryActiveMedications.
  ///
  /// In id, this message translates to:
  /// **'Obat aktif'**
  String get summaryActiveMedications;

  /// No description provided for @summaryNoValue.
  ///
  /// In id, this message translates to:
  /// **'-'**
  String get summaryNoValue;

  /// No description provided for @doseActionTaken.
  ///
  /// In id, this message translates to:
  /// **'Diminum'**
  String get doseActionTaken;

  /// No description provided for @doseActionTakenLate.
  ///
  /// In id, this message translates to:
  /// **'Diminum terlambat'**
  String get doseActionTakenLate;

  /// No description provided for @doseActionSkip.
  ///
  /// In id, this message translates to:
  /// **'Lewati'**
  String get doseActionSkip;

  /// No description provided for @doseActionUndo.
  ///
  /// In id, this message translates to:
  /// **'Batalkan'**
  String get doseActionUndo;

  /// No description provided for @logStatusRejected.
  ///
  /// In id, this message translates to:
  /// **'Status dosis tidak dapat diubah.'**
  String get logStatusRejected;

  /// No description provided for @logStatusRejectedMissed.
  ///
  /// In id, this message translates to:
  /// **'Dosis ini sudah melewati batas waktu, sehingga tidak bisa dikembalikan ke belum diminum.'**
  String get logStatusRejectedMissed;

  /// No description provided for @logStatusRejectedCancelled.
  ///
  /// In id, this message translates to:
  /// **'Dosis ini sudah dibatalkan dan tidak bisa diubah.'**
  String get logStatusRejectedCancelled;

  /// No description provided for @homeHistory.
  ///
  /// In id, this message translates to:
  /// **'Riwayat dosis'**
  String get homeHistory;

  /// No description provided for @homeAdherence.
  ///
  /// In id, this message translates to:
  /// **'Kepatuhan'**
  String get homeAdherence;

  /// No description provided for @historyTitle.
  ///
  /// In id, this message translates to:
  /// **'Riwayat'**
  String get historyTitle;

  /// No description provided for @historyTotal.
  ///
  /// In id, this message translates to:
  /// **'{count} dosis'**
  String historyTotal(int count);

  /// No description provided for @historyEmpty.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada dosis pada filter ini.'**
  String get historyEmpty;

  /// No description provided for @historyRangeLast30.
  ///
  /// In id, this message translates to:
  /// **'30 hari terakhir'**
  String get historyRangeLast30;

  /// No description provided for @historyRangeLast7.
  ///
  /// In id, this message translates to:
  /// **'7 hari terakhir'**
  String get historyRangeLast7;

  /// No description provided for @historyRangeToday.
  ///
  /// In id, this message translates to:
  /// **'Hari ini'**
  String get historyRangeToday;

  /// No description provided for @historyRangeUpcoming.
  ///
  /// In id, this message translates to:
  /// **'Mendatang (2 hari)'**
  String get historyRangeUpcoming;

  /// No description provided for @historyRangeCustom.
  ///
  /// In id, this message translates to:
  /// **'Pilih tanggal…'**
  String get historyRangeCustom;

  /// No description provided for @historyRangeText.
  ///
  /// In id, this message translates to:
  /// **'{from} – {to}'**
  String historyRangeText(String from, String to);

  /// No description provided for @historyRangeTooLong.
  ///
  /// In id, this message translates to:
  /// **'Rentang tanggal maksimal 366 hari.'**
  String get historyRangeTooLong;

  /// No description provided for @historyRangeInvalid.
  ///
  /// In id, this message translates to:
  /// **'Rentang tanggal tidak diterima. Pilih rentang lain.'**
  String get historyRangeInvalid;

  /// No description provided for @historyStatusAll.
  ///
  /// In id, this message translates to:
  /// **'Semua status'**
  String get historyStatusAll;

  /// No description provided for @historyMedicationAll.
  ///
  /// In id, this message translates to:
  /// **'Semua obat'**
  String get historyMedicationAll;

  /// No description provided for @historyMedicationLabel.
  ///
  /// In id, this message translates to:
  /// **'Obat: {name}'**
  String historyMedicationLabel(String name);

  /// No description provided for @historyMedicationPick.
  ///
  /// In id, this message translates to:
  /// **'Pilih obat'**
  String get historyMedicationPick;

  /// No description provided for @historyMedicationUnknown.
  ///
  /// In id, this message translates to:
  /// **'terpilih'**
  String get historyMedicationUnknown;

  /// No description provided for @logDetailTitle.
  ///
  /// In id, this message translates to:
  /// **'Detail dosis'**
  String get logDetailTitle;

  /// No description provided for @logScheduledAt.
  ///
  /// In id, this message translates to:
  /// **'Dijadwalkan: {time}'**
  String logScheduledAt(String time);

  /// No description provided for @logActionAt.
  ///
  /// In id, this message translates to:
  /// **'Dicatat: {time}'**
  String logActionAt(String time);

  /// No description provided for @logNotesLabel.
  ///
  /// In id, this message translates to:
  /// **'Catatan'**
  String get logNotesLabel;

  /// No description provided for @logNotesSave.
  ///
  /// In id, this message translates to:
  /// **'Simpan catatan'**
  String get logNotesSave;

  /// No description provided for @logNotesSaved.
  ///
  /// In id, this message translates to:
  /// **'Catatan disimpan.'**
  String get logNotesSaved;

  /// No description provided for @logNotesLockedMissed.
  ///
  /// In id, this message translates to:
  /// **'Tandai dosis ini (diminum terlambat atau dilewati) untuk menambah atau mengubah catatan.'**
  String get logNotesLockedMissed;

  /// No description provided for @logCancelledNote.
  ///
  /// In id, this message translates to:
  /// **'Dosis ini dibatalkan karena jadwal atau obat berubah, sehingga tidak bisa diubah.'**
  String get logCancelledNote;

  /// No description provided for @logStatusUpdated.
  ///
  /// In id, this message translates to:
  /// **'Status diperbarui.'**
  String get logStatusUpdated;

  /// No description provided for @adherenceTitle.
  ///
  /// In id, this message translates to:
  /// **'Kepatuhan'**
  String get adherenceTitle;

  /// No description provided for @adherenceHeadline.
  ///
  /// In id, this message translates to:
  /// **'Kepatuhan'**
  String get adherenceHeadline;

  /// No description provided for @adherenceFormula.
  ///
  /// In id, this message translates to:
  /// **'Kepatuhan = diminum ÷ (diminum + dilewati + terlewat). Dosis yang belum diminum dan yang dibatalkan tidak dihitung.'**
  String get adherenceFormula;

  /// No description provided for @adherenceTotal.
  ///
  /// In id, this message translates to:
  /// **'Total dijadwalkan'**
  String get adherenceTotal;

  /// No description provided for @adherenceNoData.
  ///
  /// In id, this message translates to:
  /// **'Belum ada dosis yang dihitung pada rentang ini.'**
  String get adherenceNoData;

  /// No description provided for @adherenceDistribution.
  ///
  /// In id, this message translates to:
  /// **'Sebaran status'**
  String get adherenceDistribution;

  /// No description provided for @adherenceTrend.
  ///
  /// In id, this message translates to:
  /// **'Kepatuhan per periode'**
  String get adherenceTrend;

  /// No description provided for @adherenceTrendBucket.
  ///
  /// In id, this message translates to:
  /// **'Setiap batang = {days} hari (angka di atas batang dalam persen)'**
  String adherenceTrendBucket(int days);

  /// No description provided for @adherenceTrendFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal memuat grafik per periode.'**
  String get adherenceTrendFailed;

  /// No description provided for @profileNotifications.
  ///
  /// In id, this message translates to:
  /// **'Notifikasi'**
  String get profileNotifications;

  /// No description provided for @notificationSettingsTitle.
  ///
  /// In id, this message translates to:
  /// **'Pengaturan notifikasi'**
  String get notificationSettingsTitle;

  /// No description provided for @notificationHistoryTitle.
  ///
  /// In id, this message translates to:
  /// **'Riwayat notifikasi'**
  String get notificationHistoryTitle;

  /// No description provided for @notificationHistoryEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada notifikasi.'**
  String get notificationHistoryEmpty;

  /// No description provided for @prefEnabled.
  ///
  /// In id, this message translates to:
  /// **'Notifikasi pengingat'**
  String get prefEnabled;

  /// No description provided for @prefEnabledSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Terima pengingat saat waktunya minum obat.'**
  String get prefEnabledSubtitle;

  /// No description provided for @prefSound.
  ///
  /// In id, this message translates to:
  /// **'Suara'**
  String get prefSound;

  /// No description provided for @prefSoundNote.
  ///
  /// In id, this message translates to:
  /// **'Berlaku untuk notifikasi saat aplikasi terbuka. Di Android 8 ke atas, suara notifikasi saat aplikasi tertutup mengikuti pengaturan sistem.'**
  String get prefSoundNote;

  /// No description provided for @prefReminderBefore.
  ///
  /// In id, this message translates to:
  /// **'Pengingat lebih awal'**
  String get prefReminderBefore;

  /// No description provided for @prefReminderOnTime.
  ///
  /// In id, this message translates to:
  /// **'Tepat waktu saja'**
  String get prefReminderOnTime;

  /// No description provided for @prefReminderMinutes.
  ///
  /// In id, this message translates to:
  /// **'{minutes} menit sebelumnya'**
  String prefReminderMinutes(int minutes);

  /// No description provided for @prefReminderCustom.
  ///
  /// In id, this message translates to:
  /// **'Menit sebelumnya (0 sampai 1440)'**
  String get prefReminderCustom;

  /// No description provided for @prefReminderApply.
  ///
  /// In id, this message translates to:
  /// **'Terapkan'**
  String get prefReminderApply;

  /// No description provided for @prefReminderInvalid.
  ///
  /// In id, this message translates to:
  /// **'Isi dengan angka bulat 0 sampai 1440.'**
  String get prefReminderInvalid;

  /// No description provided for @permissionTitle.
  ///
  /// In id, this message translates to:
  /// **'Izin notifikasi'**
  String get permissionTitle;

  /// No description provided for @permissionGranted.
  ///
  /// In id, this message translates to:
  /// **'Izin notifikasi sudah diberikan.'**
  String get permissionGranted;

  /// No description provided for @permissionNotDetermined.
  ///
  /// In id, this message translates to:
  /// **'Izin notifikasi belum diberikan.'**
  String get permissionNotDetermined;

  /// No description provided for @permissionDenied.
  ///
  /// In id, this message translates to:
  /// **'Izin notifikasi ditolak. Aktifkan lewat Pengaturan > Aplikasi > Interval > Notifikasi.'**
  String get permissionDenied;

  /// No description provided for @permissionUnavailable.
  ///
  /// In id, this message translates to:
  /// **'Notifikasi tidak tersedia di build ini (Firebase belum dikonfigurasi).'**
  String get permissionUnavailable;

  /// No description provided for @permissionEnable.
  ///
  /// In id, this message translates to:
  /// **'Aktifkan notifikasi'**
  String get permissionEnable;

  /// No description provided for @homePermissionTitle.
  ///
  /// In id, this message translates to:
  /// **'Aktifkan notifikasi'**
  String get homePermissionTitle;

  /// No description provided for @homePermissionBody.
  ///
  /// In id, this message translates to:
  /// **'Izinkan notifikasi agar Anda diingatkan tepat waktu saat waktunya minum obat.'**
  String get homePermissionBody;

  /// No description provided for @notificationTypeReminder.
  ///
  /// In id, this message translates to:
  /// **'Waktunya minum obat'**
  String get notificationTypeReminder;

  /// No description provided for @notificationTypePre.
  ///
  /// In id, this message translates to:
  /// **'Sebentar lagi waktunya minum obat'**
  String get notificationTypePre;

  /// No description provided for @notificationTypeMissed.
  ///
  /// In id, this message translates to:
  /// **'Dosis terlewat'**
  String get notificationTypeMissed;

  /// No description provided for @notificationTypeUnknown.
  ///
  /// In id, this message translates to:
  /// **'Notifikasi'**
  String get notificationTypeUnknown;

  /// No description provided for @deliveryQueued.
  ///
  /// In id, this message translates to:
  /// **'Antre'**
  String get deliveryQueued;

  /// No description provided for @deliverySent.
  ///
  /// In id, this message translates to:
  /// **'Terkirim'**
  String get deliverySent;

  /// No description provided for @deliveryFailed.
  ///
  /// In id, this message translates to:
  /// **'Gagal'**
  String get deliveryFailed;

  /// No description provided for @commonClose.
  ///
  /// In id, this message translates to:
  /// **'Tutup'**
  String get commonClose;

  /// No description provided for @offlineBanner.
  ///
  /// In id, this message translates to:
  /// **'Tidak dapat terhubung ke server. Data yang tampil mungkin belum terbaru.'**
  String get offlineBanner;

  /// No description provided for @todayStaleNotice.
  ///
  /// In id, this message translates to:
  /// **'Menampilkan data tersimpan (terakhir diperbarui {time}).'**
  String todayStaleNotice(String time);

  /// No description provided for @summaryNoDoses.
  ///
  /// In id, this message translates to:
  /// **'Belum ada dosis dijadwalkan hari ini.'**
  String get summaryNoDoses;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
