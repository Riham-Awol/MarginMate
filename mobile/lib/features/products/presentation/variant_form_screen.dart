import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../app/providers.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/async_action.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/message_banner.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../business/application/business_context.dart';
import '../application/catalog_providers.dart';
import 'variant_fields.dart';

/// Add a variant to a product with variants, or edit / archive / delete one ([variantId] set).
class VariantFormScreen extends ConsumerStatefulWidget {
  const VariantFormScreen({super.key, required this.productId, this.variantId});

  final String productId;
  final String? variantId;

  @override
  ConsumerState<VariantFormScreen> createState() => _VariantFormScreenState();
}

class _VariantFormScreenState extends ConsumerState<VariantFormScreen> with AsyncActionState {
  final _form = GlobalKey<FormState>();
  VariantDraft? _draft;

  bool get _isEdit => widget.variantId != null;

  @override
  void dispose() {
    _draft?.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, String done) async {
    final ok = await run(action);
    if (ok && mounted) {
      showSnack(context, done);
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final business = ref.watch(activeBusinessProvider);
    final product = ref.watch(productProvider(widget.productId)).value;
    if (business == null || product == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final variant = _isEdit ? product.variantById(widget.variantId!) : null;
    if (_isEdit && variant == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l.errorNotFound)),
      );
    }
    final draft = _draft ??= VariantDraft(id: variant?.id ?? const Uuid().v4(), from: variant);
    final showCost = ref.watch(permissionsProvider).contains('costs.read');
    final repo = ref.read(catalogRepositoryProvider);

    Future<void> save() async {
      if (!_form.currentState!.validate()) return;
      await _run(() async {
        if (variant == null) {
          await repo.addVariant(business.id, product.id, draft.toNewJson(fallbackName: product.name, includeCost: showCost));
        } else {
          final changes = draft.toChangesJson(includeName: true, includeCost: showCost);
          if (changes.isNotEmpty) await repo.updateVariant(business.id, product.id, variant.id, {'version': variant.version, ...changes});
        }
      }, l.productSaved);
    }

    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isEdit ? l.editVariant : l.addVariant),
          actions: [
            if (variant != null)
              PopupMenuButton<String>(
                key: const Key('variantForm.menu'),
                enabled: !busy,
                onSelected: (action) async {
                  switch (action) {
                    case 'archive' || 'unarchive':
                      await _run(
                        () => repo.updateVariant(business.id, product.id, variant.id, {'version': variant.version, 'isArchived': action == 'archive'}),
                        l.productSaved,
                      );
                    case 'delete':
                      if (await confirmDialog(context, message: l.deleteVariantConfirm, confirmLabel: l.delete, destructive: true)) {
                        await _run(() => repo.deleteVariant(business.id, product.id, variant.id), l.variantDeleted);
                      }
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: variant.isArchived ? 'unarchive' : 'archive', child: Text(variant.isArchived ? l.unarchive : l.archive)),
                  if (!variant.isDefault)
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(l.deleteVariant, style: const TextStyle(color: AppColors.red700)),
                    ),
                ],
              ),
          ],
        ),
        body: SafeArea(
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.xxl),
              children: [
                Text(product.name, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: Space.lg),
                if (error != null) ...[
                  MessageBanner(key: const Key('variantForm.error'), message: error!, tone: BannerTone.error),
                  const SizedBox(height: Space.lg),
                ],
                VariantFields(
                  draft: draft,
                  currency: business.baseCurrency,
                  showName: true,
                  showCost: showCost,
                  showInitialStock: !_isEdit,
                  fieldErrors: fieldErrors,
                  keyPrefix: 'variantForm',
                ),
                const SizedBox(height: Space.xl),
                PrimaryButton(key: const Key('variantForm.save'), label: l.save, loading: busy, onPressed: save),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
