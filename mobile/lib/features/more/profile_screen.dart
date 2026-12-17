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
import '../auth/application/session_controller.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> with AsyncActionState {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;

  @override
  void initState() {
    super.initState();
    final s = ref.read(sessionControllerProvider);
    final user = s is SignedIn ? s.user : null;
    _name = TextEditingController(text: user?.fullName);
    _phone = TextEditingController(text: user?.phone);
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final l = AppLocalizations.of(context);
    final ok = await run(() async {
      final user = await ref.read(authRepositoryProvider).updateProfile(fullName: _name.text.trim(), phone: _phone.text.trim());
      ref.read(sessionControllerProvider.notifier).userUpdated(user);
    });
    if (ok && mounted) {
      showSnack(context, l.profileSaved);
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final v = Validators(l);
    final s = ref.watch(sessionControllerProvider);
    return FormPage(
      title: l.editProfile,
      subtitle: s is SignedIn ? s.user.email : null,
      children: [
        Form(
          key: _form,
          child: Column(
            children: [
              AppTextField(label: l.fullNameLabel, controller: _name, validator: v.name, errorText: fieldErrors['fullName'], maxLength: 120),
              const SizedBox(height: Space.lg),
              AppTextField(
                label: '${l.phoneLabel} (${l.optional})',
                controller: _phone,
                validator: v.phone,
                errorText: fieldErrors['phone'],
                keyboardType: TextInputType.phone,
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
