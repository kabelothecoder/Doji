// The doji score (documented in me.dart › dojiScore) and the handle.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:doji_app/app/routes.dart';
import 'package:doji_app/features/journal/domain/process_grade.dart';
import 'package:doji_app/features/journal/domain/trade.dart';
import 'package:doji_app/features/me/domain/me.dart';
import 'package:doji_app/features/onboarding/data/onboarding_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../journal/journal_fixtures.dart';

final _kept = [
  for (var d = 0; d < 5; d++) sampleTrade(id: 'k$d', pnl: -10, daysAgo: d, plan: PlanFollowed.yes),
];

void main() {
  group('dojiScore', () {
    int? score(List<Trade> trades, [Set<DateTime> practice = const {}]) =>
        dojiScore(trades: trades, practiceDays: practice, now: journalNow);

    test('under 5 reviewed trades: no score', () {
      expect(score(_kept.take(4).toList()), isNull);
      expect(score([..._kept.take(4), sampleTrade(id: 'u', pnl: 5)]), isNull, reason: 'unreviewed');
    });

    test('all kept, no practice = 800; 6 practice days adds 100; 12+ caps at 200', () {
      expect(score(_kept), 800);
      final six = {for (var d = 1; d <= 6; d++) DateTime(2026, 10, d)};
      expect(score(_kept, six), 900);
      final many = {for (var d = 1; d <= 20; d++) DateTime(2026, 9, 20 + d)};
      expect(score(_kept, many), 1000);
    });

    test('a broken day lowers kept days and plan kept', () {
      final broke = sampleTrade(id: 'b', pnl: 80, daysAgo: 5, plan: PlanFollowed.no);
      // 500 × 5/6 + 300 × 5/6 = 666.7
      expect(score([..._kept, broke]), 667);
    });

    test('older than 28 days is left out', () {
      final old = sampleTrade(id: 'o', pnl: 80, daysAgo: 40, plan: PlanFollowed.no);
      expect(score([..._kept, old]), 800);
    });
  });

  testWidgets('me shows the real score, never "sample data"', (tester) async {
    await withClock(Clock.fixed(journalNow), () async {
      await AppHarness.pump(tester, at: Routes.me, seed: {...seedProfile(), ...seedJournal(_kept)});
      expect(find.text('800'), findsOneWidget);
      expect(find.text('sample data'), findsNothing);
      expect(find.bySemanticsLabel('doji score 800 of 1000, last 28 days'), findsOneWidget);
    });
  }, variant: ios);

  testWidgets('no reviewed trades: me says how to get a score', (tester) async {
    await withClock(Clock.fixed(journalNow), () async {
      await AppHarness.pump(tester, at: Routes.me, seed: seedProfile());
      expect(find.text('review 5 trades to score'), findsOneWidget);
    });
  }, variant: ios);

  testWidgets('handle: invalid is refused, valid is saved and shown', (tester) async {
    await withClock(Clock.fixed(journalNow), () async {
      final h = await AppHarness.pump(tester, at: Routes.me, seed: seedProfile());
      await h.tapText('add a handle');
      await tester.enterText(find.byType(TextField), 'no spaces!');
      await h.wait();
      expect(find.textContaining('letters, numbers and _ only', findRichText: true), findsOneWidget);
      await tester.enterText(find.byType(TextField), '@Sam_trades');
      await h.wait();
      await h.tapText('save');
      expect(find.text('@sam_trades'), findsOneWidget);
      final saved = jsonDecode(h.prefs.getString(PrefsOnboardingRepository.profileKey)!) as Map;
      expect(saved['handle'], 'sam_trades');
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    });
  }, variant: ios);

  testWidgets('200% text: the score card and handle row fit', (tester) async {
    await withClock(Clock.fixed(journalNow), () async {
      await AppHarness.pump(
        tester,
        at: Routes.me,
        seed: {...seedProfile(), ...seedJournal(_kept)},
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    });
  }, variant: ios);
}
