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
