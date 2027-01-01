import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/lessons.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import '../widgets/lesson_frame.dart';
import '../widgets/toys.dart';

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

    final next = lessons.where((l) => !app.isDone(l.id)).firstOrNull;

    return SafeArea(
      bottom: false,
      child: ListView(padding: const EdgeInsets.only(top: 10, bottom: 130), children: [
        PageColumn(
          child: Row(children: [
            Expanded(
              child: Text(
                done == 0
                    ? context.t('${lessons.length} short lessons', '${lessons.length} छोटे पाठ')
                    : context.t('$done of ${lessons.length} done', '${lessons.length} में से $done पूरे'),
                style: Type.title,
              ),
            ),
            const LanguageButton(),
          ]),
        ),
        if (next != null) ...[
          const SizedBox(height: 18),
          PageColumn(child: _NextLesson(next, stock)),
        ],
        const SizedBox(height: 30),
        PageColumn(child: Text(context.t('Learn on a real stock', 'असली शेयर पर सीखें'), style: Type.heading)),
        const SizedBox(height: 12),
        Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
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
          ),
        ),
        for (final (title, course) in [
          (context.t('Before you buy anything', 'कुछ भी ख़रीदने से पहले'), basics),
          (context.t('Do these signals work?', 'क्या ये संकेत काम करते हैं?'), signals),
        ]) ...[
          const SizedBox(height: 30),
          PageColumn(child: Text(title, style: Type.title)),
          const SizedBox(height: 6),
          for (final lesson in course)
            if (lesson != next) PageColumn(child: LessonRow(lesson, stock)),
        ],
      ]),
    );
  }
}

/// The lesson to do now. Its toy is only a picture here: a finger on it should scroll the
/// page. It comes alive inside the lesson.
class _NextLesson extends StatelessWidget {
  const _NextLesson(this.lesson, this.stock);

  final Lesson lesson;
  final Stock stock;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Poster(context.t(lesson.question.$1, lesson.question.$2), size: 58),
        const SizedBox(height: 18),
        Tappable(
          onTap: () => openLesson(context, lesson, stock),
          label: context.t('Open this lesson', 'यह पाठ खोलें'),
          child: IgnorePointer(child: LessonToy(lesson.id, key: ValueKey(lesson.id))),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: PrimaryButton(
              switch (lesson) {
                SignalLesson(:final name) => context.t('Learn $name', '$name सीखें'),
                BasicLesson() => context.t('Start this lesson', 'यह पाठ शुरू करें'),
              },
              onTap: () => openLesson(context, lesson, stock)),
        ),
      ]);
}

/// A lesson in a list.
class LessonRow extends StatelessWidget {
  const LessonRow(this.lesson, this.stock, {super.key});

  final Lesson lesson;
  final Stock stock;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final done = context.app.isDone(lesson.id);
    return Tappable(
      onTap: () => openLesson(context, lesson, stock),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: ColoredBox(color: c.surface, child: CustomPaint(size: const Size.square(84), painter: _Glyph(lesson.id, c))),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.t(lesson.question.$1, lesson.question.$2), style: Type.heading),
              const SizedBox(height: 2),
              Text(context.t(lesson.label.$1, lesson.label.$2), style: Type.body.copyWith(color: c.muted)),
            ]),
          ),
          const SizedBox(width: 10),
          Icon(done ? Icons.check_rounded : Icons.chevron_right_rounded, color: done ? c.text : c.muted, semanticLabel: done ? context.t('Done', 'पूरा') : null),
        ]),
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
      case 'own':
        final middle = Offset(w * 0.48, h * 0.53);
        canvas.drawCircle(middle, w * 0.32, fill(c.line));
        canvas.drawArc(Rect.fromCircle(center: middle + const Offset(5, -5), radius: w * 0.32), -math.pi / 2, math.pi * 0.42, true, ball);
      case 'why':
        final hope = h * 0.27;
        canvas.drawRRect(RRect.fromLTRBR(w * 0.36, hope, w * 0.64, h * 0.68, const Radius.circular(4)), fill(c.down.withValues(alpha: 0.4)));
        for (var x = w * 0.1; x < w * 0.9; x += 10) {
          canvas.drawLine(Offset(x, hope), Offset(x + 5, hope), line(c.text, 2.5));
        }
        canvas.drawCircle(Offset(w / 2, h * 0.68), 12, ball);
      case 'basket':
        for (final (x, top) in [(0.2, 0.62), (0.54, 0.2)]) {
          canvas.drawRRect(RRect.fromLTRBR(w * x, h * 0.17, w * (x + 0.26), h * 0.83, const Radius.circular(6)), fill(c.line));
          canvas.drawRRect(RRect.fromLTRBR(w * x, h * top, w * (x + 0.26), h * 0.83, const Radius.circular(6)), ball);
        }
      case 'dear':
        for (var i = 0; i < 16; i++) {
          final x = w * 0.17 + i % 4 * w * 0.168, y = h * 0.83 - (i ~/ 4 + 1) * h * 0.168;
          canvas.drawRRect(RRect.fromLTRBR(x + 1.5, y + 1.5, x + w * 0.168 - 1.5, y + h * 0.168 - 1.5, const Radius.circular(3)), fill(i < 7 ? c.accent : c.line));
        }
      case 'costs':
        final glass = RRect.fromLTRBR(w * 0.27, h * 0.15, w * 0.73, h * 0.77, const Radius.circular(8));
        canvas.drawRRect(glass, fill(c.line));
        canvas.save();
        canvas.clipRRect(glass);
        canvas.drawRect(Rect.fromLTRB(0, h * 0.4, w, h), ball);
        canvas.restore();
        canvas.drawCircle(Offset(w * 0.5, h * 0.88), 4, ball);
      case 'together':
        for (var i = 0; i < 9; i++) {
          canvas.drawCircle(Offset(w * (0.24 + i % 3 * 0.26), h * (0.76 - i ~/ 3 * 0.26)), 8, i < 7 ? ball : fill(c.line));
        }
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
