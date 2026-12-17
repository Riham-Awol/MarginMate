import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/locale_controller.dart';
import '../../../app/providers.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/async_action.dart';
import '../../../shared/widgets/message_banner.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../auth/application/session_controller.dart';
import '../../business/data/business_repository.dart';
import '../../business/presentation/labels.dart';
import 'invitations_card.dart';

/// First-run setup: business profile → currency → language → business created.
///
/// Adding the first product is part of the product flow and arrives with the
/// product catalogue (Phase 4); it is not faked here.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> with AsyncActionState {
  static const _steps = 3;
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  int _step = 0;
  String _type = businessTypes.first;
  String _country = 'ET';
  String _currency = 'ETB';
  String? _locale;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _next() {
    if (_step == 0 && !_form.currentState!.validate()) return;
    setState(() {
      error = null;
      _step++;
    });
  }

  Future<void> _finish(String locale) async {
    final draft = BusinessDraft(name: _name.text.trim(), businessType: _type, countryCode: _country, currency: _currency, locale: locale);
    await run(() async {
      final business = await ref.read(businessRepositoryProvider).create(draft);
      ref.read(sessionControllerProvider.notifier).businessCreated(business);
      // Saving the language to the account is best effort and must not hold up onboarding.
      unawaited(ref.read(localeControllerProvider.notifier).setLocale(locale));
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = _locale ?? Localizations.localeOf(context).languageCode;

    final (title, body, content) = switch (_step) {
      0 => (l.businessSetupTitle, l.businessSetupBody, _businessStep(l)),
      1 => (l.currencyTitle, l.currencyBody, _currencyStep(l)),
      _ => (l.languageTitle, l.languageBody, _languageStep(l, locale)),
    };

    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy) setState(() => _step--);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: _step > 0 ? BackButton(onPressed: busy ? null : () => setState(() => _step--)) : null,
          automaticallyImplyLeading: false,
          title: Text(l.onboardingStep(_step + 1, _steps), style: theme.textTheme.bodyMedium),
          actions: [if (_step == 0) TextButton(onPressed: () => ref.read(sessionControllerProvider.notifier).logout(), child: Text(l.signOut))],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                // A new key per step starts each step scrolled to the top.
                key: ValueKey(_step),
                padding: const EdgeInsets.fromLTRB(Space.xl, Space.sm, Space.xl, Space.xl),
                children: [
                  LinearProgressIndicator(value: (_step + 1) / _steps, minHeight: 4, borderRadius: BorderRadius.circular(2)),
                  const SizedBox(height: Space.xl),
                  Text(title, style: theme.textTheme.headlineSmall),
                  const SizedBox(height: Space.sm),
                  Text(body, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: Space.xl),
                  content,
                  const SizedBox(height: Space.xl),
                  if (error != null) ...[MessageBanner(message: error!), const SizedBox(height: Space.lg)],
                  PrimaryButton(
                    key: const Key('onboarding.next'),
                    label: _step == _steps - 1 ? l.finishSetup : l.continueButton,
                    loading: busy,
                    onPressed: _step == _steps - 1 ? () => _finish(locale) : _next,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _businessStep(AppLocalizations l) {
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const InvitationsCard(),
          AppTextField(
            fieldKey: const Key('onboarding.name'),
            label: l.businessNameLabel,
            controller: _name,
            validator: Validators(l).name,
            maxLength: 120,
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: Space.lg),
          Text(l.businessTypeLabel, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: Space.sm),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              for (final t in businessTypes)
                ChoiceChip(label: Text(businessTypeLabel(l, t)), selected: _type == t, onSelected: (_) => setState(() => _type = t)),
            ],
          ),
          const SizedBox(height: Space.lg),
          Text(l.countryLabel, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: Space.sm),
          DropdownButtonFormField<String>(
            key: const Key('onboarding.country'),
            initialValue: _country,
            isExpanded: true,
            items: [for (final c in onboardingCountries.keys) DropdownMenuItem(value: c, child: Text(countryLabel(l, c)))],
            onChanged: (c) => setState(() {
              _country = c!;
              _currency = onboardingCountries[c]!;
            }),
          ),
        ],
      ),
    );
  }

  Widget _currencyStep(AppLocalizations l) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RadioGroup<String>(
          groupValue: _currency,
          onChanged: (c) => setState(() => _currency = c!),
          child: Column(
            children: [
              for (final c in supportedCurrencies)
                RadioListTile<String>(key: Key('currency.$c'), value: c, title: Text(c), contentPadding: EdgeInsets.zero, dense: true),
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        MessageBanner(message: l.currencyChangeNote, tone: BannerTone.info),
      ],
    );
  }

  Widget _languageStep(AppLocalizations l, String locale) {
    return RadioGroup<String>(
      groupValue: locale,
      onChanged: (code) {
        setState(() => _locale = code);
        ref.read(localeControllerProvider.notifier).setLocale(code!, syncToAccount: false);
      },
      child: Column(
        children: [
          RadioListTile<String>(key: const Key('language.en'), value: 'en', title: Text(l.languageEnglish)),
          RadioListTile<String>(key: const Key('language.am'), value: 'am', title: Text(l.languageAmharic)),
        ],
      ),
    );
  }
}
