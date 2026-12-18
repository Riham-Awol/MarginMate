import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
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

/// One product: photo, details, variants with stock and margin, and the actions allowed for the user.
class ProductDetailScreen extends ConsumerStatefulWidget {
  const ProductDetailScreen({super.key, required this.productId});

  final String productId;

  @override
  ConsumerState<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // Show the cached copy at once, then refresh it from the server when online.
    final business = ref.read(activeBusinessProvider);
    if (business != null) unawaited(ref.read(catalogRepositoryProvider).fetchProduct(business.id, widget.productId).then((_) {}, onError: (_) {}));
  }

  Future<void> _act(Future<void> Function() action, String done, {bool popAfter = false}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      showSnack(context, done);
      if (popAfter) context.pop();
    } on Object catch (e) {
      if (mounted) showSnack(context, errorMessage(AppLocalizations.of(context), e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final business = ref.watch(activeBusinessProvider);
    final product = ref.watch(productProvider(widget.productId));
    final perms = ref.watch(permissionsProvider);
    if (business == null) return const SizedBox.shrink();

    return product.when(
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(errorMessage(l, e))),
      ),
      data: (p) {
        if (p == null) {
          return Scaffold(
            appBar: AppBar(),
            body: EmptyState(icon: Icons.search_off, title: l.errorNotFound, body: ''),
          );
        }
        final repo = ref.read(catalogRepositoryProvider);
        final canWrite = perms.contains('products.write');
        final canAdjust = perms.contains('inventory.adjust');
        final canSeeCosts = perms.contains('costs.read');

        return Scaffold(
          appBar: AppBar(
            title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            actions: [
              if (canWrite)
                IconButton(
                  key: const Key('product.edit'),
                  tooltip: l.editProduct,
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: _busy ? null : () => context.push('/products/${p.id}/edit'),
                ),
              if (canWrite)
                PopupMenuButton<String>(
                  key: const Key('product.menu'),
                  enabled: !_busy,
                  onSelected: (action) async {
                    switch (action) {
                      case 'archive':
                        if (await confirmDialog(context, message: l.archiveProductConfirm, confirmLabel: l.archive)) {
                          await _act(() => repo.setArchived(business.id, p.id, archived: true), l.productArchived);
                        }
                      case 'unarchive':
                        await _act(() async {
                          await repo.setArchived(business.id, p.id, archived: false);
                          ref.invalidate(entitlementsProvider);
                        }, l.productRestored);
                      case 'delete':
                        if (await confirmDialog(context, message: l.deleteProductConfirm, confirmLabel: l.delete, destructive: true)) {
                          await _act(
                            () async {
                              await repo.deleteProduct(business.id, p.id);
                              ref.invalidate(entitlementsProvider);
                            },
                            l.productDeleted,
                            popAfter: true,
                          );
                        }
                    }
                  },
                  itemBuilder: (_) => [
                    if (p.isArchived) PopupMenuItem(value: 'unarchive', child: Text(l.unarchive)) else PopupMenuItem(value: 'archive', child: Text(l.archive)),
                    PopupMenuItem(value: 'delete', child: Text(l.deleteProduct)),
                  ],
                ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              try {
                await repo.fetchProduct(business.id, p.id);
              } on Object catch (e) {
                if (context.mounted) showSnack(context, errorMessage(l, e));
              }
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.xxl),
              children: [
                if (_busy) const LinearProgressIndicator(),
                _Header(product: p, businessId: business.id),
                const SizedBox(height: Space.lg),
                if (canAdjust && !p.isArchived)
                  Wrap(
                    spacing: Space.sm,
                    runSpacing: Space.sm,
                    children: [
                      FilledButton.tonalIcon(
                        key: const Key('product.adjust'),
                        onPressed: () => context.push('/products/${p.id}/adjust'),
                        icon: const Icon(Icons.tune),
                        label: Text(l.adjustStock),
                      ),
                      if (canSeeCosts)
                        FilledButton.tonalIcon(
                          key: const Key('product.purchase'),
                          onPressed: () => context.push('/products/purchases/new?product=${p.id}'),
                          icon: const Icon(Icons.local_shipping_outlined),
                          label: Text(l.recordPurchase),
                        ),
                    ],
                  ),
                const SizedBox(height: Space.lg),
                if (p.hasVariants) Text(l.variantsTitle, style: Theme.of(context).textTheme.titleMedium),
                for (final v in [...p.activeVariants, ...p.variants.where((v) => v.isArchived)])
                  _VariantCard(product: p, variant: v, showCosts: canSeeCosts, canWrite: canWrite),
                if (canWrite && p.hasVariants && !p.isArchived)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const Key('product.addVariant'),
                      onPressed: () => context.push('/products/${p.id}/variants/new'),
                      icon: const Icon(Icons.add),
                      label: Text(l.addVariant),
                    ),
                  ),
                if (p.description case final d? when d.isNotEmpty) ...[
                  const SizedBox(height: Space.lg),
                  Text(l.descriptionLabel, style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: Space.xs),
                  Text(d),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.product, required this.businessId});

  final Product product;
  final String businessId;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final p = product;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProductThumb(businessId: businessId, fileId: p.imageFileId, size: 96),
        const SizedBox(width: Space.lg),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(p.name, style: theme.textTheme.titleLarge),
              const SizedBox(height: Space.xs),
              Wrap(
                spacing: Space.sm,
                runSpacing: Space.xs,
                children: [
                  StockBadge(status: p.stock.status),
                  if (p.isArchived) TagChip(l.archivedTag),
                ],
              ),
              const SizedBox(height: Space.sm),
              Text('${l.categoryLabel}: ${p.categoryName ?? l.noCategory}', style: theme.textTheme.bodySmall),
              Text('${l.supplierLabel}: ${p.supplierName ?? l.noSupplier}', style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _VariantCard extends StatelessWidget {
  const _VariantCard({required this.product, required this.variant, required this.showCosts, required this.canWrite});

  final Product product;
  final Variant variant;
  final bool showCosts;
  final bool canWrite;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final v = variant;
    final price = Fixed.tryParse(v.sellingPrice);
    final cost = Fixed.tryParse(v.avgUnitCost);
    final margin = (price != null && cost != null && showCosts) ? price.marginPercentAgainst(cost) : null;

    Widget fact(String label, String value, {Key? key}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
          ),
          Text(value, key: key, style: theme.textTheme.bodyMedium),
        ],
      ),
    );

    return Card(
      key: Key('variant.${v.id}'),
      margin: const EdgeInsets.only(top: Space.sm),
      child: Padding(
        padding: const EdgeInsets.all(Space.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (product.hasVariants)
              Row(
                children: [
                  Expanded(child: Text(v.name, style: theme.textTheme.titleSmall)),
                  if (v.isDefault) TagChip(l.defaultVariantTag),
                  if (v.isArchived) ...[const SizedBox(width: Space.xs), TagChip(l.archivedTag)],
                ],
              ),
            fact(l.sellingPrice, formatMoney(v.sellingPrice, v.currency), key: Key('variant.${v.id}.price')),
            if (showCosts && v.avgUnitCost != null) fact(l.avgCost, formatMoney(v.avgUnitCost, v.currency)),
            if (margin != null) fact(l.marginLabel, '$margin%', key: Key('variant.${v.id}.margin')),
            fact(l.onHand, formatQuantity(v.stock.onHand), key: Key('variant.${v.id}.onHand')),
            if (v.stock.reserved != 0) fact(l.reserved, formatQuantity(v.stock.reserved)),
            fact(l.available, formatQuantity(v.stock.available)),
            if (v.lowStockThreshold > 0) fact(l.lowStockThresholdLabel, formatQuantity(v.lowStockThreshold)),
            if (v.sku != null) fact(l.skuLabel, v.sku!),
            if (v.barcode != null) fact(l.barcodeLabel, v.barcode!),
            Wrap(
              spacing: Space.xs,
              children: [
                TextButton(
                  key: Key('variant.${v.id}.history'),
                  onPressed: () => context.push('/products/${product.id}/history/${v.id}'),
                  child: Text(l.stockHistory),
                ),
                if (canWrite && product.hasVariants)
                  TextButton(
                    key: Key('variant.${v.id}.edit'),
                    onPressed: () => context.push('/products/${product.id}/variants/${v.id}/edit'),
                    child: Text(l.editVariant),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
