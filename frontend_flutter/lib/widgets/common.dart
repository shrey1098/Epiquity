import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/api.dart';
import '../core/app_state.dart';
import '../core/theme.dart';

/// Space at the sides of every screen.
const gutter = 22.0;

/// Shrinks slightly while pressed, so touches feel answered.
class Tappable extends StatefulWidget {
  const Tappable({super.key, required this.onTap, required this.child, this.label, this.onTouch});

  final VoidCallback? onTap;
  final Widget child;
  final String? label;

  /// For shapes that touch their neighbours, where shrinking would leave a gap. The shape
  /// shows by itself that it is pressed, pointed at or focused.
  final ValueChanged<bool>? onTouch;

  @override
  State<Tappable> createState() => _TappableState();
}

class _TappableState extends State<Tappable> {
  bool _pressed = false;
  bool _focused = false;
  bool _hovered = false;

  void _show(VoidCallback change) {
    setState(change);
    widget.onTouch?.call(_pressed || _focused || _hovered);
  }

  void _tap() {
    HapticFeedback.selectionClick();
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: widget.label != null,
      onTap: enabled ? _tap : null,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
        onShowHoverHighlight: (value) => _show(() => _hovered = value),
        onShowFocusHighlight: (value) => _show(() => _focused = value),
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => _tap())},
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => _show(() => _pressed = true) : null,
          onTapUp: enabled ? (_) => _show(() => _pressed = false) : null,
          onTapCancel: enabled ? () => _show(() => _pressed = false) : null,
          onTap: enabled ? _tap : null,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: widget.onTouch != null
                ? const BoxDecoration()
                : BoxDecoration(
                    color: _hovered ? context.c.text.withValues(alpha: 0.07) : null,
                    borderRadius: BorderRadius.circular(18),
                    border: _focused ? Border.all(color: context.c.text, width: 2) : null,
                  ),
            child: AnimatedScale(
              scale: _pressed && widget.onTouch == null && context.moves ? 0.97 : 1,
              duration: const Duration(milliseconds: 120),
              curve: Curves.easeOut,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Text that looks centred in a button. Anek leaves room for marks below the letters,
/// so plain text sits high.
class ButtonText extends StatelessWidget {
  const ButtonText(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: style.fontSize! * 0.17),
        child: Text(text, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: style),
      );
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(this.text, {super.key, required this.onTap, this.busy = false, this.quiet = false});

  final String text;
  final VoidCallback? onTap;
  final bool busy, quiet;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final colour = quiet ? c.text : c.ground;
    return Tappable(
      onTap: busy ? null : onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 58),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: quiet ? c.raised : c.text, borderRadius: BorderRadius.circular(18)),
        child: busy
            ? SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: colour))
            : ButtonText(text, style: Type.heading.copyWith(color: colour)),
      ),
    );
  }
}

/// A quiet fill that works on the page and on any sky.
Color onSky(BuildContext context, Color? sky) => sky == null ? context.c.raised : textOn(sky).withValues(alpha: 0.12);

class RoundButton extends StatelessWidget {
  const RoundButton({super.key, required this.icon, required this.label, required this.onTap, this.filled = false, this.on});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool filled;

  /// The colour behind the button, when that is a sky and not the page.
  final Color? on;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final text = on == null ? c.text : textOn(on!);
    return Tappable(
      label: label,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 48,
        height: 48,
        decoration: BoxDecoration(color: filled ? text : onSky(context, on), shape: BoxShape.circle),
        child: Icon(icon, size: 23, color: filled ? (on ?? c.ground) : text),
      ),
    );
  }
}

/// Switches between English and Hindi. Shows the language you would switch to.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key, this.on});
  final Color? on;

  @override
  Widget build(BuildContext context) {
    final hindi = context.app.hindi;
    return Tappable(
      label: hindi ? 'Switch to English' : 'हिंदी में देखें',
      onTap: context.appNow.toggleLanguage,
      child: Container(
        width: 48,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: onSky(context, on), shape: BoxShape.circle),
        child: ButtonText(hindi ? 'A' : 'अ', style: Type.heading.copyWith(height: 1.1, color: on == null ? null : textOn(on!))),
      ),
    );
  }
}

