import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/api.dart';
import '../core/app_state.dart';
import '../core/theme.dart';

/// Space at the sides of every screen.
const gutter = 22.0;

/// Shrinks slightly while pressed, so touches feel answered.
class Tappable extends StatefulWidget {
  const Tappable({super.key, required this.onTap, required this.child, this.label});

  final VoidCallback? onTap;
  final Widget child;
  final String? label;

  @override
  State<Tappable> createState() => _TappableState();
}

class _TappableState extends State<Tappable> {
  bool _pressed = false;
  bool _focused = false;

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
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        actions: {ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => _tap())},
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
          onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
          onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
          onTap: enabled ? _tap : null,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: _focused ? Border.all(color: context.c.accent, width: 2) : null,
            ),
            child: AnimatedScale(
              scale: _pressed && context.moves ? 0.97 : 1,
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
    final colour = quiet ? c.text : Palette.ink;
    return Tappable(
      onTap: busy ? null : onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 58),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: quiet ? c.raised : c.accent, borderRadius: BorderRadius.circular(18)),
        child: busy
            ? SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: colour))
            : ButtonText(text, style: Type.heading.copyWith(color: colour)),
      ),
    );
  }
}

class RoundButton extends StatelessWidget {
  const RoundButton({super.key, required this.icon, required this.label, required this.onTap, this.filled = false});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Tappable(
      label: label,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 48,
        height: 48,
        decoration: BoxDecoration(color: filled ? c.accent : c.raised, shape: BoxShape.circle),
        child: Icon(icon, size: 23, color: filled ? Palette.ink : c.text),
      ),
    );
  }
}

/// Switches between English and Hindi. Shows the language you would switch to.
class LanguageButton extends StatelessWidget {
  const LanguageButton({super.key});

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
        decoration: BoxDecoration(color: context.c.raised, shape: BoxShape.circle),
        child: ButtonText(hindi ? 'A' : 'अ', style: Type.heading.copyWith(height: 1.1)),
      ),
    );
  }
}

/// Loads something, with a quiet placeholder, and a way to retry when it fails.
class Loader<T> extends StatefulWidget {
  const Loader({super.key, required this.load, required this.builder, this.height = 160, this.onError});

  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data) builder;
  final double height;

  /// Return a widget to replace the standard message, or null to keep it.
  final Widget? Function(ApiException error)? onError;

  @override
  State<Loader<T>> createState() => _LoaderState<T>();
}

class _LoaderState<T> extends State<Loader<T>> {
  late Future<T> _future = widget.load();

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) return LoadingBlock(height: widget.height);
          if (snapshot.hasData) return widget.builder(context, snapshot.data as T);
          final error = snapshot.error;
          if (error is! ApiException) throw error!;
          return widget.onError?.call(error) ??
              Problem(error: error, onRetry: () => setState(() => _future = widget.load()));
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
  const Move(this.text, {super.key, required this.change, this.style});

  final String text;
  final num change;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final colour = context.c.move(change);
    final style = (this.style ?? Type.figure).copyWith(color: colour);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(change < 0 ? Icons.south_east_rounded : Icons.north_east_rounded, size: style.fontSize! * 1.05, color: colour),
      const SizedBox(width: 4),
      Flexible(child: Text(text, style: style)),
    ]);
  }
}

/// Fades and rises into place once, a little after the one above it.
class Arrive extends StatelessWidget {
  const Arrive({super.key, this.order = 0, required this.child});

  final int order;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!context.moves) return child;
    final total = 420 + order * 70;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(order * 70 / total, 1, curve: Curves.easeOutCubic),
      builder: (context, t, child) =>
          Opacity(opacity: t, child: Transform.translate(offset: Offset(0, 18 * (1 - t)), child: child)),
      child: child,
    );
  }
}
