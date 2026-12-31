import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/lessons.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'lesson_screen.dart';

class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key});

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  String? _chosen;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = context.c;
    final own = app.watchlist ?? const [];
    final stocks = own.isEmpty ? Stock.popular : own;
    final stock = stocks.where((s) => s.symbol == _chosen).firstOrNull ?? stocks.first;
    final done = lessons.where((l) => app.isDone(l.id)).length;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ListView(padding: const EdgeInsets.only(top: 14, bottom: 130), children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: gutter),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(
                    done == 0 ? context.t('Five short lessons', 'पाँच छोटे पाठ') : context.t('$done of 5 done', '5 में से $done पूरे'),
                    style: Type.title,
                  ),
                ),
                const LanguageButton(),
              ]),
              const SizedBox(height: 20),
              Text(context.t('Learn them on ${stock.ticker}.', '${stock.ticker} पर सीखें।'), style: Type.display),
              const SizedBox(height: 8),
              Text(
                context.t('Pick any stock. The charts and guesses come from its real history.', 'कोई भी शेयर चुनें। चार्ट और अंदाज़े उसके असली इतिहास से आते हैं।'),
                style: Type.body.copyWith(color: c.muted),
              ),
            ]),
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: gutter),
            child: Row(children: [
              for (final s in stocks)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Semantics(
                    selected: s.symbol == stock.symbol,
                    child: Tappable(
                      onTap: () => setState(() => _chosen = s.symbol),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        constraints: const BoxConstraints(minHeight: 46),
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: s.symbol == stock.symbol ? c.text : c.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: ButtonText(s.ticker, style: Type.strong.copyWith(color: s.symbol == stock.symbol ? c.ground : c.text)),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 22),
          for (final (i, lesson) in lessons.indexed)
            Padding(
              padding: const EdgeInsets.fromLTRB(gutter, 0, gutter, 12),
              child: Arrive(order: i, child: LessonCard(lesson, stock)),
            ),
        ]),
      ),
    );
  }
}

class LessonCard extends StatelessWidget {
  const LessonCard(this.lesson, this.stock, {super.key});

  final Lesson lesson;
  final Stock stock;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final done = context.app.isDone(lesson.id);
    return Tappable(
      onTap: () => openLesson(context, lesson, stock),
      child: Container(
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(26)),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            width: 112,
            constraints: const BoxConstraints(minHeight: 118),
            color: c.raised,
            child: ClipRect(child: CustomPaint(painter: _Glyph(lesson.id, c))),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(context.t(lesson.question.$1, lesson.question.$2), style: Type.heading),
                const SizedBox(height: 3),
                Text(lesson.name, style: Type.body.copyWith(color: c.muted)),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Icon(done ? Icons.check_circle_rounded : Icons.arrow_forward_rounded,
                color: done ? c.accent : c.muted, semanticLabel: done ? context.t('Done', 'पूरा') : null),
          ),
          ]),
        ),
      ),
    );
  }
}

/// A still from each lesson's toy.
class _Glyph extends CustomPainter {
  _Glyph(this.id, this.c);

  final String id;
  final Palette c;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    Paint line(Color colour, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = colour;
    Paint fill(Color colour) => Paint()..color = colour;
    final ball = fill(c.accent);

    switch (id) {
      case 'rsi':
        final at = Offset(w / 2, h * 0.27);
        for (final x in [w * 0.17, w * 0.83]) {
          canvas.drawLine(Offset(x, h * 0.72), at, line(c.text, 3.5));
          canvas.drawCircle(Offset(x, h * 0.72), 5, fill(c.muted));
        }
        canvas.drawCircle(at, 14, ball);
      case 'macd':
        Path curve(double lift) => Path()
          ..moveTo(0, h * 0.8)
          ..cubicTo(w * 0.35, h * 0.8, w * 0.45, h * (0.72 - lift), w * 0.8, h * (0.55 - lift));
        canvas.drawPath(
          Path.from(curve(0.32))
            ..lineTo(w * 0.8, h * 0.52)
            ..cubicTo(w * 0.45, h * 0.69, w * 0.35, h * 0.8, 0, h * 0.8)
            ..close(),
          fill(c.up.withValues(alpha: 0.4)),
        );
        canvas.drawPath(curve(0.03), line(c.muted, 3.5));
        canvas.drawPath(curve(0.32), line(c.text, 3.5));
        canvas.drawCircle(Offset(w * 0.8, h * 0.52), 6, fill(c.muted));
        canvas.drawCircle(Offset(w * 0.8, h * 0.23), 10, ball);
      case 'stochastic':
        for (var i = 0; i < 5; i++) {
          final colour = i == 0 ? c.hotStrong : i == 4 ? c.coldStrong : c.line;
          final y = h * 0.13 + i * h * 0.152;
          canvas.drawRRect(RRect.fromLTRBR(w * 0.24, y, w * 0.76, y + h * 0.125, const Radius.circular(4)), fill(colour));
        }
        canvas.drawLine(Offset(w / 2, h * 0.13), Offset(w / 2, h * 0.34), line(c.text, 2));
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(w / 2, h * 0.345), width: 26, height: 21), const Radius.circular(6)), ball);
      case 'donchian':
        canvas.drawLine(Offset(0, h * 0.25), Offset(w, h * 0.25), line(c.hot, 3.5));
        canvas.drawLine(Offset(0, h * 0.78), Offset(w, h * 0.78), line(c.cold, 3.5));
        final path = Path()..moveTo(0, h * 0.6);
        for (final (x, y) in [(0.16, 0.68), (0.32, 0.45), (0.46, 0.56), (0.6, 0.36), (0.76, 0.29)]) {
          path.lineTo(w * x, h * y);
        }
        canvas.drawPath(path, line(c.text, 3));
        canvas.drawCircle(Offset(w * 0.76, h * 0.29), 11, ball);
      default:
        for (final (shift, alpha) in [(1.6, 0.3), (0.0, 0.5)]) {
          final path = Path()..moveTo(0, h);
          for (var x = 0.0; x <= w + 4; x += 4) {
            path.lineTo(x, h * 0.42 + math.sin(x / 17 + shift) * 7);
          }
          canvas.drawPath(path..lineTo(w + 8, h)..close(), fill(c.up.withValues(alpha: alpha)));
        }
        canvas.drawCircle(Offset(w * 0.5, h * 0.33), 11, ball);
    }
  }

  @override
  bool shouldRepaint(_Glyph old) => old.c != c || old.id != id;
}
