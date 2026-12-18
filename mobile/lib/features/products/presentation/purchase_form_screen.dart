import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../app/providers.dart';
import '../../../core/db/app_database.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/async_action.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/message_banner.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../business/application/business_context.dart';
import '../application/catalog_providers.dart';
import '../data/models.dart';
import 'product_widgets.dart';

final _activePaymentMethodsProvider = StreamProvider.autoDispose<List<PaymentMethod>>((ref) {
  final business = ref.watch(activeBusinessProvider);
  if (business == null) return Stream.value(const []);
  return ref
      .watch(businessRepositoryProvider)
      .watchPaymentMethods(business.id)
      .map(
        (l) => [
          for (final m in l)
            if (m.isActive) m,
        ],
      );
});

class _Line {
  _Line(this.product, this.variant)
    : quantity = TextEditingController(),
      unitCost = TextEditingController(text: _plain(variant.purchaseCost ?? variant.avgUnitCost));

  final Product product;
  final Variant variant;
  final TextEditingController quantity;
  final TextEditingController unitCost;

  static String _plain(String? cost) {
    final f = Fixed.tryParse(cost);
    if (f == null || f.isZero) return '';
    final s = f.toFixed(4).replaceFirst(RegExp(r'0+$'), '');
    return s.endsWith('.') ? s.substring(0, s.length - 1) : s;
  }

  /// quantity × unit cost rounded to 2 decimals (the server rounds each line the same way).
  Fixed? get total {
    final q = int.tryParse(quantity.text.trim());
    final c = Fixed.tryParse(normalizeAmountInput(unitCost.text, decimals: 4));
    return (q == null || c == null) ? null : c.timesInt(q).round(2);
  }

  void dispose() {
    quantity.dispose();
    unitCost.dispose();
  }
}

/// Record stock bought from a supplier: one or more lines, and optionally what was paid now.
/// Average cost is recalculated on the server.
class PurchaseFormScreen extends ConsumerStatefulWidget {
  const PurchaseFormScreen({super.key, this.productId});

  /// Pre-adds this product's variants.
  final String? productId;

  @override
  ConsumerState<PurchaseFormScreen> createState() => _PurchaseFormScreenState();
}

class _PurchaseFormScreenState extends ConsumerState<PurchaseFormScreen> with AsyncActionState {
  final _form = GlobalKey<FormState>();
  final List<_Line> _lines = [];
  final _paid = TextEditingController();
  final _reference = TextEditingController();
  final _notes = TextEditingController();
  String? _supplierId;
  String? _paymentMethodId;
  bool _initialised = false;

  /// Kept across retries so a timed-out request never records the purchase twice.
  final String _purchaseId = const Uuid().v4();

