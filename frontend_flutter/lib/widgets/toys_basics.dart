part of 'toys.dart';

/// Drag up or down anywhere to change one number between 0 and 1.
class _Dial extends StatefulWidget {
  const _Dial({required this.start, required this.steps, required this.draw, required this.reading});

  final double start;

  /// How many positions it has. Each can be felt, and is one step for a screen reader.
  final int steps;
  final void Function(Canvas canvas, Size size, double value) draw;

  /// Name, value and note for the corner.
  final (String, String, String) Function(double value) reading;

  @override
  State<_Dial> createState() => _DialState();
}

class _DialState extends State<_Dial> {
  late double _exact = widget.start;

  double _snap(double value) => (value * widget.steps).round() / widget.steps;

  void _to(double value) {
    final before = _snap(_exact);
    setState(() => _exact = value.clamp(0.0, 1.0));
    if (_snap(_exact) != before) HapticFeedback.selectionClick();
  }

  @override
  Widget build(BuildContext context) {
    final value = _snap(_exact), step = math.max(1 / widget.steps, 0.05);
    final (name, big, note) = widget.reading(value);
    String spoken(double v) {
      final (_, big, note) = widget.reading(_snap(v.clamp(0.0, 1.0)));
      return '$big. $note';
    }

    return Semantics(
      slider: true,
      label: name,
      value: spoken(value),
      increasedValue: spoken(value + step),
      decreasedValue: spoken(value - step),
      onIncrease: () => _to(value + step),
      onDecrease: () => _to(value - step),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragUpdate: (d) => _to(_exact - d.delta.dy / (context.size!.height * 0.8)),
        child: Stack(children: [
          Positioned.fill(child: CustomPaint(painter: _Painter((canvas, size) => widget.draw(canvas, size, value)))),
          _Reading(name, big, note),
        ]),
      ),
    );
  }
}

/// A few words inside a drawing. [at] is the middle of the text, or its left or right edge.
void _word(Canvas canvas, String text, Offset at, Color colour, {double side = 0.5, TextStyle? style}) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: (style ?? Type.small).copyWith(color: colour)),
    textDirection: TextDirection.ltr,
  )..layout();
  painter.paint(canvas, at - Offset(painter.width * side, painter.height / 2));
}

/// A company cut into 100 shares.
class _Slices extends StatelessWidget {
  const _Slices();

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    int shares(double value) => 1 + (value * 99).round();
    return _Dial(
      start: 6 / 99,
      steps: 99,
      reading: (value) => (
        context.t('Your shares', 'आपके शेयर'),
        '${shares(value)}',
        context.t('₹${shares(value) * 10} of the ₹1,000 profit is yours.', '₹1,000 के मुनाफ़े में से ₹${shares(value) * 10} आपके।'),
      ),
      draw: (canvas, size, value) {
        final r = math.min(size.width * 0.27, size.height * 0.36);
        final middle = Offset(size.width - r - 24, size.height * 0.5);
        final box = Rect.fromCircle(center: middle, radius: r);
        final share = shares(value);
        canvas.drawCircle(middle, r, Paint()..color = c.raised);
        for (var i = 0; i < 100; i += 5) {
          final way = Offset.fromDirection(i / 100 * 2 * math.pi - math.pi / 2);
          canvas.drawLine(middle, middle + way * r, _stroke(c.surface, 1.5));
        }
        // The slice is pulled out of the cake until it is the whole cake
        final sweep = share / 100 * 2 * math.pi, centre = sweep / 2 - math.pi / 2;
        final out = share == 100 ? Offset.zero : Offset.fromDirection(centre) * 8;
        share == 100
            ? canvas.drawCircle(middle, r, Paint()..color = c.accent)
            : canvas.drawArc(box.shift(out), -math.pi / 2, sweep, true, Paint()..color = c.accent);
      },
    );
  }
}

