import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/async_action.dart';
import '../../shared/widgets/confirm_dialog.dart';
import '../../shared/widgets/form_page.dart';
import '../../shared/widgets/message_banner.dart';
import '../../shared/widgets/primary_button.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> with AsyncActionState {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final l = AppLocalizations.of(context);
    final ok = await run(() => ref.read(authRepositoryProvider).changePassword(currentPassword: _current.text, newPassword: _new.text));
    if (ok && mounted) {
      showSnack(context, l.passwordChanged);
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final v = Validators(l);
    return FormPage(
      title: l.changePassword,
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              AppTextField(
                label: l.currentPasswordLabel,
                controller: _current,
                validator: v.required,
                obscure: true,
                autofillHints: const [AutofillHints.password],
              ),
              const SizedBox(height: Space.lg),
              AppTextField(
                label: l.newPasswordLabel,
                hint: l.passwordHint,
                controller: _new,
                validator: v.password,
                errorText: fieldErrors['newPassword'],
                obscure: true,
                autofillHints: const [AutofillHints.newPassword],
              ),
              const SizedBox(height: Space.lg),
              AppTextField(
                label: l.confirmPasswordLabel,
                controller: _confirm,
                validator: v.confirm(() => _new.text),
                obscure: true,
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: Space.xl),
              if (error != null) ...[MessageBanner(message: error!), const SizedBox(height: Space.lg)],
              PrimaryButton(label: l.save, loading: busy, onPressed: _save),
            ],
          ),
        ),
      ],
    );
  }
}
