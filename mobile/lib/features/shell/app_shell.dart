import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/connectivity/connectivity_provider.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../shared/widgets/message_banner.dart';
import '../auth/application/session_controller.dart';

/// Bottom navigation with five tabs. Each tab keeps its own navigation stack.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final online = ref.watch(isOnlineProvider);
    final session = ref.watch(sessionControllerProvider);
    final offline = !online || (session is SignedIn && session.data.offline);

    return Scaffold(
      body: Column(
        children: [
          if (offline)
            SafeArea(
              bottom: false,
              child: MessageBanner(key: const Key('shell.offline'), message: l.offlineBanner, tone: BannerTone.warning),
            ),
          Expanded(
            child: MediaQuery.removePadding(context: context, removeTop: offline, child: shell),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) => shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: l.navHome),
          NavigationDestination(icon: const Icon(Icons.inventory_2_outlined), selectedIcon: const Icon(Icons.inventory_2), label: l.navProducts),
          NavigationDestination(icon: const Icon(Icons.receipt_long_outlined), selectedIcon: const Icon(Icons.receipt_long), label: l.navOrders),
          NavigationDestination(icon: const Icon(Icons.insights_outlined), selectedIcon: const Icon(Icons.insights), label: l.navAnalytics),
          NavigationDestination(icon: const Icon(Icons.menu), label: l.navMore),
        ],
      ),
    );
  }
}
