import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/format.dart';
import '../core/ride.dart';
import '../core/theme.dart';
import 'common.dart';
import 'rolling_number.dart';

/// "Can you hold?" Your thumb on the screen is your money in the stock. Real prices run
/// past, and lifting your thumb sells.
///
/// The sky is green while you have more than you put in and red while you have less.
class HoldRide extends StatefulWidget {
  const HoldRide({
    super.key,
    required this.days,
    required this.title,
    required this.intro,
    required this.name,
    required this.actions,
    this.top,
    this.below,
  });

  final List<Day> days;
  final String title, intro;

  /// Shown only when the ride is over.
  final String name;

  /// Buttons for when the ride is over.
  final List<Widget> actions;

  /// Along the top edge, given the colour of the sky.
  final Widget Function(Color sky)? top;

  /// Under the thumb, before the ride starts.
  final Widget? below;

  /// The sky before the ride starts.
  static const waiting = Color(0xFFFFB02E);

  @override
  State<HoldRide> createState() => _HoldRideState();
}

enum _Stage { waiting, holding, watching, over }

class _HoldRideState extends State<HoldRide> with SingleTickerProviderStateMixin {
  static const _seconds = 24.0;

  /// A thumb that lands and leaves faster than this did not mean to sell.
  static const _slip = Duration(milliseconds: 500);

  late final Ticker _ticker = createTicker(_step);
  late Ride _ride = Ride(widget.days);
  _Stage _stage = _Stage.waiting;
  Duration _before = Duration.zero;
  double _at = 0;
  double _high = 0;

  /// What the picture spans, in rupees. It follows the prices smoothly, like a camera.
  static const _calm = (Ride.start * 0.9, Ride.start * 1.1);
  (double, double) _view = _calm;
  bool _slipped = false;

  /// Whether the sky is green. It changes at most twice a second, so it never flashes.
  bool _ahead = true;
  Duration _turned = Duration.zero;
  int? _finger;

  int get _day => _at.floor().clamp(0, _ride.last);

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _press() {
    // Nobody has to watch the rest
    if (_stage == _Stage.watching) _at = _ride.last.toDouble();
    if (_stage != _Stage.waiting) return;
    HapticFeedback.heavyImpact();
    setState(() {
      _stage = _Stage.holding;
      _slipped = false;
      _before = _turned = Duration.zero;
      _ahead = true;
      _high = Ride.start;
    });
    _ticker.start();
  }

  void _letGo() {
    if (_stage != _Stage.holding) return;
    if (_before < _slip) return _reset();
    HapticFeedback.heavyImpact();
    setState(() {
      _ride.soldAt = _day;
      _stage = _Stage.watching;
    });
  }

  void _reset() {
    if (_stage != _Stage.holding) return;
    _ticker.stop();
    setState(() {
      _stage = _Stage.waiting;
      _slipped = true;
      _at = 0;
      _view = _calm;
    });
  }

  void _step(Duration now) {
    final seconds = (now - _before).inMicroseconds / 1e6;
    _before = now;
    final left = _ride.last - (_ride.soldAt ?? 0);
    final speed = _stage == _Stage.holding ? _ride.speed(_day, _seconds) : math.max(_ride.last / 9, left / 4);
    final day = _day;
    _at = math.min(_at + speed * seconds, _ride.last.toDouble());

    final value = _ride.value(_day);
    if ((value >= Ride.start) != _ahead && now - _turned > const Duration(milliseconds: 500)) {
      _ahead = !_ahead;
      _turned = now;
    }
    if (_stage == _Stage.holding) {
      _high = math.max(_high, value);
      // The deeper the fall, the harder it knocks
      if (day ~/ 24 != _day ~/ 24) {
        final fall = 1 - value / _high;
        fall > 0.25
            ? HapticFeedback.heavyImpact()
            : fall > 0.1
                ? HapticFeedback.mediumImpact()
                : HapticFeedback.selectionClick();
      }
    }

    final (low, top) = _span(_first, _day);
    final follow = 1 - math.exp(-seconds * 5);
    setState(() {
      _view = (_view.$1 + (low - _view.$1) * follow, _view.$2 + (top - _view.$2) * follow);
    });
    if (_at >= _ride.last) {
      _ticker.stop();
      HapticFeedback.heavyImpact();
      setState(() {
        _stage = _Stage.over;
        _view = _span(0, _ride.last);
      });
    }
  }

  /// The first day in the picture. At the end, all of them are.
  int get _first => _stage == _Stage.over ? 0 : math.max(0, _day - 320);

