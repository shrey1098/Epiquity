import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// A number whose digits roll to their new value, like a meter.
class RollingNumber extends StatelessWidget {
  const RollingNumber(this.text, {super.key, required this.style, this.instant = false});

  final String text;
  final TextStyle style;

  /// Follow a finger without lagging behind it.
  final bool instant;

  @override
  Widget build(BuildContext context) {
    final style = this.style.copyWith(color: this.style.color ?? context.c.text);
    final scaler = MediaQuery.textScalerOf(context);
    final painter = TextPainter(
      text: TextSpan(text: '0', style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
    )..layout();
    final size = painter.size;
    painter.dispose();
    final still = instant || !context.moves;

    return Semantics(
      label: text,
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(children: [
          for (final (i, char) in text.split('').indexed)
            if (int.tryParse(char) case final digit?)
              // Keyed from the right, so units stay units when the number gains a digit
              TweenAnimationBuilder<double>(
                key: ValueKey(text.length - i),
                tween: Tween(end: digit.toDouble()),
                duration: still ? Duration.zero : const Duration(milliseconds: 550),
                curve: Curves.easeOutCubic,
                builder: (context, at, _) => ClipRect(
                  child: SizedBox(
                    width: size.width,
                    height: size.height,
                    child: Stack(children: [
                      for (final d in {at.floor(), at.ceil()})
                        Positioned(
                          left: 0,
                          right: 0,
                          top: (d - at) * size.height,
                          child: Text('$d', textAlign: TextAlign.center, style: style),
                        ),
                    ]),
                  ),
                ),
              )
            else
              Text(char, style: style),
        ]),
      ),
    );
  }
}