/// Loads something, with a quiet placeholder, and a way to retry when it fails.
class Loader<T> extends StatefulWidget {
  const Loader({super.key, required this.load, required this.builder, this.height = 160, this.onError, this.frame});

  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data) builder;
  final double height;

  /// Return a widget to replace the standard message, or null to keep it.
  final Widget? Function(ApiException error)? onError;

  /// Wraps the placeholder and the message, when [builder] fills the whole screen.
  final Widget Function(Widget child)? frame;

  @override
  State<Loader<T>> createState() => _LoaderState<T>();
}

class _LoaderState<T> extends State<Loader<T>> {
  late Future<T> _future = widget.load();

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
        future: _future,
        builder: (context, snapshot) {
          final frame = widget.frame ?? (child) => child;
          if (snapshot.connectionState != ConnectionState.done) return frame(LoadingBlock(height: widget.height));
          // Not hasData, which is false for a result that is null on purpose
          if (!snapshot.hasError) return widget.builder(context, snapshot.data as T);
          final error = snapshot.error;
          if (error is! ApiException) throw error!;
          return widget.onError?.call(error) ??
              frame(Problem(error: error, onRetry: () => setState(() => _future = widget.load())));
        },
      );
}

/// A softly breathing block, the size of what is coming.
class LoadingBlock extends StatefulWidget {
  const LoadingBlock({super.key, required this.height});
  final double height;

  @override
  State<LoadingBlock> createState() => _LoadingBlockState();
}

class _LoadingBlockState extends State<LoadingBlock> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    context.moves ? _controller.repeat(reverse: true) : _controller.stop();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: context.t('Loading', 'लोड हो रहा है'),
        child: FadeTransition(
          opacity: Tween(begin: 0.45, end: 0.9).animate(_controller),
          child: Container(
            height: widget.height,
            decoration: BoxDecoration(color: context.c.surface, borderRadius: BorderRadius.circular(22)),
          ),
        ),
      );
}

String problemText(BuildContext context, ApiException error) => switch (error.status) {
      0 => context.t('Can’t reach Epiquity. Check your connection.', 'Epiquity से संपर्क नहीं हो पा रहा। अपना इंटरनेट देखें।'),
      404 => context.t('There is no data for this stock yet.', 'इस शेयर का डेटा अभी उपलब्ध नहीं है।'),
      _ => context.t('This didn’t load. Try again in a moment.', 'यह लोड नहीं हुआ। थोड़ी देर में फिर कोशिश करें।'),
    };

class Problem extends StatelessWidget {
  const Problem({super.key, required this.error, required this.onRetry});

  final ApiException error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(problemText(context, error), style: Type.body.copyWith(color: context.c.muted)),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: PrimaryButton(context.t('Try again', 'फिर कोशिश करें'), quiet: true, onTap: onRetry),
          ),
        ],
      );
}

void showProblem(BuildContext context, ApiException error) {
  final c = context.c;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    backgroundColor: c.text,
    content: Text(problemText(context, error), style: Type.body.copyWith(color: c.ground)),
  ));
}

/// Up or down, as an arrow with a sign, so it never depends on colour alone.
class Move extends StatelessWidget {
  const Move(this.text, {super.key, required this.change, this.style, this.colour});

  final String text;
  final num change;
  final TextStyle? style;

  /// For moves on a sky, where green and red would not be readable. The arrow still says it.
  final Color? colour;

  @override
  Widget build(BuildContext context) {
    final colour = this.colour ?? context.c.move(change);
    final style = (this.style ?? Type.figure).copyWith(color: colour);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(change < 0 ? Icons.south_east_rounded : Icons.north_east_rounded, size: style.fontSize! * 1.05, color: colour),
      const SizedBox(width: 4),
      Flexible(child: Text(text, style: style)),
    ]);
  }
}

/// The largest text on a screen. Grows less than other text when people ask for larger
/// text, because it is already large.
class Poster extends StatelessWidget {
  const Poster(this.text, {super.key, this.size = 56, this.colour});

  final String text;
  final double size;
  final Color? colour;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: Text(text, style: Type.poster(size, hindi: context.app.hindi).copyWith(color: colour)),
      );
}

/// Keeps text at a readable width on wide windows, while colour runs edge to edge.
class PageColumn extends StatelessWidget {
  const PageColumn({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: gutter), child: child),
        ),
      );
}

/// Clock and battery in the colour that reads on [sky].
class SkyStatus extends StatelessWidget {
  const SkyStatus({super.key, required this.sky, required this.child});

  final Color sky;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
        value: textOn(sky) == Colors.white ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: child,
      );
}
