// The panic flow's gaps: the pause on Home, a trusted contact, the coach in
// calm mode.
import 'package:clock/clock.dart';
import 'package:doji_app/app/routes.dart';
import 'package:doji_app/core/widgets/widgets.dart';
import 'package:doji_app/features/auth/presentation/auth_controller.dart';
import 'package:doji_app/features/coach/domain/coach.dart';
import 'package:doji_app/features/coach/presentation/coach_screen.dart';
import 'package:doji_app/features/panic/data/market_pause.dart';
import 'package:doji_app/features/panic/data/trusted_contact.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/copy_scan.dart';

final _morning = Clock.fixed(DateTime(2026, 10, 8, 10));

Future<void> _toSupport(AppHarness h) async {
  await h.tapText("i'm a little calmer");
  await h.tapText('continue');
  await h.tapText('continue');
  await h.tapText('not right now');
}

void main() {
  test('calm replies keep two sentences, and the helpline whole', () {
    expect(calmReply('one. two. three. four.'), 'one. two.');
    expect(calmReply('just one.'), 'just one.');
    const help = 'please call SADAG on 0800 567 567. they are there. any time. now.';
    expect(calmReply(help), help);
  });

  test('telPath keeps digits and a leading plus', () {
    expect(telPath('+27 (82) 555-0101'), '+27825550101');
  });

  testWidgets('the pause shows on the brief card', (tester) async {
    await withClock(_morning, () async {
      final h = await AppHarness.pump(tester, at: Routes.home, seed: seedProfile());
      expect(find.textContaining('market views paused'), findsNothing);
      await h.container.read(marketPauseProvider.notifier).start();
      await h.wait();
      expect(find.textContaining('market views paused until'), findsOneWidget);
    });
  });

  testWidgets('the pause shows in the docked rail', (tester) async {
    await withClock(_morning, () async {
      final h = await AppHarness.pump(
        tester,
        at: Routes.home,
        seed: seedProfile(),
        size: const Size(1400, 900),
      );
      await h.container.read(marketPauseProvider.notifier).start();
      await h.wait();
      final rail = find.descendant(
        of: find.byType(DojiRailPanel),
        matching: find.textContaining('market views paused'),
      );
      expect(rail, findsOneWidget);
    });
  });

  testWidgets('trusted contact: add, call, change, cleared on sign out', (tester) async {
    final h = await AppHarness.pump(tester, at: Routes.panic, seed: seedProfile());
    await _toSupport(h);
    await h.tapText('add someone you trust');
    expect(find.text('someone you trust'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'mo');
    await tester.enterText(find.byType(TextField).at(1), '+27 82 555 0101');
    await h.wait();
    await h.tapText('save');
    expect(h.container.read(trustedContactProvider), (name: 'mo', number: '+27 82 555 0101'));
    expect(find.text('call mo'), findsOneWidget);

    expect(find.bySemanticsLabel('call mo, +27 82 555 0101'), findsOneWidget);

    await h.tap(find.bySemanticsLabel('change trusted contact'));
    await h.tapText('remove');
    expect(h.container.read(trustedContactProvider), isNull);
    expect(find.text('add someone you trust'), findsOneWidget);

    await h.container.read(trustedContactProvider.notifier).set('mo', '0825550101');
    await h.container.read(accountActionsProvider).signOut();
    expect(h.prefs.getString('doji.panic.v1.contact'), isNull);
  });

  testWidgets('talk opens the coach in calm mode: its own opener, no plan buttons', (tester) async {
    final h = await AppHarness.pump(tester, at: Routes.panic, seed: seedProfile());
    await h.tapText("i'm a little calmer");
    await h.tapText('continue');
    await h.tapText('continue');
    await h.tapText('talk to the coach');
    await h.wait(3000);
    expect(tester.widget<CoachScreen>(find.byType(CoachScreen)).calm, isTrue);
    expect(find.textContaining("i'm here. no market talk"), findsWidgets);
    expect(find.text('see pro trader'), findsNothing, reason: 'free plan, but calm mode has no upsell');
  });

  testWidgets('a11y: the support step and the contact sheet', (tester) async {
    final h = await AppHarness.pump(tester, at: Routes.panic, seed: seedProfile());
    await _toSupport(h);
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    await h.tapText('add someone you trust');
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  });

  testWidgets('a11y: 200% text on the support step scrolls', (tester) async {
    final h = await AppHarness.pump(tester, at: Routes.panic, seed: seedProfile(), textScale: 2);
    await _toSupport(h);
    expect(tester.takeException(), isNull);
    expect(find.text('add someone you trust'), findsOneWidget);
  });

  test('copy rules: the panic flow and calm mode', () {
    expect(scanCopy(['lib/features/panic', 'lib/features/coach/domain/coach.dart']), greaterThan(20));
  });
}
