import 'dart:async';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

/// The app language chosen by the user. `null` means "follow the phone" (until they choose).
/// Stored on this phone; also saved to the account (best effort) so emails use it.
class LocaleController extends Notifier<Locale?> {
  static const _key = 'app.locale';
  static const supported = ['en', 'am'];

  @override
  Locale? build() {
    unawaited(_load());
    return null;
  }

  Future<void> _load() async {
    final saved = await ref.read(databaseProvider).readValue(_key);
    if (saved != null && supported.contains(saved)) state = Locale(saved);
  }

  /// Changes the language on this phone and, when signed in, on the account.
  Future<void> setLocale(String code, {bool syncToAccount = true}) async {
    if (!supported.contains(code)) return;
    state = Locale(code);
    await ref.read(databaseProvider).writeValue(_key, code);
    if (!syncToAccount) return;
    try {
      await ref.read(authRepositoryProvider).updateProfile(preferredLocale: code);
    } on Object {
      // Best effort (offline, signed out, unexpected reply): the phone setting still applies.
    }
  }
}

final localeControllerProvider = NotifierProvider<LocaleController, Locale?>(LocaleController.new);
