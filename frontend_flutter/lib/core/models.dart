import 'words.dart';

typedef Json = Map<String, dynamic>;

class Price {
  Price(Json j)
      : value = (j['price'] as num).toDouble(),
        change = (j['change'] as num).toDouble(),
        percent = (j['change_percent'] as num).toDouble();

  final double value, change, percent;
}

/// How a group of indicators votes. See position.py in the stock API.
class Reading {
  Reading(Json j)
      : label = j['label'],
        score = (j['score'] as num?)?.toDouble(),
        up = j['up'],
        down = j['down'],
        total = j['total'];

  /// Up, Sideways or Down for the trend; Oversold, Normal or Overbought for the price.
  final String? label;
  final double? score;

  /// How many read up or high, how many down or low, and how many there are.
  final int up, down, total;
}

class Position {
  Position(Json j)
      : trend = Reading(j['trend']),
        price = Reading(j['price']),
        trail = [
          for (final point in j['trail'] ?? const []) ((point[0] as num).toDouble(), (point[1] as num).toDouble())
        ];

  final Reading trend, price;

  /// Recent (price score, trend score) pairs, oldest first.
  final List<(double, double)> trail;

  bool get known => trend.label != null && price.label != null;
}

class Summary {
  Summary(Json j)
      : price = Price(j['price']),
        spark = [for (final v in j['spark']) (v as num).toDouble()],
        position = Position(j['position']);

  final Price price;
  final List<double> spark;
  final Position position;
}

class Stock {
  const Stock(this.symbol, this.name, {this.summary});

  Stock.fromSearch(Json j) : this(j['yahooFinanceSymbol'], j['name']);

  Stock.fromWatchlist(Json j)
      : this(j['symbol'], j['name'], summary: j['summary'] == null ? null : Summary(j['summary']));

  final String symbol, name;
  final Summary? summary;

  /// RELIANCE.NS is Yahoo's name for it; people know it as RELIANCE.
  String get ticker => symbol.startsWith('^') ? name : symbol.replaceFirst('.NS', '');

  static const nifty = Stock('^NSEI', 'NIFTY 50');
  static const popular = [
    Stock('RELIANCE.NS', 'Reliance Industries'),
    Stock('TCS.NS', 'Tata Consultancy Services'),
    Stock('HDFCBANK.NS', 'HDFC Bank'),
    Stock('ITC.NS', 'ITC'),
    Stock('TATASTEEL.NS', 'Tata Steel'),
    Stock('MARUTI.NS', 'Maruti Suzuki'),
  ];
}

/// What the indicators read on the last trading day at least 30 days ago.
class MonthAgo {
  MonthAgo(Json j)
      : date = DateTime.parse(j['date']),
        price = (j['price'] as num).toDouble(),
        technicals = j['technical'],
        position = Position(j['position']);

  final DateTime date;
  final double price;
  final Json technicals;
  final Position position;
}

/// One indicator worked through on a stock's own history.
class LessonData {
  LessonData(Json j)
      : weekly = j['candle'] == 'week',
        dates = [for (final d in j['dates']) DateTime.parse(d)],
        close = [for (final v in j['close']) (v as num).toDouble()],
        lines = {
          for (final MapEntry(:key, :value) in (j['lines'] as Json).entries)
            key: [for (final v in value) (v as num?)?.toDouble()]
        },
        status = List<String>.from(j['status']),
        reasons = (j['reasons'] as Json).map((k, v) => MapEntry(k, (v['en'], v['hi']))),
        events = [for (final e in j['events']) SignalEvent(e['index'], e['status'], (e['change'] as num).toDouble())],
        outcomeCandles = j['outcomeCandles'];

  final bool weekly;
  final List<DateTime> dates;
  final List<double> close;
  final Map<String, List<double?>> lines;
  final List<String> status;
  final Map<String, (String, String)> reasons;
  final List<SignalEvent> events;
  final int outcomeCandles;
}

/// The first day of a new reading, and how far the price had moved some candles later.
class SignalEvent {
  const SignalEvent(this.index, this.status, this.change);

  final int index;
  final String status;
  final double change;

  bool get rose => change > 0;

  /// Whether the price went the way people usually expect after this reading.
  bool get right => riseExpected.contains(status) ? change > 0 : change < 0;
}

/// What one share earned in the company's last full year, in rupees.
class PerShare {
  PerShare(this.stock, this.price, Json j)
      : yearEnd = DateTime.parse(j['yearEnd']),
        profit = (j['profit'] as num).toDouble(),
        dividend = (j['dividend'] as num?)?.toDouble(),
        shares = (j['shares'] as num?)?.toDouble();

  final Stock stock;
  final double price, profit;
  final double? dividend, shares;
  final DateTime yearEnd;

  /// Years of last year's profit in the price: P/E.
  double get years => price / profit;
}
