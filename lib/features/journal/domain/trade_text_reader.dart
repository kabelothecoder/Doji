import '../../markets/domain/instrument_catalog.dart';
import 'trade.dart';

/// What doji could read from a broker screenshot or pasted trade text.
/// Every field is optional: the form fills what was found and the trader
/// checks the rest.
class ReadTrade {
  const ReadTrade({
    this.symbol,
    this.direction,
    this.size,
    this.entry,
    this.exit,
    this.stop,
    this.target,
    this.result,
    this.openedAt,
    this.closedAt,
  });

  final String? symbol;
  final TradeDirection? direction;
  final double? size;
  final double? entry;
  final double? exit;
  final double? stop;
  final double? target;

  /// The broker's own result figure, in the account currency.
  final double? result;

  /// Local wall-clock times as printed on the screenshot.
  final DateTime? openedAt;
  final DateTime? closedAt;

  /// How many fields were found (0 = nothing read).
  int get found => [
    symbol,
    direction,
    size,
    entry,
    exit,
    stop,
    target,
    result,
    openedAt,
    closedAt,
  ].where((v) => v != null).length;
}

const _num = r'(-?\d[\d ,]*(?:\.\d+)?)';

double? _toDouble(String? raw) {
  if (raw == null) return null;
  var s = raw.replaceAll(' ', '');
  // "1,234.50" → thousands comma; "1,0845" → decimal comma.
  s = s.contains('.') ? s.replaceAll(',', '') : s.replaceAll(',', '.');
  return double.tryParse(s);
}

double? _after(String text, String labels) {
  final m = RegExp('(?:$labels)\\s*[:=]?\\s*$_num', caseSensitive: false).firstMatch(text);
  return _toDouble(m?.group(1));
}

/// Reads MT4/MT5 (desktop and mobile), cTrader, TradingView and Deriv style
/// trade text, as OCR returns it from a screenshot or as copied from the
/// platform. Pure: tested in `trade_text_reader_test.dart`.
ReadTrade readTradeText(String raw) {
  final text = raw.replaceAll('\r', '');
  final upper = text.toUpperCase();

  // Symbol: the first catalogue symbol in the text, "EUR/USD" and "EURUSD.m" included.
  String? symbol;
  var at = 1 << 30;
  for (final i in instrumentCatalog) {
    final sym = RegExp.escape(i.symbol.toUpperCase());
    // Forex may print as "EUR/USD"; short symbols ("ES") must stand alone, longer ones may carry a broker suffix.
    final body = i.symbol.length == 6 ? '${sym.substring(0, 3)}[/ ]?${sym.substring(3)}' : sym;
    final tail = i.symbol.length < 5 ? r'(?![A-Z0-9])' : '';
    final m = RegExp('(?<![A-Z0-9])$body$tail').firstMatch(upper);
    if (m != null && (m.start < at || (m.start == at && i.symbol.length > symbol!.length))) {
      at = m.start;
      symbol = i.symbol;
    }
  }

  final side = RegExp(r'\b(buy|long|sell|short)\b', caseSensitive: false).firstMatch(text)?.group(1);
  final direction = side == null
      ? null
      : (const {'buy', 'long'}.contains(side.toLowerCase()) ? TradeDirection.long : TradeDirection.short);

  // MT5 mobile: "EURUSD, buy 0.10" then "1.08450 → 1.08720".
  final size =
      _after(text, r'\b(?:buy|sell|long|short)(?:\s+limit|\s+stop)?') ??
      _after(text, r'volume|lots?|size|qty|quantity|units');
  final arrow = RegExp('$_num\\s*(?:→|->|➝|=>)\\s*$_num').firstMatch(text);

  final entry =
      _toDouble(arrow?.group(1)) ??
      _after(text, r'open\s*price|entry\s*price|price\s*open|entry|open\s*@|avg\.?\s*price');
  final exit =
      _toDouble(arrow?.group(2)) ?? _after(text, r'close\s*price|exit\s*price|price\s*close|exit|close\s*@');
  final stop = _after(text, r's\s*/\s*l|\bsl\b|stop\s*loss|stop');
  final target = _after(text, r't\s*/\s*p|\btp\b|take\s*profit|target');
  final result = _after(text, r'net\s*p\s*/?\s*l|p\s*/\s*l|p&l|pnl|profit|result|gross');

  // Dates: 2026.11.20 09:12(:33), 2026-11-20 09:12, 20/11/2026 09:12.
  final times = <DateTime>[];
  for (final m in RegExp(
    r'(\d{4})[.\-/](\d{1,2})[.\-/](\d{1,2})[ T,]+(\d{1,2}):(\d{2})(?::(\d{2}))?',
  ).allMatches(text)) {
    times.add(
      DateTime(
        int.parse(m[1]!),
        int.parse(m[2]!),
        int.parse(m[3]!),
        int.parse(m[4]!),
        int.parse(m[5]!),
        int.parse(m[6] ?? '0'),
      ),
    );
  }
  for (final m in RegExp(
    r'(\d{1,2})/(\d{1,2})/(\d{4})[ ,]+(\d{1,2}):(\d{2})(?::(\d{2}))?',
  ).allMatches(text)) {
    times.add(
      DateTime(
        int.parse(m[3]!),
        int.parse(m[2]!),
        int.parse(m[1]!),
        int.parse(m[4]!),
        int.parse(m[5]!),
        int.parse(m[6] ?? '0'),
      ),
    );
  }
  times.sort();

  return ReadTrade(
    symbol: symbol,
    direction: direction,
    size: size != null && size > 0 ? size : null,
    entry: entry,
    exit: exit,
    stop: stop,
    target: target,
    result: result,
    openedAt: times.isEmpty ? null : times.first,
    closedAt: times.length < 2 ? null : times.last,
  );
}
