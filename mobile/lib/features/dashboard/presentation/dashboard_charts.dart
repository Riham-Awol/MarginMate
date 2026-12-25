import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/money.dart';
import '../application/dashboard_stats.dart';

/// A titled white card, the frame of every Home graph.
class ChartCard extends StatelessWidget {
  const ChartCard({super.key, required this.title, this.trailing, required this.child});

  final String title;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
              ?trailing,
            ],
          ),
          const SizedBox(height: Space.md),
          child,
        ],
      ),
    ),
  );
}

/// One key number with its name and a short note. Long amounts shrink to fit.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.note, this.negative = false, this.onTap});

  final String label;
  final String value;
  final String? note;
  final bool negative;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Space.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: text.bodySmall?.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: Space.xs),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  maxLines: 1,
                  style: text.titleLarge?.copyWith(fontSize: 22, fontWeight: FontWeight.w700, color: negative ? AppColors.red700 : null),
                ),
              ),
              if (note != null) ...[const SizedBox(height: 2), Text(note!, style: text.bodySmall?.copyWith(color: AppColors.textSecondary))],
            ],
          ),
        ),
      ),
    );
  }
}

/// A name and its value above a thin bar. [fraction] is the bar's share of the full width.
class BarRow extends StatelessWidget {
  const BarRow({super.key, required this.label, required this.value, required this.fraction, this.negative = false, this.onTap});

  final String label;
  final String value;
  final double fraction;
  final bool negative;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium?.copyWith(color: AppColors.textPrimary),
                    ),
                  ),
                  const SizedBox(width: Space.sm),
                  Text(
                    value,
                    style: text.bodyMedium?.copyWith(
                      color: negative ? AppColors.red700 : AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.xs),
              Container(
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.navy50,
                  borderRadius: BorderRadius.horizontal(right: Radius.circular(4)),
                ),
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: fraction.clamp(0, 1).toDouble(),
                  heightFactor: 1,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.chartBlue,
                      borderRadius: BorderRadius.horizontal(right: Radius.circular(4)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Proportions of in stock / low / out as one split bar. The numbers are written by the caller.
class StockStatusBar extends StatelessWidget {
  const StockStatusBar({super.key, required this.stats});

  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final parts = [(stats.inStock, AppColors.emerald), (stats.low, AppColors.amber), (stats.out, AppColors.red)].where((p) => p.$1 > 0).toList();
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(
          height: 12,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, (count, color)) in parts.indexed) ...[
                if (i > 0) const SizedBox(width: 2),
                Expanded(
                  flex: count,
                  child: ColoredBox(color: color),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Units added (above the line) and removed (below it) per day, for the last 7 or 30 days.
/// Touching a day shows its numbers in place of the period's totals.
class MovementChart extends StatefulWidget {
  const MovementChart({super.key, required this.days});

  /// Oldest first, today last.
  final List<MovementDay> days;

  @override
  State<MovementChart> createState() => _MovementChartState();
}

class _MovementChartState extends State<MovementChart> {
  int _period = 7;
  int? _selected;

  void _pick(double x, double width, int count) {
    final i = (x / width * count).floor().clamp(0, count - 1);
    if (i != _selected) setState(() => _selected = i);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final small = text.bodySmall?.copyWith(color: AppColors.textSecondary);
    final dates = DateFormat.MMMd(Localizations.localeOf(context).toLanguageTag());

    final days = widget.days.sublist(math.max(0, widget.days.length - _period));
    final selected = _selected != null && _selected! < days.length ? days[_selected!] : null;
    final shown = selected == null ? days : [selected];
    final added = shown.fold(0, (a, d) => a + d.added);
    final removed = shown.fold(0, (a, d) => a + d.removed);
    final quiet = days.every((d) => d.added == 0 && d.removed == 0);

    Widget figure(Color color, String label, int n, Key key) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 6),
        Text('$label ', style: small),
        Text(
          formatQuantity(n),
          key: key,
          style: text.bodyMedium?.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w700),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<int>(
          key: const Key('dashboard.period'),
          showSelectedIcon: false,
          segments: [
            for (final n in const [7, 30]) ButtonSegment(value: n, label: Text(l.dayCount(n))),
          ],
          selected: {_period},
          onSelectionChanged: (s) => setState(() {
            _period = s.single;
            _selected = null;
          }),
        ),
        const SizedBox(height: Space.md),
        Text(selected == null ? l.lastDays(_period) : dates.format(selected.date), key: const Key('dashboard.movementPeriod'), style: small),
        const SizedBox(height: 2),
        Wrap(
          spacing: Space.lg,
          children: [
            figure(AppColors.emerald, l.stockAdded, added, const Key('dashboard.added')),
            figure(AppColors.chartBlue, l.stockRemoved, removed, const Key('dashboard.removed')),
          ],
        ),
        const SizedBox(height: Space.md),
        if (quiet)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Space.xl),
            child: Text(l.noMovementInPeriod, textAlign: TextAlign.center, style: text.bodyMedium),
          )
        else ...[
          LayoutBuilder(
            builder: (_, box) => Semantics(
              label: '${l.lastDays(_period)}: ${l.stockAdded} ${formatQuantity(added)}, ${l.stockRemoved} ${formatQuantity(removed)}',
              child: GestureDetector(
                key: const Key('dashboard.movementChart'),
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => _pick(d.localPosition.dx, box.maxWidth, days.length),
                onHorizontalDragUpdate: (d) => _pick(d.localPosition.dx, box.maxWidth, days.length),
                child: CustomPaint(size: Size(box.maxWidth, 140), painter: _MovementPainter(days, _selected)),
              ),
            ),
          ),
          const SizedBox(height: Space.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(dates.format(days.first.date), style: small),
              Text(dates.format(days.last.date), style: small),
            ],
          ),
        ],
      ],
    );
  }
}

