import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/utils/money.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../business/application/business_context.dart';
import '../application/catalog_providers.dart';
import '../data/models.dart';
import 'product_widgets.dart';

/// Products tab: searchable, filterable catalogue read from this phone's cache.
class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.text = ref.read(productQueryProvider).search;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _setQuery(ProductQuery q) => ref.read(productQueryProvider.notifier).set(q);

  Future<void> _refresh() async {
    try {
      await ref.read(catalogSyncProvider.notifier).refresh();
    } on Object catch (e) {
      if (mounted) showSnack(context, errorMessage(AppLocalizations.of(context), e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final business = ref.watch(activeBusinessProvider);
    if (business == null) return const SizedBox.shrink();
    ref.watch(catalogSyncProvider); // first download
    final perms = ref.watch(permissionsProvider);
    final canWrite = perms.contains('products.write');
    final canSeeCosts = perms.contains('costs.read');
    final query = ref.watch(productQueryProvider);
    final products = ref.watch(productsProvider);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final entitlements = ref.watch(entitlementsProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.navProducts),
        actions: [
          IconButton(
            key: const Key('products.scan'),
            tooltip: l.scanBarcode,
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: () => context.push('/products/scan'),
          ),
          if (canSeeCosts)
            PopupMenuButton<String>(
              key: const Key('products.menu'),
              onSelected: (route) => context.push(route),
              itemBuilder: (_) => [
                if (perms.contains('inventory.adjust')) PopupMenuItem(value: '/products/purchases', child: Text(l.purchases)),
                PopupMenuItem(value: '/products/stock-value', child: Text(l.stockValue)),
              ],
            ),
        ],
      ),
      floatingActionButton: canWrite
          ? FloatingActionButton.extended(
              key: const Key('products.add'),
              onPressed: () => context.push('/products/new'),
              icon: const Icon(Icons.add),
              label: Text(l.addProduct),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, 0),
            child: TextField(
              key: const Key('products.search'),
              controller: _search,
              onChanged: (v) => _setQuery(query.copyWith(search: v)),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l.searchProductsHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: query.search.isEmpty
                    ? null
                    : IconButton(
                        tooltip: l.clearSearch,
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _search.clear();
                          _setQuery(query.copyWith(search: ''));
                        },
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, 0),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('products.categories'),
                    onPressed: () => context.push('/products/categories'),
                    icon: const Icon(Icons.folder_outlined),
                    label: Text(l.categories, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
                if (canWrite) ...[
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('products.suppliers'),
                      onPressed: () => context.push('/products/suppliers'),
                      icon: const Icon(Icons.local_shipping_outlined),
                      label: Text(l.suppliers, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: Space.lg, vertical: Space.sm),
              children: [
                for (final (key, label, status, archived) in [
                  ('all', l.filterAll, null, false),
                  ('low', l.stockLow, StockStatus.low, false),
                  ('out', l.stockOut, StockStatus.out, false),
                  ('archived', l.archivedFilter, null, true),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: Space.sm),
                    child: ChoiceChip(
                      key: Key('products.filter.$key'),
                      label: Text(label),
                      selected: query.status == status && query.archived == archived,
                      onSelected: (_) => _setQuery(query.copyWith(status: () => status, archived: archived)),
                    ),
                  ),
                if (categories.isNotEmpty)
                  _CategoryFilter(
                    categories: categories,
                    selected: query.categoryId,
                    onChanged: (id) => _setQuery(query.copyWith(categoryId: () => id)),
                  ),
              ],
            ),
          ),
          if (entitlements?.maxActiveProducts case final max?)
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.xs),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  l.productUsage(entitlements!.activeProducts, max),
                  key: const Key('products.usage'),
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: entitlements.activeProducts >= max ? AppColors.red700 : AppColors.textSecondary),
                ),
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: products.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => ListView(
                  children: [Padding(padding: const EdgeInsets.all(Space.xl), child: Text(errorMessage(l, e)))],
                ),
                data: (list) => list.isEmpty ? _Empty(canWrite: canWrite) : _ProductList(products: list, businessId: business.id),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryFilter extends StatelessWidget {
  const _CategoryFilter({required this.categories, required this.selected, required this.onChanged});

  final List<Category> categories;
  final String? selected;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final current = categories.where((c) => c.id == selected).firstOrNull;
    return PopupMenuButton<String?>(
      key: const Key('products.filter.category'),
      onSelected: onChanged,
      itemBuilder: (_) => [
        PopupMenuItem<String?>(value: null, child: Text(l.allCategories)),
        for (final c in categories) PopupMenuItem<String?>(value: c.id, child: Text(c.name)),
      ],
      child: Chip(
        avatar: const Icon(Icons.folder_outlined, size: 18),
        label: Text(current?.name ?? l.allCategories),
        backgroundColor: current == null ? null : AppColors.navy50,
      ),
    );
  }
}

class _Empty extends ConsumerWidget {
  const _Empty({required this.canWrite});

  final bool canWrite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final hasAny = ref.watch(hasAnyProductProvider).value ?? false;
    // A ListView so pull-to-refresh works on an empty page.
    return ListView(
      children: [
        SizedBox(
          height: 420,
          child: hasAny
              ? EmptyState(key: const Key('products.noMatch'), icon: Icons.search_off, title: l.noProductsMatch, body: '')
              : EmptyState(
                  key: const Key('products.empty'),
                  icon: Icons.inventory_2_outlined,
                  title: l.noProductsTitle,
                  body: l.noProductsBody,
                  action: canWrite ? FilledButton(onPressed: () => context.push('/products/new'), child: Text(l.addFirstProduct)) : null,
                ),
        ),
      ],
    );
  }
}

class _ProductList extends StatelessWidget {
  const _ProductList({required this.products, required this.businessId});

  final List<Product> products;
  final String businessId;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: products.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final p = products[i];
        final price = p.priceRange;
        final priceText = price == null
            ? '—'
            : price.isSingle
            ? formatMoney(price.min, p.currency)
            : '${formatMoney(price.min, p.currency)} – ${groupDigits(price.max)}';
        return ListTile(
          key: Key('product.${p.id}'),
          onTap: () => context.push('/products/${p.id}'),
          leading: ProductThumb(businessId: businessId, fileId: p.imageFileId),
          title: Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: Text(
            [priceText, if (p.hasVariants) l.variantsCount(p.activeVariants.length), ?p.categoryName].join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(formatQuantity(p.stock.available), style: theme.textTheme.titleMedium),
              const SizedBox(height: 2),
              StockBadge(status: p.stock.status),
            ],
          ),
        );
      },
    );
  }
}
