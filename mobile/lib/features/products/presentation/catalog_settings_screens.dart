import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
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
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/message_banner.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../business/application/business_context.dart';
import '../application/catalog_providers.dart';
import '../data/models.dart';

/// Asks for a single name. Returns the trimmed text, or null if cancelled.
Future<String?> _askName(BuildContext context, {required String title, required String label, String initial = ''}) => showDialog<String>(
  context: context,
  builder: (_) => _NameDialog(title: title, label: label, initial: initial),
);

/// Owns its text controller, so the field stays usable while the dialog animates away.
class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title, required this.label, required this.initial});

  final String title;
  final String label;
  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _form,
        child: AppTextField(
          fieldKey: const Key('nameDialog.field'),
          label: widget.label,
          controller: _name,
          validator: Validators(l).required,
          maxLength: 80,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        TextButton(
          key: const Key('nameDialog.save'),
          onPressed: () {
            if (_form.currentState!.validate()) Navigator.pop(context, _name.text.trim());
          },
          child: Text(l.save),
        ),
      ],
    );
  }
}

/// Asks for a name and creates a category. Returns its id, or null if cancelled or refused
/// (the reason is shown).
Future<String?> addCategory(BuildContext context, WidgetRef ref) async {
  final l = AppLocalizations.of(context);
  final business = ref.read(activeBusinessProvider);
  if (business == null) return null;
  final repo = ref.read(catalogRepositoryProvider);
  final name = await _askName(context, title: l.addCategory, label: l.categoryNameLabel);
  if (name == null) return null;
  final id = const Uuid().v4();
  try {
    await repo.createCategory(business.id, id: id, name: name);
    return id;
  } on Object catch (e) {
    if (context.mounted) showSnack(context, errorMessage(l, e));
    return null;
  }
}

/// Product categories: list, add, rename, delete.
class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final b = ref.read(activeBusinessProvider);
    if (b != null) unawaited(ref.read(catalogRepositoryProvider).refreshCategories(b.id).then((_) {}, onError: (_) {}));
  }

  Future<void> _do(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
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
    if (business == null) return const SizedBox.shrink();
    final canWrite = ref.watch(permissionsProvider).contains('products.write');
    final categories = ref.watch(categoriesProvider);
    final repo = ref.read(catalogRepositoryProvider);

    Future<void> add() async {
      final name = await _askName(context, title: l.addCategory, label: l.categoryNameLabel);
      if (name != null) await _do(() => repo.createCategory(business.id, id: const Uuid().v4(), name: name));
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.categories)),
      floatingActionButton: canWrite
          ? FloatingActionButton.extended(
              key: const Key('categories.add'),
              onPressed: _busy ? null : add,
              icon: const Icon(Icons.add),
              label: Text(l.addCategory),
            )
          : null,
      body: Column(
        children: [
          if (_busy) const LinearProgressIndicator(),
          Expanded(
            child: categories.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text(errorMessage(l, e))),
              data: (list) => list.isEmpty
                  ? EmptyState(icon: Icons.folder_outlined, title: l.noCategories, body: l.noCategoriesBody)
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 96),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final c = list[i];
                        return ListTile(
                          key: Key('category.${c.id}'),
                          leading: const Icon(Icons.folder_outlined, color: AppColors.navy),
                          title: Text(c.name),
                          subtitle: Text(l.productCount(c.productCount)),
                          trailing: canWrite
                              ? PopupMenuButton<String>(
                                  key: Key('category.${c.id}.menu'),
                                  enabled: !_busy,
                                  onSelected: (action) async {
                                    if (action == 'rename') {
                                      final name = await _askName(context, title: l.rename, label: l.categoryNameLabel, initial: c.name);
                                      if (name != null && name != c.name) await _do(() => repo.renameCategory(business.id, c, name));
                                    } else if (await confirmDialog(context, message: l.deleteCategoryConfirm, confirmLabel: l.delete, destructive: true)) {
                                      await _do(() => repo.deleteCategory(business.id, c));
                                    }
                                  },
                                  itemBuilder: (_) => [
                                    PopupMenuItem(value: 'rename', child: Text(l.rename)),
                                    PopupMenuItem(value: 'delete', child: Text(l.delete)),
                                  ],
                                )
                              : null,
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Suppliers: list, add, edit, delete.
class SuppliersScreen extends ConsumerStatefulWidget {
  const SuppliersScreen({super.key});

  @override
  ConsumerState<SuppliersScreen> createState() => _SuppliersScreenState();
}

class _SuppliersScreenState extends ConsumerState<SuppliersScreen> {
  @override
  void initState() {
    super.initState();
    final b = ref.read(activeBusinessProvider);
    if (b != null) unawaited(ref.read(catalogRepositoryProvider).refreshSuppliers(b.id).then((_) {}, onError: (_) {}));
  }

  void _open(Supplier? s) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SupplierFormScreen(supplier: s)));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final suppliers = ref.watch(suppliersProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.suppliers)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('suppliers.add'),
        onPressed: () => _open(null),
        icon: const Icon(Icons.add),
        label: Text(l.addSupplier),
      ),
      body: suppliers.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(errorMessage(l, e))),
        data: (list) => list.isEmpty
            ? EmptyState(icon: Icons.local_shipping_outlined, title: l.noSuppliers, body: l.noSuppliersBody)
            : ListView.separated(
                padding: const EdgeInsets.only(bottom: 96),
                itemCount: list.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final s = list[i];
                  return ListTile(
                    key: Key('supplier.${s.id}'),
                    leading: const Icon(Icons.storefront_outlined, color: AppColors.navy),
                    title: Text(s.name),
                    subtitle: s.phone == null ? null : Text(s.phone!),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _open(s),
                  );
                },
              ),
      ),
    );
  }
}

