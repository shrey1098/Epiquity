import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../core/words.dart';
import 'common.dart';
import 'ridge.dart';

/// Stocks as a mountain range. Each ridge is the stock's own last 60 days, and its colour
/// is its price reading. Nearer mountains are darker, only so that they stand apart.
class MountainRange extends StatefulWidget {
  const MountainRange({super.key, required this.stocks, required this.sky, required this.onOpen});

  final List<Stock> stocks;

  /// What is behind the first ridge.
  final Color sky;
  final void Function(Stock stock, Rect from) onOpen;

  @override
  State<MountainRange> createState() => _MountainRangeState();
}

class _MountainRangeState extends State<MountainRange> {
  int? _touched;

  Color _colour(int i) {
    final MountainRange(:stocks) = widget;
    final colour = skyFor(stocks[i].summary?.position.price.label, stocks.length == 1 ? 0.3 : 0.26 + 0.7 * i / (stocks.length - 1));
    // Away from its own text, so that the text stays readable
    return i == _touched ? Color.lerp(colour, textOn(colour) == Palette.ink ? Colors.white : Palette.ink, 0.22)! : colour;
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, stock) in widget.stocks.indexed)
          _Mountain(
            key: ValueKey(stock.symbol),
            stock: stock,
            colour: _colour(i),
            behind: i == 0 ? widget.sky : _colour(i - 1),
            onOpen: widget.onOpen,
            onTouch: (on) => setState(() => _touched = on ? i : _touched == i ? null : _touched),
          ),
      ]);
}

class _Mountain extends StatelessWidget {
  const _Mountain({super.key, required this.stock, required this.colour, required this.behind, required this.onOpen, required this.onTouch});

  static const _rise = 64.0;

  final Stock stock;
  final Color colour, behind;
  final void Function(Stock stock, Rect from) onOpen;
  final ValueChanged<bool> onTouch;

  @override
  Widget build(BuildContext context) {
    final ink = textOn(colour);
    final summary = stock.summary;
    final trend = trendWords[summary?.position.trend.label], price = priceWords[summary?.position.price.label];
    return Tappable(
      onTouch: onTouch,
      onTap: () => onOpen(stock, screenRect(context)),
      child: CustomPaint(
        painter: _RidgePainter(summary?.spark ?? const [0], colour, behind),
        child: PageColumn(
          child: Padding(
            padding: const EdgeInsets.only(top: _rise + 8, bottom: 14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(stock.ticker, style: Type.poster(34, hindi: false).copyWith(color: ink, height: 1), maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(
                    summary == null
                        ? context.t('No price yet', 'अभी दाम नहीं आया')
                        : trend == null || price == null
                            ? context.t('Too new to read', 'पढ़ने के लिए बहुत नया')
                            : context.t('${trend.$1}, ${price.$1}', '${trend.$2}, ${price.$2}'),
                    style: Type.small.copyWith(color: ink, fontSize: 15),
                  ),
                ]),
              ),
              if (summary != null) ...[
                const SizedBox(width: 14),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(rupees(summary.price.value), style: Type.title.copyWith(color: ink, height: 1.36, fontFeatures: Type.figure.fontFeatures)),
                  Move(signed(summary.price.percent, '%'), change: summary.price.change, colour: ink, style: Type.figure.copyWith(fontSize: 15)),
                ]),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

class _RidgePainter extends CustomPainter {
  _RidgePainter(this.prices, this.colour, this.behind);

  final List<double> prices;
  final Color colour, behind;

  @override
  void paint(Canvas canvas, Size size) {
    // One extra pixel, or a hairline of the page shows between the layers
    canvas.drawRect(Rect.fromLTWH(0, -0.5, size.width, size.height + 1), Paint()..color = behind);
    canvas.drawPath(
      ridgePath(prices, size, top: 6, base: _Mountain._rise, bottom: size.height + 0.5),
      Paint()..color = colour,
    );
  }

  @override
  bool shouldRepaint(_RidgePainter old) => old.prices != prices || old.colour != colour || old.behind != behind;
}
