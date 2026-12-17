import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/l10n/generated/app_localizations.dart';
import '../core/routing/app_router.dart';
import '../core/theme/app_theme.dart';
import 'locale_controller.dart';

class MarginMateApp extends ConsumerWidget {
  const MarginMateApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: ref.watch(routerProvider),
      locale: ref.watch(localeControllerProvider),
      supportedLocales: AppLocalizations.supportedLocales,
      // Material + Cupertino + Widgets localizations (Amharic included), then the app's own strings.
      localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
      // Phones with neither English nor Amharic get English.
      localeResolutionCallback: (device, supported) => supported.firstWhere((l) => l.languageCode == device?.languageCode, orElse: () => const Locale('en')),
    );
  }
}
