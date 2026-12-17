import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/async_action.dart';
import '../../../shared/widgets/form_page.dart';
import '../../../shared/widgets/message_banner.dart';
import '../../../shared/widgets/primary_button.dart';
import '../application/session_controller.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.notice});

  /// Message from a previous step, e.g. "password changed".
  final String? notice;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> with AsyncActionState {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    // Navigation happens in the router once the session changes.
    await run(() => ref.read(sessionControllerProvider.notifier).login(_email.text.trim(), _password.text));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final v = Validators(l);
    return FormPage(
      title: l.loginTitle,
      children: [
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              children: [
                if (widget.notice != null) ...[MessageBanner(message: widget.notice!, tone: BannerTone.success), const SizedBox(height: Space.lg)],
                AppTextField(
                  fieldKey: const Key('login.email'),
                  label: l.emailLabel,
                  controller: _email,
                  validator: v.email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                ),
                const SizedBox(height: Space.lg),
                AppTextField(
                  fieldKey: const Key('login.password'),
                  label: l.passwordLabel,
                  controller: _password,
                  validator: v.required,
                  obscure: true,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  onSubmitted: (_) => _submit(),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => context.push('/forgot-password?email=${Uri.encodeQueryComponent(_email.text.trim())}'),
                    child: Text(l.forgotPasswordLink),
                  ),
                ),
                if (error != null) ...[MessageBanner(message: error!), const SizedBox(height: Space.lg)],
                PrimaryButton(key: const Key('login.submit'), label: l.signIn, loading: busy, onPressed: _submit),
                const SizedBox(height: Space.md),
                TextButton(onPressed: () => context.pushReplacement('/register'), child: Text(l.noAccount)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
