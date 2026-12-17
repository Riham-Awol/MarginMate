import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Scrollable single-column page used by the account screens.
/// Keeps content readable on small phones and when the keyboard is open.
class FormPage extends StatelessWidget {
  const FormPage({super.key, required this.title, this.subtitle, required this.children, this.showBack = true});

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: showBack),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(Space.xl, Space.sm, Space.xl, Space.xl),
              children: [
                Text(title, style: theme.textTheme.headlineSmall),
                if (subtitle != null) ...[const SizedBox(height: Space.sm), Text(subtitle!, style: theme.textTheme.bodyMedium)],
                const SizedBox(height: Space.xl),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
