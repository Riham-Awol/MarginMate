import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/application/session_controller.dart';
import '../../auth/data/models.dart';

/// The business the user is working in, or null while signed out / before onboarding.
final activeBusinessProvider = Provider<BusinessSummary?>((ref) {
  final s = ref.watch(sessionControllerProvider);
  return s is SignedIn ? s.activeBusiness : null;
});

/// Default permissions per role. Mirrors backend `src/config/permissions.js`; used until the
/// server's own list (`myPermissions`, which includes per-member overrides) is cached.
/// The server always enforces permissions — this only decides what the app offers.
const _all = {
  'business.read', 'business.manage', 'staff.manage', 'billing.manage', 'audit.read', 'products.read', 'products.write', //
  'inventory.adjust', 'costs.read', 'orders.read', 'orders.write', 'payments.write', 'payments.void', 'returns.write',
  'customers.read', 'customers.write', 'expenses.read', 'expenses.write', 'reports.read', 'settings.manage',
};
const rolePermissions = <String, Set<String>>{
  'OWNER': _all,
  'MANAGER': {
    'business.read', 'business.manage', 'audit.read', 'products.read', 'products.write', 'inventory.adjust', 'costs.read', //
    'orders.read', 'orders.write', 'payments.write', 'payments.void', 'returns.write', 'customers.read', 'customers.write',
    'expenses.read', 'expenses.write', 'reports.read', 'settings.manage',
  },
  'STAFF': {'business.read', 'products.read', 'orders.read', 'orders.write', 'payments.write', 'customers.read', 'customers.write'},
};

final _cachedPermissionsProvider = StreamProvider<Set<String>?>((ref) {
  final business = ref.watch(activeBusinessProvider);
  if (business == null) return Stream.value(null);
  return ref.watch(databaseProvider).watchBusiness(business.id).map((row) {
    if (row == null) return null;
    final list = (jsonDecode(row.json) as Map<String, dynamic>)['myPermissions'];
    return list is List ? {for (final p in list) '$p'} : null;
  });
});

/// What the signed-in user may do in the active business.
final permissionsProvider = Provider<Set<String>>((ref) {
  final business = ref.watch(activeBusinessProvider);
  if (business == null) return const {};
  return ref.watch(_cachedPermissionsProvider).value ?? rolePermissions[business.role] ?? const {};
});

/// Plan limits and usage of the active business (`GET /entitlements`), cached for offline use.
class Entitlements {
  const Entitlements({required this.planCode, required this.planName, this.maxActiveProducts, required this.activeProducts, required this.features});

  final String planCode;
  final String planName;

  /// null = unlimited.
  final int? maxActiveProducts;
  final int activeProducts;
  final Map<String, bool> features;

  bool has(String feature) => features[feature] ?? false;

  factory Entitlements.fromJson(Map<String, dynamic> j) => Entitlements(
    planCode: j['planCode'] as String,
    planName: j['planName'] as String,
    maxActiveProducts: (j['maxActiveProducts'] as num?)?.toInt(),
    activeProducts: ((j['usage'] as Map<String, dynamic>?)?['activeProducts'] as num? ?? 0).toInt(),
    features: {for (final e in ((j['features'] as Map<String, dynamic>?) ?? const {}).entries) e.key: e.value == true},
  );
}

final entitlementsProvider = FutureProvider<Entitlements?>(retry: (_, _) => null, (ref) async {
  final business = ref.watch(activeBusinessProvider);
  if (business == null) return null;
  final db = ref.watch(databaseProvider);
  final key = 'entitlements.${business.id}';
  try {
    final json = await ref.watch(apiClientProvider).get<Map<String, dynamic>>('/businesses/${business.id}/entitlements');
    await db.writeJson(key, json);
    return Entitlements.fromJson(json);
  } on ApiException {
    final cached = await db.readJson(key);
    return cached == null ? null : Entitlements.fromJson(cached);
  }
});
