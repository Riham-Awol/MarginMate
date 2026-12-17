import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/locale_controller.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/message_banner.dart';
import '../../../shared/widgets/primary_button.dart';
import '../application/session_controller.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final session = ref.watch(sessionControllerProvider);
    final expired = session is SignedOut && session.expired;
    final current = Localizations.localeOf(context).languageCode;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Space.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  key: const Key('welcome.language'),
                  icon: const Icon(Icons.translate, size: 18),
                  label: Text(current == 'am' ? l.languageEnglish : l.languageAmharic),
                  onPressed: () => ref.read(localeControllerProvider.notifier).setLocale(current == 'am' ? 'en' : 'am', syncToAccount: false),
                ),
              ),
              const Spacer(),
              Text(l.appName, style: theme.textTheme.titleLarge?.copyWith(color: AppColors.emerald700)),
              const SizedBox(height: Space.md),
              Text(l.welcomeTitle, style: theme.textTheme.displaySmall),
              const SizedBox(height: Space.md),
              Text(l.welcomeBody, style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary)),
              const Spacer(),
              if (expired) ...[MessageBanner(message: l.errorSessionExpired, tone: BannerTone.warning), const SizedBox(height: Space.lg)],
              PrimaryButton(key: const Key('welcome.register'), label: l.createAccount, onPressed: () => context.push('/register')),
              const SizedBox(height: Space.md),
              SizedBox(
                height: 52,
                child: OutlinedButton(key: const Key('welcome.login'), onPressed: () => context.push('/login'), child: Text(l.signIn)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
