// Helplines by region: SADAG in ZA, the country's own line elsewhere, a
// fallback list otherwise.
import 'package:doji_app/app/routes.dart';
import 'package:doji_app/core/helplines.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/copy_scan.dart';

List<Helpline> _for(String? region) {
  final c = ProviderContainer(overrides: [helplineRegionProvider.overrideWithValue(region)]);
  addTearDown(c.dispose);
  return c.read(helplinesProvider);
}

Future<void> _toSupport(AppHarness h) async {
  await h.tapText("i'm a little calmer");
  await h.tapText('continue');
  await h.tapText('continue');
  await h.tapText('not right now');
}

void main() {
  test('ZA is SADAG; GB samaritans; unknown falls back to 112 and SADAG', () {
    expect(_for('ZA').single, kSadag);
    expect(_for('GB').single.number, '116 123');
    expect(_for('US').single.number, '988');
    expect(_for('XX').map((l) => l.number), ['112', kSadag.number]);
    expect(_for(null).first.number, '112');
  });

  test('every number dials: digits and spaces only', () {
    for (final r in ['ZA', 'US', 'CA', 'GB', 'IE', 'AU', 'NZ', 'IN', 'DE', 'FR', null]) {
      for (final l in _for(r)) {
        expect(RegExp(r'^[\d ]+$').hasMatch(l.number), isTrue, reason: '$r ${l.number}');
      }
    }
  });

  testWidgets('panic support in GB: samaritans, tappable', (tester) async {
    final h = await AppHarness.pump(tester, at: Routes.panic, seed: seedProfile(), region: 'GB');
    await _toSupport(h);
    expect(find.text('call samaritans'), findsOneWidget);
    expect(find.text('call SADAG'), findsNothing);
    expect(find.bySemanticsLabel('call samaritans, 116 123'), findsOneWidget);
  });

  testWidgets('panic support with no list: 112 and SADAG, a11y floor', (tester) async {
    final h = await AppHarness.pump(tester, at: Routes.panic, seed: seedProfile(), region: 'XX');
    await _toSupport(h);
    expect(find.text('call emergency'), findsOneWidget);
    expect(find.text('call SADAG'), findsOneWidget);
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  });

  testWidgets('the coach footer names the region line', (tester) async {
    await AppHarness.pump(tester, at: Routes.coach, seed: seedProfile(), region: 'AU');
    expect(find.textContaining('lifeline', findRichText: true), findsWidgets);
    expect(find.textContaining('13 11 14', findRichText: true), findsWidgets);
  });

  test('copy rules: helplines and the distress card', () {
    expect(
      scanCopy(['lib/core/helplines.dart', 'lib/features/coach/presentation/widgets/distress_card.dart']),
      greaterThan(10),
    );
  });
}
