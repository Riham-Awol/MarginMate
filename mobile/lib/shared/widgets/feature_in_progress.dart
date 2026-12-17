import 'package:material_ui/material_ui.dart';

import '../../core/l10n/generated/app_localizations.dart';
import 'empty_state.dart';

/// Placeholder for a tab whose feature ships in a later phase. Says so plainly;
/// never shows invented data.
class FeatureInProgress extends StatelessWidget {
  const FeatureInProgress({super.key, required this.feature, required this.icon});

  final String feature;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(feature)),
      body: EmptyState(icon: icon, title: l.featureComingTitle(feature), body: l.featureComingBody),
    );
  }
}
