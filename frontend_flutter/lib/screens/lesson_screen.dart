import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/format.dart';
import '../core/lessons.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../core/words.dart';
import '../widgets/common.dart';
import '../widgets/guess.dart';
import '../widgets/lesson_frame.dart';
import '../widgets/toys.dart';

/// A lesson about one indicator in four steps, worked through on one real stock: feel the idea, find it on
/// the chart, guess what happened after real signals, then see the full record.
class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key, required this.lesson, required this.stock});

  final SignalLesson lesson;
  final Stock stock;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  static const _steps = 4;
  int _step = 0;
  bool _guessed = false;
  late Future<LessonData> _data = context.appNow.api.lesson(widget.stock.symbol, widget.lesson.id);

  void _next() {
    HapticFeedback.lightImpact();
    if (_step < _steps - 1) {
      setState(() => _step++);
      return;
    }
    finishLesson(context, widget.lesson, widget.stock);
  }

  @override
  Widget build(BuildContext context) => LessonFrame(
        steps: _steps,
        step: _step,
        onBack: (step) => setState(() => _step = step),
        button: switch (_step) {
          0 => context.t('See it on ${widget.stock.ticker}', '${widget.stock.ticker} पर देखें'),
          1 => context.t('Now test it', 'अब इसे परखें'),
          2 => context.t('See the full record', 'पूरा रिकॉर्ड देखें'),
          _ => lastWords(context, widget.lesson),
        },
        waiting: _step == 2 && !_guessed,
        onNext: _next,
        child: _step == 0 ? LessonIdea(widget.lesson) : _withData(),
      );

  Widget _withData() => Loader<LessonData>(
        key: ValueKey(_step),
        height: 420,
        load: () {
          // Shared by the steps, and asked for again after a failure
          final api = context.appNow.api;
          return _data = _data.then((d) => d, onError: (_) => api.lesson(widget.stock.symbol, widget.lesson.id));
        },
        builder: (context, data) => switch (_step) {
          1 => _Read(widget.lesson, widget.stock, data),
          2 => _Guess(widget.lesson, widget.stock, data, onFinished: () => setState(() => _guessed = true)),
          _ => _Record(widget.lesson, widget.stock, data),
        },
      );
}

/// The levels that turn a reading into a signal, for drawing. MACD compares two lines instead.
const _levels = {'rsi': (30.0, 70.0), 'stochastic': (30.0, 70.0), 'donchian': (20.0, 80.0), 'cmf': (-0.05, 0.05)};

class _Read extends StatefulWidget {
  const _Read(this.lesson, this.stock, this.data);

  final SignalLesson lesson;
  final Stock stock;
  final LessonData data;

  @override
  State<_Read> createState() => _ReadState();
}

class _ReadState extends State<_Read> {
  static const _shown = 130;
  late final int _start = math.max(0, widget.data.close.length - _shown);
  late int _index = widget.data.close.length - 1;

  void _touch(double x, double width) {
    final count = widget.data.close.length - _start;
    final index = _start + (x / width * (count - 1)).round().clamp(0, count - 1);
    if (index == _index) return;
    if (widget.data.status[index] != widget.data.status[_index]) HapticFeedback.selectionClick();
    setState(() => _index = index);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final c = context.c;
    final status = d.status[_index];
    final reason = d.reasons[status]!;
    final small = Type.small.copyWith(color: c.muted);
    final values = [for (final line in d.lines.values) line[_index]];
    // A screen reader moves through the chart five candles at a time
    final later = math.min(_index + 5, d.close.length - 1), earlier = math.max(_index - 5, _start);
    String spoken(int i) {
      final word = statusWords[d.status[i]]!;
      return '${day(d.dates[i], hindi: context.app.hindi)}, ${context.t(word.$1, word.$2)}';
    }

    final digits = widget.lesson.id == 'cmf' ? 2 : widget.lesson.id == 'macd' ? 1 : 0;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(context.t('${widget.lesson.name} on ${widget.stock.ticker}', '${widget.stock.ticker} पर ${widget.lesson.name}'), style: Type.title),
      const SizedBox(height: 8),
      Text(context.t(widget.lesson.read.$1, widget.lesson.read.$2), style: Type.body),
      const SizedBox(height: 18),
      Semantics(
        label: context.t('Chart of the price and ${widget.lesson.name}', 'दाम और ${widget.lesson.name} का चार्ट'),
        slider: true,
        value: spoken(_index),
        increasedValue: spoken(later),
        decreasedValue: spoken(earlier),
        onIncrease: () => setState(() => _index = later),
        onDecrease: () => setState(() => _index = earlier),
        child: LayoutBuilder(
          builder: (context, box) => MouseRegion(
            onHover: (e) => _touch(e.localPosition.dx, box.maxWidth),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (e) => _touch(e.localPosition.dx, box.maxWidth),
              onHorizontalDragUpdate: (e) => _touch(e.localPosition.dx, box.maxWidth),
              child: CustomPaint(
                size: Size(box.maxWidth, toyHeight(context)),
                painter: _TwoPanels(d, _start, _index, _levels[widget.lesson.id], c, digits),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 14),
      Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 142),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(22)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(day(d.dates[_index], hindi: context.app.hindi), style: small)),
            Text('₹${rupees(d.close[_index])}', style: small),
          ]),
          const SizedBox(height: 4),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text(context.t(statusWords[status]!.$1, statusWords[status]!.$2), style: Type.title)),
            const SizedBox(width: 12),
            Text('${widget.lesson.name} ${values.first?.toStringAsFixed(digits).replaceFirst('-', '−') ?? '–'}', style: Type.title),
          ]),
          const SizedBox(height: 4),
          Text(context.t(reason.$1, reason.$2), style: Type.body),
        ]),
      ),
    ]);
  }
}

