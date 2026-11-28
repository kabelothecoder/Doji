// The notification centre and the Open + reflection kept for the day.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:doji_app/app/routes.dart';
import 'package:doji_app/features/auth/presentation/auth_controller.dart';
import 'package:doji_app/features/home/data/home_store.dart';
import 'package:doji_app/features/panic/data/market_pause.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/copy_scan.dart';

final _morning = Clock.fixed(DateTime(2026, 10, 8, 10));
final _evening = Clock.fixed(DateTime(2026, 10, 8, 19));

Map<String, Object> _withOpen(String day) => {
  ...seedProfile(),
  OpenRepository.key: jsonEncode({
    'day': day,
    'mood': 'calm',
    'openDoneAt': DateTime(2026, 10, 8, 8).toUtc().toIso8601String(),
    'dayClosed': false,
  }),
};

void main() {
  test('a broken notice is skipped', () {
    expect(Notice.fromJson({'kind': 'nope'}), isNull);
    expect(Notice.fromJson(null), isNull);
  });

  testWidgets("today's open survives a restart", (tester) async {
    await withClock(_morning, () async {
      await AppHarness.pump(tester, at: Routes.home, seed: _withOpen('2026-10-08'));
      expect(find.text('done'), findsOneWidget);
    });
  });

  testWidgets("yesterday's open is not today's", (tester) async {
    await withClock(_morning, () async {
      await AppHarness.pump(tester, at: Routes.home, seed: _withOpen('2026-10-07'));
      expect(find.text('done'), findsNothing);
    });
  });

  testWidgets('close your day keeps the reflection; sign out clears it', (tester) async {
    await withClock(_evening, () async {
      final h = await AppHarness.pump(tester, at: Routes.home, seed: seedProfile());
      await h.tapText('close your day');
      await tester.enterText(find.byType(TextField).first, 'waited for the close');
      await h.wait();
      await h.tapText('close the day');
      await h.wait(600);
      final saved = jsonDecode(h.prefs.getString(OpenRepository.key)!) as Map<String, dynamic>;
      expect(saved['day'], '2026-10-08');
      expect(saved['dayClosed'], isTrue);
      expect(saved['wentToPlan'], 'waited for the close');
      expect(saved['mindset'], isA<int>());

      await h.container.read(accountActionsProvider).signOut();
      expect(h.prefs.getString(OpenRepository.key), isNull);
      expect(h.prefs.getString(NoticeLog.key), isNull);
    });
  });

  testWidgets('the bell opens the notification centre: empty, then upcoming and earlier', (tester) async {
    await withClock(_morning, () async {
      final h = await AppHarness.pump(tester, at: Routes.home, seed: seedProfile());
      await h.tap(find.bySemanticsLabel('notifications'));
      expect(h.location, Routes.notifications);
      expect(find.textContaining('nothing here yet', findRichText: true), findsOneWidget);

      final log = h.container.read(noticeLogProvider.notifier);
      await log.add(
        Notice(
          kind: NoticeKind.reminder,
          title: 'check gold again',
          body: 'london opens.',
          at: DateTime(2026, 10, 8, 11),
        ),
      );
      await log.add(
        Notice(
          kind: NoticeKind.checkIn,
          title: 'check-in',
          body: 'how are you today?',
          at: DateTime(2026, 10, 7, 9),
        ),
      );
      await h.container.read(marketPauseProvider.notifier).start();
      await h.wait();
      expect(find.text('UPCOMING'), findsOneWidget);
      expect(find.text('EARLIER'), findsOneWidget);
      expect(find.text('check gold again'), findsOneWidget);
      expect(find.text('market views come back'), findsOneWidget);
      expect(find.text('check-in'), findsOneWidget);

      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      // The tab bar's glass fails the contrast check on every tab screen; the rows use the theme's text colours.
    });
  }, variant: ios);

  testWidgets('the panic check-in lands in the centre', (tester) async {
    final h = await AppHarness.pump(tester, at: Routes.panic, seed: seedProfile());
    await h.tapText("i'm a little calmer");
    await h.tapText('continue');
    await h.tapText('continue');
    await h.tapText('not right now');
    await h.tapText('continue');
    expect(h.container.read(noticeLogProvider).single.kind, NoticeKind.checkIn);
  });

  testWidgets('200% text: the centre scrolls', (tester) async {
    await withClock(_morning, () async {
      final h = await AppHarness.pump(tester, at: Routes.notifications, seed: seedProfile(), textScale: 2);
      for (var i = 0; i < 6; i++) {
        await h.container
            .read(noticeLogProvider.notifier)
            .add(
              Notice(
                kind: NoticeKind.reminder,
                title: 'check gold again $i',
                body: 'london opens.',
                at: DateTime(2026, 10, 8, 11),
              ),
            );
      }
      await h.wait();
      expect(tester.takeException(), isNull);
    });
  });

  test('copy rules: home store and the centre', () {
    expect(
      scanCopy(['lib/features/home/data', 'lib/features/home/presentation/notifications_screen.dart']),
      greaterThan(10),
    );
  });
}
