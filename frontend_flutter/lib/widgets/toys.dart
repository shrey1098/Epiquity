/// A small thing to play with for each lesson, so the idea is felt before it is read.
library;

import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/costs.dart';
import '../core/format.dart';
import '../core/theme.dart';
import 'common.dart';

part 'toys_basics.dart';

/// Taller screens get a bigger toy.
double toyHeight(BuildContext context) => (MediaQuery.sizeOf(context).height * 0.42).clamp(280, 400);

class LessonToy extends StatelessWidget {
  const LessonToy(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Container(
          height: toyHeight(context),
          color: context.c.surface,
          child: switch (id) {
            'own' => const _Slices(),
            'why' => const _Marks(),
            'basket' => const _Basket(),
            'dear' => const _Years(),
            'costs' => const _Leak(),
            'together' => const _Agree(),
            'rsi' => const _RubberBand(),
            'macd' => const _Runners(),
            'stochastic' => const _Lift(),
            'donchian' => const _Room(),
            _ => const _Tank(),
          },
        ),
      );
}

enum _Note { top, middle, bottom }

/// The live reading in the corner of each toy.
class _Reading extends StatelessWidget {
  const _Reading(this.name, this.value, this.note, {this.place = _Note.bottom});
  final String name, value, note;
  final _Note place;

  @override
  Widget build(BuildContext context) => Positioned.fill(
        child: IgnorePointer(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: Type.small),
              Text(value, style: Type.price.copyWith(fontSize: 52)),
              if (place != _Note.top) const Spacer(),
              SizedBox(width: 160, child: Text(note, style: Type.body.copyWith(height: 1.25))),
              if (place == _Note.middle) const Spacer(flex: 2),
            ]),
          ),
        ),
      );
}

Paint _stroke(Color colour, double width) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = colour;

class _Painter extends CustomPainter {
  _Painter(this.draw);
  final void Function(Canvas canvas, Size size) draw;

  @override
  void paint(Canvas canvas, Size size) => draw(canvas, size);

  @override
  bool shouldRepaint(_Painter old) => true;
}

// RSI

class _RubberBand extends StatefulWidget {
  const _RubberBand();
  @override
  State<_RubberBand> createState() => _RubberBandState();
}

class _RubberBandState extends State<_RubberBand> with SingleTickerProviderStateMixin {
  /// -1 pulled fully down, 1 fully up. Starts pulled, so the band is visible at once.
  late final _pull = AnimationController.unbounded(vsync: this, value: 0.62);

  @override
  void dispose() {
    _pull.dispose();
    super.dispose();
  }

  void _drag(DragUpdateDetails d) {
    final before = _pull.value;
    _pull.value = (before - d.delta.dy / (context.size!.height / 2 - 34)).clamp(-1.0, 1.0);
    if ((before.abs() > 0.44) != (_pull.value.abs() > 0.44)) HapticFeedback.mediumImpact();
  }

  void _release(DragEndDetails _) {
    if (context.moves) {
      _pull.animateWith(SpringSimulation(const SpringDescription(mass: 1, stiffness: 190, damping: 9), _pull.value, 0, 0));
    } else {
      _pull.value = 0;
    }
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragStart: (_) => _pull.stop(),
        onVerticalDragUpdate: _drag,
        onVerticalDragEnd: _release,
        child: AnimatedBuilder(
          animation: _pull,
          builder: (context, _) {
            final c = context.c;
            final rsi = (50 + _pull.value * 45).clamp(0, 100).round();
            return Stack(children: [
              Positioned.fill(
                child: CustomPaint(painter: _Painter((canvas, size) {
                  final x = size.width * 0.72, middle = size.height / 2, reach = size.height / 2 - 34;
                  double y(double value) => middle - (value - 50) / 45 * reach;
                  canvas.drawRect(Rect.fromLTRB(0, 0, size.width, y(70)), Paint()..color = rsi >= 70 ? c.hotStrong : c.hotSoft);
                  canvas.drawRect(Rect.fromLTRB(0, y(30), size.width, size.height),
                      Paint()..color = rsi <= 30 ? c.coldStrong : c.coldSoft);
                  final ball = Offset(x, middle - _pull.value * reach);
                  final tension = _pull.value.abs();
                  for (final side in [-1, 1]) {
                    final peg = Offset(x + side * 62, middle);
                    canvas.drawLine(peg, ball, _stroke(c.text, 7 - tension * 4));
                    canvas.drawCircle(peg, 7, Paint()..color = c.muted);
                  }
                  canvas.drawCircle(ball, 25, Paint()..color = c.accent);
                })),
              ),
              _Reading(
                'RSI',
                '$rsi',
                rsi >= 70
                    ? context.t('Rose fast. The pull is downward.', 'तेज़ी से चढ़ा। खिंचाव नीचे की ओर है।')
                    : rsi <= 30
                        ? context.t('Fell fast. The pull is upward.', 'तेज़ी से गिरा। खिंचाव ऊपर की ओर है।')
                        : context.t('Relaxed.', 'आराम में।'),
                place: _Note.middle,
              ),
            ]);
          },
        ),
      );
}