/// Price above, indicator below, one shared crosshair.
class _TwoPanels extends CustomPainter {
  _TwoPanels(this.data, this.start, this.index, this.levels, this.c, this.digits);

  final LessonData data;
  final int start, index, digits;
  final (double, double)? levels;
  final Palette c;

  @override
  void paint(Canvas canvas, Size size) {
    final count = data.close.length - start;
    double x(int i) => (i - start) / (count - 1) * (size.width - 8) + 1;
    final upper = Rect.fromLTRB(0, 6, size.width, size.height * 0.52);
    final lower = Rect.fromLTRB(0, size.height * 0.58, size.width, size.height);

    void line(List<double?> values, Rect box, double low, double high, Color colour, double width) {
      final path = Path();
      var started = false;
      for (var i = start; i < data.close.length; i++) {
        final v = values[i];
        if (v == null) continue;
        final y = box.bottom - (v - low) / (high - low) * box.height;
        started ? path.lineTo(x(i), y) : path.moveTo(x(i), y);
        started = true;
      }
      canvas.drawPath(path, _stroke(colour, width));
    }

    final prices = data.close.sublist(start);
    final low = prices.reduce(math.min), high = prices.reduce(math.max);

    // Days with a signal are shaded across both panels, so the eye links them
    Color? shade(int i) => riseExpected.contains(data.status[i])
        ? c.coldSoft
        : fallExpected.contains(data.status[i])
            ? c.hotSoft
            : null;
    final half = size.width / count / 2;
    for (var i = start; i < data.close.length;) {
      final from = i;
      final colour = shade(i);
      while (i < data.close.length && shade(i) == colour) {
        i++;
      }
      if (colour != null) {
        canvas.drawRect(Rect.fromLTRB(x(from) - half, upper.top, x(i - 1) + half, lower.bottom), Paint()..color = colour);
      }
    }
    line(data.close, upper, low, high, c.text, 2.2);

    final readings = [for (final l in data.lines.values) ...l.sublist(start).whereType<double>()];
    final labels = <(TextPainter, Offset)>[];
    var bottom = readings.reduce(math.min), top = readings.reduce(math.max);
    if (levels case (final a, final b)?) {
      if (b > 1) {
        (bottom, top) = (0, 100);
      } else {
        bottom = math.min(bottom, a * 2);
        top = math.max(top, b * 2);
      }
      for (final (level, colour) in [(a, b > 1 ? c.cold : c.hot), (b, b > 1 ? c.hot : c.cold)]) {
        final y = lower.bottom - (level - bottom) / (top - bottom) * lower.height;
        for (var dash = 0.0; dash < size.width; dash += 10) {
          canvas.drawLine(Offset(dash, y), Offset(dash + 6, y), _stroke(colour, 1.5));
        }
        final label = TextPainter(
          text: TextSpan(text: level.toStringAsFixed(b > 1 ? 0 : 2).replaceFirst('-', '−'), style: Type.small.copyWith(color: c.muted, fontSize: 13)),
          textDirection: TextDirection.ltr,
        )..layout();
        labels.add((label, Offset(4, level == b ? y - label.height - 1 : y + 1)));
      }
    }
    for (final (i, values) in data.lines.values.toList().indexed.toList().reversed) {
      line(values, lower, bottom, top, i == 0 ? c.text : c.muted, 2.2);
    }

    for (final (label, at) in labels) {
      canvas.drawRRect(
        RRect.fromRectAndRadius((at & label.size).inflate(3), const Radius.circular(5)),
        Paint()..color = c.ground.withValues(alpha: 0.85),
      );
      label.paint(canvas, at);
    }

    canvas.drawLine(Offset(x(index), upper.top), Offset(x(index), lower.bottom), _stroke(c.muted, 1));
    void dot(double value, Rect box, double low, double high) {
      final at = Offset(x(index), box.bottom - (value - low) / (high - low) * box.height);
      canvas.drawCircle(at, 8, Paint()..color = c.ground);
      canvas.drawCircle(at, 5.5, Paint()..color = c.accent);
    }

    dot(data.close[index], upper, low, high);
    if (data.lines.values.first[index] case final value?) dot(value, lower, bottom, top);
  }

