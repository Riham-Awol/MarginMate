import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../app/providers.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/async_action.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/message_banner.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../business/application/business_context.dart';
import '../application/catalog_providers.dart';
import '../data/models.dart';
import '../data/photo_picker.dart';
import 'product_widgets.dart';
import 'variant_fields.dart';

/// Create a product, or edit an existing one ([productId] set).
///
/// A simple product is one variant edited inline. Products with several variants (sizes, colours)
/// need the `variants` plan feature; the server enforces it and the form explains it.
class ProductFormScreen extends ConsumerStatefulWidget {
  const ProductFormScreen({super.key, this.productId, this.initialBarcode});

  final String? productId;

  /// Pre-filled when the user scanned a code that matched no product.
  final String? initialBarcode;

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> with AsyncActionState {
  static const _uuid = Uuid();

  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  String? _categoryId;
  String? _supplierId;
  String? _imageFileId;
  Uint8List? _imagePreview;
  bool _uploading = false;
  bool _hasVariants = false;
  final List<VariantDraft> _variants = [];
  Product? _original;

  /// Kept across retries: the server treats a repeated id as the same product.
  final String _productId = _uuid.v4();

  bool get _isEdit => widget.productId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      final p = ref.read(productProvider(widget.productId!)).value;
      if (p != null) _load(p);
    } else {
      _variants.add(VariantDraft(id: _uuid.v4())..barcode.text = widget.initialBarcode ?? '');
    }
  }

  void _load(Product p) {
    _original = p;
    _name.text = p.name;
    _description.text = p.description ?? '';
    _categoryId = p.categoryId;
    _supplierId = p.supplierId;
    _imageFileId = p.imageFileId;
    _hasVariants = p.hasVariants;
    if (!p.hasVariants) _variants.add(VariantDraft(id: p.defaultVariant.id, from: p.defaultVariant));
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    for (final v in _variants) {
      v.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto(String businessId) async {
    final l = AppLocalizations.of(context);
    final source = await showModalBottomSheet<PhotoSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(leading: const Icon(Icons.photo_camera_outlined), title: Text(l.takePhoto), onTap: () => Navigator.pop(ctx, PhotoSource.camera)),
            ListTile(leading: const Icon(Icons.photo_library_outlined), title: Text(l.chooseFromGallery), onTap: () => Navigator.pop(ctx, PhotoSource.gallery)),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    final photo = await ref.read(pickPhotoProvider)(source);
    if (photo == null || !mounted) return;
    setState(() => _uploading = true);
    try {
      final id = await ref.read(catalogRepositoryProvider).uploadImage(businessId, photo.bytes, contentType: photo.contentType);
      if (mounted) {
        setState(() {
          _imageFileId = id;
          _imagePreview = photo.bytes;
        });
      }
    } on Object catch (e) {
      if (mounted) showSnack(context, errorMessage(l, e));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save(String businessId, {required bool showCost}) async {
    if (!_form.currentState!.validate()) return;
    final l = AppLocalizations.of(context);
    final repo = ref.read(catalogRepositoryProvider);
    final name = _name.text.trim();
    final description = _description.text.trim().isEmpty ? null : _description.text.trim();

    final ok = await run(() async {
      if (!_isEdit) {
        await repo.createProduct(businessId, {
          'id': _productId,
          'name': name,
          'description': ?description,
          'categoryId': ?_categoryId,
          'supplierId': ?_supplierId,
          'imageFileId': ?_imageFileId,
          'variants': [for (final v in _variants) v.toNewJson(fallbackName: name, includeCost: showCost)],
        });
        ref.invalidate(entitlementsProvider);
        return;
      }
      final o = _original!;
      final changes = <String, dynamic>{
        if (name != o.name) 'name': name,
        if (description != o.description) 'description': description,
        if (_categoryId != o.categoryId) 'categoryId': _categoryId,
        if (_supplierId != o.supplierId) 'supplierId': _supplierId,
        if (_imageFileId != o.imageFileId) 'imageFileId': _imageFileId,
      };
      if (changes.isNotEmpty) await repo.updateProduct(businessId, o.id, {'version': o.version, ...changes});
      if (!o.hasVariants) {
        final v = _variants.single;
        final vChanges = v.toChangesJson(includeName: false, includeCost: showCost);
        if (vChanges.isNotEmpty) await repo.updateVariant(businessId, o.id, v.id, {'version': v.original!.version, ...vChanges});
      }
    });
    if (ok && mounted) {
      showSnack(context, l.productSaved);
      if (_isEdit) {
        context.pop();
      } else {
        context.pushReplacement('/products/$_productId');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final business = ref.watch(activeBusinessProvider);
    if (business == null) return const SizedBox.shrink();
    final perms = ref.watch(permissionsProvider);
    final showCost = perms.contains('costs.read');
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final suppliers = ref.watch(suppliersProvider).value ?? const [];
    final variantsAllowed = ref.watch(entitlementsProvider).value?.has('variants') ?? true;
    final v = Validators(l);
    const gap = SizedBox(height: Space.lg);

    if (_isEdit && _original == null) {
      // Opened before the product was cached (e.g. deep link): load it once it arrives.
      final p = ref.watch(productProvider(widget.productId!)).value;
      if (p == null) {
        return Scaffold(
          appBar: AppBar(),
          body: const Center(child: CircularProgressIndicator()),
        );
      }
      _load(p);
    }

    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: Text(_isEdit ? l.editProduct : l.newProduct)),
        body: SafeArea(
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, Space.xxl),
              children: [
                if (error != null) ...[MessageBanner(key: const Key('productForm.error'), message: error!, tone: BannerTone.error), gap],
                _PhotoPicker(
                  businessId: business.id,
                  fileId: _imageFileId,
                  preview: _imagePreview,
                  uploading: _uploading,
                  onPick: () => _pickPhoto(business.id),
                  onRemove: () => setState(() {
                    _imageFileId = null;
                    _imagePreview = null;
                  }),
                ),
                gap,
                AppTextField(
                  fieldKey: const Key('productForm.name'),
                  label: l.productNameLabel,
                  controller: _name,
                  validator: v.required,
                  maxLength: 160,
                  textCapitalization: TextCapitalization.sentences,
                  errorText: fieldErrors['name'],
                ),
                gap,
                _Dropdown(
                  key: const Key('productForm.category'),
                  label: l.categoryLabel,
                  emptyLabel: l.noCategory,
                  value: _categoryId,
                  items: {for (final c in categories) c.id: c.name},
                  onChanged: (id) => setState(() => _categoryId = id),
                ),
                gap,
                _Dropdown(
                  key: const Key('productForm.supplier'),
                  label: l.supplierLabel,
                  emptyLabel: l.noSupplier,
                  value: _supplierId,
                  items: {for (final s in suppliers) s.id: s.name},
                  onChanged: (id) => setState(() => _supplierId = id),
                ),
                gap,
                if (!_isEdit) ...[
                  SwitchListTile(
                    key: const Key('productForm.hasVariants'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.hasVariantsToggle),
                    subtitle: variantsAllowed ? null : Text(l.variantsProOnly),
                    value: _hasVariants,
                    onChanged: !variantsAllowed
                        ? null
                        : (on) => setState(() {
                            _hasVariants = on;
                            if (on && _variants.length == 1) _variants.add(VariantDraft(id: _uuid.v4()));
                            if (!on) {
                              for (final d in _variants.skip(1)) {
                                d.dispose();
                              }
                              _variants.removeRange(1, _variants.length);
                            }
                          }),
                  ),
                  gap,
                ],
                if (_variants.isNotEmpty && !_hasVariants)
                  VariantFields(
                    draft: _variants.first,
                    currency: business.baseCurrency,
                    showName: false,
                    showCost: showCost,
                    showInitialStock: !_isEdit,
                    fieldErrors: fieldErrors,
                    errorPrefix: _isEdit ? '' : 'variants.0.',
                    keyPrefix: 'productForm',
                  ),
                if (_hasVariants && !_isEdit)
                  for (final (i, d) in _variants.indexed)
                    Card(
                      key: ValueKey(d.id),
                      margin: const EdgeInsets.only(bottom: Space.md),
                      child: Padding(
                        padding: const EdgeInsets.all(Space.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text(l.variantNumber(i + 1), style: theme.textTheme.titleSmall)),
                                if (_variants.length > 1)
                                  IconButton(
                                    tooltip: l.removeVariant,
                                    icon: const Icon(Icons.delete_outline, color: AppColors.red700),
                                    onPressed: () => setState(() => _variants.removeAt(i).dispose()),
                                  ),
                              ],
                            ),
                            VariantFields(
                              draft: d,
                              currency: business.baseCurrency,
                              showName: true,
                              showCost: showCost,
                              showInitialStock: true,
                              fieldErrors: fieldErrors,
                              errorPrefix: 'variants.$i.',
                              keyPrefix: 'productForm.v$i',
                            ),
                          ],
                        ),
                      ),
                    ),
                if (_hasVariants && !_isEdit)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const Key('productForm.addVariant'),
                      onPressed: _variants.length >= 100 ? null : () => setState(() => _variants.add(VariantDraft(id: _uuid.v4()))),
                      icon: const Icon(Icons.add),
                      label: Text(l.addVariant),
                    ),
                  ),
                if (_hasVariants && _isEdit) Text(l.editVariantsHint, style: theme.textTheme.bodySmall),
                gap,
                AppTextField(
                  fieldKey: const Key('productForm.description'),
                  label: '${l.descriptionLabel} (${l.optional})',
                  controller: _description,
                  maxLength: 2000,
                  textInputAction: TextInputAction.newline,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: Space.xl),
                PrimaryButton(
                  key: const Key('productForm.save'),
                  label: l.save,
                  loading: busy,
                  onPressed: _uploading ? null : () => _save(business.id, showCost: showCost),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({
    required this.businessId,
    required this.fileId,
    required this.preview,
    required this.uploading,
    required this.onPick,
    required this.onRemove,
  });

  final String businessId;
  final String? fileId;
  final Uint8List? preview;
  final bool uploading;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final image = preview != null
        ? ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(
              preview!,
              width: 96,
              height: 96,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox(width: 96, height: 96, child: Icon(Icons.broken_image_outlined)),
            ),
          )
        : ProductThumb(businessId: businessId, fileId: fileId, size: 96);
    return Row(
      children: [
        Stack(alignment: Alignment.center, children: [image, if (uploading) const CircularProgressIndicator()]),
        const SizedBox(width: Space.lg),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OutlinedButton.icon(
                key: const Key('productForm.photo'),
                onPressed: uploading ? null : onPick,
                icon: const Icon(Icons.add_a_photo_outlined),
                label: Text(fileId == null ? l.addPhoto : l.changePhoto),
              ),
              if (fileId != null) TextButton(onPressed: uploading ? null : onRemove, child: Text(l.removePhoto)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Labelled dropdown with a "none" choice.
class _Dropdown extends StatelessWidget {
  const _Dropdown({super.key, required this.label, required this.emptyLabel, required this.value, required this.items, required this.onChanged});

  final String label;
  final String emptyLabel;
  final String? value;
  final Map<String, String> items;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    // A value that is no longer in the list (deleted elsewhere) shows as "none".
    final current = items.containsKey(value) ? value : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 6),
        DropdownButtonFormField<String?>(
          initialValue: current,
          isExpanded: true,
          items: [
            DropdownMenuItem<String?>(value: null, child: Text(emptyLabel)),
            for (final e in items.entries)
              DropdownMenuItem<String?>(
                value: e.key,
                child: Text(e.value, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: onChanged,
        ),
      ],
    );
  }
}
