import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../onboarding/presentation/invitations_card.dart';

class InvitationsScreen extends ConsumerWidget {
  const InvitationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.pendingInvitations)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(myInvitationsProvider.future),
        child: ListView(padding: const EdgeInsets.all(Space.lg), children: const [InvitationsCard(showWhenEmpty: true)]),
      ),
    );
  }
}