  (double, double) _span(int from, int to) {
    var low = Ride.start, top = Ride.start;
    for (var i = from; i <= to; i++) {
      low = math.min(low, _ride.value(i));
      top = math.max(top, _ride.value(i));
    }
    final room = math.max((top - low) * 0.12, Ride.start * 0.06);
    return (low - room, top + room);
  }

  void _again() => setState(() {
        _ride = Ride(widget.days);
        _stage = _Stage.waiting;
        _at = 0;
        _view = _calm;
      });

  Color _sky() {
    if (_stage == _Stage.waiting) return HoldRide.waiting;
    final ahead = _stage == _Stage.over ? _ride.sold >= Ride.start : _ahead;
    return ahead ? const Color(0xFF00744F) : const Color(0xFFB3123F);
  }

  @override
  Widget build(BuildContext context) {
    final sky = _sky();
    final ink = textOn(sky);
    final over = _stage == _Stage.over;
    return SkyStatus(
      sky: sky,
      child: AnimatedContainer(
        duration: Duration(milliseconds: context.moves ? 380 : 0),
        color: sky,
        child: Column(children: [
          SafeArea(bottom: false, child: PageColumn(child: Padding(padding: const EdgeInsets.only(top: 10), child: widget.top?.call(sky)))),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => over
                  ? _overView(box, sky, ink)
                  : Semantics(
                      button: true,
                      label: _stage == _Stage.waiting
                          ? context.t('Buy and hold', 'ख़रीदें और थामे रखें')
                          : context.t('Sell', 'बेचें'),
                      // Holding a finger down is not possible with a screen reader
                      onTap: () => _stage == _Stage.waiting ? _press() : _letGo(),
                      child: Focus(
                        autofocus: true,
                        onKeyEvent: (_, event) {
                          if (event.logicalKey != LogicalKeyboardKey.space) return KeyEventResult.ignored;
                          if (event is KeyDownEvent) _press();
                          if (event is KeyUpEvent) _letGo();
                          return KeyEventResult.handled;
                        },
                        child: Listener(
                          behavior: HitTestBehavior.opaque,
                          onPointerDown: (e) {
                            _finger ??= e.pointer;
                            _press();
                          },
                          onPointerUp: (e) {
                            if (e.pointer != _finger) return;
                            _finger = null;
                            _letGo();
                          },
                          // A phone call is not a sale
                          onPointerCancel: (_) {
                            _finger = null;
                            _reset();
                          },
                          child: Stack(children: [
                            Positioned.fill(child: _picture(ink)),
                            Positioned(left: 0, right: 0, top: 0, child: PageColumn(child: _words(ink))),
                            Positioned(left: 0, right: 0, bottom: 0, child: _thumb(context)),
                          ]),
                        ),
                      ),
                    ),
            ),
          ),
          if (_stage == _Stage.waiting && widget.below != null)
            ColoredBox(
              color: context.c.ground,
              child: SafeArea(
                top: false,
                child: PageColumn(child: Padding(padding: const EdgeInsets.only(bottom: 16), child: SizedBox(width: double.infinity, child: widget.below))),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _picture(Color ink) => CustomPaint(
        painter: _RidePainter(
          ride: _ride,
          from: _first,
          at: _at,
          low: _view.$1,
          high: _view.$2,
          mountain: context.c.ground,
          ink: ink,
          text: context.c.text,
          over: _stage == _Stage.over,
        ),
      );

  Widget _words(Color ink) {
    final small = Type.strong.copyWith(color: ink);
    if (_stage == _Stage.waiting) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 14),
        Poster(widget.title, size: 84, colour: ink),
        const SizedBox(height: 12),
        Text(widget.intro, style: Type.body.copyWith(color: ink, fontSize: 18)),
      ]);
    }
    final value = _ride.value(_day);
    final fall = _stage == _Stage.holding ? 1 - value / _high : 0.0;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 14),
      Text(
        _stage == _Stage.watching
            ? context.t('You sold at ₹${whole(_ride.sold)}. Without you, it is now', 'आपने ₹${whole(_ride.sold)} पर बेचा। आपके बिना अब यह है')
            : context.t('Your ₹10,000 is now', 'आपके ₹10,000 अब हैं'),
        style: small,
      ),
      MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.1,
        child: SizedBox(
          height: 100,
          width: double.infinity,
          child: RollingNumber('₹${whole(value)}', instant: true, style: Type.price.copyWith(fontSize: 96, color: ink)),
        ),
      ),
      Text(monthOf(_ride.days[_day].$1, hindi: context.app.hindi), style: Type.title.copyWith(color: ink)),
      if (fall > 0.1)
        Text(
          context.t('Down ${(fall * 100).round()}% from its highest', 'अपने सबसे ऊँचे स्तर से ${(fall * 100).round()}% नीचे'),
          style: small,
        ),
    ]);
  }

  Widget _thumb(BuildContext context) {
    final c = context.c;
    final holding = _stage == _Stage.holding;
    if (_stage == _Stage.watching) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: widget.below == null ? 40 : 18),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          width: holding ? 124 : 104,
          height: holding ? 124 : 104,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c.accent.withValues(alpha: holding ? 0.35 : 0), shape: BoxShape.circle),
          child: Container(width: 88, height: 88, decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle)),
        ),
        const SizedBox(height: 6),
        Text(
          holding
              ? context.t('Let go to sell', 'बेचने के लिए छोड़ें')
              : _slipped
                  ? context.t('Keep your thumb down', 'अँगूठा दबाए रखें')
                  : context.t('Press and hold', 'दबाएँ और थामे रखें'),
          style: Type.heading.copyWith(color: c.text),
        ),
      ]),
    );
  }

  Widget _overView(BoxConstraints box, Color sky, Color ink) {
    final c = context.c;
    final hindi = context.app.hindi;
    return ListView(padding: EdgeInsets.zero, physics: const ClampingScrollPhysics(), children: [
      PageColumn(
        child: Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.name, style: Type.heading.copyWith(color: ink)),
            const SizedBox(height: 8),
            Poster(_headline(), size: 58, colour: ink),
          ]),
        ),
      ),
      SizedBox(height: math.max(220, box.maxHeight * 0.34), child: _picture(ink)),
      ColoredBox(
        color: c.ground,
        child: SafeArea(
          top: false,
          child: PageColumn(
            child: Padding(
              padding: const EdgeInsets.only(top: 18, bottom: 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final (label, date, value) in [
                  if (!_ride.heldToTheEnd) (context.t('You sold', 'आपने बेचा'), _ride.days[_ride.soldAt!].$1, _ride.sold),
                  (context.t('Lowest point', 'सबसे नीचे'), _ride.days[_ride.lowest].$1, _ride.value(_ride.lowest)),
                  (context.t('Held to the end', 'अंत तक थामा'), _ride.days.last.$1, _ride.end),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(children: [
                      Expanded(child: Text(label, style: Type.strong)),
                      Text(monthOf(date, hindi: hindi), style: Type.body.copyWith(color: c.muted)),
                      SizedBox(width: 104, child: Text('₹${whole(value)}', style: Type.figure, textAlign: TextAlign.end)),
                    ]),
                  ),
                const SizedBox(height: 12),
                Text(_lesson(), style: Type.body.copyWith(fontSize: 18)),
                const SizedBox(height: 22),
                ...widget.actions,
                PrimaryButton(context.t('Hold it again', 'इसे फिर से थामें'), quiet: true, onTap: _again),
                const SizedBox(height: 14),
                Text(
                  context.t('Real closing prices, before dividends, taxes and fees. What comes next will be different.',
                      'असली बंद दाम, डिविडेंड, टैक्स और फ़ीस से पहले। आगे जो होगा वह अलग होगा।'),
                  style: Type.small.copyWith(color: c.muted),
                ),
              ]),
            ),
          ),
        ),
      ),
    ]);
  }

  String _headline() {
    final end = whole(_ride.end), sold = whole(_ride.sold);
    if (_ride.heldToTheEnd) {
      return context.t('You held. ₹10,000 became ₹$end.', 'आपने थामे रखा। ₹10,000 बने ₹$end।');
    }
    if (_ride.end > _ride.sold * 1.02) {
      return context.t('You let go at ₹$sold. It went on to ₹$end.', 'आपने ₹$sold पर छोड़ा। यह ₹$end तक गया।');
    }
    if (_ride.end < _ride.sold * 0.98) {
      return context.t('You got out at ₹$sold. It ended at ₹$end.', 'आप ₹$sold पर निकल गए। अंत में यह ₹$end रहा।');
    }
    return context.t('You let go at ₹$sold. Holding ended up the same.', 'आपने ₹$sold पर छोड़ा। थामने पर भी इतना ही मिलता।');
  }

  /// The one thing this ride shows, from its own numbers.
  String _lesson() {
    final fall = (_ride.worstFall * 100).round();
    final wait = _ride.daysToLowest;
    if (!_ride.heldToTheEnd && _ride.sold < Ride.start && _ride.end > _ride.sold * 1.02 && wait.abs() <= 60) {
      if (wait == 0) return context.t('You sold on the very worst day. It feels like the only way out, which is why so many people do.', 'आपने सबसे बुरे दिन बेचा। उस समय यही एक रास्ता लगता है, इसीलिए इतने लोग ऐसा करते हैं।');
      return wait > 0
          ? context.t('The lowest point came $wait days after you sold. Nobody could see that at the time.', 'सबसे निचला स्तर आपके बेचने के $wait दिन बाद आया। उस समय यह किसी को नहीं दिख सकता था।')
          : context.t('You sold ${-wait} days after the lowest point. Nobody could see that at the time.', 'आपने सबसे निचले स्तर के ${-wait} दिन बाद बेचा। उस समय यह किसी को नहीं दिख सकता था।');
    }
    return _ride.end >= Ride.start
        ? context.t('Anyone who held to the end had to sit through a fall of $fall%. Success stories tend to leave that part out.',
            'जिसने अंत तक थामा, उसे $fall% की गिरावट झेलनी पड़ी। सफलता की कहानियों में यह हिस्सा अक्सर छूट जाता है।')
        : context.t('Holding on does not always work. At its worst it had fallen $fall%, and it ended below where it began.',
            'थामे रखना हमेशा काम नहीं आता। सबसे बुरे समय में यह $fall% गिर चुका था, और अंत में शुरुआत से नीचे रहा।');
  }
}

