import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// A small line without axes, for lists.
class Sparkline extends StatelessWidget {
  const Sparkline(this.values, {super.key, this.width = 72, this.height = 34, this.colour});

  final List<double> values;
  final double width, height;
  final Color? colour;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(width, height),
        painter: _LinePainter(_normalise(values), colour ?? context.c.muted, null, 1.8, context.c),
      );
}

/// The main price line. Drag across it to read any day. Changing [values] morphs one
/// shape into the other.
class PriceChart extends StatefulWidget {
  const PriceChart({super.key, required this.values, this.height = 210, this.onScrub, required this.label});

  final List<double> values;
  final double height;
  final String label;

  /// Called with the index under the finger, and with null when it lifts.
  final ValueChanged<int?>? onScrub;

  @override
  State<PriceChart> createState() => _PriceChartState();
}

class _PriceChartState extends State<PriceChart> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
  late List<double> _from = List.filled(_samples, 0.5);
  late List<double> _to = _normalise(widget.values);
  double? _at;

  @override
  void initState() {
    super.initState();
    _controller.forward();
  }

  @override
  void didUpdateWidget(PriceChart old) {
    super.didUpdateWidget(old);
    if (old.values != widget.values) {
      _from = _shape(Curves.easeInOutCubic.transform(_controller.value));
      _to = _normalise(widget.values);
      _controller.forward(from: context.moves ? 0 : 1);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<double> _shape(double t) => [for (var i = 0; i < _samples; i++) _from[i] + (_to[i] - _from[i]) * t];

  void _scrub(double? x, double width) {
    if (widget.onScrub == null) return;
    final at = x == null ? null : (x / width).clamp(0.0, 1.0);
    final index = at == null ? null : (at * (widget.values.length - 1)).round();
    if (at != null && (_at == null || (at * 30).floor() != (_at! * 30).floor())) HapticFeedback.selectionClick();
    setState(() => _at = index == null ? null : index / math.max(1, widget.values.length - 1));
    widget.onScrub!(index);
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: widget.label,
        child: LayoutBuilder(
          builder: (context, box) => MouseRegion(
            onHover: (e) => _scrub(e.localPosition.dx, box.maxWidth),
            onExit: (_) => _scrub(null, box.maxWidth),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => _scrub(d.localPosition.dx, box.maxWidth),
              onTapUp: (_) => _scrub(null, box.maxWidth),
              onHorizontalDragStart: (d) => _scrub(d.localPosition.dx, box.maxWidth),
              onHorizontalDragUpdate: (d) => _scrub(d.localPosition.dx, box.maxWidth),
              onHorizontalDragEnd: (_) => _scrub(null, box.maxWidth),
              onHorizontalDragCancel: () => _scrub(null, box.maxWidth),
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) => CustomPaint(
                  size: Size(box.maxWidth, widget.height),
                  painter: _LinePainter(_shape(Curves.easeInOutCubic.transform(_controller.value)), context.c.text,
                      _at, 2.4, context.c,
                      main: true),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Every line is resampled to this many points, so any two can morph into each other.
const _samples = 180;

/// Fits values into 0 to 1.
List<double> _normalise(List<double> values) {
  if (values.length < 2) return List.filled(_samples, 0.5);
  final low = values.reduce(math.min), high = values.reduce(math.max);
  return List.generate(_samples, (i) {
    final at = i / (_samples - 1) * (values.length - 1);
    final left = at.floor(), right = at.ceil();
    final value = values[left] + (values[right] - values[left]) * (at - left);
    return high == low ? 0.5 : (value - low) / (high - low);
  });
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.shape, this.colour, this.at, this.stroke, this.c, {this.main = false});

  final List<double> shape;
  final double stroke;
  final Color colour;
  final double? at;
  final Palette c;
  final bool main;

  @override
  void paint(Canvas canvas, Size size) {
    final top = main ? 14.0 : 2.0, bottom = main ? 22.0 : 2.0;
    final end = main ? 12.0 : 0.0;
    Offset point(double fraction) {
      final i = fraction * (shape.length - 1);
      final left = i.floor(), right = i.ceil();
      final v = shape[left] + (shape[right] - shape[left]) * (i - left);
      return Offset(fraction * (size.width - end), top + (1 - v) * (size.height - top - bottom));
    }

    final path = Path();
    for (var i = 0; i < shape.length; i++) {
      final p = point(i / (shape.length - 1));
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    if (main) {
      final area = Path.from(path)
        ..lineTo(size.width, point(1).dy)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [colour.withValues(alpha: 0.13), colour.withValues(alpha: 0)],
          ).createShader(Offset.zero & size),
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = colour,
    );
    if (!main) return;
    final dot = point(at ?? 1);
    if (at != null) {
      canvas.drawLine(Offset(dot.dx, 0), Offset(dot.dx, size.height), Paint()..color = c.muted..strokeWidth = 1);
    }
    canvas.drawCircle(dot, 8, Paint()..color = c.ground);
    canvas.drawCircle(dot, 5.5, Paint()..color = c.accent);
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.shape != shape || old.at != at || old.colour != colour || old.c != c;
}
