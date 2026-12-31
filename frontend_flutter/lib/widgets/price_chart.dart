import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// The price as a horizon: the page rises to meet the [sky]. Drag across it to read any
/// day. Changing [values] morphs one shape into the other.
class PriceChart extends StatefulWidget {
  const PriceChart({super.key, required this.values, this.height = 210, this.onScrub, required this.label, required this.sky});

  final List<double> values;
  final double height;
  final String label;
  final Color sky;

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
                  painter: _Horizon(_shape(Curves.easeInOutCubic.transform(_controller.value)), _at, widget.sky, context.c),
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

class _Horizon extends CustomPainter {
  _Horizon(this.shape, this.at, this.sky, this.c);

  final List<double> shape;
  final double? at;
  final Color sky;
  final Palette c;

  @override
  void paint(Canvas canvas, Size size) {
    // The page stays level after the last price, so the marker has ground to stand on
    const end = 26.0, top = 14.0, bottom = 34.0;
    Offset point(double fraction) {
      final i = fraction * (shape.length - 1);
      final left = i.floor(), right = i.ceil();
      final v = shape[left] + (shape[right] - shape[left]) * (i - left);
      return Offset(fraction * (size.width - end), top + (1 - v) * (size.height - top - bottom));
    }

    final path = Path()..moveTo(0, size.height + 1);
    for (var i = 0; i < shape.length; i++) {
      final p = point(i / (shape.length - 1));
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawRect(Offset.zero & size, Paint()..color = sky);
    canvas.drawPath(
      path
        ..lineTo(size.width, point(1).dy)
        ..lineTo(size.width, size.height + 1)
        ..close(),
      Paint()..color = c.ground,
    );

    final dot = point(at ?? 1);
    if (at != null) {
      canvas.drawLine(Offset(dot.dx, 0), dot, Paint()..color = textOn(sky)..strokeWidth = 2);
      canvas.drawLine(dot, Offset(dot.dx, size.height), Paint()..color = c.muted..strokeWidth = 2);
    }
    canvas.drawCircle(dot, 11, Paint()..color = c.ground);
    canvas.drawCircle(dot, 7.5, Paint()..color = c.text);
  }

  @override
  bool shouldRepaint(_Horizon old) => old.shape != shape || old.at != at || old.sky != sky || old.c != c;
}
