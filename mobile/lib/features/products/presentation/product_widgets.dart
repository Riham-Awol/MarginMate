import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../data/models.dart';

/// Product photo bytes, kept in memory once downloaded (a file id's content never changes).
/// A failed download (e.g. offline) is forgotten when no screen shows it, so it is tried again later.
final productImageProvider = FutureProvider.autoDispose.family<Uint8List, (String, String)>(retry: (_, _) => null, (ref, key) async {
  final (businessId, fileId) = key;
  final bytes = await ref.watch(catalogRepositoryProvider).imageBytes(businessId, fileId);
  ref.keepAlive();
  return bytes;
});

/// Square product photo, or a placeholder icon when there is none or it cannot be loaded.
class ProductThumb extends ConsumerWidget {
  const ProductThumb({super.key, required this.businessId, required this.fileId, this.size = 48});

  final String businessId;
  final String? fileId;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = fileId;
    final placeholder = Icon(Icons.inventory_2_outlined, color: AppColors.navy, size: size * 0.5);
    final bytes = id == null ? null : ref.watch(productImageProvider((businessId, id))).value;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: size,
        height: size,
        color: AppColors.navy50,
        alignment: Alignment.center,
        child: bytes == null
            ? placeholder
            : Image.memory(bytes, width: size, height: size, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (_, _, _) => placeholder),
      ),
    );
  }
}

/// Coloured label for a stock status. Colour is never the only signal: the text says it too.
class StockBadge extends StatelessWidget {
  const StockBadge({super.key, required this.status});

  final StockStatus status;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (fg, bg, text) = switch (status) {
      StockStatus.inStock => (AppColors.emerald700, AppColors.emerald50, l.stockIn),
      StockStatus.low => (AppColors.amber800, AppColors.amber50, l.stockLow),
      StockStatus.out => (AppColors.red700, AppColors.red50, l.stockOut),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: fg, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// A small grey tag such as "Default" or "Archived".
class TagChip extends StatelessWidget {
  const TagChip(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    decoration: BoxDecoration(color: AppColors.navy50, borderRadius: BorderRadius.circular(6)),
    child: Text(text, style: Theme.of(context).textTheme.labelSmall),
  );
}

String adjustmentReasonLabel(AppLocalizations l, String reason) => switch (reason) {
  'DAMAGED' => l.reason_DAMAGED,
  'LOST' => l.reason_LOST,
  'COUNT_CORRECTION' => l.reason_COUNT_CORRECTION,
  'FOUND' => l.reason_FOUND,
  _ => l.reason_OTHER,
};

String movementTypeLabel(AppLocalizations l, String type) => switch (type) {
  'INITIAL' => l.movement_INITIAL,
  'PURCHASE' => l.movement_PURCHASE,
  'SALE' => l.movement_SALE,
  'RETURN_IN' || 'RESTOCK' => l.movement_RETURN,
  'DAMAGED' => l.reason_DAMAGED,
  'ADJUSTMENT_IN' || 'ADJUSTMENT_OUT' => l.movement_ADJUSTMENT,
  _ => l.movement_TRANSFER,
};

/// Variant name for display: the default variant of a simple product has no separate name.
String variantDisplayName(Product p, Variant v) => p.hasVariants ? v.name : p.name;
