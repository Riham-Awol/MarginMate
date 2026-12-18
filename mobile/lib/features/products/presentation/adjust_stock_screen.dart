import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../app/providers.dart';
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

/// Reasons offered for each kind of adjustment. The server enforces the same rules:
/// damaged/lost only remove stock, found only adds it.
const reasonsFor = <AdjustMode, List<String>>{
  AdjustMode.add: ['FOUND', 'COUNT_CORRECTION', 'OTHER'],
  AdjustMode.remove: ['DAMAGED', 'LOST', 'COUNT_CORRECTION', 'OTHER'],
  AdjustMode.count: ['COUNT_CORRECTION', 'OTHER'],
};

/// Correct the stock of one variant: add, remove, or set the counted quantity.
class AdjustStockScreen extends ConsumerStatefulWidget {
  const AdjustStockScreen({super.key, required this.productId, this.variantId});

  final String productId;
  final String? variantId;

  @override
  ConsumerState<AdjustStockScreen> createState() => _AdjustStockScreenState();
}

class _AdjustStockScreenState extends ConsumerState<AdjustStockScreen> with AsyncActionState {
  final _form = GlobalKey<FormState>();
  final _quantity = TextEditingController();
  final _notes = TextEditingController();
  AdjustMode _mode = AdjustMode.add;
  String _reason = 'FOUND';
  String? _variantId;

  /// Kept across retries so a timed-out request is not applied twice.
  String _opId = const Uuid().v4();

  @override
  void initState() {
    super.initState();
    _variantId = widget.variantId;
    _quantity.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _quantity.dispose();
    _notes.dispose();
    super.dispose();
  }

  int? get _qty => int.tryParse(_quantity.text.trim());

  int? _after(Variant v) => switch ((_mode, _qty)) {
    (_, null) => null,
    (AdjustMode.add, final q?) => v.stock.onHand + q,
    (AdjustMode.remove, final q?) => v.stock.onHand - q,
    (AdjustMode.count, final q?) => q,
  };

  void _setMode(AdjustMode m) => setState(() {
    _mode = m;
    if (!reasonsFor[m]!.contains(_reason)) _reason = reasonsFor[m]!.first;
    _opId = const Uuid().v4();
  });

  Future<void> _save(String businessId, Product product, Variant v) async {
    if (!_form.currentState!.validate()) return;
    final l = AppLocalizations.of(context);
    final q = _qty!;
    final unchanged = _mode == AdjustMode.count && q == v.stock.onHand;
    final ok = await run(
      () => ref
          .read(catalogRepositoryProvider)
          .adjustStock(
            businessId,
            product.id,
            opId: _opId,
            body: {
              'variantId': v.id,
              if (_mode == AdjustMode.count) 'countedQuantity': q else 'quantityDelta': _mode == AdjustMode.add ? q : -q,
              'reason': _reason,
              if (_notes.text.trim().isNotEmpty) 'notes': _notes.text.trim(),
            },
          ),
    );
    if (ok && mounted) {
      showSnack(context, unchanged ? l.stockUnchanged : l.stockAdjusted);
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final business = ref.watch(activeBusinessProvider);
    final product = ref.watch(productProvider(widget.productId)).value;
    if (business == null || product == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final active = product.activeVariants;
    if (active.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l.errorNotFound)),
      );
    }
    final variant = product.variantById(_variantId ?? '') ?? (active.length == 1 ? active.first : product.defaultVariant);
    _variantId = variant.id;
    final after = _after(variant);
    final v = Validators(l);

    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: Text(l.adjustStock)),
        body: SafeArea(
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.xxl),
              children: [
                Text(product.name, style: theme.textTheme.titleMedium),
                const SizedBox(height: Space.lg),
                if (error != null) ...[
                  MessageBanner(key: const Key('adjust.error'), message: error!, tone: BannerTone.error),
                  const SizedBox(height: Space.lg),
                ],
                if (product.hasVariants) ...[
                  Text(l.variantLabel, style: theme.textTheme.labelLarge),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    key: const Key('adjust.variant'),
                    initialValue: variant.id,
                    isExpanded: true,
                    items: [
                      for (final x in active)
                        DropdownMenuItem(
                          value: x.id,
                          child: Text(x.name, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (id) => setState(() {
                      _variantId = id;
                      _opId = const Uuid().v4();
                    }),
                  ),
                  const SizedBox(height: Space.lg),
                ],
                Text(l.currentOnHand(formatQuantity(variant.stock.onHand)), key: const Key('adjust.current'), style: theme.textTheme.bodyLarge),
                const SizedBox(height: Space.lg),
                SegmentedButton<AdjustMode>(
                  key: const Key('adjust.mode'),
                  segments: [
                    ButtonSegment(value: AdjustMode.add, label: Text(l.adjustAdd), icon: const Icon(Icons.add)),
                    ButtonSegment(value: AdjustMode.remove, label: Text(l.adjustRemove), icon: const Icon(Icons.remove)),
                    ButtonSegment(value: AdjustMode.count, label: Text(l.adjustCount), icon: const Icon(Icons.fact_check_outlined)),
                  ],
                  selected: {_mode},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => _setMode(s.first),
                ),
                const SizedBox(height: Space.lg),
                AppTextField(
                  fieldKey: const Key('adjust.quantity'),
                  label: _mode == AdjustMode.count ? l.countedQuantityLabel : l.quantityLabel,
                  controller: _quantity,
                  validator: v.quantity(isRequired: true, min: _mode == AdjustMode.count ? 0 : 1),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
                if (after != null) ...[
                  const SizedBox(height: Space.sm),
                  Text(
                    l.onHandAfter(formatQuantity(after)),
                    key: const Key('adjust.after'),
                    style: theme.textTheme.bodyMedium?.copyWith(color: after < 0 ? AppColors.red700 : AppColors.textSecondary),
                  ),
                ],
                const SizedBox(height: Space.lg),
                Text(l.reasonLabel, style: theme.textTheme.labelLarge),
                const SizedBox(height: 6),
                Wrap(
                  spacing: Space.sm,
                  runSpacing: Space.sm,
                  children: [
                    for (final r in reasonsFor[_mode]!)
                      ChoiceChip(
                        key: Key('adjust.reason.$r'),
                        label: Text(adjustmentReasonLabel(l, r)),
                        selected: _reason == r,
                        onSelected: (_) => setState(() => _reason = r),
                      ),
                  ],
                ),
                const SizedBox(height: Space.lg),
                AppTextField(
                  fieldKey: const Key('adjust.notes'),
                  label: '${l.notesLabel} (${l.optional})',
                  controller: _notes,
                  maxLength: 1000,
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: Space.xl),
                PrimaryButton(key: const Key('adjust.save'), label: l.save, loading: busy, onPressed: () => _save(business.id, product, variant)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
