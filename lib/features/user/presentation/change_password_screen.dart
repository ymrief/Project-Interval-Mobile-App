import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/features/auth/presentation/auth_validators.dart';
import 'package:interval_app/features/user/presentation/password_field.dart';
import 'package:interval_app/features/user/data/user_repository.dart';
import 'package:interval_app/features/user/presentation/password_validators.dart';
import 'package:interval_app/features/user/presentation/profile_error_messages.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _submitting = false;
  String? _generalError;
  Map<String, String> _serverErrors = {};

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _clearServerError(String field) {
    if (_serverErrors.containsKey(field)) {
      setState(() => _serverErrors = {..._serverErrors}..remove(field));
    }
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final repo = ref.read(userRepositoryProvider);

    setState(() {
      _submitting = true;
      _generalError = null;
      _serverErrors = {};
    });
    try {
      await repo.changePassword(
        currentPassword: _currentController.text,
        newPassword: _newController.text,
      );
      messenger.showSnackBar(SnackBar(content: Text(l10n.passwordChanged)));
      if (mounted) router.pop();
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      final errors = changePasswordErrors(l10n, failure);
      setState(() {
        _serverErrors = errors.fields;
        _generalError = errors.general;
      });
      _formKey.currentState?.validate();
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.passwordChangeTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.passwordChangeNote, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 24),
                PasswordField(
                  key: const Key('password_current'),
                  controller: _currentController,
                  label: l10n.passwordCurrentLabel,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.password],
                  onChanged: (_) => _clearServerError('currentPassword'),
                  validator: (v) =>
                  validateRequired(l10n, v) ?? _serverErrors['currentPassword'],
                ),
                const SizedBox(height: 16),
                PasswordField(
                  key: const Key('password_new'),
                  controller: _newController,
                  label: l10n.passwordNewLabel,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  onChanged: (_) => _clearServerError('newPassword'),
                  validator: (v) =>
                  validateNewPasswordDiffers(l10n, v, _currentController.text) ??
                      _serverErrors['newPassword'],
                ),
                const SizedBox(height: 16),
                PasswordField(
                  key: const Key('password_confirm'),
                  controller: _confirmController,
                  label: l10n.passwordConfirmLabel,
                  textInputAction: TextInputAction.done,
                  validator: (v) =>
                      validatePasswordConfirmation(l10n, v, _newController.text),
                  onFieldSubmitted: (_) => _submit(),
                ),
                if (_generalError != null) ...[
                  const SizedBox(height: 16),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _generalError!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  key: const Key('password_submit'),
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                      : Text(l10n.passwordChangeButton),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}