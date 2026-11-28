import 'package:doji_app/features/accounts/domain/trading_account.dart';
import 'package:doji_app/features/journal/data/trade_import.dart';
import 'package:doji_app/features/journal/domain/trade.dart';
import 'package:doji_app/features/markets/data/mt5_api.dart';
import 'package:flutter_test/flutter_test.dart';

class _Api implements Mt5Api {
  _Api(this.answer);

  final Object answer;
  final calls = <String>[];

  @override
  Future<Map<String, dynamic>> call(
    String action,
    String accountRef, [
    Map<String, Object?> body = const {},
  ]) async {
    calls.add(action);
    if (answer is Exception) throw answer as Exception;
    return answer as Map<String, dynamic>;
  }
}

const _row = {
  'ticket': '991',
  'symbol': 'EURUSD',
  'side': 'long',
  'volume': 0.5,
  'openPrice': 1.1000,
  'closePrice': 1.0980,
  'openTime': 1764000000000,
  'closeTime': 1764003600000,
  'stopLoss': 1.0980,
  'target': 1.1040,
  'net': -100.0,
};

void main() {
  test('a deals row becomes an unreviewed mt5 trade with risk from the stop', () {
    final t = tradeFromMt5(Map.of(_row), 'acc')!;
    expect(t.id, 'mt5:acc:991');
    expect(t.direction, TradeDirection.long);
    expect(t.pnl, -100);
    expect(t.riskMoney, closeTo(100, 1e-6)); // stopped out at the stop = 1R
    expect(t.source, 'mt5');
    expect(t.reviewedAt, isNull);
    expect(t.closedAt.isUtc, isTrue);
  });

  test('no stop = no risk; malformed rows are dropped', () {
    expect(tradeFromMt5({..._row, 'stopLoss': null}, 'a')!.riskMoney, isNull);
    expect(tradeFromMt5({..._row, 'side': null}, 'a'), isNull);
    expect(tradeFromMt5({..._row, 'closeTime': null}, 'a'), isNull);
  });

  const linked = TradingAccount(
    id: 'acc',
    name: 'mt5',
    brokerLink: BrokerLink(server: 'Demo', login: 1),
  );

  test('import reads deals only for a linked account and survives failures', () async {
    final ok = _Api({
      'trades': [_row, 'junk'],
    });
    expect(await Mt5TradeImport(ok).closedTrades(linked), hasLength(1));
    final unlinked = _Api({
      'trades': [_row],
    });
    expect(await Mt5TradeImport(unlinked).closedTrades(const TradingAccount(id: 'x', name: 'x')), isEmpty);
    expect(unlinked.calls, isEmpty);
    expect(await Mt5TradeImport(_Api(const Mt5Failure('not linked'))).closedTrades(linked), isEmpty);
  });
}
