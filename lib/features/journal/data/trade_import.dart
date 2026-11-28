import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../accounts/domain/trading_account.dart';
import '../../markets/data/mt5_api.dart';
import '../domain/trade.dart';
import '../presentation/journal_controller.dart';

/// Closed trades from the broker that the journal has not seen yet (Doji Trade Journal Phone ›
/// imported). An imported trade arrives unreviewed with `source` set (mt5, csv…); the journal
/// asks for a 20-second review.
abstract interface class TradeImport {
  /// Trades closed on [account] at the broker; the journal keeps the ones it has not saved.
  Future<List<Trade>> closedTrades(TradingAccount account);
}

/// Nothing to read (no Supabase, tests). Tests override [tradeImportProvider] with trades.
class NoTradeImport implements TradeImport {
  const NoTradeImport();

  @override
  Future<List<Trade>> closedTrades(TradingAccount account) async => const [];
}

/// How far back each journal visit asks the broker; ids already saved are skipped.
const kImportLookback = Duration(days: 30);

/// Closed MT5 positions of a linked account through the `mt5` function's `deals` action.
/// The result is the broker's own figure (profit + commission + fee + swap) in the account
/// currency, so no rate is needed. Risk comes from the stop the position had at close.
class Mt5TradeImport implements TradeImport {
  const Mt5TradeImport(this._api);

  final Mt5Api _api;

  @override
  Future<List<Trade>> closedTrades(TradingAccount account) async {
    if (account.brokerLink == null) return const [];
    final Map<String, dynamic> res;
    try {
      res = await _api.call('deals', account.id, {
        'from': clock.now().subtract(kImportLookback).millisecondsSinceEpoch,
      });
    } on Object {
      return const []; // offline or not linked: try again next visit
    }
    final rows = res['trades'];
    if (rows is! List) return const [];
    return [
      for (final r in rows)
        if (r is Map) ?tradeFromMt5(r.cast<String, Object?>(), account.id),
    ];
  }
}

/// One `deals` row as an unreviewed trade, or null when it is malformed.
Trade? tradeFromMt5(Map<String, Object?> r, String accountId) {
  double? n(String k) => (r[k] as num?)?.toDouble();
  final ticket = r['ticket'], symbol = r['symbol'];
  final direction = TradeDirection.fromName(r['side'] as String?);
  final entry = n('openPrice'), exit = n('closePrice'), size = n('volume'), net = n('net');
  final opened = n('openTime'), closed = n('closeTime');
  if (ticket is! String || symbol is! String || symbol.isEmpty || direction == null) return null;
  if (entry == null || exit == null || size == null || net == null || opened == null || closed == null) {
    return null;
  }
  final stop = n('stopLoss');
  // Money per unit of price is net ÷ move, so the stop's distance gives the risk.
  // shortcut: costs are folded into that rate, off by the commission on small moves.
  final move = (exit - entry).abs();
  final risk = stop != null && move > 0 ? (net.abs() / move * (entry - stop).abs()) : null;
  return Trade(
    id: 'mt5:$accountId:$ticket',
    symbol: symbol,
    direction: direction,
    openedAt: DateTime.fromMillisecondsSinceEpoch(opened.toInt(), isUtc: true),
    closedAt: DateTime.fromMillisecondsSinceEpoch(closed.toInt(), isUtc: true),
    entry: entry,
    exit: exit,
    size: size,
    pnl: net,
    stop: stop,
    target: n('target'),
    riskMoney: risk == null || risk <= 0 ? null : risk,
    source: 'mt5',
    accountId: accountId,
  );
}

final tradeImportProvider = Provider<TradeImport>((ref) {
  final api = ref.watch(mt5ApiProvider);
  return api == null ? const NoTradeImport() : Mt5TradeImport(api);
});

/// Pulls new closed trades for the active account once per journal visit and saves them.
/// The value is how many were added.
final journalImportProvider = FutureProvider.autoDispose<int>((ref) async {
  final account = ref.read(journalProfileProvider).activeAccount;
  if (account == null) return 0;
  final fetched = await ref.read(tradeImportProvider).closedTrades(account);
  final journal = ref.read(journalControllerProvider.notifier);
  final known = {for (final t in ref.read(journalControllerProvider)) t.id};
  var added = 0;
  for (final t in fetched) {
    if (known.contains(t.id)) continue;
    await journal.add(t);
    added++;
  }
  return added;
});