  @override
  void dispose() {
    for (final line in _lines) {
      line.dispose();
    }
    _paid.dispose();
    _reference.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _add(Product p, Variant v) {
    if (_lines.any((l) => l.variant.id == v.id)) return;
    final line = _Line(p, v);
    line.quantity.addListener(() => setState(() {}));
    line.unitCost.addListener(() => setState(() {}));
    setState(() => _lines.add(line));
  }

  Fixed get _total => _lines.fold(Fixed.zero, (sum, line) => sum + (line.total ?? Fixed.zero));

  Future<void> _pickItem() async {
    final picked = await showModalBottomSheet<(Product, Variant)>(context: context, isScrollControlled: true, builder: (_) => const _ItemPicker());
    if (picked != null) _add(picked.$1, picked.$2);
  }

  Future<void> _save(String businessId, String currency) async {
    final l = AppLocalizations.of(context);
    if (_lines.isEmpty) {
      setState(() => error = l.purchaseNeedsItems);
      return;
    }
    if (!_form.currentState!.validate()) return;
    final paid = normalizeAmountInput(_paid.text);
    if (paid != null && Fixed.parse(paid) > _total) {
      setState(() => error = l.paidMoreThanTotal);
      return;
    }
    Purchase? saved;
    final ok = await run(() async {
      saved = await ref
          .read(catalogRepositoryProvider)
          .createPurchase(
            businessId,
            {
              'id': _purchaseId,
              'supplierId': ?_supplierId,
              if (_notes.text.trim().isNotEmpty) 'notes': _notes.text.trim(),
              'items': [
                for (final line in _lines)
                  {
                    'variantId': line.variant.id,
                    'quantity': int.parse(line.quantity.text.trim()),
                    'unitCost': normalizeAmountInput(line.unitCost.text, decimals: 4),
                  },
              ],
              if (paid != null && !Fixed.parse(paid).isZero)
                'payment': {'amount': paid, 'paymentMethodId': _paymentMethodId, if (_reference.text.trim().isNotEmpty) 'reference': _reference.text.trim()},
            },
            productIds: {for (final line in _lines) line.product.id},
          );
    });
    if (ok && mounted) {
      showSnack(context, l.purchaseSaved(saved!.poNumber));
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final business = ref.watch(activeBusinessProvider);
    if (business == null) return const SizedBox.shrink();
    final suppliers = ref.watch(suppliersProvider).value ?? const [];
    final methods = ref.watch(_activePaymentMethodsProvider).value ?? const [];
    final currency = business.baseCurrency;
    final v = Validators(l);

    if (!_initialised && widget.productId != null) {
      final p = ref.watch(productProvider(widget.productId!)).value;
      if (p != null) {
        _initialised = true;
        _supplierId = p.supplierId;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          for (final variant in p.activeVariants) {
            _add(p, variant);
          }
        });
      }
    }
    final hasPayment = normalizeAmountInput(_paid.text) != null && !Fixed.parse(normalizeAmountInput(_paid.text)!).isZero;

    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: Text(l.recordPurchase)),
        body: SafeArea(
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.xxl),
              children: [
                if (error != null) ...[
                  MessageBanner(key: const Key('purchase.error'), message: error!, tone: BannerTone.error),
                  const SizedBox(height: Space.lg),
                ],
                Text(l.supplierLabel, style: theme.textTheme.labelLarge),
                const SizedBox(height: 6),
                DropdownButtonFormField<String?>(
                  key: const Key('purchase.supplier'),
                  initialValue: suppliers.any((s) => s.id == _supplierId) ? _supplierId : null,
                  isExpanded: true,
                  items: [
                    DropdownMenuItem<String?>(value: null, child: Text(l.noSupplier)),
                    for (final s in suppliers)
                      DropdownMenuItem<String?>(
                        value: s.id,
                        child: Text(s.name, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (id) => setState(() => _supplierId = id),
                ),
                const SizedBox(height: Space.xl),
                Text(l.itemsTitle, style: theme.textTheme.titleMedium),
                for (final (i, line) in _lines.indexed)
                  Card(
                    key: Key('purchase.line.${line.variant.id}'),
                    margin: const EdgeInsets.only(top: Space.sm),
                    child: Padding(
                      padding: const EdgeInsets.all(Space.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(variantDisplayName(line.product, line.variant), style: theme.textTheme.titleSmall)),
                              IconButton(tooltip: l.removeItem, icon: const Icon(Icons.close), onPressed: () => setState(() => _lines.removeAt(i).dispose())),
                            ],
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: AppTextField(
                                  fieldKey: Key('purchase.qty.$i'),
                                  label: l.quantityLabel,
                                  controller: line.quantity,
                                  validator: v.quantity(isRequired: true, min: 1),
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                ),
                              ),
                              const SizedBox(width: Space.md),
                              Expanded(
                                child: AppTextField(
                                  fieldKey: Key('purchase.cost.$i'),
                                  label: l.unitCostLabel,
                                  controller: line.unitCost,
                                  validator: v.amount(decimals: 4),
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                                ),
                              ),
                            ],
                          ),
                          if (line.total case final t?)
                            Padding(
                              padding: const EdgeInsets.only(top: Space.sm),
                              child: Text('${l.lineTotal}: ${formatMoney(t.toFixed(2), currency)}', textAlign: TextAlign.end),
                            ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: Space.sm),
                OutlinedButton.icon(key: const Key('purchase.addItem'), onPressed: _pickItem, icon: const Icon(Icons.add), label: Text(l.addItem)),
                const SizedBox(height: Space.lg),
                Row(
                  children: [
                    Expanded(child: Text(l.totalCost, style: theme.textTheme.titleMedium)),
                    Text(formatMoney(_total.toFixed(2), currency), key: const Key('purchase.total'), style: theme.textTheme.titleMedium),
                  ],
                ),
                const Divider(height: Space.xxl),
                AppTextField(
                  fieldKey: const Key('purchase.paid'),
                  label: '${l.paidNowLabel} (${l.optional})',
                  hint: l.paidNowHelp,
                  controller: _paid,
                  validator: v.amount(isRequired: false),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                ),
                if (hasPayment) ...[
                  const SizedBox(height: Space.lg),
                  Text(l.paymentMethodLabel, style: theme.textTheme.labelLarge),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    key: const Key('purchase.method'),
                    initialValue: methods.any((m) => m.id == _paymentMethodId) ? _paymentMethodId : null,
                    isExpanded: true,
                    validator: (id) => id == null ? l.fieldRequired : null,
                    items: [for (final m in methods) DropdownMenuItem(value: m.id, child: Text(m.name))],
                    onChanged: (id) => setState(() => _paymentMethodId = id),
                  ),
                  const SizedBox(height: Space.lg),
                  AppTextField(fieldKey: const Key('purchase.reference'), label: '${l.referenceLabel} (${l.optional})', controller: _reference, maxLength: 120),
                ],
                const SizedBox(height: Space.lg),
                AppTextField(
                  fieldKey: const Key('purchase.notes'),
                  label: '${l.notesLabel} (${l.optional})',
                  controller: _notes,
                  maxLength: 2000,
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: Space.xl),
                PrimaryButton(key: const Key('purchase.save'), label: l.save, loading: busy, onPressed: () => _save(business.id, currency)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet: search the cached catalogue and choose a product variant.
class _ItemPicker extends ConsumerStatefulWidget {
  const _ItemPicker();

  @override
  ConsumerState<_ItemPicker> createState() => _ItemPickerState();
}

class _ItemPickerState extends ConsumerState<_ItemPicker> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final business = ref.watch(activeBusinessProvider);
    if (business == null) return const SizedBox.shrink();
    final products = ref.watch(_pickerProductsProvider((business.id, _search))).value ?? const [];
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      builder: (_, controller) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(Space.lg),
            child: TextField(
              key: const Key('picker.search'),
              autofocus: false,
              onChanged: (v) => setState(() => _search = v),
              decoration: InputDecoration(hintText: l.searchProductsHint, prefixIcon: const Icon(Icons.search)),
            ),
          ),
          Expanded(
            child: products.isEmpty
                ? Center(child: Text(l.noProductsMatch))
                : ListView(
                    controller: controller,
                    children: [
                      for (final p in products)
                        for (final v in p.activeVariants)
                          ListTile(
                            key: Key('picker.${v.id}'),
                            leading: ProductThumb(businessId: business.id, fileId: p.imageFileId, size: 40),
                            title: Text(variantDisplayName(p, v)),
                            subtitle: Text(p.hasVariants ? p.name : l.onHandCount(formatQuantity(v.stock.onHand))),
                            trailing: p.hasVariants ? Text(formatQuantity(v.stock.onHand)) : null,
                            onTap: () => Navigator.pop(context, (p, v)),
                          ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

final _pickerProductsProvider = StreamProvider.autoDispose.family<List<Product>, (String, String)>(
  (ref, key) => ref.watch(catalogRepositoryProvider).watchProducts(key.$1, ProductQuery(search: key.$2)),
);
