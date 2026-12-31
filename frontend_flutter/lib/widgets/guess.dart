/// Ways to commit to an answer before seeing the right one.
library;

import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/theme.dart';
import 'common.dart';

/// Two large buttons, for a price that went one way or the other.
class HigherLower extends StatelessWidget {
  const HigherLower({super.key, required this.chosen, required this.onChoose});

  /// True for higher. Null until something is chosen.
  final bool? chosen;
  final ValueChanged<bool> onChoose;

  @override
  Widget build(BuildContext context) => Row(children: [
        for (final (i, up) in [true, false].indexed) ...[
          if (i == 1) const SizedBox(width: 12),
          Expanded(
            child: Tappable(
              onTap: chosen == null ? () => onChoose(up) : null,
              child: AnimatedOpacity(
                opacity: chosen == null || chosen == up ? 1 : 0.3,
                duration: const Duration(milliseconds: 200),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 96),
                  decoration: BoxDecoration(
                    color: chosen == up ? context.c.accent : context.c.surface,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(up ? Icons.north_east_rounded : Icons.south_east_rounded,
                        size: 28, color: chosen == up ? Palette.ink : context.c.text),
                    const SizedBox(height: 4),
                    Text(up ? context.t('Higher', 'ऊपर') : context.t('Lower', 'नीचे'),
                        style: Type.heading.copyWith(color: chosen == up ? Palette.ink : context.c.text)),
                  ]),
                ),
              ),
            ),
          ),
        ],
      ]);
}

/// Answers in a column. Once one is chosen, the right one is ticked and the chosen one is
/// crossed if it was wrong.
class Answers extends StatelessWidget {
  const Answers(this.answers, {super.key, required this.right, required this.chosen, required this.onChoose});

  final List<String> answers;
  final int right;
  final int? chosen;
  final ValueChanged<int> onChoose;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(children: [
      for (final (i, answer) in answers.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Tappable(
            onTap: chosen == null ? () => onChoose(i) : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 60),
              padding: const EdgeInsets.fromLTRB(18, 14, 14, 12),
              decoration: BoxDecoration(
                color: chosen != null && i == right ? c.accent : c.surface,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(children: [
                Expanded(
                  child: Text(
                    answer,
                    style: Type.strong.copyWith(
                      color: chosen == null
                          ? c.text
                          : i == right
                              ? Palette.ink
                              : i == chosen
                                  ? c.text
                                  : c.muted,
                    ),
                  ),
                ),
                if (chosen != null && (i == right || i == chosen)) ...[
                  const SizedBox(width: 10),
                  Icon(
                    i == right ? Icons.check_rounded : Icons.close_rounded,
                    color: i == right ? Palette.ink : c.text,
                    semanticLabel: i == right ? context.t('Right answer', 'सही जवाब') : context.t('Your answer, wrong', 'आपका जवाब, ग़लत'),
                  ),
                ],
              ]),
            ),
          ),
        ),
    ]);
  }
}
