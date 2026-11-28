// Less typing: reading a broker screenshot / pasted text into the manual add, and charts on a trade.
import 'package:clock/clock.dart';
import 'package:doji_app/app/routes.dart';
import 'package:doji_app/features/journal/data/chart_images.dart';
import 'package:doji_app/features/journal/domain/trade.dart';
import 'package:doji_app/features/journal/domain/trade_text_reader.dart';
import 'package:doji_app/features/journal/presentation/journal_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/copy_scan.dart';
import 'journal_fixtures.dart';

const _mt5Mobile = '''
EURUSD, buy 0.10
1.08450 → 1.08720
S/L: 1.08200   T/P: 1.09000
Profit: 27.00
2026.10.08 08:12:33
2026.10.08 09:40:02
''';

const _mt5Desktop = '''
Ticket 5512 Time 2026.10.07 14:05 Type sell Volume 0.50 Symbol xauusd
Price 2650.40 S / L 2655.00 T / P 2640.00 Time 2026.10.07 15:30 Price 2645.10 Profit 265.00
''';

class _FakeImages implements ChartImages {
  _FakeImages(this.text);
  final String? text;
  final deleted = <String>[];
  var n = 0;

  @override
  Future<String?> pick() async => 'charts/${++n}.png';
  @override
  Future<String?> read(String path) async => text;
  @override
  Future<void> delete(String path) async => deleted.add(path);
}

void main() {
  group('readTradeText', () {
    test('MT5 mobile position card', () {
      final r = readTradeText(_mt5Mobile);
      expect(r.symbol, 'EURUSD');
      expect(r.direction, TradeDirection.long);
      expect(r.size, 0.10);
      expect(r.entry, 1.08450);
      expect(r.exit, 1.08720);
      expect(r.stop, 1.08200);
      expect(r.target, 1.09000);
      expect(r.result, 27.0);
      expect(r.openedAt, DateTime(2026, 10, 8, 8, 12, 33));
      expect(r.closedAt, DateTime(2026, 10, 8, 9, 40, 2));
      expect(r.found, 10);
    });

    test('MT5 desktop history row, lower-case symbol, short', () {
      final r = readTradeText(_mt5Desktop);
      expect(r.symbol, 'XAUUSD');
      expect(r.direction, TradeDirection.short);
      expect(r.size, 0.50);
      expect(r.stop, 2655.0);
      expect(r.target, 2640.0);
      expect(r.result, 265.0);
      expect(r.openedAt, DateTime(2026, 10, 7, 14, 5));
      expect(r.closedAt, DateTime(2026, 10, 7, 15, 30));
    });

    test('TradingView style: EUR/USD, long, entry / exit labels, decimal commas, negative result', () {
      final r = readTradeText(
        'EUR/USD Long Position\nEntry price 1,0845\nExit price 1,0820\nQty 2\nP&L -50.00',
      );
      expect(r.symbol, 'EURUSD');
      expect(r.direction, TradeDirection.long);
      expect(r.entry, 1.0845);
      expect(r.exit, 1.0820);
      expect(r.size, 2);
      expect(r.result, -50.0);
    });

    test('nothing tradeable = nothing found', () {
      expect(readTradeText('a photo of my cat').found, 0);
    });
  });

  test('charts survive save and load; old records have none', () {
    final t = sampleTrade(id: 'c1', pnl: 10).withCharts(['a.png', 'b.png']);
    expect(Trade.fromJson(t.toJson())!.charts, ['a.png', 'b.png']);
    final old = t.toJson()..remove('charts');
    expect(Trade.fromJson(old)!.charts, isEmpty);
    expect(t.withStrategyVersion(2).charts, ['a.png', 'b.png'], reason: 'kept through copies');
  });

  testWidgets('read a screenshot fills the form, keeps the chart, saves it on the trade', (tester) async {
    await withClock(Clock.fixed(journalNow), () async {
      final images = _FakeImages(_mt5Mobile);
      final h = await AppHarness.pump(
        tester,
        at: Routes.addTrade,
        seed: seedProfile(),
        overrides: [chartImagesProvider.overrideWithValue(images)],
      );
      await h.tap(find.text('read a screenshot'));
      await h.wait(300);
      expect(find.textContaining('read 10 fields'), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) => w is EditableText && w.controller.text == '1.0845'),
        findsOneWidget,
      );
      await h.tap(find.text('save trade'));
      await h.wait(600);
      final saved = ProviderScope.containerOf(
        tester.element(find.byType(Navigator).first),
      ).read(journalControllerProvider).first;
      expect(saved.symbol, 'EURUSD');
      expect(saved.stop, 1.082);
      expect(saved.charts, ['charts/1.png']);
    });
  }, variant: ios);

  testWidgets('a device that cannot read images keeps the screenshot and says so', (tester) async {
    await withClock(Clock.fixed(journalNow), () async {
      final h = await AppHarness.pump(
        tester,
        at: Routes.addTrade,
        seed: seedProfile(),
        overrides: [chartImagesProvider.overrideWithValue(_FakeImages(null))],
      );
      await h.tap(find.text('read a screenshot'));
      await h.wait(300);
      expect(find.textContaining("can't read images yet"), findsOneWidget);
      expect(find.bySemanticsLabel('chart 1, open full size'), findsOneWidget);
    });
  }, variant: ios);

  testWidgets('trade detail: add and remove a chart', (tester) async {
    await withClock(Clock.fixed(journalNow), () async {
      final images = _FakeImages(null);
      final h = await AppHarness.pump(
        tester,
        at: Routes.tradeDetail('t1'),
        seed: {
          ...seedProfile(),
          ...seedJournal([sampleTrade(id: 't1', pnl: 10)]),
        },
        overrides: [chartImagesProvider.overrideWithValue(images)],
      );
      await h.tap(find.text('add a chart'));
      await h.wait(300);
      expect(find.bySemanticsLabel('chart 1, open full size'), findsOneWidget);
      await h.tap(find.byTooltip('remove chart 1'));
      await h.wait(300);
      expect(find.bySemanticsLabel('chart 1, open full size'), findsNothing);
      expect(images.deleted, ['charts/1.png']);
    });
  }, variant: ios);

  test('copy rules: the screenshot and chart copy', () {
    expect(
      scanCopy([
        'lib/features/journal/presentation/manual_trade_screen.dart',
        'lib/features/journal/presentation/widgets/chart_strip.dart',
      ]),
      greaterThan(10),
    );
  });
}
