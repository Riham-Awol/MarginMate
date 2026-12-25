import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../application/catalog_providers.dart';
import '../data/models.dart';
import 'catalog_settings_screens.dart';

/// Category dropdown with a button that adds a new category and selects it.
class CategoryPicker extends ConsumerWidget {
  const CategoryPicker({super.key, required this.value, required this.onChanged});

  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return _Picker(
      label: l.categoryLabel,
      emptyLabel: l.noCategory,
      addLabel: l.addCategory,
      value: value,
      items: {for (final c in ref.watch(categoriesProvider).value ?? const <Category>[]) c.id: c.name},
      onChanged: onChanged,
      onAdd: () => addCategory(context, ref),
    );
  }
}

/// Vendor dropdown with a button that adds a new vendor and selects it.
class SupplierPicker extends ConsumerWidget {
  const SupplierPicker({super.key, required this.value, required this.onChanged, this.canAdd = true});

  final String? value;
  final ValueChanged<String?> onChanged;

  /// Adding a vendor needs `products.write`.
  final bool canAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return _Picker(
      label: l.supplierLabel,
      emptyLabel: l.noSupplier,
      addLabel: l.addSupplier,
      value: value,
      items: {for (final s in ref.watch(suppliersProvider).value ?? const <Supplier>[]) s.id: s.name},
      onChanged: onChanged,
      onAdd: canAdd ? () => Navigator.of(context).push(MaterialPageRoute<String>(builder: (_) => const SupplierFormScreen())) : null,
    );
  }
}

/// Labelled dropdown with a "none" choice and an optional add button.
class _Picker extends StatelessWidget {
  const _Picker({
    required this.label,
    required this.emptyLabel,
    required this.addLabel,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.onAdd,
  });

  final String label;
  final String emptyLabel;
  final String addLabel;
  final String? value;
  final Map<String, String> items;
  final ValueChanged<String?> onChanged;

  /// Returns the id of what was added, or null if cancelled.
  final Future<String?> Function()? onAdd;

  @override
  Widget build(BuildContext context) {
    // A value that is no longer in the list (deleted elsewhere) shows as "none".
    final current = items.containsKey(value) ? value : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: Theme.of(context).textTheme.labelLarge)),
            if (onAdd case final add?)
              TextButton.icon(
                onPressed: () async {
                  final id = await add();
                  if (id != null && context.mounted) onChanged(id);
                },
                icon: const Icon(Icons.add, size: 18),
                label: Text(addLabel),
              ),
          ],
        ),
        if (onAdd == null) const SizedBox(height: 6),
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