  @override
  bool shouldRepaint(_TwoPanels old) => old.index != index || old.c != c;
}

Paint _stroke(Color colour, double width) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = colour;

/// Three real signals. The chart stops on the day of the signal; you say what came next.
class _Guess extends StatefulWidget {
  const _Guess(this.lesson, this.stock, this.data, {required this.onFinished});

  final SignalLesson lesson;
  final Stock stock;
  final LessonData data;
  final VoidCallback onFinished;

  @override
  State<_Guess> createState() => _GuessState();
}

class _GuessState extends State<_Guess> with SingleTickerProviderStateMixin {
  static const _before = 45;
  late final _reveal = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
  late final List<SignalEvent> _rounds =
      ([for (final e in widget.data.events) if (e.index >= _before && e.change != 0) e]..shuffle()).take(3).toList();
  int _round = 0;
  int _right = 0;
  bool? _saidUp;

  @override
  void initState() {
    super.initState();
    if (_rounds.isEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => widget.onFinished());
  }

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  Future<void> _answer(bool up) async {
    final event = _rounds[_round];
    HapticFeedback.mediumImpact();
    setState(() => _saidUp = up);
    context.moves ? await _reveal.forward(from: 0) : _reveal.value = 1;
    if (!mounted) return;
    final right = up == event.rose;
    right ? HapticFeedback.heavyImpact() : HapticFeedback.vibrate();
    setState(() => _right += right ? 1 : 0);
    context.appNow.addGuess(right: right, signalRight: event.right);
    if (_round == _rounds.length - 1) widget.onFinished();
  }

  void _nextRound() => setState(() {
        _round++;
        _saidUp = null;
        _reveal.value = 0;
      });

