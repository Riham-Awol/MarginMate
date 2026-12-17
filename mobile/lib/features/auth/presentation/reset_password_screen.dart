import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/async_action.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/form_page.dart';
import '../../../shared/widgets/message_banner.dart';
import '../../../shared/widgets/primary_button.dart';

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key, required this.email});

  final String email;

  @override
  ConsumerState<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> with AsyncActionState {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final l = AppLocalizations.of(context);
    final ok = await run(() => ref.read(authRepositoryProvider).resetPassword(email: widget.email, code: _code.text.trim(), newPassword: _password.text));
    if (ok && mounted) context.go('/login', extra: l.passwordResetSuccess);
  }

  Future<void> _resend() async {
    final l = AppLocalizations.of(context);
    final ok = await run(() => ref.read(authRepositoryProvider).forgotPassword(widget.email));
    if (ok && mounted) showSnack(context, l.codeResent);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final v = Validators(l);
    return FormPage(
      title: l.resetTitle,
      subtitle: l.resetBody(widget.email),
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              AppTextField(
                fieldKey: const Key('reset.code'),
                label: l.codeLabel,
                controller: _code,
                validator: v.code,
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                autofillHints: const [AutofillHints.oneTimeCode],
              ),
              const SizedBox(height: Space.lg),
              AppTextField(
                fieldKey: const Key('reset.password'),
                label: l.newPasswordLabel,
                hint: l.passwordHint,
                controller: _password,
                validator: v.password,
                errorText: fieldErrors['newPassword'],
                obscure: true,
                autofillHints: const [AutofillHints.newPassword],
              ),
              const SizedBox(height: Space.lg),
              AppTextField(
                fieldKey: const Key('reset.confirm'),
                label: l.confirmPasswordLabel,
                controller: _confirm,
                validator: v.confirm(() => _password.text),
                obscure: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: Space.xl),
              if (error != null) ...[MessageBanner(message: error!), const SizedBox(height: Space.lg)],
              PrimaryButton(key: const Key('reset.submit'), label: l.resetButton, loading: busy, onPressed: _submit),
              const SizedBox(height: Space.md),
              TextButton(onPressed: busy ? null : _resend, child: Text(l.resendCode)),
            ],
          ),
        ),
      ],
    );
  }
}