/// A price moves by the difference between what happened and what was expected.
class _Marks extends StatelessWidget {
  const _Marks();
  static const _expected = 80;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return _Dial(
      start: 0.7,
      steps: 100,
      reading: (value) {
        final marks = (value * 100).round();
        return (
          context.t('Your result', 'आपका नतीजा'),
          '$marks',
          marks > _expected
              ? context.t('Better than hoped. The price rises.', 'उम्मीद से बेहतर। दाम चढ़ता है।')
              : marks == _expected
                  ? context.t('Just as expected. The price stays.', 'ठीक उम्मीद जितना। दाम वहीं रहता है।')
                  : marks >= 60
                      ? context.t('Good, but people hoped for 80. The price falls.', 'अच्छा है, पर उम्मीद 80 की थी। दाम गिरता है।')
                      : context.t('Well below 80. The price falls hard.', '80 से बहुत कम। दाम ज़ोर से गिरता है।'),
        );
      },
      draw: (canvas, size, value) {
        final x = size.width * 0.76, top = size.height * 0.1, bottom = size.height * 0.9;
        double y(double v) => bottom - v * (bottom - top);
        final hope = y(_expected / 100), at = y(value);
        final colour = c.move(value * 100 - _expected);
        if ((hope - at).abs() > 1) {
          canvas.drawRRect(
            RRect.fromLTRBR(x - 30, math.min(hope, at), x + 30, math.max(hope, at), const Radius.circular(6)),
            Paint()..color = colour.withValues(alpha: 0.35),
          );
        }
        for (var dash = size.width * 0.52; dash < size.width; dash += 11) {
          canvas.drawLine(Offset(dash, hope), Offset(dash + 6, hope), _stroke(c.text, 2));
        }
        _word(canvas, context.t('Expected: 80', 'उम्मीद: 80'), Offset(size.width - 16, hope + (at < hope ? 18 : -16)), c.text, side: 1);
        canvas.drawCircle(Offset(x, at), 21, Paint()..color = c.accent);
      },
    );
  }
}

/// The same bad news, with everything in one company and spread over fifty.
class _Basket extends StatelessWidget {
  const _Basket();

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    double one(double value) => 10000 * value;
    double fifty(double value) => 10000 * (1 - (1 - value) / 50);
    return _Dial(
      start: 0.4,
      steps: 100,
      reading: (value) => (
        context.t('One company falls', 'एक कंपनी गिरी'),
        '${((1 - value) * 100).round()}%',
        context.t('All in it: ₹${whole(one(value))} left. Spread over 50: ₹${whole(fifty(value))}.',
            'सब इसी में: ₹${whole(one(value))} बचे। 50 में बाँटा: ₹${whole(fifty(value))}।'),
      ),
      draw: (canvas, size, value) {
        final wide = math.min(size.width * 0.17, 74.0), top = size.height * 0.1, bottom = size.height - 46;
        for (final (i, left) in [one(value), fifty(value)].indexed) {
          final x = size.width - 22 - wide * (2 - i) - (1 - i) * 12;
          canvas.drawRRect(RRect.fromLTRBR(x, top, x + wide, bottom, const Radius.circular(12)), Paint()..color = c.raised);
          final y = bottom - (bottom - top) * left / 10000;
          canvas.save();
          canvas.clipRRect(RRect.fromLTRBR(x, top, x + wide, bottom, const Radius.circular(12)));
          canvas.drawRect(Rect.fromLTRB(x, y, x + wide, bottom), Paint()..color = c.accent);
          canvas.restore();
          _word(canvas, ['1', '50'][i], Offset(x + wide / 2, bottom + 20), c.text, style: Type.strong);
        }
      },
    );
  }
}

