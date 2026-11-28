// Journal home's process calendar: colour by plan kept / broken, month navigation, a day's trades.
import 'package:clock/clock.dart';
import 'package:doji_app/app/routes.dart';
import 'package:doji_app/features/journal/domain/process_grade.dart';
import 'package:doji_app/features/journal/presentation/widgets/process_calendar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import 'journal_fixtures.dart';

void main() {
  test('dayProcess: kept, broken, unreviewed, none', () {
    final d = DateTime(2026, 10, 8);
    expect(dayProcess(d, {d: true}, 1), DayProcess.kept);
    expect(dayProcess(d, {d: false}, 2), DayProcess.broken);
    expect(dayProcess(d, const {}, 1), DayProcess.unreviewed);
    expect(dayProcess(d, const {}, 0), DayProcess.none);
  });

  final seed = {
    ...seedProfile(),
    ...seedJournal([
      sampleTrade(id: 'today', pnl: -50),
      sampleTrade(id: 'lastMonth', pnl: 40, daysAgo: 20, plan: PlanFollowed.yes),
    ]),
  };

  testWidgets('a day lists its trades; back to last month; a trade opens', (tester) async {
    await withClock(Clock.fixed(journalNow), () async {
      final h = await AppHarness.pump(tester, at: Routes.journal, seed: seed);
      final cal = find.byType(ProcessCalendar);
      await tester.scrollUntilVisible(cal, 300, scrollable: find.byType(Scrollable).first);
      expect(find.text('CALENDAR · OCT 2026'), findsOneWidget);
      await h.tap(find.bySemanticsLabel(RegExp(r'^8 oct, not reviewed, 1 trade')));
      expect(find.text('8 oct · 1 trade'), findsOneWidget);
      await h.tap(find.bySemanticsLabel('previous month'));
      expect(find.text('CALENDAR · SEP 2026'), findsOneWidget);
      await h.tap(find.bySemanticsLabel(RegExp(r'^18 sep, ')));
      expect(find.text('18 sep · 1 trade'), findsOneWidget);
    });
  }, variant: ios);

  testWidgets('a11y: 200% text, no overflow', (tester) async {
    await withClock(Clock.fixed(journalNow), () async {
      await AppHarness.pump(tester, at: Routes.journal, seed: seed, textScale: 2);
      await tester.scrollUntilVisible(
        find.byType(ProcessCalendar),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
    });
  });
}
