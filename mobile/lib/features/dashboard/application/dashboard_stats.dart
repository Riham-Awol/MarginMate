import '../../../core/utils/money.dart';
import '../../products/data/models.dart';

/// One bar of "stock by category". A null [name] is the "no category" group.
class CategoryStock {
  const CategoryStock({required this.categoryId, required this.name, required this.units, required this.value});

  final String? categoryId;
  final String? name;
  final int units;

  /// Units on hand × average cost.
  final Fixed value;
}

class ProductMargin {
  const ProductMargin({required this.product, required this.percent});

  final Product product;

  /// Percentage with one decimal, e.g. "35.0" or "-12.5".
  final String percent;

  double get value => double.parse(percent);
}

/// The Home tab's numbers, worked out from the product cache so they also show offline.
///
/// Stock value follows docs/FINANCIAL_RULES.md §2 exactly like the server's valuation (archived
/// products still hold stock, negative stock adds nothing), so it matches the Stock value screen.
/// Counts and margins cover active products only: those are the ones being sold.
class DashboardStats {
  const DashboardStats({
    required this.activeProducts,
    required this.unitsOnHand,
    required this.inStock,
    required this.low,
    required this.out,
    required this.stockValue,
    required this.possibleProfit,
    required this.averageMargin,
    required this.itemsWithoutCost,
    required this.categories,
    required this.margins,
  });

  final int activeProducts;
  final int unitsOnHand;
  final int inStock;
  final int low;
  final int out;

  final Fixed stockValue;

  /// Selling price minus average cost of everything on hand. Null when nothing on hand has a cost.
  final Fixed? possibleProfit;

  /// [possibleProfit] as a percentage of the selling prices.
  final String? averageMargin;

  /// Active items on hand left out of the profit and margin because no cost was entered.
  final int itemsWithoutCost;

  /// Largest value first, then most units. Groups without stock are left out.
  final List<CategoryStock> categories;

  /// Highest margin first. Products without a cost are left out.
  final List<ProductMargin> margins;

  factory DashboardStats.from({required List<Product> active, required List<Product> archived}) {
    var units = 0;
    var value = Fixed.zero;
    final groups = <String?, CategoryStock>{};
    for (final p in active.followedBy(archived)) {
      // The name is null once a category is deleted; those products count as uncategorised.
      final categoryId = p.categoryName == null ? null : p.categoryId;
      for (final v in p.variants) {
        final n = v.stock.onHand;
        if (n <= 0) continue;
        final worth = (Fixed.tryParse(v.avgUnitCost) ?? Fixed.zero).timesInt(n);
        final group = groups[categoryId];
        groups[categoryId] = CategoryStock(
          categoryId: categoryId,
          name: p.categoryName,
          units: (group?.units ?? 0) + n,
          value: (group?.value ?? Fixed.zero) + worth,
        );
        units += n;
        value += worth;
      }
    }

    var sales = Fixed.zero;
    var costs = Fixed.zero;
    var withoutCost = 0;
    final margins = <ProductMargin>[];
    for (final p in active) {
      // One of each variant, so a product with sizes gets a single margin.
      var price = Fixed.zero;
      var cost = Fixed.zero;
      for (final v in p.activeVariants) {
        final vPrice = Fixed.tryParse(v.sellingPrice);
        final vCost = Fixed.tryParse(v.avgUnitCost);
        final n = v.stock.onHand;
        if (vPrice == null || vCost == null || vCost.isZero) {
          if (n > 0) withoutCost++;
          continue;
        }
        price += vPrice;
        cost += vCost;
        if (n > 0) {
          sales += vPrice.timesInt(n);
          costs += vCost.timesInt(n);
        }
      }
      final percent = price.marginPercentAgainst(cost);
      if (percent != null) margins.add(ProductMargin(product: p, percent: percent));
    }

    int count(StockStatus s) => active.where((p) => p.stock.status == s).length;
    return DashboardStats(
      activeProducts: active.length,
      unitsOnHand: units,
      inStock: count(StockStatus.inStock),
      low: count(StockStatus.low),
      out: count(StockStatus.out),
      stockValue: value,
      possibleProfit: costs.isZero ? null : sales - costs,
      averageMargin: sales.marginPercentAgainst(costs),
      itemsWithoutCost: withoutCost,
      categories: groups.values.toList()
        ..sort((a, b) {
          final byValue = b.value.compareTo(a.value);
          return byValue != 0 ? byValue : b.units.compareTo(a.units);
        }),
      margins: margins..sort((a, b) => b.value.compareTo(a.value)),
    );
  }
}

/// Units that came in and went out on one day (business timezone).
class MovementDay {
  const MovementDay({required this.date, required this.added, required this.removed});

  final DateTime date;
  final int added;
  final int removed;

  factory MovementDay.fromJson(Map<String, dynamic> j) =>
      MovementDay(date: DateTime.parse(j['date'] as String), added: (j['added'] as num).toInt(), removed: (j['removed'] as num).toInt());
}
