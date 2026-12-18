import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/utils/money.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/message_banner.dart';
import '../../business/application/business_context.dart';
import '../application/catalog_providers.dart';
import '../data/models.dart';
import 'product_widgets.dart';

/// Loads pages from the server on demand. Online only: history is not cached on the phone.
class _Pager<T> {
  _Pager(this.load);

  final Future<ResultPage<T>> Function(String? cursor) load;
  final items = <T>[];
  String? cursor;
  bool done = false;
  bool loading = false;
  Object? error;

  Future<void> next(VoidCallback changed) async {
    if (loading || done) return;
    loading = true;
    error = null;
    changed();
    try {
      final page = await load(cursor);
      items.addAll(page.items);
      cursor = page.nextCursor;
      done = cursor == null;
    } on Object catch (e) {
      error = e;
    } finally {
      loading = false;
      changed();
    }
  }
}

/// A paged list with "load more", an error banner with retry, and an empty state.
class _PagedList<T> extends StatelessWidget {
  const _PagedList({required this.pager, required this.onMore, required this.empty, required this.itemBuilder});

  final _Pager<T> pager;
  final VoidCallback onMore;
  final Widget empty;
  final Widget Function(T item) itemBuilder;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (pager.items.isEmpty && pager.loading) return const Center(child: CircularProgressIndicator());
    if (pager.items.isEmpty && pager.error != null) {
      return Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: MessageBanner(
          message: errorMessage(l, pager.error!),
          tone: BannerTone.error,
          action: TextButton(onPressed: onMore, child: Text(l.retry)),
        ),
      );
    }
    if (pager.items.isEmpty) return empty;
    return ListView.separated(
      itemCount: pager.items.length + (pager.done ? 0 : 1),
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (_, i) {
        if (i < pager.items.length) return itemBuilder(pager.items[i]);
        return Padding(
          padding: const EdgeInsets.all(Space.lg),
          child: Center(
            child: pager.loading
                ? const CircularProgressIndicator()
                : TextButton(key: const Key('paged.more'), onPressed: onMore, child: Text(pager.error != null ? l.retry : l.loadMore)),
          ),
        );
      },
    );
  }
}

/// Every stock change of one variant, newest first.
class StockHistoryScreen extends ConsumerStatefulWidget {
  const StockHistoryScreen({super.key, required this.productId, required this.variantId});

  final String productId;
  final String variantId;

  @override
  ConsumerState<StockHistoryScreen> createState() => _StockHistoryScreenState();
}

class _StockHistoryScreenState extends ConsumerState<StockHistoryScreen> {
  late final _Pager<StockMovement> _pager;

  @override
  void initState() {
    super.initState();
    final businessId = ref.read(activeBusinessProvider)!.id;
    _pager = _Pager((cursor) => ref.read(catalogRepositoryProvider).movements(businessId, widget.variantId, cursor: cursor));
    _more();
  }

