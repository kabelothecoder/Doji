// Official brand buttons (Apple's SignInWithAppleButton, Google's G) and
// "withdraw consent" in settings.
import 'package:doji_app/app/routes.dart';
import 'package:doji_app/core/widgets/widgets.dart';
import 'package:doji_app/features/auth/presentation/auth_controller.dart';
import 'package:doji_app/features/splash/domain/launch_destination.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../helpers/app_harness.dart';
import '../helpers/copy_scan.dart';

void main() {
  testWidgets('A1 uses the official Apple button and the Google G', (tester) async {
    await AppHarness.pump(tester, at: Routes.signIn, seed: seedProfile());
    expect(find.byType(SignInWithAppleButton), findsOneWidget);
    expect(
      find.descendant(of: find.byType(AuthMethodButton), matching: find.byType(SvgPicture)),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp(r'with Apple$')), findsOneWidget);
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  }, variant: ios);

  testWidgets('A1 at 200% text: no overflow', (tester) async {
    await AppHarness.pump(tester, at: Routes.signIn, seed: seedProfile(), textScale: 2);
    expect(tester.takeException(), isNull);
  }, variant: ios);

  testWidgets('withdraw consent: cancel keeps it; withdraw sends launch to A7', (tester) async {
    final h = await AppHarness.pump(tester, at: Routes.settings, seed: {...seedProfile(), ...seedSession()});
    expect(h.container.read(launchRouteProvider), isNot(Routes.consent));

    await h.tapText('withdraw consent');
    expect(find.text('withdraw consent?'), findsOneWidget);
    await h.tapText('cancel');
    expect(h.container.read(launchRouteProvider), isNot(Routes.consent));

    await h.tapText('withdraw consent');
    await h.tapText('withdraw');
    final user = h.container.read(authSessionProvider)!;
    expect(user, isNotNull, reason: 'still signed in');
    h.container.invalidate(launchRouteProvider);
    expect(h.container.read(launchRouteProvider), Routes.consent);
  }, variant: ios);

  testWidgets('signed out: no withdraw row', (tester) async {
    await AppHarness.pump(tester, at: Routes.settings, seed: seedProfile());
    expect(find.text('withdraw consent'), findsNothing);
  }, variant: ios);

  test('copy rules: settings and the auth buttons', () {
    expect(scanCopy(['lib/features/settings', 'lib/core/widgets/auth_method_button.dart']), greaterThan(10));
  });
}
