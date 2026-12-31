import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../core/theme.dart';

const _trends = ['Up', 'Sideways', 'Down'];
const _prices = ['Oversold', 'Normal', 'Overbought'];

Color _tile(Palette c, int column, bool active) => switch (column) {
      // Dark enough for the white path at night, light enough for the ink one by day
      _ when active => skyFor(_prices[column], c == Palette.dark ? 0.66 : 0.42),
      0 => c.coldSoft,
      1 => c.raised,
      _ => c.hotSoft,
    };

/// The words around the map: up to down on the trend, cold to hot on the price.
class _Frame extends StatelessWidget {
  const _Frame({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colour = context.c.muted;
    final style = Type.small.copyWith(color: colour);
    // Icons, because the typeface has no arrows
    Widget arrow(IconData icon) => Icon(icon, size: 16, color: colour);
    Widget end(IconData icon, String text) =>
        Row(mainAxisSize: MainAxisSize.min, children: [arrow(icon), const SizedBox(width: 3), Flexible(child: Text(text, style: style))]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Center(child: end(Icons.arrow_upward_rounded, context.t('Rising for months', 'महीनों से चढ़ता'))),
      const SizedBox(height: 6),
      child,
      const SizedBox(height: 6),
      Row(children: [
        Expanded(child: end(Icons.arrow_back_rounded, context.t('Fell fast', 'तेज़ी से गिरा'))),
        end(Icons.arrow_downward_rounded, context.t('Falling for months', 'महीनों से गिरता')),
        Expanded(
          child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            Flexible(child: Text(context.t('Rose fast', 'तेज़ी से चढ़ा'), style: style, textAlign: TextAlign.end)),
            const SizedBox(width: 3),
            arrow(Icons.arrow_forward_rounded),
          ]),
        ),
      ]),
    ]);
  }
}

/// Where one stock stands, and the path it took over the last month.
///
/// The nine tiles are the nine possible verdicts: the readings change at a third of the
/// scale, which is exactly where the tiles meet.
class PositionMap extends StatefulWidget {
  const PositionMap(this.position, {super.key});
  final Position position;

  @override
  State<PositionMap> createState() => _PositionMapState();
}

class _PositionMapState extends State<PositionMap> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.value == 0) context.moves ? _controller.forward() : _controller.value = 1;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Frame(
        child: AspectRatio(
          aspectRatio: 1.25,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => CustomPaint(painter: _MapPainter(widget.position, _controller.value, context.c)),
          ),
        ),
      );
}

class _MapPainter extends CustomPainter {
  _MapPainter(this.position, this.t, this.c);

  final Position position;
  final double t;
  final Palette c;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 4.0;
    final w = (size.width - gap * 2) / 3, h = (size.height - gap * 2) / 3;
    final arrived = Curves.easeOut.transform(((t - 0.75) / 0.25).clamp(0, 1));

    for (var row = 0; row < 3; row++) {
      for (var column = 0; column < 3; column++) {
        final here = _trends[row] == position.trend.label && _prices[column] == position.price.label;
        final colour = Color.lerp(_tile(c, column, false), _tile(c, column, true), here ? arrived : 0)!;
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(column * (w + gap), row * (h + gap), w, h), const Radius.circular(16)),
          Paint()..color = colour,
        );
      }
    }

    // Keep the dot inside the tiles at the far ends of the scale
    Offset place((double, double) p) => Offset(
          size.width / 2 + p.$1 * (size.width / 2 - 16),
          size.height / 2 - p.$2 * (size.height / 2 - 16),
        );
    final points = <Offset>[];
    for (final p in [...position.trail, (position.price.score!, position.trend.score!)]) {
      // The scores move in steps, so the same place often comes twice
      if (points.lastOrNull != place(p)) points.add(place(p));
    }

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final middle = Offset.lerp(points[i - 1], points[i], 0.5)!;
      path.quadraticBezierTo(points[i - 1].dx, points[i - 1].dy, middle.dx, middle.dy);
    }
    path.lineTo(points.last.dx, points.last.dy);

    var dot = points.last;
    for (final metric in path.computeMetrics()) {
      final travelled = metric.length * Curves.easeInOutCubic.transform((t / 0.8).clamp(0, 1));
      // Drawn in pieces so that the past fades out
      const pieces = 28;
      for (var i = 0; i < pieces; i++) {
        final from = metric.length * i / pieces, to = metric.length * (i + 1) / pieces;
        if (from >= travelled) break;
        canvas.drawPath(
          metric.extractPath(from, to < travelled ? to : travelled),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = c.text.withValues(alpha: 0.15 + 0.6 * i / pieces),
        );
      }
      dot = metric.getTangentForOffset(travelled)?.position ?? dot;
    }

    if (arrived > 0 && arrived < 1) {
      canvas.drawCircle(dot, 11 + 26 * arrived, Paint()..color = c.text.withValues(alpha: 0.45 * (1 - arrived)));
    }
    canvas.drawCircle(dot, 14, Paint()..color = c.ground);
    canvas.drawCircle(dot, 10, Paint()..color = c.text);
  }

  @override
  bool shouldRepaint(_MapPainter old) => old.t != t || old.position != position || old.c != c;
}
