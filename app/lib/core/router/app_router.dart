import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/admin_user_screen.dart';
import '../../features/analysis/analysis_screen.dart';
import '../../features/auth/legal_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/auth/splash_screen.dart';
import '../../features/health/health_record_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/pets/pet_detail_screen.dart';
import '../../features/pets/pet_form_screen.dart';
import '../../features/pets/pet_list_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/settings/withdrawal_screen.dart';
import '../../features/vaccinations/vaccination_screen.dart';
import '../session/session.dart';
import 'app_shell.dart';
import '../l10n.dart';

// 詳細画面はタブの外（下部ナビの上）に開く。戻れるように `context.push` で遷移する
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);

  final router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) =>
        redirectFor(ref.read(sessionProvider), state.uri.path),
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      GoRoute(path: '/terms', builder: (_, _) => const LegalScreen.terms()),
      GoRoute(path: '/privacy', builder: (_, _) => const LegalScreen.privacy()),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      GoRoute(
        path: '/settings/withdrawal',
        builder: (_, _) => const WithdrawalScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          _branch('/home', const HomeScreen()),
          _branch('/pets', const PetListScreen()),
          _branch('/notifications', const NotificationsScreen()),
        ],
      ),
      GoRoute(path: '/pets/new', builder: (_, _) => const PetFormScreen()),
      _petRoute('/pets/:petId', (id) => PetDetailScreen(petId: id)),
      _petRoute('/pets/:petId/edit', (id) => PetFormScreen(petId: id)),
      _petRoute('/pets/:petId/health', (id) => HealthRecordScreen(petId: id)),
      _petRoute(
        '/pets/:petId/vaccinations',
        (id) => VaccinationScreen(petId: id),
      ),
      _petRoute('/pets/:petId/analysis', (id) => AnalysisScreen(petId: id)),
      GoRoute(path: '/admin/users', builder: (_, _) => const AdminUserScreen()),
    ],
    errorBuilder: (context, _) => Scaffold(
      appBar: AppBar(),
      body: Center(
        child: FilledButton(
          onPressed: () => context.go('/home'),
          child: Text(context.l10n.backToHome),
        ),
      ),
    ),
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});

/// 認証状態と権限による遷移先の制御。null はそのまま表示。
String? redirectFor(SessionState session, String path) {
  final isPublic = path == '/login' || path == '/register';
  final isLegal = path == '/terms' || path == '/privacy';
  switch (session.status) {
    case SessionStatus.loading:
    case SessionStatus.offline:
      return path == '/splash' ? null : '/splash';
    case SessionStatus.signedOut:
      return isPublic || isLegal ? null : '/login';
    case SessionStatus.signedIn:
      if (isPublic || path == '/splash' || path == '/') return '/home';
      final isAdmin = session.user?.isSystemAdmin ?? false;
      if (path.startsWith('/admin') && !isAdmin) return '/home';
      return null;
  }
}

StatefulShellBranch _branch(String path, Widget screen) => StatefulShellBranch(
  routes: [GoRoute(path: path, builder: (_, _) => screen)],
);

GoRoute _petRoute(String path, Widget Function(int petId) build) => GoRoute(
  path: path,
  redirect: (_, state) =>
      int.tryParse(state.pathParameters['petId'] ?? '') == null
      ? '/pets'
      : null,
  builder: (_, state) => build(int.parse(state.pathParameters['petId']!)),
);
