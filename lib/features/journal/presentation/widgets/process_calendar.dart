import 'package:flutter/material.dart';

import '../../../../core/theme/tokens.dart';
import '../../../../core/theme/typography.dart';
import '../../../../core/widgets/doji_button.dart';
import '../../../../core/widgets/doji_pressable.dart';
import '../../../me/domain/me.dart';
import '../../domain/formatting.dart';
import '../../domain/journal_stats.dart';
import '../../domain/trade.dart';
import 'dashed_border.dart';
import 'trade_row.dart';

/// How a calendar day went, by process (design/journal-research.md › 7): the colour says whether
/// the plan was kept, never whether money was made. The result is plain neutral text.
enum DayProcess {
  kept(Icons.check_rounded, 'plan kept'),
  broken(Icons.close_rounded, 'plan broken'),
  unreviewed(Icons.more_horiz_rounded, 'not reviewed'),
  none(null, 'no trades');

  const DayProcess(this.icon, this.label);

  /// Bundled Material icons: Geist Mono has no check or cross glyphs.
  final IconData? icon;
  final String label;
}

/// [kept] from `keptDays` (reviewed trades only); a day with trades but no review is unreviewed.
DayProcess dayProcess(DateTime day, Map<DateTime, bool> kept, int trades) => switch (kept[day]) {
  true => DayProcess.kept,
  false => DayProcess.broken,
  null => trades > 0 ? DayProcess.unreviewed : DayProcess.none,
};

/// The journal's month calendar (the Notion-style home view, redone for process). Monday first,
/// month by month back to the first trade; a tap lists that day's trades below the grid.
/// Private: it never appears on the public doji grid.
class ProcessCalendar extends StatefulWidget {
  const ProcessCalendar({
    super.key,
    required this.trades,
    required this.practiceDays,
    required this.today,
    required this.unit,
    required this.currencySymbol,
    required this.onOpenTrade,
    this.weekColumn = false,
  });

  final List<Trade> trades;

  /// Local dates with a finished drill set: a dot under the day.
  final Set<DateTime> practiceDays;
  final DateTime today;
  final ResultUnit unit;
  final String currencySymbol;
  final ValueChanged<Trade> onOpenTrade;

  /// Wide screens: a week total (R or money, kept days) after each row.
  final bool weekColumn;

  @override
  State<ProcessCalendar> createState() => _ProcessCalendarState();
}

class _ProcessCalendarState extends State<ProcessCalendar> {
  late DateTime _month = DateTime(widget.today.year, widget.today.month);
  int? _selected;

  static const _inset = EdgeInsets.symmetric(horizontal: 14);
  static const _weekWidth = 150.0;
  static const _letters = ['m', 't', 'w', 't', 'f', 's', 's'];

  DateTime get _earliest {
    final first = widget.trades
        .map((t) => t.closedAt.toLocal())
        .fold<DateTime?>(null, (a, b) => a == null || b.isBefore(a) ? b : a);
    final f = first ?? widget.today;
    return DateTime(f.year, f.month);
  }

  bool get _isCurrent => _month.year == widget.today.year && _month.month == widget.today.month;

