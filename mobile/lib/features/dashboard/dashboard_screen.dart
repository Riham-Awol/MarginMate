import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/error_messages.dart';
import '../../core/utils/money.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/message_banner.dart';
import '../auth/application/session_controller.dart';
import '../business/application/business_context.dart';
import '../products/application/catalog_providers.dart';
import '../products/data/models.dart';
import '../products/presentation/product_widgets.dart';
import 'application/dashboard_providers.dart';
import 'application/dashboard_stats.dart';
import 'presentation/dashboard_charts.dart';

/// Home tab: key numbers and graphs. Shows only what the business has recorded, never sample
/// numbers. Sales and profit join once sales can be recorded (Phase 5).
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final session = ref.watch(sessionControllerProvider);
    if (session is! SignedIn) return const SizedBox.shrink();
    final business = session.activeBusiness;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.greeting(session.user.firstName), style: Theme.of(context).textTheme.titleLarge),
            if (business != null) Text(business.name, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
      body: Column(
        children: [
          if (!session.user.emailVerified)
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, 0),
              child: MessageBanner(
                key: const Key('dashboard.verifyBanner'),
                message: l.verifyBannerText,
                tone: BannerTone.warning,
                action: TextButton(onPressed: () => context.push('/verify-email'), child: Text(l.verifyNow)),
              ),
            ),
          const Expanded(child: _DashboardBody()),
        ],
      ),
    );
  }
}

class _DashboardBody extends ConsumerWidget {
  const _DashboardBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sync = ref.watch(catalogSyncProvider); // keeps the product cache fresh for the cards below
    final hasProducts = ref.watch(hasAnyProductProvider).value ?? false;
    final stats = ref.watch(dashboardStatsProvider);
    final permissions = ref.watch(permissionsProvider);
    final canWrite = permissions.contains('products.write');
    final showCosts = permissions.contains('costs.read');

    if (!hasProducts || stats == null) {
      // On a new phone the products are still downloading: don't claim there are none.
      if (sync.isLoading) return const Center(child: CircularProgressIndicator());
      return EmptyState(
        key: const Key('dashboard.empty'),
        icon: Icons.insights_outlined,
        title: l.dashboardEmptyTitle,
        body: l.dashboardEmptyBody,
        action: canWrite
            ? FilledButton(key: const Key('dashboard.addFirstProduct'), onPressed: () => context.push('/products/new'), child: Text(l.addFirstProduct))
            : null,
      );
    }

    Future<void> refresh() async {
      ref.invalidate(movementDaysProvider);
      try {
        await ref.read(catalogSyncProvider.notifier).refresh();
      } on Object catch (e) {
        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessage(l, e))));
      }
    }

    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        padding: const EdgeInsets.all(Space.lg),
        children: [
          _KeyNumbers(stats: stats, showCosts: showCosts),
          const SizedBox(height: Space.md),
          _StockHealthCard(stats: stats),
          const SizedBox(height: Space.md),
          const _MovementCard(),
          if (stats.categories.length > 1 || canWrite) ...[const SizedBox(height: Space.md), _CategoryCard(stats: stats, showCosts: showCosts)],
          if (showCosts && stats.margins.isNotEmpty) ...[const SizedBox(height: Space.md), _MarginCard(margins: stats.margins)],
          const SizedBox(height: Space.lg),
          Text(l.salesChartsNote, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

void _openProducts(BuildContext context, WidgetRef ref, ProductQuery query) {
  ref.read(productQueryProvider.notifier).set(query);
  context.go('/products');
}

class _KeyNumbers extends ConsumerWidget {
  const _KeyNumbers({required this.stats, required this.showCosts});

  final DashboardStats stats;
  final bool showCosts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final currency = ref.watch(activeBusinessProvider)?.baseCurrency ?? '';
    final profit = stats.possibleProfit;
    void allProducts() => _openProducts(context, ref, const ProductQuery());

    Widget pair(Widget a, Widget b) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: a),
          const SizedBox(width: Space.md),
          Expanded(child: b),
        ],
      ),
    );
    final products = StatTile(key: const Key('dashboard.products'), label: l.navProducts, value: formatQuantity(stats.activeProducts), onTap: allProducts);
    final units = StatTile(key: const Key('dashboard.units'), label: l.onHand, value: formatQuantity(stats.unitsOnHand), onTap: allProducts);
    if (!showCosts) return pair(products, units);

    return Column(
      children: [
        pair(
          StatTile(
            key: const Key('dashboard.stockValue'),
            label: l.stockValue,
            value: formatMoney(stats.stockValue.toFixed(2), currency, decimals: 0),
            note: l.unitsInStock(formatQuantity(stats.unitsOnHand)),
            onTap: () => context.push('/products/stock-value'),
          ),
          StatTile(
            key: const Key('dashboard.possibleProfit'),
            label: l.possibleProfit,
            value: formatMoney(profit?.toFixed(2), currency, decimals: 0),
            negative: profit?.isNegative ?? false,
            note: stats.itemsWithoutCost > 0 ? l.itemsWithoutCost(stats.itemsWithoutCost) : null,
          ),
        ),
        const SizedBox(height: Space.md),
        pair(
          StatTile(
            key: const Key('dashboard.averageMargin'),
            label: l.averageMargin,
            value: stats.averageMargin == null ? '—' : '${stats.averageMargin}%',
            negative: stats.averageMargin?.startsWith('-') ?? false,
            note: l.averageMarginNote,
          ),
          products,
        ),
      ],
    );
  }
}

/// How many products are in stock, low or out, and the first few that need attention.
class _StockHealthCard extends ConsumerWidget {
  const _StockHealthCard({required this.stats});

