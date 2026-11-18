import 'package:interval_app/features/auth/presentation/auth_validators.dart';
import 'package:interval_app/l10n/app_localizations.dart';

/// Aturan kata sandi baru + harus berbeda dari yang lama (backend menolaknya).
String? validateNewPasswordDiffers(
    AppLocalizations l10n,
    String? value,
    String currentPassword,
    ) {
  final base = validateNewPassword(l10n, value);
  if (base != null) return base;
  if (value == currentPassword) return l10n.passwordMustDiffer;
  return null;
}

String? validatePasswordConfirmation(
    AppLocalizations l10n,
    String? value,
    String newPassword,
    ) =>
    value == newPassword ? null : l10n.passwordConfirmMismatch;