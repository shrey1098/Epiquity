import 'dart:math' as math;

typedef Day = (DateTime, double);

/// ₹10,000 carried through real daily prices, until it is sold.
class Ride {
  Ride(this.days);

  static const start = 10000.0;

  final List<Day> days;

  /// The day it was sold, or null while it is held.
  int? soldAt;

  int get last => days.length - 1;

  /// How long each day takes compared with a calm one. Time slows while prices fall, or
  /// the crash of 2020 would pass in half a second.
  late final List<double> _weight = [
    for (var i = 0; i <= last; i++)
      1 + 22 * (1 - days[i].$2 / days.sublist(math.max(0, i - 40), i + 1).map((d) => d.$2).reduce(math.max)),
  ];
  late final double _total = _weight.reduce((a, b) => a + b);

  /// Days per second on day [i], when the whole ride takes [seconds].
  double speed(int i, double seconds) => _total / seconds / _weight[i];

  double value(int i) => start * days[i].$2 / days.first.$2;

  double get end => value(last);
  double get sold => value(soldAt ?? last);
  bool get heldToTheEnd => soldAt == null || soldAt == last;

  int get lowest {
    var low = 0;
    for (var i = 1; i <= last; i++) {
      if (days[i].$2 < days[low].$2) low = i;
    }
    return low;
  }

  /// The deepest fall anyone who held from start to end had to sit through.
  double get worstFall {
    var high = days.first.$2, worst = 0.0;
    for (final (_, price) in days) {
      high = math.max(high, price);
      worst = math.max(worst, 1 - price / high);
    }
    return worst;
  }

  /// Calendar days from selling to the lowest point. Negative when the low came first.
  int get daysToLowest => days[lowest].$1.difference(days[soldAt ?? last].$1).inDays;
}