// MACD

class _Runners extends StatefulWidget {
  const _Runners();
  @override
  State<_Runners> createState() => _RunnersState();
}

class _RunnersState extends State<_Runners> with SingleTickerProviderStateMixin {
  static const _length = 130;
  late final Ticker _ticker = createTicker(_step);
  Duration _last = Duration.zero;
  double _price = 0.32, _fast = 0.32, _slow = 0.32;
  final _prices = <double>[], _fasts = <double>[], _slows = <double>[];

  @override
  void initState() {
    super.initState();
    // Begin with a rise already under way
    for (var i = 0; i < _length; i++) {
      if (i > 50) _price = math.min(0.66, _price + 0.006);
      _advance();
    }
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _advance() {
    _fast += (_price - _fast) * 0.11;
    _slow += (_price - _slow) * 0.032;
    for (final (list, value) in [(_prices, _price), (_fasts, _fast), (_slows, _slow)]) {
      list.add(value);
      if (list.length > _length) list.removeAt(0);
    }
  }

  void _step(Duration now) {
    if (now - _last < const Duration(milliseconds: 28)) return;
    _last = now;
    // Once everyone has caught up there is nothing to draw
    if ((_price - _slow).abs() < 0.002 && (_prices.first - _price).abs() < 0.002) return;
    setState(_advance);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final gap = (_fast - _slow) * 100;
    return LayoutBuilder(
      builder: (context, box) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragUpdate: (d) =>
            setState(() => _price = (_price - d.delta.dy / box.maxHeight).clamp(0.08, 0.92)),
        child: Stack(children: [
          Positioned.fill(
            child: CustomPaint(painter: _Painter((canvas, size) {
              final width = size.width - 34;
              Offset at(List<double> list, int i) => Offset(width * i / (_length - 1), size.height * (1 - list[i]));
              Path line(List<double> list) {
                final path = Path()..moveTo(at(list, 0).dx, at(list, 0).dy);
                for (var i = 1; i < list.length; i++) {
                  path.lineTo(at(list, i).dx, at(list, i).dy);
                }
                return path;
              }

              // One shape per colour, so that no seams show between the slices
              for (final (ahead, colour) in [(true, c.up), (false, c.down)]) {
                final gap = Path();
                for (var i = 1; i < _length; i++) {
                  if ((_fasts[i] >= _slows[i]) != ahead) continue;
                  gap.addPolygon([at(_fasts, i - 1), at(_fasts, i), at(_slows, i), at(_slows, i - 1)], true);
                }
                canvas.drawPath(gap, Paint()..color = colour.withValues(alpha: 0.38));
              }
              canvas.drawPath(line(_prices), _stroke(c.muted.withValues(alpha: 0.55), 1.6));
              canvas.drawPath(line(_slows), _stroke(c.muted, 2.6));
              canvas.drawPath(line(_fasts), _stroke(c.text, 2.6));
              canvas.drawCircle(at(_slows, _length - 1), 7, Paint()..color = c.muted);
              canvas.drawCircle(at(_fasts, _length - 1), 7, Paint()..color = c.text);
              canvas.drawCircle(at(_prices, _length - 1), 15, Paint()..color = c.accent);
            })),
          ),
          _Reading(
            'MACD',
            '${gap < 0 ? '−' : '+'}${gap.abs().toStringAsFixed(1)}',
            gap > 1
                ? context.t('The quick runner is ahead.', 'तेज़ धावक आगे है।')
                : gap < -1
                    ? context.t('The quick runner has turned down.', 'तेज़ धावक नीचे मुड़ गया है।')
                    : context.t('Side by side.', 'दोनों साथ-साथ।'),
          ),
        ]),
      ),
    );
  }
}

