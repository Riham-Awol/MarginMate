import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/error_messages.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../auth/application/session_controller.dart';
import '../business/application/business_context.dart';
import '../business/presentation/labels.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  Future<void> _signOut(BuildContext context, WidgetRef ref, {required bool everywhere}) async {
    final l = AppLocalizations.of(context);
    final ok = await confirmDialog(
      context,
      message: everywhere ? l.signOutAllConfirm : l.signOutConfirm,
      confirmLabel: everywhere ? l.signOutAll : l.signOut,
      destructive: true,
    );
    if (!ok) return;
    try {
      await ref.read(sessionControllerProvider.notifier).logout(everywhere: everywhere);
    } on Object catch (e) {
      if (context.mounted) showSnack(context, errorMessage(l, e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final session = ref.watch(sessionControllerProvider);
    if (session is! SignedIn) return const SizedBox.shrink();
    final business = session.activeBusiness;
    final theme = Theme.of(context);

    Widget header(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.xl, Space.lg, Space.sm),
      child: Text(text.toUpperCase(), style: theme.textTheme.labelMedium?.copyWith(color: AppColors.textSecondary, letterSpacing: 0.6)),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l.navMore)),
      body: ListView(
        children: [
          ListTile(
            leading: CircleAvatar(backgroundColor: AppColors.navy50, child: Text(session.user.fullName.characters.first.toUpperCase())),
            title: Text(session.user.fullName),
            subtitle: Text(session.user.email),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/more/profile'),
          ),
          if (business != null) ...[
            header(l.business),
            ListTile(
              leading: const Icon(Icons.storefront_outlined),
              title: Text(business.name),
              subtitle: Text('${roleLabel(l, business.role)} · ${business.baseCurrency}'),
            ),
            ListTile(
              key: const Key('more.categories'),
              leading: const Icon(Icons.folder_outlined),
              title: Text(l.categories),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/more/categories'),
            ),
            if (ref.watch(permissionsProvider).contains('products.write'))
              ListTile(
                key: const Key('more.suppliers'),
                leading: const Icon(Icons.local_shipping_outlined),
                title: Text(l.suppliers),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/more/suppliers'),
              ),
            ListTile(
              key: const Key('more.paymentMethods'),
              leading: const Icon(Icons.account_balance_wallet_outlined),
              title: Text(l.paymentMethods),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/more/payment-methods'),
            ),
          ],
          header(l.account),
          ListTile(
            leading: const Icon(Icons.translate),
            title: Text(l.language),
            subtitle: Text(Localizations.localeOf(context).languageCode == 'am' ? l.languageAmharic : l.languageEnglish),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/more/language'),
          ),
          ListTile(
            leading: const Icon(Icons.mail_outline),
            title: Text(l.pendingInvitations),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/more/invitations'),
          ),
          if (!session.user.emailVerified)
            ListTile(
              leading: const Icon(Icons.verified_outlined),
              title: Text(l.verifyEmailTitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/verify-email'),
            ),
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: Text(l.changePassword),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/more/change-password'),
          ),
          ListTile(
            key: const Key('more.signOut'),
            leading: const Icon(Icons.logout),
            title: Text(l.signOut),
            onTap: () => _signOut(context, ref, everywhere: false),
          ),
          ListTile(
            leading: Icon(Icons.devices_other, color: theme.colorScheme.error),
            title: Text(l.signOutAll, style: TextStyle(color: theme.colorScheme.error)),
            onTap: () => _signOut(context, ref, everywhere: true),
          ),
          Padding(
            padding: const EdgeInsets.all(Space.xl),
            child: Text(l.appVersion(AppConfig.appVersion), textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
