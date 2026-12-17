import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Small key/value settings that belong to the signed-in account (cached profile, active business).
class KeyValues extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// Businesses the user belongs to, cached so the app can open offline.
@DataClassName('CachedBusiness')
class Businesses extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get baseCurrency => text()();
  TextColumn get countryCode => text()();
  TextColumn get timezone => text()();
  TextColumn get role => text()();
  IntColumn get version => integer()();

  /// Full server representation (settings etc.).
  TextColumn get json => text()();
  DateTimeColumn get syncedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class PaymentMethods extends Table {
  TextColumn get id => text()();
  TextColumn get businessId => text().references(Businesses, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  TextColumn get type => text()();
  BoolColumn get isActive => boolean()();
  IntColumn get sortOrder => integer()();
  IntColumn get version => integer()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Operations recorded on the device and not yet confirmed by the server (docs/ARCHITECTURE.md §6.2).
/// Phase 3 creates the queue; Phase 7 adds the sync engine that drains it.
class OutboxOperations extends Table {
  IntColumn get seq => integer().autoIncrement()();
  TextColumn get opId => text().unique()();
  TextColumn get businessId => text()();
  TextColumn get type => text()();
  TextColumn get payload => text()();

  /// pending | in_flight | failed | conflict | done
  TextColumn get status => text().withDefault(const Constant('pending'))();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
}

@DriftDatabase(tables: [KeyValues, Businesses, PaymentMethods, OutboxOperations])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? driftDatabase(name: 'marginmate'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  // ── Key/value ──
  Future<String?> readValue(String key) async =>
      (await (select(keyValues)..where((t) => t.key.equals(key))).getSingleOrNull())?.value;

  Future<void> writeValue(String key, String value) => into(keyValues).insertOnConflictUpdate(KeyValuesCompanion.insert(key: key, value: value));

  Future<Map<String, dynamic>?> readJson(String key) async {
    final raw = await readValue(key);
    return raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<void> writeJson(String key, Map<String, dynamic> value) => writeValue(key, jsonEncode(value));

  // ── Businesses ──
  /// Replaces the cached list of businesses with what the server returned.
  Future<void> replaceBusinesses(List<Map<String, dynamic>> list) => transaction(() async {
        final ids = list.map((b) => b['id'] as String).toList();
        await (delete(businesses)..where((t) => t.id.isNotIn(ids))).go();
        for (final b in list) {
          await upsertBusiness(b, role: b['role'] as String? ?? 'OWNER');
        }
      });

  Future<void> upsertBusiness(Map<String, dynamic> b, {required String role}) => into(businesses).insertOnConflictUpdate(
        BusinessesCompanion.insert(
          id: b['id'] as String,
          name: b['name'] as String,
          baseCurrency: b['baseCurrency'] as String,
          countryCode: b['countryCode'] as String? ?? '',
          timezone: b['timezone'] as String? ?? 'UTC',
          role: role,
          version: (b['version'] as num?)?.toInt() ?? 1,
          json: jsonEncode(b),
          syncedAt: DateTime.now(),
        ),
      );

  Future<List<CachedBusiness>> allBusinesses() => (select(businesses)..orderBy([(t) => OrderingTerm.asc(t.name)])).get();

  // ── Payment methods ──
  Future<void> replacePaymentMethods(String businessId, List<Map<String, dynamic>> list) => transaction(() async {
        await (delete(paymentMethods)..where((t) => t.businessId.equals(businessId))).go();
        await batch((b) {
          b.insertAll(paymentMethods, [
            for (final m in list)
              PaymentMethodsCompanion.insert(
                id: m['id'] as String,
                businessId: businessId,
                name: m['name'] as String,
                type: m['type'] as String,
                isActive: m['isActive'] as bool,
                sortOrder: (m['sortOrder'] as num).toInt(),
                version: (m['version'] as num).toInt(),
              ),
          ]);
        });
      });

  Stream<List<PaymentMethod>> watchPaymentMethods(String businessId) => (select(paymentMethods)
        ..where((t) => t.businessId.equals(businessId))
        ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
      .watch();

  // ── Outbox ──
  /// Queues an operation. Re-queuing the same [opId] is ignored (idempotent).
  Future<void> enqueue({required String opId, required String businessId, required String type, required Map<String, dynamic> payload}) =>
      into(outboxOperations).insert(
        OutboxOperationsCompanion.insert(opId: opId, businessId: businessId, type: type, payload: jsonEncode(payload), createdAt: DateTime.now()),
        mode: InsertMode.insertOrIgnore,
      );

  /// Pending operations for a business, oldest first (the order they must be sent in).
  Future<List<OutboxOperation>> pendingOperations(String businessId, {int limit = 50}) => (select(outboxOperations)
        ..where((t) => t.businessId.equals(businessId) & t.status.equals('pending'))
        ..orderBy([(t) => OrderingTerm.asc(t.seq)])
        ..limit(limit))
      .get();

  Stream<int> watchPendingCount() {
    final count = outboxOperations.seq.count();
    return (selectOnly(outboxOperations)
          ..addColumns([count])
          ..where(outboxOperations.status.isIn(['pending', 'in_flight', 'failed'])))
        .map((row) => row.read(count) ?? 0)
        .watchSingle();
  }

  /// Removes everything belonging to the signed-in account (used on sign-out).
  /// Operations not yet synced are kept unless [includeOutbox] is true.
  /// Phone-level settings (keys starting with `app.`, e.g. the language) are kept.
  Future<void> clearAccountData({bool includeOutbox = false}) => transaction(() async {
        await delete(paymentMethods).go();
        await delete(businesses).go();
        await (delete(keyValues)..where((t) => t.key.like('app.%').not())).go();
        if (includeOutbox) await delete(outboxOperations).go();
      });
}
