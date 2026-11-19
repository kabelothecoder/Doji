// 1b's "build my strategy" and the strategy version on the markets list.
import 'package:clock/clock.dart';
import 'package:doji_app/app/routes.dart';
import 'package:doji_app/features/onboarding/domain/profile_doji.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/clocks.dart';
import '../helpers/copy_scan.dart';
import '../helpers/sample_profile.dart';

Map<String, Object> _seed({StrategyProfile? strategy}) => seedProfile(
  profile: profileWith(
    name: 'sam',
    instruments: const ['EURUSD'],
    sessions: const ['london'],
    strategy: strategy,
    rules: const TradingRules(riskPerTrade: 1, maxTradesPerDay: 3, dailyLossLimit: 2),
    pledgedAt: DateTime.utc(2026, 7, 1),
    completedAt: DateTime.utc(2026, 7, 1),
  ),
);

void main() {
  testWidgets('no strategy: build my strategy opens the account editor at strategy', (tester) async {
    await withClock(summerDay, () async {
      final h = await AppHarness.pump(tester, at: Routes.pairDetail('EURUSD'), seed: _seed());
      final button = find.text('build my strategy');
      await tester.scrollUntilVisible(button, 300, scrollable: find.byType(Scrollable).first);
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await h.tap(button);
      expect(h.location, startsWith('/settings/accounts/'));
    });
  }, variant: ios);

  testWidgets('the list shows the strategy version', (tester) async {
    await withClock(summerDay, () async {
      await AppHarness.pump(
        tester,
        at: Routes.markets,
        seed: _seed(
          strategy: const StrategyProfile(parsed: ParsedStrategy(setup: 'london breakout')),
        ),
      );
      expect(find.text('london breakout · v1'), findsOneWidget);
    });
  }, variant: ios);

  testWidgets('200% text: the no-strategy card scrolls', (tester) async {
    await withClock(summerDay, () async {
      await AppHarness.pump(tester, at: Routes.pairDetail('EURUSD'), seed: _seed(), textScale: 2);
      expect(tester.takeException(), isNull);
    });
  }, variant: ios);

  test('copy rules: markets presentation', () {
    expect(scanCopy(['lib/features/markets/presentation']), greaterThan(50));
  });
}
