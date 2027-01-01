/// What every lesson shares: the steps along the top, one button at the bottom, and what
/// happens at the end.
library;

import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/lessons.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../screens/basic_screen.dart';
import '../screens/lesson_screen.dart';
import 'common.dart';
import 'toys.dart';

Route<void> _route(Lesson lesson, Stock stock) => MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => switch (lesson) {
        SignalLesson() => LessonScreen(lesson: lesson, stock: stock),
        BasicLesson() => BasicScreen(lesson: lesson, stock: stock),
      },
    );

void openLesson(BuildContext context, Lesson lesson, Stock stock) => Navigator.of(context).push(_route(lesson, stock));

/// The one after this in the same course.
Lesson? _after(Lesson lesson) {
  final course = basics.contains(lesson) ? basics : signals;
  return course.skip(course.indexOf(lesson) + 1).firstOrNull;
}

String lastWords(BuildContext context, Lesson lesson) =>
    _after(lesson) == null ? context.t('Finish', 'पूरा करें') : context.t('Next lesson', 'अगला पाठ');

/// Remembers that the lesson is done and goes on to the next one.
void finishLesson(BuildContext context, Lesson lesson, Stock stock) {
  context.appNow.markDone(lesson.id);
  final next = _after(lesson);
  next == null ? Navigator.of(context).pop() : Navigator.of(context).pushReplacement(_route(next, stock));
}

class LessonFrame extends StatelessWidget {
  const LessonFrame({
    super.key,
    required this.steps,
    required this.step,
    required this.onBack,
    required this.button,
    required this.onNext,
    required this.child,
    this.waiting = false,
  });

  final int steps, step;

  /// Earlier steps can be revisited.
  final ValueChanged<int> onBack;
  final String button;
  final VoidCallback onNext;
  final Widget child;

  /// The step asks something that has not been answered. It can still be skipped.
  final bool waiting;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(gutter, 10, gutter - 6, 6),
                  child: Row(children: [
                    for (var i = 0; i < steps; i++)
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: i < step ? () => onBack(i) : null,
                          child: Padding(
                            padding: const EdgeInsets.only(right: 6, top: 20, bottom: 20),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              height: 5,
                              decoration: BoxDecoration(
                                color: i <= step ? context.c.accent : context.c.raised,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(width: 6),
                    RoundButton(
                      icon: Icons.close_rounded,
                      label: context.t('Close', 'बंद करें'),
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ]),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: Duration(milliseconds: context.moves ? 320 : 0),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    layoutBuilder: (current, previous) =>
                        Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
                    child: SingleChildScrollView(
                      key: ValueKey(step),
                      padding: const EdgeInsets.fromLTRB(gutter, 6, gutter, 24),
                      child: child,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(gutter, 8, gutter, 16),
                  child: PrimaryButton(button, quiet: waiting, onTap: onNext),
                ),
              ]),
            ),
          ),
        ),
      );
}

/// The first step of every lesson: the question, the idea, and something to touch.
class LessonIdea extends StatelessWidget {
  const LessonIdea(this.lesson, {super.key});
  final Lesson lesson;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Poster(context.t(lesson.question.$1, lesson.question.$2)),
        const SizedBox(height: 14),
        Text(context.t(lesson.idea.$1, lesson.idea.$2), style: Type.body.copyWith(fontSize: 18)),
        const SizedBox(height: 22),
        LessonToy(lesson.id),
        const SizedBox(height: 12),
        Text(context.t(lesson.play.$1, lesson.play.$2), style: Type.body.copyWith(color: context.c.muted)),
      ]);
}
