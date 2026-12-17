import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/db/app_database.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/error_messages.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/empty_state.dart';
import '../auth/application/session_controller.dart';

final _paymentMethodsProvider = StreamProvider.autoDispose.family<List<PaymentMethod>, String>(
  (ref, businessId) => ref.watch(businessRepositoryProvider).watchPaymentMethods(businessId),
);

/// Payment methods of the active business, read from this phone's cache and refreshed from the server.
class PaymentMethodsScreen extends ConsumerWidget {
  const PaymentMethodsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final session = ref.watch(sessionControllerProvider);
    final business = session is SignedIn ? session.activeBusiness : null;
    if (business == null) return const SizedBox.shrink();
    final methods = ref.watch(_paymentMethodsProvider(business.id));

    Future<void> refresh() async {
      try {
        await ref.read(businessRepositoryProvider).refreshPaymentMethods(business.id);
      } on Object catch (e) {
        if (context.mounted) showSnack(context, errorMessage(l, e));
      }
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.paymentMethods)),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: methods.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text(errorMessage(l, e))),
          data: (list) => list.isEmpty
              ? ListView(
                  children: [
                    SizedBox(
                      height: 400,
                      child: EmptyState(icon: Icons.account_balance_wallet_outlined, title: l.noPaymentMethods, body: ''),
                    ),
                  ],
                )
              : ListView.separated(
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final m = list[i];
                    return ListTile(
                      leading: const Icon(Icons.payments_outlined, color: AppColors.navy),
                      title: Text(m.name),
                      trailing: m.isActive ? null : Chip(label: Text(l.inactive)),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
