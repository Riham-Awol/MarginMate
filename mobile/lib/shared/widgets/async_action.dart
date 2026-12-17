import 'package:material_ui/material_ui.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/network/api_exception.dart';
import '../../core/utils/error_messages.dart';

/// Shared submit logic for forms: one request at a time, a translated error message,
/// and server field errors mapped to fields.
mixin AsyncActionState<T extends StatefulWidget> on State<T> {
  bool busy = false;
  String? error;
  Map<String, String> fieldErrors = const {};

  /// Runs [action]. Returns true on success. Errors are shown, not thrown.
  Future<bool> run(Future<void> Function() action) async {
    if (busy) return false;
    setState(() {
      busy = true;
      error = null;
      fieldErrors = const {};
    });
    try {
      await action();
      return true;
    } on Object catch (e) {
      if (!mounted) return false;
      final l = AppLocalizations.of(context);
      setState(() {
        error = errorMessage(l, e);
        if (e is ApiException) fieldErrors = e.fieldErrors;
      });
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}
