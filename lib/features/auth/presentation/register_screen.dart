import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:interval_app/app/routes.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/time/device_timezone.dart';
import 'package:interval_app/features/auth/presentation/auth_error_messages.dart';
import 'package:interval_app/features/auth/presentation/auth_validators.dart';
import 'package:interval_app/features/auth/presentation/password_field.dart';
import 'package:interval_app/features/auth/presentation/session_controller.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:interval_app/core/widgets/brand_mark.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _submitting = false;
  String? _generalError;

  // Kesalahan dari server per field; ikut dibaca validator agar tampil di bawah field.
  Map<String, String> _serverErrors = {};

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _clearServerError(String field) {
    if (_serverErrors.containsKey(field)) {
      setState(() => _serverErrors = {..._serverErrors}..remove(field));
    }
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    // Diambil sebelum await agar tidak memakai BuildContext setelah jeda.
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    setState(() {
      _submitting = true;
      _generalError = null;
      _serverErrors = {};
    });
    try {
      final timezone = await ref.read(deviceTimezoneReaderProvider)();
      final outcome = await ref.read(sessionProvider.notifier).register(
        fullName: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        timezone: timezone,
      );
      if (outcome == RegisterOutcome.accountCreatedOnly) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.authRegisterCreatedSignInFailed)),
        );
        router.go(AppRoutes.login);
      }
      // Bila signedIn, router otomatis pindah ke beranda.
    } on ApiFailure catch (failure) {
      final errors = registerErrors(l10n, failure);
      if (!mounted) return;
      setState(() {
        _serverErrors = errors.fields;
        _generalError = errors.general;
      });
      _formKey.currentState?.validate(); // tampilkan pesan per field
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AutofillGroup(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: BrandMark(size: 56, showName: false)),
                      const SizedBox(height: 12),
                      Text(
                        l10n.authRegisterTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 24),
                      TextFormField(
                        key: const Key('register_name'),
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.name],
                        decoration: InputDecoration(labelText: l10n.authFullNameLabel),
                        onChanged: (_) => _clearServerError('fullName'),
                        validator: (v) =>
                        validateFullName(l10n, v) ?? _serverErrors['fullName'],
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        key: const Key('register_email'),
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        decoration: InputDecoration(labelText: l10n.authEmailLabel),
                        onChanged: (_) => _clearServerError('email'),
                        validator: (v) =>
                        validateEmail(l10n, v) ?? _serverErrors['email'],
                      ),
                      const SizedBox(height: 16),
                      PasswordField(
                        key: const Key('register_password'),
                        controller: _passwordController,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.newPassword],
                        onChanged: (_) => _clearServerError('password'),
                        validator: (v) =>
                        validateNewPassword(l10n, v) ?? _serverErrors['password'],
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
                        key: const Key('register_submit'),
                        onPressed: _submitting ? null : _submit,
                        child: _submitting
                            ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                            : Text(l10n.authRegisterButton),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _submitting ? null : () => context.go(AppRoutes.login),
                        child: Text(l10n.authGoToLogin),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}