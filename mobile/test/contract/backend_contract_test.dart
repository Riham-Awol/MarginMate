@Tags(['contract'])
library;

import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marginmate/core/auth/token_store.dart';
import 'package:marginmate/core/db/app_database.dart';
import 'package:marginmate/core/network/api_client.dart';
import 'package:marginmate/core/network/api_exception.dart';
import 'package:marginmate/features/auth/data/auth_repository.dart';
import 'package:marginmate/features/business/data/business_repository.dart';

/// Runs the app's real repositories against a running backend to prove both sides agree.
///
/// Skipped unless MARGINMATE_API_URL is set, e.g. (PowerShell):
///   $env:MARGINMATE_API_URL = "http://localhost:4000/api/v1"; flutter test --tags contract
/// Use a development database: it creates a throwaway account.
void main() {
  final baseUrl = Platform.environment['MARGINMATE_API_URL'];
  final skip = baseUrl == null ? 'Set MARGINMATE_API_URL to run against a real backend' : null;

  late AppDatabase db;
  late MemoryTokenStore tokens;
  late ApiClient api;
  late AuthRepository auth;
  late BusinessRepository businesses;

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase(NativeDatabase.memory());
    tokens = MemoryTokenStore(deviceId: 'android-contract-${DateTime.now().microsecondsSinceEpoch}');
    api = ApiClient(baseUrl: baseUrl ?? '', tokens: tokens);
    auth = AuthRepository(api, db);
    businesses = BusinessRepository(api, db);
  });
  tearDown(() => db.close());

  test('account and onboarding flow', skip: skip, () async {
    final email = 'contract-${DateTime.now().microsecondsSinceEpoch}@example.com';

    final registered = await auth.register(fullName: 'Contract Tester', email: email, password: 'contract-pass-1', locale: 'am');
    expect(registered.user.email, email);
    expect(registered.user.preferredLocale, 'am');
    expect(registered.user.emailVerified, isFalse);
    expect(registered.businesses, isEmpty);

    final business = await businesses.create(
      const BusinessDraft(name: 'Contract Shop', businessType: 'COSMETICS', countryCode: 'ET', currency: 'ETB', locale: 'am'),
    );
    expect(business.role, 'OWNER');
    expect(business.baseCurrency, 'ETB');
    final methods = await db.watchPaymentMethods(business.id).first;
    expect(methods, isNotEmpty, reason: 'default payment methods are created with the business');

    await businesses.refresh(business.id);
    final me = await auth.me();
    expect(me.businesses.map((b) => b.id), [business.id]);

    expect(await auth.invitations(), isEmpty);
    await expectLater(auth.verifyEmail('000000'), throwsA(isA<ApiException>().having((e) => e.code, 'code', 'INVALID_CODE')));

    final updated = await auth.updateProfile(fullName: 'Contract Tester 2', phone: '+251 911 000 000');
    expect(updated.fullName, 'Contract Tester 2');

    // Session restore uses the rotated refresh token.
    final restored = await auth.restore();
    expect(restored!.offline, isFalse);
    expect(restored.user.fullName, 'Contract Tester 2');

    await auth.changePassword(currentPassword: 'contract-pass-1', newPassword: 'contract-pass-2');
    await auth.logout();
    expect(await tokens.readRefreshToken(), isNull);

    await expectLater(auth.login(email: email, password: 'contract-pass-1'), throwsA(isA<ApiException>().having((e) => e.code, 'code', 'INVALID_CREDENTIALS')));
    final again = await auth.login(email: email, password: 'contract-pass-2');
    expect(again.businesses.single.name, 'Contract Shop');
    await auth.logoutAll();
  });
}