// Stochastic

class _Lift extends StatefulWidget {
  const _Lift();
  @override
  State<_Lift> createState() => _LiftState();
}

class _LiftState extends State<_Lift> {
  double _at = 0.78;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final percent = (_at * 100).round();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragUpdate: (d) => setState(() {
        final floor = (_at * 6).floor();
        _at = (_at - d.delta.dy / (context.size!.height * 0.72)).clamp(0.0, 1.0);
        if ((_at * 6).floor() != floor) HapticFeedback.selectionClick();
      }),
      child: Stack(children: [
        Positioned.fill(
          child: CustomPaint(painter: _Painter((canvas, size) {
            final left = size.width * 0.56, right = size.width - 26;
            const top = 22.0;
            final bottom = size.height - 22, floor = (bottom - top) / 7;
            for (var i = 0; i < 7; i++) {
              // Floors fade from cold at the bottom to hot at the top
              final (soft, strong) = i < 2
                  ? (c.coldSoft, c.coldStrong)
                  : i > 4
                      ? (c.hotSoft, c.hotStrong)
                      : (c.raised, c.muted);
              final y = bottom - floor * (i + 1);
              final here = (_at * 6).round() == i;
              canvas.drawRRect(
                RRect.fromLTRBR(left, y + 2, right, y + floor - 2, const Radius.circular(7)),
                Paint()..color = here ? strong : soft,
              );
              for (final window in [0.12, 0.76]) {
                final x = left + (right - left) * window;
                canvas.drawRRect(RRect.fromLTRBR(x, y + floor * 0.3, x + 13, y + floor * 0.7, const Radius.circular(3)),
                    Paint()..color = here ? c.accent : strong.withValues(alpha: 0.6));
              }
            }
            final middle = (left + right) / 2, y = bottom - floor / 2 - _at * (bottom - top - floor);
            canvas.drawLine(Offset(middle, top), Offset(middle, y), _stroke(c.text, 2));
            canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(middle, y), width: 40, height: floor + 6), const Radius.circular(9)),
                Paint()..color = c.accent);
            canvas.drawLine(Offset(middle, y - floor / 2 + 4), Offset(middle, y + floor / 2 - 4), _stroke(Palette.ink, 2));
          })),
        ),
        _Reading(
          'Stochastic',
          '$percent',
          percent >= 70
              ? context.t('Near the top of the last 14 days.', 'पिछले 14 दिनों के ऊपरी हिस्से में।')
              : percent <= 30
                  ? context.t('Near the bottom of the last 14 days.', 'पिछले 14 दिनों के निचले हिस्से में।')
                  : context.t('Somewhere in the middle.', 'कहीं बीच में।'),
        ),
      ]),
    );
  }
}

// Donchian

class _Room extends StatefulWidget {
  const _Room();
  @override
  State<_Room> createState() => _RoomState();
}

class _RoomState extends State<_Room> {
  static const _past = [.36, .42, .33, .30, .37, .45, .41, .50, .56, .52, .47, .53, .59, .55, .48, .44, .50, .46, .51];
  double _today = 0.57;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final oldHigh = _past.reduce(math.max), oldLow = _past.reduce(math.min);
    final high = math.max(oldHigh, _today), low = math.min(oldLow, _today);
    final position = ((_today - low) / (high - low) * 100).round();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragUpdate: (d) => setState(() {
        final inside = _today < oldHigh && _today > oldLow;
        _today = (_today - d.delta.dy / context.size!.height).clamp(0.08, 0.80);
        if (inside != (_today < oldHigh && _today > oldLow)) HapticFeedback.mediumImpact();
      }),
      child: Stack(children: [
        Positioned.fill(
          child: CustomPaint(painter: _Painter((canvas, size) {
            double y(double v) => size.height * (1 - v);
            canvas.drawRect(Rect.fromLTRB(0, y(high), size.width, y(low)), Paint()..color = c.raised);
            canvas.drawLine(Offset(0, y(high)), Offset(size.width, y(high)), _stroke(c.hot, _today >= oldHigh ? 5 : 2.5));
            canvas.drawLine(Offset(0, y(low)), Offset(size.width, y(low)), _stroke(c.cold, _today <= oldLow ? 5 : 2.5));
            final path = Path();
            final values = [..._past, _today];
            for (final (i, v) in values.indexed) {
              final p = Offset((size.width - 40) * i / (values.length - 1), y(v));
              i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
            }
            canvas.drawPath(path, _stroke(c.text, 2.6));
            canvas.drawCircle(Offset(size.width - 40, y(_today)), 17, Paint()..color = c.accent);
          })),
        ),
        _Reading(
          'Donchian',
          '$position',
          _today >= oldHigh
              ? context.t('At the ceiling.', 'छत पर।')
              : _today <= oldLow
                  ? context.t('On the floor.', 'फ़र्श पर।')
                  : context.t('Inside the room.', 'कमरे के अंदर।'),
        ),
      ]),
    );
  }
}

