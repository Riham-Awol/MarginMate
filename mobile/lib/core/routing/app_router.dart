import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/application/session_controller.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/reset_password_screen.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/auth/presentation/verify_email_screen.dart';
import '../../features/auth/presentation/welcome_screen.dart';
import '../../features/dashboard/dashboard_screen.dart';
import '../../features/more/change_password_screen.dart';
import '../../features/more/invitations_screen.dart';
import '../../features/more/language_screen.dart';
import '../../features/more/more_screen.dart';
import '../../features/more/payment_methods_screen.dart';
import '../../features/more/profile_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/shell/app_shell.dart';
import '../../shared/widgets/feature_in_progress.dart';
import '../l10n/generated/app_localizations.dart';

/// Routes open to signed-out users.
const publicRoutes = {'/welcome', '/login', '/register', '/forgot-password', '/reset-password'};

/// Decides where the user may be, given their session. Pure so it can be unit-tested.
String? redirectFor(SessionState session, String location) {
  final path = Uri.parse(location).path;
  return switch (session) {
    SessionLoading() => path == '/splash' ? null : '/splash',
    SignedOut() => publicRoutes.contains(path) ? null : '/welcome',
    SignedIn(hasBusiness: false) => (path == '/onboarding' || path == '/verify-email') ? null : '/onboarding',
    SignedIn() => (publicRoutes.contains(path) || path == '/splash' || path == '/onboarding') ? '/home' : null,
  };
}

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<SessionState>(ref.read(sessionControllerProvider));
  ref.listen(sessionControllerProvider, (_, next) => refresh.value = next);
  ref.onDispose(refresh.dispose);

  Widget inProgress(String Function(AppLocalizations) name, IconData icon) => Builder(
    builder: (context) => FeatureInProgress(feature: name(AppLocalizations.of(context)), icon: icon),
  );

  final router = GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) => redirectFor(refresh.value, state.uri.toString()),
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      GoRoute(
        path: '/login',
        builder: (_, s) => LoginScreen(notice: s.extra as String?),
      ),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      GoRoute(
        path: '/forgot-password',
        builder: (_, s) => ForgotPasswordScreen(initialEmail: s.uri.queryParameters['email']),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (_, s) => ResetPasswordScreen(email: s.uri.queryParameters['email'] ?? ''),
      ),
      GoRoute(path: '/verify-email', parentNavigatorKey: _rootKey, builder: (_, _) => const VerifyEmailScreen()),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/home', builder: (_, _) => const DashboardScreen())],
          ),
          // Products, orders and analytics arrive in Phases 4–7; the tabs say so plainly.
          StatefulShellBranch(
            routes: [GoRoute(path: '/products', builder: (_, _) => inProgress((l) => l.navProducts, Icons.inventory_2_outlined))],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/orders', builder: (_, _) => inProgress((l) => l.navOrders, Icons.receipt_long_outlined))],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/analytics', builder: (_, _) => inProgress((l) => l.navAnalytics, Icons.insights_outlined))],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/more',
                builder: (_, _) => const MoreScreen(),
                routes: [
                  GoRoute(path: 'profile', parentNavigatorKey: _rootKey, builder: (_, _) => const ProfileScreen()),
                  GoRoute(path: 'payment-methods', parentNavigatorKey: _rootKey, builder: (_, _) => const PaymentMethodsScreen()),
                  GoRoute(path: 'language', parentNavigatorKey: _rootKey, builder: (_, _) => const LanguageScreen()),
                  GoRoute(path: 'change-password', parentNavigatorKey: _rootKey, builder: (_, _) => const ChangePasswordScreen()),
                  GoRoute(path: 'invitations', parentNavigatorKey: _rootKey, builder: (_, _) => const InvitationsScreen()),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