class _RidePainter extends CustomPainter {
  _RidePainter({
    required this.ride,
    required this.from,
    required this.at,
    required this.low,
    required this.high,
    required this.mountain,
    required this.ink,
    required this.text,
    required this.over,
  });

  final Ride ride;
  final int from;
  final double at, low, high;
  final Color mountain, ink, text;
  final bool over;

  @override
  void paint(Canvas canvas, Size size) {
    // Words above, thumb below, and the prices between them
    final top = over ? 14.0 : math.min(250.0, size.height * 0.42);
    final base = over ? size.height - 24 : math.max(top + 60, size.height - 190);
    final right = over ? size.width - 26 : size.width * 0.72;
    double y(double value) => base - (value - low) / (high - low) * (base - top);

    // The picture is always this many days wide, so the start is flat ground
    final wide = over ? ride.last.toDouble() : 320.0;
    double x(double day) => right - (at - day) / wide * right;

    final path = Path()..moveTo(-2, y(ride.value(from)));
    for (var i = from; i <= at.floor(); i++) {
      path.lineTo(x(i.toDouble()), y(ride.value(i)));
    }
    final next = math.min(at.ceil(), ride.last), here = at.floor();
    final now = ride.value(here) + (ride.value(next) - ride.value(here)) * (at - here);
    final head = Offset(x(at), y(now));
    path
      ..lineTo(head.dx, head.dy)
      ..lineTo(size.width + 2, head.dy)
      ..lineTo(size.width + 2, size.height + 2)
      ..lineTo(-2, size.height + 2)
      ..close();
    canvas.drawPath(path, Paint()..color = mountain);

    // What you put in
    final line = y(Ride.start);
    void dashes(Color colour) {
      for (var dx = 0.0; dx < size.width; dx += 11) {
        canvas.drawLine(Offset(dx, line), Offset(dx + 6, line), Paint()..color = colour..strokeWidth = 1.5);
      }
    }

    dashes(ink);
    canvas
      ..save()
      ..clipPath(path);
    dashes(text);
    canvas.restore();

    final label = TextPainter(
      text: TextSpan(text: '₹${whole(Ride.start)}', style: Type.small.copyWith(color: mountain, fontWeight: FontWeight.w600)),
      textDirection: TextDirection.ltr,
    )..layout();
    final box = Rect.fromLTWH(12, line - label.height / 2 - 2, label.width + 14, label.height + 4);
    canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(8)), Paint()..color = text);
    label.paint(canvas, box.topLeft + const Offset(7, 3));

    void ball(Offset at, double radius, Color colour) {
      canvas.drawCircle(at, radius + 3, Paint()..color = mountain);
      canvas.drawCircle(at, radius, Paint()..color = colour);
    }

    if (ride.soldAt case final sold? when sold >= from && (over || at > sold)) {
      ball(Offset(x(sold.toDouble()), y(ride.value(sold))), 8, text);
    }
    ball(head, 13, Palette.dark.accent);
  }

  @override
  bool shouldRepaint(_RidePainter old) => true;
}
