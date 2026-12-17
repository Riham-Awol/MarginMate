import 'package:flutter_test/flutter_test.dart';
import 'package:marginmate/core/routing/app_router.dart';
import 'package:marginmate/features/auth/application/session_controller.dart';
import 'package:marginmate/features/auth/data/models.dart';

import '../helpers/fake_api.dart';

void main() {
  final user = AppUser.fromJson(userJson());
  final noBusiness = SignedIn(SessionData(user: user, businesses: const []));
  final withBusiness = SignedIn(SessionData(user: user, businesses: [BusinessSummary.fromJson(businessJson())]));

  test('loading always shows the splash', () {
    expect(redirectFor(const SessionLoading(), '/home'), '/splash');
    expect(redirectFor(const SessionLoading(), '/splash'), isNull);
  });

  test('signed out users may only see account screens', () {
    expect(redirectFor(const SignedOut(), '/home'), '/welcome');
    expect(redirectFor(const SignedOut(), '/more/profile'), '/welcome');
    expect(redirectFor(const SignedOut(), '/login'), isNull);
    expect(redirectFor(const SignedOut(), '/reset-password?email=a%40b.c'), isNull);
  });

  test('signed in without a business must finish onboarding', () {
    expect(redirectFor(noBusiness, '/home'), '/onboarding');
    expect(redirectFor(noBusiness, '/login'), '/onboarding');
    expect(redirectFor(noBusiness, '/onboarding'), isNull);
    expect(redirectFor(noBusiness, '/verify-email'), isNull);
  });

  test('signed in with a business lands on home and cannot go back to sign-in', () {
    expect(redirectFor(withBusiness, '/splash'), '/home');
    expect(redirectFor(withBusiness, '/login'), '/home');
    expect(redirectFor(withBusiness, '/onboarding'), '/home');
    expect(redirectFor(withBusiness, '/more/payment-methods'), isNull);
  });
}