/// A price as a number of years of profit.
class _Years extends StatelessWidget {
  const _Years();

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    int years(double value) => 1 + (value * 39).round();
    return _Dial(
      start: 17 / 39,
      steps: 39,
      reading: (value) => (
        context.t('Price of one share', 'एक शेयर का दाम'),
        '₹${whole(years(value) * 100)}',
        years(value) == 1
            ? context.t('1 year of profit.', '1 साल का मुनाफ़ा।')
            : context.t('${years(value)} years of profit. That’s its P/E.', '${years(value)} साल का मुनाफ़ा। यही इसका P/E है।'),
      ),
      draw: (canvas, size, value) {
        const across = 4, down = 10;
        final top = size.height * 0.1, bottom = size.height * 0.92, tall = (bottom - top) / down;
        final wide = math.min(size.width * 0.095, 40.0), left = size.width - 22 - wide * across;
        for (var i = 0; i < across * down; i++) {
          final x = left + i % across * wide, y = bottom - (i ~/ across + 1) * tall;
          canvas.drawRRect(
            RRect.fromLTRBR(x + 2, y + 2, x + wide - 2, y + tall - 2, const Radius.circular(6)),
            Paint()..color = i < years(value) ? c.accent : c.raised,
          );
        }
      },
    );
  }
}

/// ₹10,000 traded again and again at a price that never moves.
class _Leak extends StatelessWidget {
  const _Leak();

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return _Dial(
      start: 0.12,
      steps: 100,
      reading: (value) {
        final times = (value * 100).round();
        return (
          context.t('Trades in a year', 'साल में सौदे'),
          '$times',
          context.t('₹${whole(leftAfter(10000, times))} is left.', '₹${whole(leftAfter(10000, times))} बचे।'),
        );
      },
      draw: (canvas, size, value) {
        final times = (value * 100).round();
        final wide = math.min(size.width * 0.32, 150.0), top = size.height * 0.1, bottom = size.height * 0.92;
        final glass = RRect.fromLTRBR(size.width - 24 - wide, top, size.width - 24, bottom, const Radius.circular(18));
        final y = bottom - (bottom - top) * leftAfter(10000, times) / 10000;
        canvas.drawRRect(glass, Paint()..color = c.raised);
        canvas.save();
        canvas.clipRRect(glass);
        canvas.drawRect(Rect.fromLTRB(glass.left, y, glass.right, bottom), Paint()..color = c.accent);
        canvas.restore();
        final gone = 10000 - leftAfter(10000, times);
        if (y - top > 30) {
          _word(canvas, '−₹${whole(gone)}', Offset((glass.left + glass.right) / 2, (top + y) / 2 + 2), c.text, style: Type.strong);
        }
      },
    );
  }
}

/// Nine trend signals. The more of them say up, the more often the price should rise, if
/// agreement meant anything.
class _Agree extends StatelessWidget {
  const _Agree();

  /// Of 100 past cases with 0, 1, 2... signals up, how many were higher 20 trading days
  /// later, and how many were on any day. From epiquity_stock_api/backtest.py.
  static const _rose = [61, 60, 61, 52, 58, 54, 58, 53, 54, 51], _any = 56;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return _Dial(
      start: 2 / 9,
      steps: 9,
      reading: (value) {
        final up = (value * 9).round();
        return (
          context.t('Signals saying up', '“ऊपर” वाले संकेत'),
          '$up',
          context.t('${_rose[up]} times in 100, it rose.', '100 में ${_rose[up]} बार चढ़ा।'),
        );
      },
      draw: (canvas, size, value) {
        final up = (value * 9).round();
        final top = size.height * 0.08, bottom = size.height * 0.92, tall = bottom - top;
        final right = size.width - 24, left = right - math.min(size.width * 0.2, 96), dots = left - 28;
        for (var i = 0; i < 9; i++) {
          final at = Offset(dots, bottom - tall * (i + 0.5) / 9);
          canvas.drawCircle(at, math.min(10, tall / 26), Paint()..color = i < up ? c.accent : c.raised);
        }
        final glass = RRect.fromLTRBR(left, top, right, bottom, const Radius.circular(14));
        canvas.drawRRect(glass, Paint()..color = c.raised);
        canvas.save();
        canvas.clipRRect(glass);
        canvas.drawRect(Rect.fromLTRB(left, bottom - tall * _rose[up] / 100, right, bottom), Paint()..color = c.muted);
        canvas.restore();
        final line = bottom - tall * _any / 100;
        for (var x = left - 10; x < right + 10; x += 9) {
          canvas.drawLine(Offset(x, line), Offset(math.min(x + 4.5, right + 10), line), _stroke(c.text, 2.5));
        }
      },
    );
  }
}
