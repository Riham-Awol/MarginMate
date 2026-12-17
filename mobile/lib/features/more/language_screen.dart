import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/locale_controller.dart';
import '../../core/l10n/generated/app_localizations.dart';

class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final current = Localizations.localeOf(context).languageCode;
    return Scaffold(
      appBar: AppBar(title: Text(l.language)),
      body: RadioGroup<String>(
        groupValue: current,
        onChanged: (code) => ref.read(localeControllerProvider.notifier).setLocale(code!),
        child: ListView(
          children: [
            RadioListTile<String>(value: 'en', title: Text(l.languageEnglish)),
            RadioListTile<String>(value: 'am', title: Text(l.languageAmharic)),
          ],
        ),
      ),
    );
  }
}
