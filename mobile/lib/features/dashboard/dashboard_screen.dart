import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/money.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/message_banner.dart';
import '../auth/application/session_controller.dart';
import '../business/application/business_context.dart';
import '../products/application/catalog_providers.dart';
import '../products/data/models.dart';
import '../products/presentation/product_widgets.dart';

/// Home tab. Shows only real data: stock that needs attention (from the product cache) and,
/// until sales exist (Phase 5), an honest explanation of what will appear here — never sample numbers.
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
    ref.watch(catalogSyncProvider); // keeps the product cache fresh for the cards below
    final hasProducts = ref.watch(hasAnyProductProvider).value ?? false;
    final lowStock = ref.watch(lowStockProductsProvider).value ?? const <Product>[];
    final canWrite = ref.watch(permissionsProvider).contains('products.write');
    final business = ref.watch(activeBusinessProvider);

    if (!hasProducts) {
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
    return ListView(
      padding: const EdgeInsets.all(Space.lg),
      children: [
        Card(
          key: const Key('dashboard.lowStock'),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListTile(
                  title: Text(lowStock.isEmpty ? l.allStockedTitle : l.lowStockTitle, style: Theme.of(context).textTheme.titleMedium),
                  trailing: lowStock.isEmpty
                      ? const Icon(Icons.check_circle_outline, color: AppColors.emerald700)
                      : TextButton(
                          onPressed: () {
                            ref.read(productQueryProvider.notifier).set(const ProductQuery(status: StockStatus.low));
                            context.go('/products');
                          },
                          child: Text(l.seeAll),
                        ),
                ),
                for (final p in lowStock.take(5))
                  ListTile(
                    key: Key('dashboard.low.${p.id}'),
                    leading: ProductThumb(businessId: business!.id, fileId: p.imageFileId, size: 40),
                    title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: StockBadge(status: p.stock.status),
                    subtitle: Text(l.onHandCount(formatQuantity(p.stock.available))),
                    onTap: () => context.push('/products/${p.id}'),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Space.lg),
        Text(l.dashboardEmptyBody, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
      ],
    );
  }
}