// Chaikin money flow

class _Tank extends StatefulWidget {
  const _Tank();
  @override
  State<_Tank> createState() => _TankState();
}

class _TankState extends State<_Tank> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_step);
  Duration _last = Duration.zero;
  double _level = 0.62, _phase = 0;
  int _flow = 0;

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _step(Duration now) {
    final seconds = (now - _last).inMicroseconds / 1e6;
    _last = now;
    if (_flow == 0 && !context.moves) return;
    setState(() {
      _level = (_level + _flow * seconds * 0.3).clamp(0.04, 0.96);
      if (context.moves) _phase += seconds * (_flow == 0 ? 1.6 : 5);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final cmf = (_level - 0.5) * 0.8;
    final colour = cmf >= 0.05 ? c.up : cmf <= -0.05 ? c.down : c.muted;
    return Stack(children: [
      Positioned.fill(
        child: CustomPaint(painter: _Painter((canvas, size) {
          for (final (offset, alpha) in [(1.4, 0.25), (0.0, 0.42)]) {
            final path = Path()..moveTo(0, size.height);
            for (var x = 0.0; x <= size.width + 6; x += 6) {
              path.lineTo(x, size.height * (1 - _level) + math.sin(x / 46 + _phase + offset) * (_flow == 0 ? 5 : 9));
            }
            path
              ..lineTo(size.width, size.height)
              ..close();
            canvas.drawPath(path, Paint()..color = colour.withValues(alpha: alpha));
          }
          canvas.drawLine(Offset(0, size.height / 2), Offset(size.width, size.height / 2), _stroke(c.text.withValues(alpha: 0.35), 1.5));
        })),
      ),
      _Reading(
        context.t('Money flow', 'पैसे का बहाव'),
        '${cmf < 0 ? '−' : '+'}${cmf.abs().toStringAsFixed(2)}',
        cmf >= 0.05
            ? context.t('More came in than went out.', 'जितना गया, उससे ज़्यादा आया।')
            : cmf <= -0.05
                ? context.t('More went out than came in.', 'जितना आया, उससे ज़्यादा गया।')
                : context.t('About even.', 'लगभग बराबर।'),
        place: _Note.top,
      ),
      Positioned(
        left: 18,
        right: 18,
        bottom: 18,
        child: Row(children: [
          Expanded(child: _tap(1, Icons.add_rounded, context.t('Buyers', 'ख़रीदार'))),
          const SizedBox(width: 10),
          Expanded(child: _tap(-1, Icons.remove_rounded, context.t('Sellers', 'बेचने वाले'))),
        ]),
      ),
    ]);
  }

  Widget _tap(int flow, IconData icon, String text) => Listener(
        onPointerDown: (_) {
          HapticFeedback.mediumImpact();
          setState(() => _flow = flow);
        },
        onPointerUp: (_) => setState(() => _flow = 0),
        onPointerCancel: (_) => setState(() => _flow = 0),
        child: Semantics(
          button: true,
          label: text,
          excludeSemantics: true,
          onTap: () => setState(() => _level = (_level + flow * 0.15).clamp(0.04, 0.96)),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            height: 54,
            decoration: BoxDecoration(color: _flow == flow ? context.c.accent : context.c.ground, borderRadius: BorderRadius.circular(16)),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 22, color: _flow == flow ? Palette.ink : context.c.text),
              const SizedBox(width: 6),
              ButtonText(text, style: Type.strong.copyWith(color: _flow == flow ? Palette.ink : context.c.text)),
            ]),
          ),
        ),
      );
}