  /// Row [row]'s week: the month's days [from]..[from]+6 that exist.
  Widget _week(int row, int from, int count, Map<int, DayResult> days, Map<DateTime, bool> kept) {
    var net = 0.0, trades = 0, reviewed = 0, keptN = 0;
    for (var d = from; d < from + 7; d++) {
      if (d < 1 || d > count) continue;
      final r = days[d];
      if (r != null) {
        net += r.net;
        trades += r.trades;
      }
      final k = kept[DateTime(_month.year, _month.month, d)];
      if (k != null) {
        reviewed++;
        if (k) keptN++;
      }
    }
    final value = trades == 0 ? '—' : formatValue(net, widget.unit, widget.currencySymbol);
    final sub = reviewed == 0
        ? (trades == 0 ? 'no trades' : 'not reviewed')
        : 'kept $keptN of $reviewed days';
    return Semantics(
      container: true,
      label: 'week ${row + 1}: $value, $sub',
      child: ExcludeSemantics(
        child: Container(
          width: _weekWidth,
          height: 48,
          margin: const EdgeInsets.all(2),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(color: DojiColors.elevated2, borderRadius: BorderRadius.circular(8)),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(child: Text(value, style: DojiType.data.copyWith(fontSize: 13))),
              FittedBox(child: Text(sub, style: DojiType.hint.copyWith(fontSize: 10))),
            ],
          ),
        ),
      ),
    );
  }

  void _go(int delta) => setState(() {
    _month = DateTime(_month.year, _month.month + delta);
    _selected = null;
  });

  @override
  Widget build(BuildContext context) {
    final days = calendarMonth(widget.trades, _month, widget.unit);
    final kept = keptDays(widget.trades);
    final first = DateTime(_month.year, _month.month);
    final count = DateTime(_month.year, _month.month + 1, 0).day;
    final lead = first.weekday - 1;
    final rows = ((lead + count) / 7).ceil();
    final canBack = _month.isAfter(_earliest);
    final title = '${monthShort(_month.month).toUpperCase()} ${_month.year}';

    final keptCount = [
      for (var d = 1; d <= count; d++) kept[DateTime(_month.year, _month.month, d)],
    ].whereType<bool>().toList();
    final summary = keptCount.isEmpty
        ? 'no reviewed days this month'
        : 'plan kept on ${keptCount.where((k) => k).length} of ${keptCount.length} reviewed days';

    final dayTrades = _selected == null
        ? const <Trade>[]
        : [
            for (final t in widget.trades)
              if (_sameDay(t.closedAt.toLocal(), DateTime(_month.year, _month.month, _selected!))) t,
          ];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: DojiColors.elevated1,
        borderRadius: BorderRadius.circular(DojiRadius.card),
        border: Border.all(color: DojiColors.separator),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 14, right: 4),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text('CALENDAR · $title', style: DojiType.label.copyWith(fontSize: 11)),
                  ),
                ),
                DojiIconButton(
                  icon: Icons.chevron_left_rounded,
                  semanticLabel: 'previous month',
                  outlined: false,
                  onPressed: canBack ? () => _go(-1) : null,
                ),
                DojiIconButton(
                  icon: Icons.chevron_right_rounded,
                  semanticLabel: 'next month',
                  outlined: false,
                  onPressed: _isCurrent ? null : () => _go(1),
                ),
              ],
            ),
          ),
          Padding(
            padding: _inset,
            child: Text(summary, style: DojiType.hint.copyWith(fontSize: 12)),
          ),
          const SizedBox(height: 10),
          // Nearly edge to edge so every day is a 44pt target.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Column(
              children: [
                ExcludeSemantics(
                  child: Row(
                    children: [
                      for (final l in _letters)
                        Expanded(
                          child: Center(child: Text(l, style: DojiType.hint.copyWith(fontSize: 10))),
                        ),
                      if (widget.weekColumn)
                        SizedBox(
                          width: _weekWidth,
                          child: Text('  week', style: DojiType.hint.copyWith(fontSize: 10)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                for (var row = 0; row < rows; row++)
                  Row(
                    children: [
                      for (var col = 0; col < 7; col++)
                        Expanded(child: _cell(row * 7 + col - lead + 1, count, days, kept)),
                      if (widget.weekColumn) _week(row, row * 7 - lead + 1, count, days, kept),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const Padding(
            padding: _inset,
            child: ExcludeSemantics(
              child: Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  _Key(process: DayProcess.kept),
                  _Key(process: DayProcess.broken),
                  _Key(process: DayProcess.unreviewed),
                  _PracticeKey(),
                ],
              ),
            ),
          ),
          if (_selected != null) ...[
            const SizedBox(height: 12),
            Padding(
              padding: _inset,
              child: Semantics(
                liveRegion: true,
                container: true,
                child: Text(
                  dayTrades.isEmpty
                      ? '$_selected ${monthShort(_month.month)} · no trades'
                      : '$_selected ${monthShort(_month.month)} · ${dayTrades.length} '
                            '${dayTrades.length == 1 ? 'trade' : 'trades'}',
                  style: DojiType.label.copyWith(fontSize: 11),
                ),
              ),
            ),
            for (final t in dayTrades)
              Padding(
                padding: _inset,
                child: TradeRow(
                  trade: t,
                  unit: widget.unit,
                  currencySymbol: widget.currencySymbol,
                  onTap: () => widget.onOpenTrade(t),
                ),
              ),
          ],
          const SizedBox(height: 10),
          Padding(
            padding: _inset,
            child: Container(
              padding: const EdgeInsets.only(top: 10),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: DojiColors.separator)),
              ),
              child: Text(
                'colour is your process, not your result. only you see this.',
                style: DojiType.hint.copyWith(fontSize: 11, height: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cell(int day, int count, Map<int, DayResult> days, Map<DateTime, bool> kept) {
    if (day < 1 || day > count) return const SizedBox(height: 52);
    final date = DateTime(_month.year, _month.month, day);
    final r = days[day];
    final trades = r?.trades ?? 0;
    final process = dayProcess(date, kept, trades);
    final practice = widget.practiceDays.contains(date);
    final future = _isCurrent && day > widget.today.day;
    final isSel = _selected == day;
    final value = r == null ? null : formatValue(r.net, widget.unit, widget.currencySymbol);

    final (border, fill, fg) = switch (process) {
      DayProcess.kept => (DojiColors.dojiGreen, DojiColors.greenTint, DojiColors.dojiGreen),
      DayProcess.broken => (DojiColors.tiltOrange, Colors.transparent, DojiColors.tiltOrange),
      DayProcess.unreviewed => (DojiColors.separator, Colors.transparent, DojiColors.textSecondary),
      DayProcess.none => (DojiColors.divider, DojiColors.bg, DojiColors.textSecondary),
    };

    final body = SizedBox(
      height: 48,
      child: Stack(
        children: [
          Positioned(left: 5, top: 3, child: Text('$day', style: DojiType.hint.copyWith(fontSize: 9))),
          if (process.icon != null)
            Positioned(right: 5, top: 2, child: Icon(process.icon, size: 13, color: fg)),
          if (value != null)
            Positioned(
              left: 3,
              right: 3,
              bottom: 5,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: DojiType.data.copyWith(fontSize: 10, color: DojiColors.textSecondary),
                ),
              ),
            ),
          if (practice) const Positioned(left: 0, right: 0, bottom: 1, child: Center(child: _Dot())),
        ],
      ),
    );

    final when = '$day ${monthShort(_month.month)}';
    if (future) {
      return Semantics(
        label: '$when, upcoming',
        child: ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: DashedBorder(radius: 8, child: body),
          ),
        ),
      );
    }
    return DojiPressable(
      onPressed: () => setState(() => _selected = isSel ? null : day),
      borderRadius: BorderRadius.circular(8),
      selected: isSel,
      semanticLabel: [
        when,
        process.label,
        if (trades > 0) '$trades ${trades == 1 ? 'trade' : 'trades'}',
        ?value,
        if (practice) 'practice day',
      ].join(', '),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Container(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: isSel ? DojiColors.textPrimary : border, width: isSel ? 2 : 1.5),
          ),
          child: body,
        ),
      ),
    );
  }
}

bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) => Container(
    width: 4,
    height: 4,
    decoration: const BoxDecoration(color: DojiColors.textPrimary, shape: BoxShape.circle),
  );
}

class _Key extends StatelessWidget {
  const _Key({required this.process});

  final DayProcess process;

  @override
  Widget build(BuildContext context) {
    final color = switch (process) {
      DayProcess.kept => DojiColors.dojiGreen,
      DayProcess.broken => DojiColors.tiltOrange,
      _ => DojiColors.textSecondary,
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(process.icon, size: 13, color: color),
        const SizedBox(width: 5),
        Text(process.label, style: DojiType.hint.copyWith(fontSize: 10)),
      ],
    );
  }
}

class _PracticeKey extends StatelessWidget {
  const _PracticeKey();

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const _Dot(),
      const SizedBox(width: 5),
      Text('practice day', style: DojiType.hint.copyWith(fontSize: 10)),
    ],
  );
}
