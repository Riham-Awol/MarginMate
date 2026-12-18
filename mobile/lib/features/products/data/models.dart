/// Catalogue and inventory models, parsed from the API (see docs/API.md §2.4–2.5).
/// Money stays a decimal string; see `core/utils/money.dart` for arithmetic.
library;

enum StockStatus {
  inStock('IN'),
  low('LOW'),
  out('OUT');

  const StockStatus(this.code);
  final String code;

  static StockStatus parse(String? code) => values.firstWhere((s) => s.code == code, orElse: () => StockStatus.out);
}

class StockSummary {
  const StockSummary({required this.onHand, required this.reserved, required this.available, required this.quarantine, required this.status});

  final int onHand;
  final int reserved;
  final int available;
  final int quarantine;
  final StockStatus status;

  factory StockSummary.fromJson(Map<String, dynamic> j) => StockSummary(
    onHand: (j['onHand'] as num).toInt(),
    reserved: (j['reserved'] as num? ?? 0).toInt(),
    available: (j['available'] as num).toInt(),
    quarantine: (j['quarantine'] as num? ?? 0).toInt(),
    status: StockStatus.parse(j['status'] as String?),
  );
}

class Variant {
  const Variant({
    required this.id,
    required this.productId,
    required this.name,
    required this.attributes,
    this.sku,
    this.barcode,
    required this.sellingPrice,
    required this.currency,
    this.purchaseCost,
    this.avgUnitCost,
    required this.lowStockThreshold,
    required this.isDefault,
    required this.isArchived,
    required this.stock,
    required this.version,
  });

  final String id;
  final String productId;
  final String name;
  final Map<String, String> attributes;
  final String? sku;
  final String? barcode;
  final String sellingPrice;
  final String currency;

  /// Only present for people allowed to see costs.
  final String? purchaseCost;
  final String? avgUnitCost;
  final int lowStockThreshold;
  final bool isDefault;
  final bool isArchived;
  final StockSummary stock;
  final int version;

  factory Variant.fromJson(Map<String, dynamic> j) => Variant(
    id: j['id'] as String,
    productId: j['productId'] as String,
    name: j['name'] as String,
    attributes: {for (final e in ((j['attributes'] as Map<String, dynamic>?) ?? const {}).entries) e.key: '${e.value}'},
    sku: j['sku'] as String?,
    barcode: j['barcode'] as String?,
    sellingPrice: j['sellingPrice'] as String,
    currency: j['currency'] as String,
    purchaseCost: j['purchaseCost'] as String?,
    avgUnitCost: j['avgUnitCost'] as String?,
    lowStockThreshold: (j['lowStockThreshold'] as num? ?? 0).toInt(),
    isDefault: j['isDefault'] as bool? ?? false,
    isArchived: j['isArchived'] as bool? ?? false,
    stock: StockSummary.fromJson(j['stock'] as Map<String, dynamic>),
    version: (j['version'] as num).toInt(),
  );
}

class PriceRange {
  const PriceRange(this.min, this.max);
  final String min;
  final String max;
  bool get isSingle => min == max;
}

class Product {
  const Product({
    required this.id,
    required this.name,
    this.description,
    this.categoryId,
    this.categoryName,
    this.supplierId,
    this.supplierName,
    this.imageFileId,
    required this.hasVariants,
    required this.isArchived,
    required this.variants,
    required this.stock,
    this.priceRange,
    required this.version,
    required this.json,
  });

  final String id;
  final String name;
  final String? description;
  final String? categoryId;
  final String? categoryName;
  final String? supplierId;
  final String? supplierName;
  final String? imageFileId;
  final bool hasVariants;
  final bool isArchived;
  final List<Variant> variants;
  final StockSummary stock;
  final PriceRange? priceRange;
  final int version;

  /// The server representation, kept for the offline cache.
  final Map<String, dynamic> json;

  List<Variant> get activeVariants => [
    for (final v in variants)
      if (!v.isArchived) v,
  ];

  Variant get defaultVariant => variants.firstWhere((v) => v.isDefault, orElse: () => variants.first);

  Variant? variantById(String id) => variants.where((v) => v.id == id).firstOrNull;

  String get currency => variants.isEmpty ? '' : variants.first.currency;

  factory Product.fromJson(Map<String, dynamic> j) {
    final range = j['priceRange'] as Map<String, dynamic>?;
    return Product(
      id: j['id'] as String,
      name: j['name'] as String,
      description: j['description'] as String?,
      categoryId: j['categoryId'] as String?,
      categoryName: j['categoryName'] as String?,
      supplierId: j['supplierId'] as String?,
      supplierName: j['supplierName'] as String?,
      imageFileId: j['imageFileId'] as String?,
      hasVariants: j['hasVariants'] as bool? ?? false,
      isArchived: j['isArchived'] as bool? ?? false,
      variants: [for (final v in (j['variants'] as List<dynamic>)) Variant.fromJson(v as Map<String, dynamic>)],
      stock: StockSummary.fromJson(j['stock'] as Map<String, dynamic>),
      priceRange: range == null ? null : PriceRange(range['min'] as String, range['max'] as String),
      version: (j['version'] as num).toInt(),
      json: j,
    );
  }
}

class Category {
  const Category({required this.id, required this.name, required this.sortOrder, required this.productCount, required this.version});

  final String id;
  final String name;
  final int sortOrder;
  final int productCount;
  final int version;

  factory Category.fromJson(Map<String, dynamic> j) => Category(
    id: j['id'] as String,
    name: j['name'] as String,
    sortOrder: (j['sortOrder'] as num? ?? 0).toInt(),
    productCount: (j['productCount'] as num? ?? 0).toInt(),
    version: (j['version'] as num).toInt(),
  );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'sortOrder': sortOrder, 'productCount': productCount, 'version': version};
}

