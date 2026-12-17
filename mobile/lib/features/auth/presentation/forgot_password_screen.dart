import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/async_action.dart';
import '../../../shared/widgets/form_page.dart';
import '../../../shared/widgets/message_banner.dart';
import '../../../shared/widgets/primary_button.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail});

  final String? initialEmail;

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> with AsyncActionState {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final email = _email.text.trim();
    final ok = await run(() => ref.read(authRepositoryProvider).forgotPassword(email));
    if (ok && mounted) context.pushReplacement('/reset-password?email=${Uri.encodeQueryComponent(email)}');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FormPage(
      title: l.forgotTitle,
      subtitle: l.forgotBody,
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              AppTextField(
                fieldKey: const Key('forgot.email'),
                label: l.emailLabel,
                controller: _email,
                validator: Validators(l).email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: Space.xl),
              if (error != null) ...[MessageBanner(message: error!), const SizedBox(height: Space.lg)],
              PrimaryButton(key: const Key('forgot.submit'), label: l.sendCode, loading: busy, onPressed: _submit),
            ],
          ),
        ),
      ],
    );
  }
}
