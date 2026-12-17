import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

enum BannerTone { error, warning, success, info }

/// Inline message (form errors, offline notice, verify-email reminder).
class MessageBanner extends StatelessWidget {
  const MessageBanner({super.key, required this.message, this.tone = BannerTone.error, this.action});

  final String message;
  final BannerTone tone;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = switch (tone) {
      BannerTone.error => (AppColors.red50, AppColors.red700, Icons.error_outline),
      BannerTone.warning => (AppColors.amber50, AppColors.amber800, Icons.info_outline),
      BannerTone.success => (AppColors.emerald50, AppColors.emerald700, Icons.check_circle_outline),
      BannerTone.info => (AppColors.navy50, AppColors.navy, Icons.info_outline),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.md),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
        child: Row(
          children: [
            Icon(icon, color: fg, size: 20),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Text(message, style: TextStyle(color: fg, fontSize: 14, height: 1.4)),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}