class Supplier {
  const Supplier({required this.id, required this.name, this.phone, this.email, this.address, this.notes, required this.version});

  final String id;
  final String name;
  final String? phone;
  final String? email;
  final String? address;
  final String? notes;
  final int version;

  factory Supplier.fromJson(Map<String, dynamic> j) => Supplier(
    id: j['id'] as String,
    name: j['name'] as String,
    phone: j['phone'] as String?,
    email: j['email'] as String?,
    address: j['address'] as String?,
    notes: j['notes'] as String?,
    version: (j['version'] as num).toInt(),
  );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'phone': phone, 'email': email, 'address': address, 'notes': notes, 'version': version};
}

class StockMovement {
  const StockMovement({
    required this.id,
    required this.type,
    required this.quantity,
    required this.quantityBefore,
    required this.quantityAfter,
    this.unitCost,
    this.reason,
    this.notes,
    this.createdByName,
    required this.occurredAt,
  });

  final String id;

  /// INITIAL | PURCHASE | SALE | RETURN | ADJUSTMENT | …
  final String type;
  final int quantity;
  final int quantityBefore;
  final int quantityAfter;
  final String? unitCost;
  final String? reason;
  final String? notes;
  final String? createdByName;
  final DateTime occurredAt;

  factory StockMovement.fromJson(Map<String, dynamic> j) => StockMovement(
    id: j['id'] as String,
    type: j['type'] as String,
    quantity: (j['quantity'] as num).toInt(),
    quantityBefore: (j['quantityBefore'] as num).toInt(),
    quantityAfter: (j['quantityAfter'] as num).toInt(),
    unitCost: j['unitCost'] as String?,
    reason: j['reason'] as String?,
    notes: j['notes'] as String?,
    createdByName: j['createdByName'] as String?,
    occurredAt: DateTime.parse(j['occurredAt'] as String).toLocal(),
  );
}

class PurchaseItem {
  const PurchaseItem({required this.productName, required this.variantName, required this.quantity, required this.unitCost, required this.lineTotal});

  final String productName;
  final String variantName;
  final int quantity;
  final String unitCost;
  final String lineTotal;

  factory PurchaseItem.fromJson(Map<String, dynamic> j) => PurchaseItem(
    productName: j['productName'] as String,
    variantName: j['variantName'] as String,
    quantity: (j['quantity'] as num).toInt(),
    unitCost: j['unitCost'] as String,
    lineTotal: j['lineTotal'] as String,
  );
}

class Purchase {
  const Purchase({
    required this.id,
    required this.poNumber,
    this.supplierName,
    required this.currency,
    required this.totalCost,
    required this.amountPaid,
    required this.balanceDue,
    this.receivedAt,
    this.notes,
    required this.items,
  });

  final String id;
  final String poNumber;
  final String? supplierName;
  final String currency;
  final String totalCost;
  final String amountPaid;
  final String balanceDue;
  final DateTime? receivedAt;
  final String? notes;
  final List<PurchaseItem> items;

  factory Purchase.fromJson(Map<String, dynamic> j) => Purchase(
    id: j['id'] as String,
    poNumber: j['poNumber'] as String,
    supplierName: j['supplierName'] as String?,
    currency: j['currency'] as String,
    totalCost: j['totalCost'] as String,
    amountPaid: j['amountPaid'] as String,
    balanceDue: j['balanceDue'] as String,
    receivedAt: j['receivedAt'] == null ? null : DateTime.parse(j['receivedAt'] as String).toLocal(),
    notes: j['notes'] as String?,
    items: [for (final i in (j['items'] as List<dynamic>? ?? const [])) PurchaseItem.fromJson(i as Map<String, dynamic>)],
  );
}

class Valuation {
  const Valuation({
    required this.currency,
    required this.totalUnits,
    required this.stockValue,
    required this.variantsWithNegativeStock,
    required this.variantsMissingCost,
  });

  final String currency;
  final int totalUnits;
  final String stockValue;
  final int variantsWithNegativeStock;
  final int variantsMissingCost;

  factory Valuation.fromJson(Map<String, dynamic> j) => Valuation(
    currency: j['currency'] as String,
    totalUnits: (j['totalUnits'] as num).toInt(),
    stockValue: j['stockValue'] as String,
    variantsWithNegativeStock: (j['variantsWithNegativeStock'] as num? ?? 0).toInt(),
    variantsMissingCost: (j['variantsMissingCost'] as num? ?? 0).toInt(),
  );
}

/// A page of results and the cursor for the next one (null at the end).
class ResultPage<T> {
  const ResultPage(this.items, this.nextCursor);
  final List<T> items;
  final String? nextCursor;
}

/// Filters for the product list.
class ProductQuery {
  const ProductQuery({this.search = '', this.status, this.categoryId, this.archived = false});

  final String search;

  /// null = every status.
  final StockStatus? status;
  final String? categoryId;
  final bool archived;

  ProductQuery copyWith({String? search, StockStatus? Function()? status, String? Function()? categoryId, bool? archived}) => ProductQuery(
    search: search ?? this.search,
    status: status == null ? this.status : status(),
    categoryId: categoryId == null ? this.categoryId : categoryId(),
    archived: archived ?? this.archived,
  );

  @override
  bool operator ==(Object other) =>
      other is ProductQuery && other.search == search && other.status == status && other.categoryId == categoryId && other.archived == archived;

  @override
  int get hashCode => Object.hash(search, status, categoryId, archived);
}

/// One line of a stock adjustment, as the form builds it.
enum AdjustMode { add, remove, count }

const adjustmentReasons = ['DAMAGED', 'LOST', 'COUNT_CORRECTION', 'FOUND', 'OTHER'];
