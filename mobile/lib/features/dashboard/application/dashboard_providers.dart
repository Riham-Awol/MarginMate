import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/network/api_exception.dart';
import '../../business/application/business_context.dart';
import '../../products/data/models.dart';
import 'dashboard_stats.dart';

final _cachedProductsProvider = StreamProvider.autoDispose.family<List<Product>, bool>((ref, archived) {
  final business = ref.watch(activeBusinessProvider);
  if (business == null) return Stream.value(const []);
  return ref.watch(catalogRepositoryProvider).watchProducts(business.id, ProductQuery(archived: archived));
});

/// Null until the product cache has been read.
final dashboardStatsProvider = Provider.autoDispose<DashboardStats?>((ref) {
  final active = ref.watch(_cachedProductsProvider(false)).value;
  final archived = ref.watch(_cachedProductsProvider(true)).value;
  if (active == null || archived == null) return null;
  return DashboardStats.from(active: active, archived: archived);
});

/// Units added and removed per day for the last 30 days, oldest first. Loaded again when stock
/// changes. The last answer is kept for offline use; it throws only when there is none.
final movementDaysProvider = FutureProvider.autoDispose<List<MovementDay>>(retry: (_, _) => null, (ref) async {
  final business = ref.watch(activeBusinessProvider);
  if (business == null) return const [];
  final api = ref.watch(apiClientProvider);
  final db = ref.watch(databaseProvider);
  ref.watch(_cachedProductsProvider(false).select((p) => Object.hashAll([for (final x in p.value ?? const <Product>[]) x.stock.onHand])));

  List<MovementDay> parse(Map<String, dynamic> j) => [for (final d in j['days'] as List<dynamic>) MovementDay.fromJson(d as Map<String, dynamic>)];
  final key = 'movementSummary.${business.id}';
  try {
    final json = await api.get<Map<String, dynamic>>('/businesses/${business.id}/inventory/movement-summary', query: {'days': 30});
    await db.writeJson(key, json);
    return parse(json);
  } on ApiException {
    final cached = await db.readJson(key);
    if (cached == null) rethrow;
    return parse(cached);
  }
});
