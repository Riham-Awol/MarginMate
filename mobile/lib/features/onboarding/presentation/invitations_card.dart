import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_messages.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../auth/application/session_controller.dart';
import '../../auth/data/models.dart';
import '../../business/presentation/labels.dart';

/// Pending invitations for the signed-in email. Hidden when there are none or offline.
final myInvitationsProvider = FutureProvider.autoDispose<List<Invitation>>((ref) => ref.watch(authRepositoryProvider).invitations());

class InvitationsCard extends ConsumerWidget {
  const InvitationsCard({super.key, this.showWhenEmpty = false});

  /// On the More → Invitations page an empty list is shown as a message.
  final bool showWhenEmpty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final invitations = ref.watch(myInvitationsProvider);
    return invitations.when(
      loading: () => showWhenEmpty ? const Center(child: CircularProgressIndicator()) : const SizedBox.shrink(),
      error: (e, _) => showWhenEmpty ? Text(errorMessage(l, e)) : const SizedBox.shrink(),
      data: (list) {
        if (list.isEmpty) return showWhenEmpty ? Text(l.noInvitations, textAlign: TextAlign.center) : const SizedBox.shrink();
        return Card(
          margin: const EdgeInsets.only(bottom: Space.xl),
          child: Padding(
            padding: const EdgeInsets.all(Space.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.invitationsTitle, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: Space.sm),
                for (final inv in list) _InvitationRow(invitation: inv),
                if (!showWhenEmpty) ...[const Divider(height: Space.xl), Text(l.orCreateOwn, style: Theme.of(context).textTheme.bodyMedium)],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _InvitationRow extends ConsumerStatefulWidget {
  const _InvitationRow({required this.invitation});

  final Invitation invitation;

  @override
  ConsumerState<_InvitationRow> createState() => _InvitationRowState();
}

class _InvitationRowState extends ConsumerState<_InvitationRow> {
  bool _busy = false;

  Future<void> _accept() async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).acceptInvitation(widget.invitation.id);
      await ref.read(sessionControllerProvider.notifier).reload();
      if (mounted) showSnack(context, l.invitationAccepted(widget.invitation.businessName));
      ref.invalidate(myInvitationsProvider);
    } on Object catch (e) {
      if (mounted) showSnack(context, errorMessage(l, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final inv = widget.invitation;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.sm),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.invitationFrom(inv.businessName, roleLabel(l, inv.role)), style: theme.textTheme.bodyLarge),
                if (inv.invitedByName != null) Text(inv.invitedByName!, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
          const SizedBox(width: Space.md),
          FilledButton(
            key: Key('invitation.accept.${inv.id}'),
            onPressed: _busy ? null : _accept,
            child: _busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : Text(l.acceptInvitation),
          ),
        ],
      ),
    );
  }
}
