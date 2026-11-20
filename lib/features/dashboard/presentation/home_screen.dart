import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:interval_app/app/routes.dart';
import 'package:interval_app/core/config/env.dart';
import 'package:interval_app/core/storage/auth_tokens.dart';
import 'package:interval_app/core/storage/token_storage.dart';
import 'package:interval_app/features/auth/data/auth_repository.dart';
import 'package:interval_app/features/auth/domain/session_state.dart';
import 'package:interval_app/features/auth/presentation/session_controller.dart';
import 'package:interval_app/features/user/presentation/timezone_mismatch_banner.dart';
import 'package:interval_app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:interval_app/core/network/failure_message.dart';
import 'package:interval_app/features/dashboard/presentation/dashboard_controller.dart';
import 'package:interval_app/features/dashboard/presentation/dashboard_summary_card.dart';
import 'package:interval_app/features/dashboard/presentation/today_doses_section.dart';
import 'package:interval_app/features/notification/presentation/notification_permission_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final session = ref.watch(sessionProvider);
    final user = session is SessionAuthenticated ? session.user : null;
    final env = ref.watch(envProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.homeTitle),
        actions: [
          IconButton(
            key: const Key('home_profile_button'),
            tooltip: l10n.profileTitle,
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.push(AppRoutes.profile),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          final messenger = ScaffoldMessenger.of(context);
          final failure = await ref.read(dashboardProvider.notifier).refresh();
          if (failure != null) {
            messenger.showSnackBar(
              SnackBar(content: Text(failureMessage(l10n, failure))),
            );
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          children: [
            const TimezoneMismatchBanner(),
            const NotificationPermissionCard(),
            if (user != null) ...[
              Text(
                l10n.homeGreeting(user.fullName),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(l10n.homeTimezone(user.timezone)),
            ],
            const SizedBox(height: 24),
            const DashboardSummaryCard(),
            const SizedBox(height: 24),
            const TodayDosesSection(),
            const SizedBox(height: 24),
            Card(
              child: ListTile(
                key: const Key('home_medications'),
                leading: const Icon(Icons.medication_outlined),
                title: Text(l10n.homeMedications),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(AppRoutes.medications),
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                key: const Key('home_history'),
                leading: const Icon(Icons.history),
                title: Text(l10n.homeHistory),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(AppRoutes.history),
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: ListTile(
                key: const Key('home_adherence'),
                leading: const Icon(Icons.insights_outlined),
                title: Text(l10n.homeAdherence),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(AppRoutes.adherence),
              ),
            ),
            if (env.isDev) ...[
              const SizedBox(height: 32),
              const _DevTools(),
            ],
          ],
        ),
      ),
    );
  }
}

/// Alat uji khusus dev (teks sengaja tidak dilokalisasi). Access token hanya
/// berlaku 15 menit, jadi tanpa ini refresh token sulit diuji manual.
class _DevTools extends ConsumerStatefulWidget {
  const _DevTools();

  @override
  ConsumerState<_DevTools> createState() => _DevToolsState();
}

class _DevToolsState extends ConsumerState<_DevTools> {
  String _result = '';

  Future<void> _corruptAccessToken() async {
    final store = ref.read(authTokenStoreProvider);
    final current = store.current;
    if (current == null) return;
    await store.save(
      AuthTokens(accessToken: 'token-rusak', refreshToken: current.refreshToken),
    );
    if (mounted) {
      setState(
            () => _result =
        'Access token dirusak. Sekarang jalankan 3 panggilan bersamaan.',
      );
    }
  }

  Future<void> _threeConcurrentCalls() async {
    final store = ref.read(authTokenStoreProvider);
    final repo = ref.read(authRepositoryProvider);
    final before = store.current?.refreshToken;

    final results = await Future.wait(
      List.generate(
        3,
            (_) => repo.fetchMe().then((_) => true).catchError((_) => false),
      ),
    );

    final ok = results.where((r) => r).length;
    final rotated = store.current?.refreshToken != before;
    if (mounted) {
      setState(
            () => _result =
        '$ok dari 3 berhasil. Refresh token berganti: ${rotated ? 'ya' : 'tidak'}.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Dev tools', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _corruptAccessToken,
              child: const Text('1. Rusak access token'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _threeConcurrentCalls,
              child: const Text('2. Panggil /users/me 3x bersamaan'),
            ),
            if (_result.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(_result),
            ],
          ],
        ),
      ),
    );
  }
}