/// Adds or edits a vendor. Pops with the vendor's id once saved.
class SupplierFormScreen extends ConsumerStatefulWidget {
  const SupplierFormScreen({super.key, this.supplier});

  final Supplier? supplier;

  @override
  ConsumerState<SupplierFormScreen> createState() => _SupplierFormScreenState();
}

class _SupplierFormScreenState extends ConsumerState<SupplierFormScreen> with AsyncActionState {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.supplier?.name);
  late final _phone = TextEditingController(text: widget.supplier?.phone);
  late final _email = TextEditingController(text: widget.supplier?.email);
  late final _address = TextEditingController(text: widget.supplier?.address);
  late final _notes = TextEditingController(text: widget.supplier?.notes);
  final String _id = const Uuid().v4();

  @override
  void dispose() {
    for (final c in [_name, _phone, _email, _address, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _opt(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final business = ref.watch(activeBusinessProvider);
    if (business == null) return const SizedBox.shrink();
    final repo = ref.read(catalogRepositoryProvider);
    final v = Validators(l);
    final existing = widget.supplier;
    const gap = SizedBox(height: Space.lg);

    Future<void> save() async {
      if (!_form.currentState!.validate()) return;
      final ok = await run(
        () => repo.saveSupplier(
          business.id,
          existing: existing,
          id: _id,
          fields: {'name': _name.text.trim(), 'phone': _opt(_phone), 'email': _opt(_email), 'address': _opt(_address), 'notes': _opt(_notes)},
        ),
      );
      if (ok && context.mounted) Navigator.of(context).pop(existing?.id ?? _id);
    }

    Future<void> remove() async {
      if (!await confirmDialog(context, message: l.deleteSupplierConfirm, confirmLabel: l.delete, destructive: true)) return;
      final ok = await run(() => repo.deleteSupplier(business.id, existing!));
      if (ok && context.mounted) Navigator.of(context).pop();
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(existing == null ? l.addSupplier : l.editSupplier),
        actions: [
          if (existing != null)
            IconButton(key: const Key('supplierForm.delete'), tooltip: l.delete, icon: const Icon(Icons.delete_outline), onPressed: busy ? null : remove),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(Space.lg),
            children: [
              if (error != null) ...[MessageBanner(message: error!, tone: BannerTone.error), gap],
              AppTextField(
                fieldKey: const Key('supplierForm.name'),
                label: l.supplierNameLabel,
                controller: _name,
                validator: v.required,
                maxLength: 120,
                errorText: fieldErrors['name'],
              ),
              gap,
              AppTextField(
                fieldKey: const Key('supplierForm.phone'),
                label: '${l.phoneLabel} (${l.optional})',
                controller: _phone,
                keyboardType: TextInputType.phone,
                validator: (s) => (s == null || s.trim().isEmpty) ? null : v.phone(s),
                errorText: fieldErrors['phone'],
              ),
              gap,
              AppTextField(
                fieldKey: const Key('supplierForm.email'),
                label: '${l.emailLabel} (${l.optional})',
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                validator: (s) => (s == null || s.trim().isEmpty) ? null : v.email(s),
                errorText: fieldErrors['email'],
              ),
              gap,
              AppTextField(label: '${l.addressLabel} (${l.optional})', controller: _address, maxLength: 500),
              gap,
              AppTextField(label: '${l.notesLabel} (${l.optional})', controller: _notes, maxLength: 2000),
              const SizedBox(height: Space.xl),
              PrimaryButton(key: const Key('supplierForm.save'), label: l.save, loading: busy, onPressed: save),
            ],
          ),
        ),
      ),
    );
  }
}
