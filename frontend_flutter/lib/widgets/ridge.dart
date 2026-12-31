import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Prices as the edge of a mountain: a path along the top, closed at [bottom].
///
/// [top] and [base] are where the highest and lowest prices sit.
Path ridgePath(List<double> prices, Size size, {required double top, required double base, double? bottom}) {
  final low = prices.reduce(math.min), high = prices.reduce(math.max);
  final path = Path();
  for (final (i, price) in prices.indexed) {
    final x = prices.length == 1 ? 0.0 : i / (prices.length - 1) * size.width;
    final y = high == low ? (top + base) / 2 : base - (price - low) / (high - low) * (base - top);
    i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
  }
  if (prices.length == 1) path.lineTo(size.width, (top + base) / 2);
  if (bottom != null) {
    path
      ..lineTo(size.width, bottom)
      ..lineTo(0, bottom)
      ..close();
  }
  return path;
}

/// Opens a page out of the shape that was tapped, until its colour fills the screen.
class RidgeRoute<T> extends PageRouteBuilder<T> {
  RidgeRoute({required Rect from, required WidgetBuilder builder})
      : super(
          transitionDuration: const Duration(milliseconds: 460),
          reverseTransitionDuration: const Duration(milliseconds: 320),
          pageBuilder: (context, _, _) => builder(context),
          transitionsBuilder: (context, animation, _, child) => MediaQuery.disableAnimationsOf(context)
              ? FadeTransition(opacity: animation, child: child)
              : ClipRect(
                  clipper: _Opening(from, CurvedAnimation(parent: animation, curve: Curves.easeInOutQuart)),
                  child: child,
                ),
        );
}

class _Opening extends CustomClipper<Rect> {
  _Opening(this.from, this.animation) : super(reclip: animation);

  final Rect from;
  final Animation<double> animation;

  @override
  Rect getClip(Size size) => Rect.lerp(from, Offset.zero & size, animation.value)!;

  @override
  bool shouldReclip(_Opening old) => old.from != from || old.animation != animation;
}

/// Where a widget is on the screen, for [RidgeRoute].
Rect screenRect(BuildContext context) {
  final box = context.findRenderObject()! as RenderBox;
  return box.localToGlobal(Offset.zero) & box.size;
}
