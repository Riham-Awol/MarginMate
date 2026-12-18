import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../data/models.dart';

/// Text controllers for one variant's fields, used by the product and variant forms.
class VariantDraft {
  VariantDraft({required this.id, Variant? from})
    : name = TextEditingController(text: from?.name ?? ''),
      price = TextEditingController(text: from?.sellingPrice ?? ''),
      cost = TextEditingController(text: _trimCost(from?.purchaseCost)),
      initialStock = TextEditingController(),
      threshold = TextEditingController(text: from == null || from.lowStockThreshold == 0 ? '' : '${from.lowStockThreshold}'),
      sku = TextEditingController(text: from?.sku ?? ''),
      barcode = TextEditingController(text: from?.barcode ?? ''),
      original = from;

  /// Chosen on the phone so a retried save never creates a second variant.
  final String id;
  final Variant? original;
  final TextEditingController name;
  final TextEditingController price;
  final TextEditingController cost;
  final TextEditingController initialStock;
  final TextEditingController threshold;
  final TextEditingController sku;
  final TextEditingController barcode;

  /// "300.0000" → "300" and "12.5000" → "12.5" for editing.
  static String _trimCost(String? c) {
    if (c == null) return '';
    if (!c.contains('.')) return c;
    final t = c.replaceFirst(RegExp(r'0+$'), '');
    return t.endsWith('.') ? t.substring(0, t.length - 1) : t;
  }

  static String? _text(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
  static int? _int(TextEditingController c) => c.text.trim().isEmpty ? null : int.parse(c.text.trim().replaceAll(',', ''));

  /// Body for a new variant (product create or "add variant"). [name] defaults to [fallbackName].
  Map<String, dynamic> toNewJson({required String fallbackName, required bool includeCost}) => {
    'id': id,
    'name': _text(name) ?? fallbackName,
    'sellingPrice': normalizeAmountInput(price.text)!,
    if (includeCost && _text(cost) != null) 'purchaseCost': normalizeAmountInput(cost.text, decimals: 4),
    if (_int(initialStock) case final n? when n > 0) 'initialStock': n,
    if (_int(threshold) != null) 'lowStockThreshold': _int(threshold),
    if (_text(sku) != null) 'sku': _text(sku),
    if (_text(barcode) != null) 'barcode': _text(barcode),
  };

  /// Only the fields that changed, for `PATCH /variants/:id`. Empty when nothing changed.
  Map<String, dynamic> toChangesJson({required bool includeName, required bool includeCost}) {
    final o = original!;
    final changes = <String, dynamic>{};
    if (includeName && _text(name) != null && _text(name) != o.name) changes['name'] = _text(name);
    final newPrice = normalizeAmountInput(price.text);
    if (newPrice != null && Fixed.tryParse(newPrice) != Fixed.tryParse(o.sellingPrice)) changes['sellingPrice'] = newPrice;
    if (includeCost && _text(cost) != null) {
      final c = normalizeAmountInput(cost.text, decimals: 4);
      if (c != null && Fixed.tryParse(c) != Fixed.tryParse(o.purchaseCost)) changes['purchaseCost'] = c;
    }
    final t = _int(threshold) ?? 0;
    if (t != o.lowStockThreshold) changes['lowStockThreshold'] = t;
    if (_text(sku) != o.sku) changes['sku'] = _text(sku);
    if (_text(barcode) != o.barcode) changes['barcode'] = _text(barcode);
    return changes;
  }

  void dispose() {
    for (final c in [name, price, cost, initialStock, threshold, sku, barcode]) {
      c.dispose();
    }
  }
}

/// The input fields for one variant.
class VariantFields extends StatelessWidget {
  const VariantFields({
    super.key,
    required this.draft,
    required this.currency,
    required this.showName,
    required this.showCost,
    required this.showInitialStock,
    this.fieldErrors = const {},
    this.errorPrefix = '',
    this.keyPrefix = 'variant',
  });

  final VariantDraft draft;
  final String currency;
  final bool showName;
  final bool showCost;
  final bool showInitialStock;

  /// Server field errors (`variants.0.sku` → message) and the prefix for this variant's paths.
  final Map<String, String> fieldErrors;
  final String errorPrefix;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final v = Validators(l);
    const gap = SizedBox(height: Space.md);
    final digits = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))];
    String? err(String f) => fieldErrors['$errorPrefix$f'];

    Future<void> scan() async {
      final code = await context.push<String>('/products/scan?pick=1');
      if (code != null) draft.barcode.text = code;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showName) ...[
          AppTextField(
            fieldKey: Key('$keyPrefix.name'),
            label: l.variantNameLabel,
            hint: l.variantNameHint,
            controller: draft.name,
            validator: v.required,
            maxLength: 120,
            textCapitalization: TextCapitalization.sentences,
            errorText: err('name'),
          ),
          gap,
        ],
        AppTextField(
          fieldKey: Key('$keyPrefix.price'),
          label: '${l.sellingPrice} ($currency)',
          controller: draft.price,
          validator: v.amount(),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: digits,
          errorText: err('sellingPrice'),
        ),
        if (showCost) ...[
          gap,
          AppTextField(
            fieldKey: Key('$keyPrefix.cost'),
            label: '${l.purchaseCostLabel} (${l.optional})',
            hint: l.purchaseCostHelp,
            controller: draft.cost,
            validator: v.amount(isRequired: false, decimals: 4),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: digits,
            errorText: err('purchaseCost'),
          ),
        ],
        if (showInitialStock) ...[
          gap,
          AppTextField(
            fieldKey: Key('$keyPrefix.stock'),
            label: '${l.initialStockLabel} (${l.optional})',
            hint: l.initialStockHelp,
            controller: draft.initialStock,
            validator: v.quantity(),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            errorText: err('initialStock'),
          ),
        ],
        gap,
        AppTextField(
          fieldKey: Key('$keyPrefix.threshold'),
          label: '${l.lowStockThresholdLabel} (${l.optional})',
          hint: l.lowStockThresholdHelp,
          controller: draft.threshold,
          validator: v.quantity(),
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          errorText: err('lowStockThreshold'),
        ),
        gap,
        AppTextField(
          fieldKey: Key('$keyPrefix.sku'),
          label: '${l.skuLabel} (${l.optional})',
          controller: draft.sku,
          validator: v.productCode,
          maxLength: 64,
          errorText: err('sku'),
        ),
        gap,
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: AppTextField(
                fieldKey: Key('$keyPrefix.barcode'),
                label: '${l.barcodeLabel} (${l.optional})',
                controller: draft.barcode,
                validator: v.productCode,
                maxLength: 64,
                errorText: err('barcode'),
              ),
            ),
            IconButton(
              tooltip: l.scanBarcode,
              icon: const Icon(Icons.qr_code_scanner, color: AppColors.navy),
              onPressed: scan,
            ),
          ],
        ),
      ],
    );
  }
}
