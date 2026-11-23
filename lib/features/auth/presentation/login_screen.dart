import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:interval_app/app/routes.dart';
import 'package:interval_app/app/theme/tokens.dart';
import 'package:interval_app/core/config/server_address_dialog.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/widgets/brand_mark.dart';
import 'package:interval_app/features/auth/domain/session_state.dart';
import 'package:interval_app/features/auth/presentation/auth_error_messages.dart';
import 'package:interval_app/features/auth/presentation/auth_validators.dart';
import 'package:interval_app/features/auth/presentation/password_field.dart';
import 'package:interval_app/features/auth/presentation/session_controller.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      // Saat berhasil, router otomatis pindah ke beranda karena sesi berubah.
      await ref.read(sessionProvider.notifier).signIn(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
    } on ApiFailure catch (failure) {
      if (mounted) setState(() => _error = loginErrorMessage(l10n, failure));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final session = ref.watch(sessionProvider);
    final expired = session is SessionUnauthenticated && session.expired;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AutofillGroup(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: BrandMark()),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        l10n.authLoginTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      if (expired) ...[
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(AppRadius.tile),
                          ),
                          child: Text(
                            l10n.authSessionExpired,
                            style: TextStyle(color: theme.colorScheme.onSecondaryContainer),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      TextFormField(
                        key: const Key('login_email'),
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        decoration: InputDecoration(
                          labelText: l10n.authEmailLabel,
                          prefixIcon: const Icon(Icons.mail_outline),
                        ),
                        validator: (v) => validateEmail(l10n, v),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      PasswordField(
                        key: const Key('login_password'),
                        controller: _passwordController,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        validator: (v) => validateRequired(l10n, v),
                        onFieldSubmitted: (_) => _submit(),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            _error!,
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xl),
                      FilledButton(
                        key: const Key('login_submit'),
                        onPressed: _submitting ? null : _submit,
                        child: _submitting
                            ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                            : Text(l10n.authLoginButton),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextButton(
                        onPressed: _submitting ? null : () => context.go(AppRoutes.register),
                        child: Text(l10n.authGoToRegister),
                      ),
                      // Hanya di flavor dev: mengganti alamat backend tanpa membangun ulang.
                      const ServerAddressButton(),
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