  final DashboardStats stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final business = ref.watch(activeBusinessProvider);
    final lowStock = ref.watch(lowStockProductsProvider).value ?? const <Product>[];

    Widget count(StockStatus status, int n) => Expanded(
      child: InkWell(
        key: Key('dashboard.status.${status.code}'),
        onTap: () => _openProducts(context, ref, ProductQuery(status: status)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.sm),
          child: Column(
            children: [
              Text(formatQuantity(n), style: text.titleLarge),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: StockBadge(status: status),
              ),
            ],
          ),
        ),
      ),
    );

    return ChartCard(
      key: const Key('dashboard.lowStock'),
      title: l.stockHealthTitle,
      trailing: lowStock.isEmpty ? const Icon(Icons.check_circle_outline, color: AppColors.emerald700) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (stats.activeProducts > 0) StockStatusBar(stats: stats),
          const SizedBox(height: Space.sm),
          Row(children: [count(StockStatus.inStock, stats.inStock), count(StockStatus.low, stats.low), count(StockStatus.out, stats.out)]),
          for (final p in lowStock.take(5))
            ListTile(
              key: Key('dashboard.low.${p.id}'),
              contentPadding: EdgeInsets.zero,
              leading: ProductThumb(businessId: business!.id, fileId: p.imageFileId, size: 40),
              title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: StockBadge(status: p.stock.status),
              subtitle: Text(l.onHandCount(formatQuantity(p.stock.available))),
              onTap: () => context.push('/products/${p.id}'),
            ),
        ],
      ),
    );
  }
}

class _MovementCard extends ConsumerWidget {
  const _MovementCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final days = ref.watch(movementDaysProvider);
    return ChartCard(
      key: const Key('dashboard.movement'),
      title: l.stockMovementTitle,
      child: switch (days) {
        AsyncValue(:final value?) => MovementChart(days: value),
        AsyncError(:final error) => MessageBanner(
          message: errorMessage(l, error),
          tone: BannerTone.warning,
          action: TextButton(onPressed: () => ref.invalidate(movementDaysProvider), child: Text(l.retry)),
        ),
        _ => const SizedBox(height: 140, child: Center(child: CircularProgressIndicator())),
      },
    );
  }
}

class _CategoryCard extends ConsumerWidget {
  const _CategoryCard({required this.stats, required this.showCosts});

  static const _shown = 5;

  final DashboardStats stats;
  final bool showCosts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final currency = ref.watch(activeBusinessProvider)?.baseCurrency ?? '';
    // Without costs (hidden or never entered) every value is zero, so compare units instead.
    final byValue = showCosts && !stats.stockValue.isZero;
    final title = byValue ? l.stockValueByCategory : l.unitsByCategory;

    if (stats.categories.length < 2) {
      return ChartCard(
        key: const Key('dashboard.categories'),
        title: title,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.categoriesChartHint, style: Theme.of(context).textTheme.bodyMedium),
            TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => context.push('/products/categories'),
              child: Text(l.categories),
            ),
          ],
        ),
      );
    }

    final fits = stats.categories.length <= _shown;
    final top = stats.categories.take(fits ? _shown : _shown - 1).toList();
    final rest = stats.categories.skip(top.length);
    final rows = [
      for (final c in top) (label: c.name ?? l.noCategory, id: c.categoryId, units: c.units, value: c.value),
      if (rest.isNotEmpty)
        (label: l.otherCategories, id: null, units: rest.fold(0, (a, c) => a + c.units), value: rest.fold(Fixed.zero, (a, c) => a + c.value)),
    ];
    double size(({String label, String? id, int units, Fixed value}) r) => byValue ? r.value.units.toDouble() : r.units.toDouble();
    final largest = rows.map(size).reduce((a, b) => a > b ? a : b);

    return ChartCard(
      key: const Key('dashboard.categories'),
      title: title,
      child: Column(
        children: [
          for (final r in rows)
            BarRow(
              label: r.label,
              value: byValue ? formatMoney(r.value.toFixed(2), currency, decimals: 0) : formatQuantity(r.units),
              fraction: size(r) / largest,
              onTap: r.id == null ? null : () => _openProducts(context, ref, ProductQuery(categoryId: r.id)),
            ),
        ],
      ),
    );
  }
}

/// The five best or worst margins. Bars run from 0 to 100%.
class _MarginCard extends StatefulWidget {
  const _MarginCard({required this.margins});

  /// Highest first.
  final List<ProductMargin> margins;

  @override
  State<_MarginCard> createState() => _MarginCardState();
}

class _MarginCardState extends State<_MarginCard> {
  static const _shown = 5;
  bool _lowest = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final all = widget.margins;
    final choice = all.length > _shown;
    final rows = (choice && _lowest ? all.reversed : all).take(_shown);
    return ChartCard(
      key: const Key('dashboard.margins'),
      title: l.marginByProduct,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (choice) ...[
            SegmentedButton<bool>(
              key: const Key('dashboard.marginOrder'),
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: false, label: Text(l.highestMargin)),
                ButtonSegment(value: true, label: Text(l.lowestMargin)),
              ],
              selected: {_lowest},
              onSelectionChanged: (s) => setState(() => _lowest = s.single),
            ),
            const SizedBox(height: Space.sm),
          ],
          for (final m in rows)
            BarRow(
              key: Key('dashboard.margin.${m.product.id}'),
              label: m.product.name,
              value: '${m.percent}%',
              fraction: m.value / 100,
              negative: m.value < 0,
              onTap: () => context.push('/products/${m.product.id}'),
            ),
        ],
      ),
    );
  }
}
