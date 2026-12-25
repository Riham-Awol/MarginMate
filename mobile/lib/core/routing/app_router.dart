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
import '../../features/products/presentation/adjust_stock_screen.dart';
import '../../features/products/presentation/catalog_settings_screens.dart';
import '../../features/products/presentation/inventory_screens.dart';
import '../../features/products/presentation/product_detail_screen.dart';
import '../../features/products/presentation/product_form_screen.dart';
import '../../features/products/presentation/products_screen.dart';
import '../../features/products/presentation/purchase_form_screen.dart';
import '../../features/products/presentation/scan_screen.dart';
import '../../features/products/presentation/variant_form_screen.dart';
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
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/products',
                builder: (_, _) => const ProductsScreen(),
                routes: [
                  // Forms and full-screen tools cover the bottom navigation.
                  GoRoute(
                    path: 'new',
                    parentNavigatorKey: _rootKey,
                    builder: (_, s) => ProductFormScreen(initialBarcode: s.uri.queryParameters['barcode']),
                  ),
                  GoRoute(
                    path: 'scan',
                    parentNavigatorKey: _rootKey,
                    builder: (_, s) => ScanScreen(pickOnly: s.uri.queryParameters['pick'] == '1'),
                  ),
                  GoRoute(path: 'categories', builder: (_, _) => const CategoriesScreen()),
                  GoRoute(path: 'suppliers', builder: (_, _) => const SuppliersScreen()),
                  GoRoute(path: 'stock-value', builder: (_, _) => const StockValueScreen()),
                  GoRoute(
                    path: 'purchases',
                    builder: (_, _) => const PurchasesScreen(),
                    routes: [
                      GoRoute(
                        path: 'new',
                        parentNavigatorKey: _rootKey,
                        builder: (_, s) => PurchaseFormScreen(productId: s.uri.queryParameters['product']),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: ':id',
                    builder: (_, s) => ProductDetailScreen(productId: s.pathParameters['id']!),
                    routes: [
                      GoRoute(
                        path: 'edit',
                        parentNavigatorKey: _rootKey,
                        builder: (_, s) => ProductFormScreen(productId: s.pathParameters['id']),
                      ),
                      GoRoute(
                        path: 'adjust',
                        parentNavigatorKey: _rootKey,
                        builder: (_, s) => AdjustStockScreen(productId: s.pathParameters['id']!, variantId: s.uri.queryParameters['variant']),
                      ),
                      GoRoute(
                        path: 'history/:variantId',
                        builder: (_, s) => StockHistoryScreen(productId: s.pathParameters['id']!, variantId: s.pathParameters['variantId']!),
                      ),
                      GoRoute(
                        path: 'variants/new',
                        parentNavigatorKey: _rootKey,
                        builder: (_, s) => VariantFormScreen(productId: s.pathParameters['id']!),
                      ),
                      GoRoute(
                        path: 'variants/:variantId/edit',
                        parentNavigatorKey: _rootKey,
                        builder: (_, s) => VariantFormScreen(productId: s.pathParameters['id']!, variantId: s.pathParameters['variantId']),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          // Orders and analytics arrive in Phases 5–6; the tabs say so plainly.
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
                  GoRoute(path: 'categories', builder: (_, _) => const CategoriesScreen()),
                  GoRoute(path: 'suppliers', builder: (_, _) => const SuppliersScreen()),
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