  @override
  Widget build(BuildContext context) {
    if (_rounds.isEmpty) {
      return Text(
        context.t('${widget.lesson.name} gave no signals on ${widget.stock.ticker} in this period, so there is nothing to guess.',
            'इस दौरान ${widget.stock.ticker} पर ${widget.lesson.name} ने कोई संकेत नहीं दिया, इसलिए अंदाज़ा लगाने को कुछ नहीं है।'),
        style: Type.title,
      );
    }
    final c = context.c;
    final event = _rounds[_round];
    final word = statusWords[event.status]!;
    final hoped = riseExpected.contains(event.status) ? ('rise', 'बढ़त') : ('fall', 'गिरावट');
    final later = widget.data.weekly
        ? context.t('${widget.data.outcomeCandles} weeks later', '${widget.data.outcomeCandles} हफ़्ते बाद')
        : context.t('${widget.data.outcomeCandles} trading days later', '${widget.data.outcomeCandles} कारोबारी दिन बाद');

    return AnimatedBuilder(
      animation: _reveal,
      builder: (context, _) {
        final done = _reveal.value == 1 && _saidUp != null;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.t('Guess ${_round + 1} of ${_rounds.length}', 'अंदाज़ा ${_round + 1} / ${_rounds.length}'),
              style: Type.small.copyWith(color: c.muted)),
          const SizedBox(height: 4),
          Text(
            context.t('${widget.lesson.name} read “${word.$1}” here. People often expect a ${hoped.$1} after that. Was the price higher or lower $later?',
                '${widget.lesson.name} यहाँ “${word.$2}” था। ऐसे में लोग अक्सर ${hoped.$2} की उम्मीद करते हैं। $later दाम ऊपर था या नीचे?'),
            style: Type.title,
          ),
          const SizedBox(height: 18),
          Semantics(
            label: context.t('The price up to the day of the signal', 'संकेत वाले दिन तक का दाम'),
            child: CustomPaint(
              size: Size(double.infinity, toyHeight(context) * 0.85),
              painter: _GuessPainter(
                widget.data.close.sublist(event.index - _before, event.index + widget.data.outcomeCandles + 1),
                _before,
                Curves.easeInOutSine.transform(_reveal.value),
                riseExpected.contains(event.status) ? c.cold : c.hot,
                c,
              ),
            ),
          ),
          const SizedBox(height: 18),
          AnimatedSwitcher(
            duration: Duration(milliseconds: context.moves ? 260 : 0),
            child: done ? _result(event) : HigherLower(key: const ValueKey('choices'), chosen: _saidUp, onChoose: _answer),
          ),
        ]);
      },
    );
  }

  Widget _result(SignalEvent event) {
    final you = _saidUp == event.rose;
    final date = day(widget.data.dates[event.index], hindi: context.app.hindi);
    final name = widget.lesson.name;
    final more = _round < _rounds.length - 1;
    return Container(
      key: const ValueKey('result'),
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: context.c.surface, borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Move(signed(event.change, '%'), change: event.change, style: Type.display),
        const SizedBox(height: 4),
        Text(
          switch ((you, event.right)) {
            (true, true) => context.t('You were right, and so was $name.', 'आप सही थे, और $name भी।'),
            (true, false) => context.t('You were right. $name was wrong.', 'आप सही थे। $name ग़लत था।'),
            (false, true) => context.t('$name was right this time.', 'इस बार $name सही था।'),
            (false, false) => context.t('Wrong, and $name was wrong too.', 'ग़लत, और $name भी ग़लत था।'),
          },
          style: Type.heading,
        ),
        Text(
          more
              ? context.t('The signal came on $date.', 'यह संकेत $date को आया था।')
              : context.t('You got $_right of ${_rounds.length}. A coin would get about half.',
                  'आपके ${_rounds.length} में से $_right सही रहे। सिक्का उछालें तो लगभग आधे सही होंगे।'),
          style: Type.body.copyWith(color: context.c.muted),
        ),
        if (more) ...[
          const SizedBox(height: 14),
          PrimaryButton(context.t('Next guess', 'अगला अंदाज़ा'), onTap: _nextRound),
        ],
      ]),
    );
  }
}

class _GuessPainter extends CustomPainter {
  _GuessPainter(this.values, this.known, this.t, this.signal, this.c);

  final List<double> values;

  /// Index of the day of the signal, the last one shown before the answer.
  final int known;
  final double t;
  final Color signal;
  final Palette c;

  @override
  void paint(Canvas canvas, Size size) {
    (double, double) range(List<double> list) {
      final low = list.reduce(math.min), high = list.reduce(math.max);
      final room = math.max((high - low) * 0.18, high * 0.01);
      return (low - room, high + room);
    }

    // The scale before the answer comes only from known prices, so it gives nothing away
    final before = range(values.sublist(0, known + 1)), after = range(values);
    final low = before.$1 + (after.$1 - before.$1) * t, high = before.$2 + (after.$2 - before.$2) * t;
    double x(double i) => i / (values.length - 1) * (size.width - 14);
    double y(double v) => size.height - (v - low) / (high - low) * size.height;
    Offset at(double i) {
      final left = i.floor(), right = i.ceil();
      return Offset(x(i), y(values[left] + (values[right] - values[left]) * (i - left)));
    }

    final edge = x(known.toDouble());
    canvas.drawRRect(RRect.fromLTRBR(edge, 0, size.width, size.height, const Radius.circular(14)), Paint()..color = c.surface);
    if (t == 0) {
      final mark = TextPainter(
        text: TextSpan(text: '?', style: Type.price.copyWith(fontSize: 54, color: c.muted)),
        textDirection: TextDirection.ltr,
      )..layout();
      // In the emptier half, clear of the dashed line
      final middle = size.height * (y(values[known]) < size.height / 2 ? 0.72 : 0.28);
      mark.paint(canvas, Offset((edge + size.width - mark.width) / 2, middle - mark.height / 2));
    }

    Path line(double from, double to) {
      final path = Path()..moveTo(at(from).dx, at(from).dy);
      for (var i = from.floor() + 1; i <= to.floor(); i++) {
        path.lineTo(at(i.toDouble()).dx, at(i.toDouble()).dy);
      }
      return path..lineTo(at(to).dx, at(to).dy);
    }

    final now = known + (values.length - 1 - known) * t;
    canvas.drawPath(line(0, known.toDouble()), _stroke(c.text, 2.6));
    if (t > 0) canvas.drawPath(line(known.toDouble(), now), _stroke(c.move(values[now.round()] - values[known]), 4));

    final flag = at(known.toDouble());
    for (var dash = flag.dx; dash < size.width; dash += 10) {
      canvas.drawLine(Offset(dash, flag.dy), Offset(math.min(dash + 6, size.width), flag.dy), _stroke(c.muted, 1.5));
    }
    canvas.drawCircle(flag, 11, Paint()..color = c.ground);
    canvas.drawCircle(flag, 7.5, Paint()..color = signal);
    if (t > 0) {
      canvas.drawCircle(at(now), 11, Paint()..color = c.ground);
      canvas.drawCircle(at(now), 7.5, Paint()..color = c.accent);
    }
  }

