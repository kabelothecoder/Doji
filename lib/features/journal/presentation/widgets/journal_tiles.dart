import 'package:flutter/material.dart';

import '../../../../core/theme/tokens.dart';
import '../../../../core/theme/typography.dart';
import '../../domain/formatting.dart';
import '../../domain/journal_stats.dart';
import '../../domain/trade.dart';

/// Journal home's four header tiles (design: Doji Journal Home canvas): the period's result,
/// plan kept, kept days in a row and how the trader felt before entry. Two by two on a phone,
/// one row when there is room. Never a win rate; the result is a neutral number.
class JournalTiles extends StatelessWidget {
  const JournalTiles({
    super.key,
    required this.stats,
    required this.trades,
    required this.streak,
    required this.bestStreak,
    required this.currencySymbol,
  });

  final JournalStats stats;

  /// The period's trades (for the before-entry tile).
  final List<Trade> trades;
  final int streak;
  final int bestStreak;
  final String currencySymbol;

  @override
  Widget build(BuildContext context) {
    final s = stats;
    final (feltValue, feltSub) = beforeEntry(trades);
    final tiles = [
      _Tile(
        label: 'RESULT',
        value: s.count == 0 ? '—' : formatValue(s.net, s.unit, currencySymbol),
        sub: '${s.count} ${s.count == 1 ? 'trade' : 'trades'}',
      ),
      _Tile(
        label: 'PLAN KEPT',
        value: s.reviewed == 0 ? '—' : '${s.keptPlan} of ${s.reviewed}',
        sub: 'reviewed trades',
        color: s.reviewed == 0 ? null : DojiColors.dojiGreen,
      ),
      _Tile(label: 'KEPT DAYS IN A ROW', value: '$streak', sub: 'best: $bestStreak'),
      _Tile(label: 'BEFORE ENTRY', value: feltValue, sub: feltSub, mono: false),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final perRow = c.maxWidth >= 720 ? 4 : 2;
        final w = (c.maxWidth - 8 * (perRow - 1)) / perRow;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final t in tiles) SizedBox(width: w, child: t)],
        );
      },
    );
  }
}

/// The feeling logged most often before entry, and how many trades started at 7+ intensity.
(String, String) beforeEntry(List<Trade> trades) {
  final felt = [for (final t in trades) ?t.before];
  if (felt.isEmpty) return ('—', 'log a feeling on a trade');
  final counts = <String, int>{};
  for (final e in felt) {
    counts[e.name] = (counts[e.name] ?? 0) + 1;
  }
  final top = counts.entries.reduce((a, b) => b.value > a.value ? b : a);
  final high = felt.where((e) => e.intensity >= 7).length;
  return ('mostly ${top.key}', high == 0 ? 'none at 7+' : '7+ on $high ${high == 1 ? 'trade' : 'trades'}');
}

class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.value, required this.sub, this.color, this.mono = true});

  final String label;
  final String value;
  final String sub;
  final Color? color;
  final bool mono;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: '${label.toLowerCase()}: $value, $sub',
    child: ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: DojiColors.elevated1,
          borderRadius: BorderRadius.circular(DojiRadius.card),
          border: Border.all(color: DojiColors.separator),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: DojiType.label.copyWith(fontSize: 11, color: DojiColors.textSecondary)),
            const SizedBox(height: 6),
            Text(
              value,
              style: (mono ? DojiType.data.copyWith(fontSize: 22) : DojiType.body.copyWith(fontSize: 18))
                  .copyWith(color: color ?? DojiColors.textPrimary, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 4),
            Text(sub, style: DojiType.hint.copyWith(fontSize: 12)),
          ],
        ),
      ),
    ),
  );
}
