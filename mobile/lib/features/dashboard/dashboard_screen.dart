import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/message_banner.dart';
import '../auth/application/session_controller.dart';

/// Home tab. Until products and sales exist (Phases 4–5) it shows an honest empty state —
/// no sample or invented numbers.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final session = ref.watch(sessionControllerProvider);
    if (session is! SignedIn) return const SizedBox.shrink();
    final business = session.activeBusiness;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.greeting(session.user.firstName), style: Theme.of(context).textTheme.titleLarge),
            if (business != null) Text(business.name, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
      body: Column(
        children: [
          if (!session.user.emailVerified)
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.lg, Space.sm, Space.lg, 0),
              child: MessageBanner(
                key: const Key('dashboard.verifyBanner'),
                message: l.verifyBannerText,
                tone: BannerTone.warning,
                action: TextButton(onPressed: () => context.push('/verify-email'), child: Text(l.verifyNow)),
              ),
            ),
          Expanded(
            child: EmptyState(icon: Icons.insights_outlined, title: l.dashboardEmptyTitle, body: l.dashboardEmptyBody),
          ),
        ],
      ),
    );
  }
}