class _MovementPainter extends CustomPainter {
  _MovementPainter(this.days, this.selected);

  final List<MovementDay> days;
  final int? selected;

  @override
  void paint(Canvas canvas, Size size) {
    final up = days.fold(0, (a, d) => math.max(a, d.added));
    final down = days.fold(0, (a, d) => math.max(a, d.removed));
    if (up + down == 0) return;
    // Both directions share one scale, so equal bars always mean equal units.
    final perUnit = size.height / (up + down);
    final zero = up * perUnit;
    final slot = size.width / days.length;
    final width = math.min(24.0, slot * 0.7);

    if (selected != null) {
      canvas.drawRect(Rect.fromLTWH(selected! * slot, 0, slot, size.height), Paint()..color = AppColors.navy50);
    }
    for (final (i, d) in days.indexed) {
      final left = i * slot + (slot - width) / 2;
      void bar(int units, double top, double bottom, Color color, {required bool above}) {
        if (units == 0) return;
        final corner = Radius.circular(math.min(4, math.min(width / 2, bottom - top)));
        canvas.drawRRect(
          RRect.fromLTRBAndCorners(
            left,
            top,
            left + width,
            bottom,
            topLeft: above ? corner : Radius.zero,
            topRight: above ? corner : Radius.zero,
            bottomLeft: above ? Radius.zero : corner,
            bottomRight: above ? Radius.zero : corner,
          ),
          Paint()..color = color,
        );
      }

      // At least 2 px, so a small day next to a big one is still visible.
      bar(d.added, zero - math.max(2, d.added * perUnit), zero, AppColors.emerald, above: true);
      bar(d.removed, zero, zero + math.max(2, d.removed * perUnit), AppColors.chartBlue, above: false);
    }
    canvas.drawLine(Offset(0, zero), Offset(size.width, zero), Paint()..color = AppColors.textSecondary);
  }

  @override
  bool shouldRepaint(_MovementPainter old) => old.days != days || old.selected != selected;
}
