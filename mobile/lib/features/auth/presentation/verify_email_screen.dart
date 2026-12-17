import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/async_action.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/form_page.dart';
import '../../../shared/widgets/message_banner.dart';
import '../../../shared/widgets/primary_button.dart';
import '../application/session_controller.dart';

class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> with AsyncActionState {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _markVerified() {
    final s = ref.read(sessionControllerProvider);
    if (s is SignedIn) ref.read(sessionControllerProvider.notifier).userUpdated(s.user.copyWith(emailVerified: true));
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final l = AppLocalizations.of(context);
    var alreadyVerified = false;
    final ok = await run(() async {
      try {
        await ref.read(authRepositoryProvider).verifyEmail(_code.text.trim());
      } on ApiException catch (e) {
        if (e.code != 'ALREADY_VERIFIED') rethrow;
        alreadyVerified = true;
      }
    });
    if (!ok || !mounted) return;
    _markVerified();
    showSnack(context, alreadyVerified ? l.errorAlreadyVerified : l.emailVerifiedSuccess);
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  Future<void> _resend() async {
    final l = AppLocalizations.of(context);
    final ok = await run(() => ref.read(authRepositoryProvider).resendVerification());
    if (ok && mounted) showSnack(context, l.codeResent);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final session = ref.watch(sessionControllerProvider);
    final email = session is SignedIn ? session.user.email : '';
    return FormPage(
      title: l.verifyEmailTitle,
      subtitle: l.verifyEmailBody(email),
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              AppTextField(
                fieldKey: const Key('verify.code'),
                label: l.codeLabel,
                controller: _code,
                validator: Validators(l).code,
                keyboardType: TextInputType.number,
                maxLength: 6,
                textInputAction: TextInputAction.done,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                autofillHints: const [AutofillHints.oneTimeCode],
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: Space.xl),
              if (error != null) ...[MessageBanner(message: error!), const SizedBox(height: Space.lg)],
              PrimaryButton(key: const Key('verify.submit'), label: l.verifyButton, loading: busy, onPressed: _submit),
              const SizedBox(height: Space.md),
              TextButton(onPressed: busy ? null : _resend, child: Text(l.resendCode)),
            ],
          ),
        ),
      ],
    );
  }
}