  @override
  bool shouldRepaint(_GuessPainter old) => old.t != t || old.values != values || old.c != c;
}

/// Every signal this indicator gave on this stock, right or wrong, and when it fails.
class _Record extends StatelessWidget {
  const _Record(this.lesson, this.stock, this.data);

  final SignalLesson lesson;
  final Stock stock;
  final LessonData data;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final right = data.events.where((e) => e.right).length, total = data.events.length;
    final years = (data.dates.last.difference(data.dates.first).inDays / 365).round();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(
        context.t('${lesson.name} was right $right times out of $total.', '$total में से $right बार ${lesson.name} सही रहा।'),
        style: Type.display,
      ),
      const SizedBox(height: 8),
      Text(
        context.t('Every signal it gave on ${stock.ticker} in $years years, oldest first.',
            '$years साल में ${stock.ticker} पर इसका हर संकेत, पुराने से नए की ओर।'),
        style: Type.body.copyWith(color: c.muted),
      ),
      const SizedBox(height: 20),
      Wrap(spacing: 5, runSpacing: 5, children: [
        for (final (i, e) in data.events.indexed)
          TweenAnimationBuilder<double>(
            tween: Tween(begin: context.moves ? 0 : 1, end: 1),
            duration: Duration(milliseconds: 260 + math.min(i, 60) * 18),
            curve: Interval(math.min(i, 60) * 18 / (260 + math.min(i, 60) * 18), 1, curve: Curves.easeOutBack),
            builder: (context, t, child) => Transform.scale(scale: t, child: child),
            child: Semantics(
              label: e.right ? context.t('right', 'सही') : context.t('wrong', 'ग़लत'),
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: e.right ? c.accent : null,
                  border: e.right ? null : Border.all(color: c.line, width: 2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(e.right ? Icons.check_rounded : Icons.close_rounded, size: 17, color: e.right ? Palette.ink : c.muted),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 28),
      Text(context.t('When it fools you', 'यह कब धोखा देता है'), style: Type.title),
      const SizedBox(height: 6),
      Text(context.t(lesson.fooled.$1, lesson.fooled.$2), style: Type.body.copyWith(fontSize: 18)),
      const SizedBox(height: 10),
      Text(
        context.t('So never decide on ${lesson.name} alone. Look at the company and the news too.',
            'इसलिए सिर्फ़ ${lesson.name} देखकर फ़ैसला न करें। कंपनी और ख़बरें भी देखें।'),
        style: Type.body.copyWith(fontSize: 18),
      ),
      const SizedBox(height: 18),
      Text(
        data.weekly
            ? context.t('“Right” means the price rose after “Up” or fell after “Down”, over the next ${data.outcomeCandles} weeks. The past doesn’t tell you what comes next.',
                '“सही” मतलब अगले ${data.outcomeCandles} हफ़्तों में दाम “ऊपर” के बाद चढ़ा या “नीचे” के बाद गिरा। बीता हुआ कल आने वाला कल नहीं बताता।')
            : context.t('“Right” means the price rose after “Low” or fell after “High”, over the next ${data.outcomeCandles} trading days. The past doesn’t tell you what comes next.',
                '“सही” मतलब अगले ${data.outcomeCandles} कारोबारी दिनों में दाम “कम” के बाद चढ़ा या “ज़्यादा” के बाद गिरा। बीता हुआ कल आने वाला कल नहीं बताता।'),
        style: Type.small.copyWith(color: c.muted),
      ),
    ]);
  }
}
