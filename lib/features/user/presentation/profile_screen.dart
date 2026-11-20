import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:interval_app/app/routes.dart';
import 'package:interval_app/core/network/api_exception.dart';
import 'package:interval_app/core/network/failure_message.dart';
import 'package:interval_app/features/auth/domain/session_state.dart';
import 'package:interval_app/features/auth/domain/user_profile.dart';
import 'package:interval_app/features/auth/presentation/auth_validators.dart';
import 'package:interval_app/features/auth/presentation/session_controller.dart';
import 'package:interval_app/features/user/data/user_repository.dart';
import 'package:interval_app/features/user/presentation/profile_clock.dart';
import 'package:interval_app/features/user/presentation/profile_error_messages.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;

  // Zona terpilih; baru dikirim ke server saat "Simpan". Jam di layar langsung
  // mengikutinya sebagai pratinjau.
  late String _timezone;
  bool _saving = false;
  Map<String, String> _serverErrors = {};
  String? _generalError;

  UserProfile? _currentUser() {
    final session = ref.read(sessionProvider);
    return session is SessionAuthenticated ? session.user : null;
  }

  @override
  void initState() {
    super.initState();
    final user = _currentUser();
    _nameController = TextEditingController(text: user?.fullName ?? '');
    _timezone = user?.timezone ?? 'Asia/Jakarta';
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickTimezone() async {
    final picked = await context.push<String>(
      AppRoutes.timezonePicker,
      extra: _timezone,
    );
    if (picked != null && mounted) {
      setState(() {
        _timezone = picked;
        _serverErrors = {..._serverErrors}..remove('timezone');
      });
    }
  }

  Future<void> _save(UserProfile user) async {
    if (_saving || !_formKey.currentState!.validate()) return;
    // Diambil sebelum await agar tidak memakai ref/context setelah jeda.
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(userRepositoryProvider);
    final session = ref.read(sessionProvider.notifier);
    final name = _nameController.text.trim();

    setState(() {
      _saving = true;
      _generalError = null;
      _serverErrors = {};
    });
    try {
      final updated = await repo.updateProfile(
        // Hanya field yang berubah (semantik PATCH).
        fullName: name != user.fullName ? name : null,
        timezone: _timezone != user.timezone ? _timezone : null,
      );
      session.updateUser(updated);
      if (!mounted) return;
      _nameController.text = updated.fullName;
      messenger.showSnackBar(SnackBar(content: Text(l10n.profileSaved)));
    } on ApiFailure catch (failure) {
      if (!mounted) return;
      final errors = updateProfileErrors(l10n, failure);
      setState(() {
        _serverErrors = errors.fields;
        _generalError = errors.general;
      });
      _formKey.currentState?.validate();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _logoutAll() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final session = ref.read(sessionProvider.notifier);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.profileLogoutAllTitle),
        content: Text(l10n.profileLogoutAllBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            key: const Key('logout_all_confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.profileLogoutAllConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      // Saat berhasil, router otomatis pindah ke layar login.
      await session.signOutEverywhere();
    } on ApiFailure catch (failure) {
      messenger.showSnackBar(SnackBar(content: Text(failureMessage(l10n, failure))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final session = ref.watch(sessionProvider);
    if (session is! SessionAuthenticated) return const Scaffold(); // sedang keluar
    final user = session.user;

    final dirty =
        _nameController.text.trim() != user.fullName || _timezone != user.timezone;
    final abbreviation = _abbreviationFor(_timezone);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileTitle)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.email_outlined),
            title: Text(user.email),
            subtitle: Text(l10n.profileEmailHint),
          ),
          const SizedBox(height: 8),
          Form(
            key: _formKey,
            child: TextFormField(
              key: const Key('profile_name'),
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(labelText: l10n.authFullNameLabel),
              onChanged: (_) => setState(() {
                _serverErrors = {..._serverErrors}..remove('fullName');
              }),
              validator: (v) =>
              validateFullName(l10n, v) ?? _serverErrors['fullName'],
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            key: const Key('profile_timezone'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.public),
            title: Text(l10n.profileTimezoneLabel),
            subtitle: Text(
              abbreviation == null ? _timezone : '$_timezone · $abbreviation',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: _saving ? null : _pickTimezone,
          ),
          if (_serverErrors['timezone'] != null)
            Text(
              _serverErrors['timezone']!,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          if (_timezone != user.timezone) ...[
            const SizedBox(height: 4),
            Text(l10n.profileTimezoneChangeNote, style: theme.textTheme.bodySmall),
          ],
          const SizedBox(height: 8),
          ProfileClock(timezone: _timezone),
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
            key: const Key('profile_save'),
            onPressed: (!dirty || _saving) ? null : () => _save(user),
            child: _saving
                ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : Text(l10n.profileSave),
          ),
          const SizedBox(height: 16),
          const Divider(),
          ListTile(
            key: const Key('profile_notifications'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.notifications_outlined),
            title: Text(l10n.profileNotifications),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(AppRoutes.notificationSettings),
          ),
          ListTile(
            key: const Key('profile_change_password'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.lock_outline),
            title: Text(l10n.profileChangePassword),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(AppRoutes.changePassword),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            key: const Key('profile_logout'),
            onPressed: () => ref.read(sessionProvider.notifier).signOut(),
            child: Text(l10n.profileLogout),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            key: const Key('profile_logout_all'),
            onPressed: _logoutAll,
            child: Text(l10n.profileLogoutAll),
          ),
        ],
      ),
    );
  }

  String? _abbreviationFor(String timezone) => switch (timezone) {
    'Asia/Jakarta' || 'Asia/Pontianak' => 'WIB',
    'Asia/Makassar' => 'WITA',
    'Asia/Jayapura' => 'WIT',
    _ => null,
  };
}