  void _more() => _pager.next(() {
    if (mounted) setState(() {});
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final product = ref.watch(productProvider(widget.productId)).value;
    final variant = product?.variantById(widget.variantId);
    final currency = ref.watch(activeBusinessProvider)?.baseCurrency ?? '';
    final dates = DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag()).add_jm();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.stockHistory),
            if (product != null && variant != null) Text(variantDisplayName(product, variant), style: theme.textTheme.bodySmall),
          ],
        ),
      ),
      body: _PagedList<StockMovement>(
        pager: _pager,
        onMore: _more,
        empty: EmptyState(icon: Icons.history, title: l.noMovements, body: ''),
        itemBuilder: (m) {
          final up = m.quantity > 0;
          return ListTile(
            key: Key('movement.${m.id}'),
            leading: CircleAvatar(
              backgroundColor: up ? AppColors.emerald50 : AppColors.red50,
              child: Icon(up ? Icons.arrow_upward : Icons.arrow_downward, color: up ? AppColors.emerald700 : AppColors.red700, size: 20),
            ),
            title: Text(
              [movementTypeLabel(l, m.type), if (m.reason != null && m.type.startsWith('ADJUSTMENT')) adjustmentReasonLabel(l, m.reason!)].join(' · '),
            ),
            subtitle: Text(
              [
                dates.format(m.occurredAt),
                if (m.createdByName != null) l.byName(m.createdByName!),
                if (m.unitCost != null && (m.type == 'PURCHASE' || m.type == 'INITIAL'))
                  '${l.unitCostLabel}: ${formatMoney(m.unitCost, currency, decimals: 2)}',
                ?m.notes,
              ].join('\n'),
            ),
            isThreeLine: true,
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${up ? '+' : ''}${formatQuantity(m.quantity)}',
                  style: theme.textTheme.titleMedium?.copyWith(color: up ? AppColors.emerald700 : AppColors.red700),
                ),
                Text('→ ${formatQuantity(m.quantityAfter)}', style: theme.textTheme.bodySmall),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Purchases recorded for the business, newest first.
class PurchasesScreen extends ConsumerStatefulWidget {
  const PurchasesScreen({super.key});

  @override
  ConsumerState<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends ConsumerState<PurchasesScreen> {
  late _Pager<Purchase> _pager;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    final businessId = ref.read(activeBusinessProvider)!.id;
    _pager = _Pager((cursor) => ref.read(catalogRepositoryProvider).purchases(businessId, cursor: cursor));
    _more();
  }

  void _more() => _pager.next(() {
    if (mounted) setState(() {});
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final dates = DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag());
    return Scaffold(
      appBar: AppBar(title: Text(l.purchases)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('purchases.add'),
        onPressed: () async {
          await context.push('/products/purchases/new');
          if (mounted) setState(_reset);
        },
        icon: const Icon(Icons.add),
        label: Text(l.recordPurchase),
      ),
      body: _PagedList<Purchase>(
        pager: _pager,
        onMore: _more,
        empty: EmptyState(icon: Icons.local_shipping_outlined, title: l.noPurchases, body: l.noPurchasesBody),
        itemBuilder: (p) => ExpansionTile(
          key: Key('purchase.${p.id}'),
          title: Text('${p.poNumber} · ${p.supplierName ?? l.noSupplier}'),
          subtitle: Text(
            [
              if (p.receivedAt != null) dates.format(p.receivedAt!),
              formatMoney(p.totalCost, p.currency),
              if (!(Fixed.tryParse(p.balanceDue)?.isZero ?? true)) '${l.balanceDue}: ${formatMoney(p.balanceDue, p.currency)}',
            ].join(' · '),
          ),
          children: [
            for (final i in p.items)
              ListTile(
                dense: true,
                title: Text(i.variantName == i.productName ? i.productName : '${i.productName} — ${i.variantName}'),
                subtitle: Text('${formatQuantity(i.quantity)} × ${formatMoney(i.unitCost, p.currency)}'),
                trailing: Text(formatMoney(i.lineTotal, p.currency)),
              ),
            ListTile(dense: true, title: Text(l.amountPaid), trailing: Text(formatMoney(p.amountPaid, p.currency))),
            if (p.notes != null) ListTile(dense: true, title: Text(p.notes!)),
          ],
        ),
      ),
    );
  }
}

final _valuationProvider = FutureProvider.autoDispose<Valuation>(retry: (_, _) => null, (ref) {
  final business = ref.watch(activeBusinessProvider)!;
  return ref.watch(catalogRepositoryProvider).valuation(business.id);
});

/// Value of stock on hand at average cost (docs/FINANCIAL_RULES.md §3).
class StockValueScreen extends ConsumerWidget {
  const StockValueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final value = ref.watch(_valuationProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.stockValue)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(_valuationProvider.future),
        child: ListView(
          padding: const EdgeInsets.all(Space.lg),
          children: [
            value.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(Space.xxl),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => MessageBanner(
                message: errorMessage(l, e),
                tone: BannerTone.error,
                action: TextButton(onPressed: () => ref.invalidate(_valuationProvider), child: Text(l.retry)),
              ),
              data: (v) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.stockValueAtCost, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: Space.xs),
                  Text(formatMoney(v.stockValue, v.currency), key: const Key('valuation.value'), style: theme.textTheme.headlineMedium),
                  const SizedBox(height: Space.sm),
                  Text(l.unitsInStock(formatQuantity(v.totalUnits)), style: theme.textTheme.bodyMedium),
                  const SizedBox(height: Space.lg),
                  if (v.variantsWithNegativeStock > 0) ...[
                    MessageBanner(message: l.negativeStockNote(v.variantsWithNegativeStock), tone: BannerTone.warning),
                    const SizedBox(height: Space.sm),
                  ],
                  if (v.variantsMissingCost > 0) MessageBanner(message: l.missingCostNote(v.variantsMissingCost), tone: BannerTone.warning),
                  const SizedBox(height: Space.lg),
                  Text(l.stockValueExplain, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
