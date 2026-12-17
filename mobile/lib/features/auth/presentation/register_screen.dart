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

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> with AsyncActionState {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final locale = Localizations.localeOf(context).languageCode;
    await run(
      () => ref
          .read(sessionControllerProvider.notifier)
          .register(fullName: _name.text.trim(), email: _email.text.trim(), password: _password.text, locale: locale),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final v = Validators(l);
    return FormPage(
      title: l.registerTitle,
      children: [
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(
              children: [
                AppTextField(
                  fieldKey: const Key('register.name'),
                  label: l.fullNameLabel,
                  controller: _name,
                  validator: v.name,
                  errorText: fieldErrors['fullName'],
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.name],
                  maxLength: 120,
                ),
                const SizedBox(height: Space.lg),
                AppTextField(
                  fieldKey: const Key('register.email'),
                  label: l.emailLabel,
                  controller: _email,
                  validator: v.email,
                  errorText: fieldErrors['email'],
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                ),
                const SizedBox(height: Space.lg),
                AppTextField(
                  fieldKey: const Key('register.password'),
                  label: l.passwordLabel,
                  hint: l.passwordHint,
                  controller: _password,
                  validator: v.password,
                  errorText: fieldErrors['password'],
                  obscure: true,
                  maxLength: 128,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.newPassword],
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: Space.xl),
                if (error != null) ...[MessageBanner(message: error!), const SizedBox(height: Space.lg)],
                PrimaryButton(key: const Key('register.submit'), label: l.createAccount, loading: busy, onPressed: _submit),
                const SizedBox(height: Space.md),
                TextButton(onPressed: () => context.pushReplacement('/login'), child: Text(l.haveAccount)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
