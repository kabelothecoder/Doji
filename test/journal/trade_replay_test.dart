// Trade detail's REPLAY: the trade's day in the replay chart, no live brief.
import 'package:clock/clock.dart';
import 'package:doji_app/app/routes.dart';
import 'package:doji_app/features/markets/data/brief_allowance_repository.dart';
import 'package:doji_app/features/replay/presentation/replay_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/copy_scan.dart';
import 'journal_fixtures.dart';

void main() {
  final seed = {
    ...seedProfile(),
    ...seedJournal([sampleTrade(id: 't1', pnl: -50)]),
  };

  testWidgets('replay this day opens the replay chart on the trade day; no brief spent', (tester) async {
    await withClock(Clock.fixed(journalNow), () async {
      final h = await AppHarness.pump(tester, at: Routes.tradeDetail('t1'), seed: seed);
      final button = find.text('replay this day');
      await tester.scrollUntilVisible(button, 200, scrollable: find.byType(Scrollable).first);
      await h.tap(button);
      await h.wait(600);
      final screen = tester.widget<ReplayScreen>(find.byType(ReplayScreen));
      expect(screen.symbol, 'XAUUSD');
      expect(screen.day, DateTime.utc(2026, 10, 8));
      expect(screen.gym, isFalse);
      expect(h.prefs.getString(BriefAllowanceRepository.key), isNull, reason: 'no live brief read');
    });
  }, variant: ios);

  testWidgets('a11y: the replay card is a labelled 44pt button; 200% text scrolls', (tester) async {
    await withClock(Clock.fixed(journalNow), () async {
      await AppHarness.pump(tester, at: Routes.tradeDetail('t1'), seed: seed, textScale: 2);
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('replay this day'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });
  }, variant: ios);

  test('copy rules: trade detail', () {
    expect(scanCopy(['lib/features/journal/presentation/trade_detail_screen.dart']), greaterThan(10));
  });
}
