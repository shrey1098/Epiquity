import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/api.dart';
import '../core/app_state.dart';
import '../core/format.dart';
import '../core/lessons.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../core/words.dart';
import '../widgets/common.dart';
import '../widgets/lesson_frame.dart';
import '../widgets/position_map.dart';
import '../widgets/price_chart.dart';
import '../widgets/ridge.dart';
import '../widgets/rolling_number.dart';
import '../widgets/sides.dart';
import 'hold_screen.dart';

/// [from] is the shape that was tapped, for the page to open out of.
void openStock(BuildContext context, Stock stock, {Rect? from}) {
  Widget page(BuildContext _) => StockScreen(stock);
  // iPhones keep their own transition, because it carries the swipe back
  Navigator.of(context).push(from == null || Theme.of(context).platform == TargetPlatform.iOS
      ? MaterialPageRoute<void>(builder: page)
      : RidgeRoute<void>(from: from, builder: page));
}

class StockScreen extends StatefulWidget {
  const StockScreen(this.stock, {super.key});
  final Stock stock;

  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  static const _ranges = [
    (30, ('1M', '1 महीना')),
    (182, ('6M', '6 महीने')),
    (365, ('1Y', '1 साल')),
    (1826, ('5Y', '5 साल')),
  ];

  late Price? _price = widget.stock.summary?.price;
  final _histories = <int, List<(DateTime, double)>>{};
  int _range = 365;
  int? _at;
  ApiException? _chartError;
  late Position? _position = widget.stock.summary?.position;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _loadPrice();
    _loadHistory(_range);
    _timer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (marketOpen(DateTime.now())) _loadPrice();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadPrice() async {
    try {
      final price = await context.appNow.api.price(widget.stock.symbol);
      if (mounted) setState(() => _price = price);
    } on ApiException {
      // Keep showing the last price. The chart below reports when nothing loads.
    }
  }

  Future<void> _loadHistory(int days) async {
    setState(() {
      _range = days;
      _chartError = null;
    });
    if (_histories.containsKey(days)) return;
    try {
      final history = await context.appNow.api.history(widget.stock.symbol, days);
      if (mounted) setState(() => _histories[days] = history);
    } on ApiException catch (e) {
      if (mounted) setState(() => _chartError = e);
    }
  }

  Future<void> _toggleWatch() async {
    try {
      await context.appNow.toggleWatch(widget.stock);
    } on ApiException catch (e) {
      if (mounted) showProblem(context, e);
    }
  }

  Future<Json> _loadDetails() async {
    final Json data = (await context.appNow.api.details(widget.stock.symbol))['Numbers'];
    if (mounted) {
      setState(() {
        _position = Position(data['position']);
        _price ??= Price(data['price']);
      });
    }
    return data;
  }

  @override
  Widget build(BuildContext context) {
    final watching = context.app.watching(widget.stock.symbol);
    final index = widget.stock.symbol.startsWith('^');
    final sky = skyFor(_position?.price.label, 0.4);
    return Scaffold(
      body: SkyStatus(
        sky: sky,
        child: ListView(physics: const ClampingScrollPhysics(), padding: const EdgeInsets.only(bottom: 60), children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            color: sky,
            child: SafeArea(
              bottom: false,
              child: PageColumn(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const SizedBox(height: 10),
                  Row(children: [
                    RoundButton(icon: Icons.arrow_back_rounded, label: context.t('Back', 'वापस'), on: sky, onTap: () => Navigator.of(context).pop()),
                    const Spacer(),
                    LanguageButton(on: sky),
                    if (!index) ...[
                      const SizedBox(width: 10),
                      RoundButton(
                        icon: watching ? Icons.bookmark_rounded : Icons.bookmark_add_outlined,
                        label: watching ? context.t('Remove from your stocks', 'अपने शेयरों से हटाएँ') : context.t('Add to your stocks', 'अपने शेयरों में जोड़ें'),
                        filled: watching,
                        on: sky,
                        onTap: _toggleWatch,
                      ),
                    ],
                  ]),
                  const SizedBox(height: 22),
                  _header(textOn(sky)),
                ]),
              ),
            ),
          ),
          _chart(sky),
          const SizedBox(height: 36),
          Loader<Json>(
            height: 420,
            load: _loadDetails,
            frame: (child) => PageColumn(child: child),
            builder: (context, data) => _Standing(widget.stock, data, _price),
          ),
          if (!index) ...[
            Padding(
              padding: const EdgeInsets.only(top: 44),
              child: PageColumn(
                child: Loader<Json?>(
                  height: 260,
                  load: () => context.appNow.api.accounts(widget.stock.symbol),
                  builder: (context, accounts) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (accounts != null) ...[_Money(accounts), const SizedBox(height: 44)],
                    if (_position case final position?) _Decide(widget.stock, position, _price!.value, accounts),
                  ]),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 44),
              child: PageColumn(
                child: Loader<List<Json>>(
                  height: 0,
                  load: () => context.appNow.api.news(widget.stock.symbol),
                  // 503 means news is switched off on this server
                  onError: (e) => e.status == 503 ? const SizedBox.shrink() : null,
                  builder: (context, news) => news.isEmpty ? const SizedBox.shrink() : _News(news),
                ),
              ),
            ),
          ],
        ]),
      ),
    );
  }

  /// The name, the verdict in one sentence, then the price.
  Widget _header(Color ink) {
    final history = _histories[_range];
    final point = _at != null && history != null ? history[_at!] : null;
    final price = _price;
    final position = _position;
    final verdict = verdicts[(position?.trend.label, position?.price.label)];
    final figure = Type.price.copyWith(fontSize: 44, color: ink);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(widget.stock.name, style: Type.heading.copyWith(color: ink)),
      const SizedBox(height: 6),
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 168),
        child: position == null
            ? null
            : Poster(
                verdict == null ? context.t('Too new to read.', 'पढ़ने के लिए बहुत नया।') : context.t(verdict.$1.$1, verdict.$1.$2),
                size: 58,
                colour: ink,
              ),
      ),
      const SizedBox(height: 18),
      MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Builder(
          builder: (context) => Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(
              child: SizedBox(
                height: 48 * MediaQuery.textScalerOf(context).scale(1),
                child: price == null && point == null
                    ? null
                    : RollingNumber(rupees(point?.$2 ?? price!.value), style: figure, instant: point != null),
              ),
            ),
            const SizedBox(width: 12),
            if (point != null)
              Text(day(point.$1, hindi: context.app.hindi), style: Type.figure.copyWith(color: ink))
            else if (price != null)
              Move('${signed(price.percent, '%')} ${context.t('today', 'आज')}', change: price.change, colour: ink),
          ]),
        ),
      ),
    ]);
  }

  Widget _chart(Color sky) {
    final c = context.c;
    final history = _histories[_range] ?? _histories.values.lastOrNull;
    final values = history?.map((p) => p.$2).toList() ?? widget.stock.summary?.spark;
    return Column(children: [
      if (_chartError != null)
        Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 12),
          child: PageColumn(child: Problem(error: _chartError!, onRetry: () => _loadHistory(_range))),
        )
      else
        PriceChart(
          values: _chartValues(values ?? const [0, 0]),
          sky: sky,
          height: 230,
          label: context.t('Price chart. Drag to read any day.', 'दाम का चार्ट। किसी भी दिन को देखने के लिए उँगली फिराएँ।'),
          onScrub: _histories.containsKey(_range) ? (i) => setState(() => _at = i) : null,
        ),
      PageColumn(
        child: Row(children: [
          for (final (days, name) in _ranges)
            Expanded(
              child: Semantics(
                selected: days == _range,
                child: Tappable(
                  onTap: () => _loadHistory(days),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    constraints: const BoxConstraints(minHeight: 44),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: days == _range ? c.raised : c.raised.withValues(alpha: 0),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ButtonText(context.t(name.$1, name.$2),
                        style: Type.strong.copyWith(fontSize: 15, color: days == _range ? c.text : c.muted)),
                  ),
                ),
              ),
            ),
        ]),
      ),
    ]);
  }

  // The chart morphs when its list changes, so hand it the same list until the data changes
  List<double>? _lastValues;
  List<double> _chartValues(List<double> values) {
    final last = _lastValues;
    if (last != null && last.length == values.length && last.first == values.first && last.last == values.last) return last;
    return _lastValues = values;
  }
}

/// What the verdict means, the map, and the indicators behind each reading.
class _Standing extends StatelessWidget {
  const _Standing(this.stock, this.data, this.price);

  final Stock stock;
  final Json data;
  final Price? price;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final position = Position(data['position']);
    final technicals = data['technical'] as Json;
    final verdict = verdicts[(position.trend.label, position.price.label)];
    final then = data['monthAgo'] == null ? null : MonthAgo(data['monthAgo']);
    final day = data['today'] as Json, year = data['year'] as Json;
    final current = price?.value ?? (data['price']['price'] as num).toDouble();

    return Column(children: [
      PageColumn(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (verdict != null) ...[
            Text(context.t(verdict.$2.$1, verdict.$2.$2), style: Type.title),
            const SizedBox(height: 24),
            PositionMap(position),
            const SizedBox(height: 12),
            Text(
              context.t('The line is its path over the last month. This describes what has happened, not what comes next.',
                  'यह लाइन पिछले महीने का रास्ता है। यह बताता है कि क्या हो चुका है, यह नहीं कि आगे क्या होगा।'),
              style: Type.small.copyWith(color: c.muted),
            ),
          ] else
            Text(
              context.t('This stock is too new to read. It needs about 14 months of prices.',
                  'यह शेयर अभी नया है। इसे पढ़ने के लिए लगभग 14 महीने के दाम चाहिए।'),
              style: Type.title,
            ),
        ]),
      ),
      const SizedBox(height: 44),
      _HoldBand(stock),
      const SizedBox(height: 44),
      PageColumn(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.t('No signal is enough by itself', 'कोई भी संकेत अकेले काफ़ी नहीं'), style: Type.title),
          const SizedBox(height: 6),
          Text(
            context.t('All of these come from past prices and trades. When many agree, that is still one kind of evidence.',
                'ये सब पुराने दामों और सौदों से बने हैं। कई संकेत एक ही बात कहें, तब भी यह एक ही तरह का सबूत है।'),
            style: Type.body.copyWith(fontSize: 18),
          ),
          if (then != null) ...[
            const SizedBox(height: 30),
            _Since(then, current),
          ],
          const SizedBox(height: 30),
          _Group(
            title: context.t('Trend, over months', 'रुझान, महीनों का'),
            reading: position.trend,
            before: then?.position.trend,
            parts: (
              context.t('up', 'ऊपर'),
              context.t('flat', 'स्थिर'),
              context.t('down', 'नीचे'),
            ),
            colours: (c.up, c.down),
            names: _trendNames,
            technicals: technicals,
            then: then,
            stock: stock,
          ),
          const SizedBox(height: 34),
          _Group(
            title: context.t('Price, over days', 'दाम, कुछ दिनों का'),
            reading: position.price,
            before: then?.position.price,
            parts: (
              context.t('high', 'ज़्यादा'),
              context.t('middle', 'बीच में'),
              context.t('low', 'कम'),
            ),
            colours: (c.hot, c.cold),
            names: _priceNames,
            technicals: technicals,
            then: then,
            stock: stock,
          ),
          const SizedBox(height: 40),
          _RangeLine(context.t('Today', 'आज'), day['low'], day['high'], current),
          const SizedBox(height: 18),
          _RangeLine(context.t('One year', 'एक साल'), year['low'], year['high'], current),
          if (technicals['Average True Range']?['value'] != null) ...[
            const SizedBox(height: 18),
            Text(
              context.t(technicals['Average True Range']['reason']['en'], technicals['Average True Range']['reason']['hi']),
              style: Type.body.copyWith(color: c.muted),
            ),
          ],
        ]),
      ),
    ]);
  }
}

/// What the price did after the older readings below. They come first in time, so they can be
/// checked. Today's cannot.
class _Since extends StatelessWidget {
  const _Since(this.then, this.price);

  final MonthAgo then;
  final double price;

  @override
  Widget build(BuildContext context) {
    final change = (price / then.price - 1) * 100;
    final size = '${change.abs().toStringAsFixed(1)}%';
    final date = day(then.date, hindi: context.app.hindi);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(
        size == '0.0%'
            ? context.t('The price is where it was 30 days ago.', 'दाम वहीं है जहाँ 30 दिन पहले था।')
            : change > 0
                ? context.t('The price rose $size in 30 days.', '30 दिनों में दाम $size चढ़ा।')
                : context.t('The price fell $size in 30 days.', '30 दिनों में दाम $size गिरा।'),
        style: Type.title,
      ),
      const SizedBox(height: 6),
      Text(
        context.t('It was ₹${rupees(then.price)} on $date. See what the signals said that day, next to today. One share in one month proves nothing either way.',
            '$date को यह ₹${rupees(then.price)} था। देखें कि संकेतों ने उस दिन क्या कहा था, और आज क्या कहते हैं। एक शेयर का एक महीना कुछ साबित नहीं करता।'),
        style: Type.body.copyWith(fontSize: 18),
      ),
    ]);
  }
}

/// The signals next to everything they cannot see.
class _Decide extends StatelessWidget {
  const _Decide(this.stock, this.position, this.price, this.accounts);

  final Stock stock;
  final Position position;
  final double price;
  final Json? accounts;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(context.t('Before you decide', 'फ़ैसला करने से पहले'), style: Type.title),
        const SizedBox(height: 6),
        Text(
          context.t('Look from all three sides. If two of them disagree, find out why.', 'तीनों तरफ़ से देखें। अगर दो अलग बात कहें, तो पता करें क्यों।'),
          style: Type.body.copyWith(fontSize: 18),
        ),
        const SizedBox(height: 20),
        Sides(position: position, price: price, accounts: accounts),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: PrimaryButton(
            context.t('Why one signal isn’t enough', 'एक संकेत काफ़ी क्यों नहीं'),
            quiet: true,
            onTap: () => openLesson(context, lessons.firstWhere((l) => l.id == 'together'), stock),
          ),
        ),
      ]);
}

/// An invitation to feel five years of this stock with a thumb. Marigold is the colour of
/// your own money everywhere in the app.
class _HoldBand extends StatefulWidget {
  const _HoldBand(this.stock);
  final Stock stock;

  @override
  State<_HoldBand> createState() => _HoldBandState();
}

class _HoldBandState extends State<_HoldBand> {
  bool _touched = false;

  @override
  Widget build(BuildContext context) => Tappable(
        onTouch: (on) => setState(() => _touched = on),
        onTap: () => openHold(context, widget.stock),
        child: ColoredBox(
          color: _touched ? Color.lerp(context.c.accent, Colors.white, 0.22)! : context.c.accent,
          child: PageColumn(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 30),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Poster(context.t('Could you have held it?', 'क्या आप इसे थामे रख पाते?'), size: 58, colour: Palette.ink),
                const SizedBox(height: 10),
                Text(
                  context.t('Five years of ${widget.stock.ticker}, with ₹10,000 under your thumb.', '${widget.stock.ticker} के पाँच साल, आपके अँगूठे के नीचे ₹10,000।'),
                  style: Type.body.copyWith(color: Palette.ink, fontSize: 18),
                ),
              ]),
            ),
          ),
        ),
      );
}

// In the order they are listed. The groups match TREND and PRICE in the stock API.
const _trendNames = [
  'MACD', 'Chaikin Money Flow', 'Rate Of Change', 'True Strength Index', 'Awesome Oscillator',
  'KST Oscillator', 'Accumulation Distribution', 'Force Index', 'Ease Of Movement',
];
const _priceNames = [
  'Relative Strength Index', 'Stochastic Oscillator', 'Donchian Channel', 'Williams R%',
  'Commodity Channel Index', 'Ultimate Oscillator',
];

/// How a set of indicators voted. The indicators themselves are one tap away.
class _Group extends StatefulWidget {
  const _Group({
    required this.title,
    required this.reading,
    required this.before,
    required this.parts,
    required this.colours,
    required this.names,
    required this.technicals,
    required this.then,
    required this.stock,
  });

  final String title;
  final Reading reading;

  /// The same indicators 30 days ago.
  final Reading? before;

  /// Words for up or high, for neither, and for down or low.
  final (String, String, String) parts;
  final (Color, Color) colours;
  final List<String> names;
  final Json technicals;
  final MonthAgo? then;
  final Stock stock;

  @override
  State<_Group> createState() => _GroupState();
}

class _GroupState extends State<_Group> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final _Group(:reading, :before, :technicals) = widget;
    final names = [for (final name in widget.names) if (technicals[name] != null) name];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(widget.title, style: Type.title),
      if (reading.total > 0) _votes(reading, before == null ? null : context.t('Today', 'आज')),
      if (before != null && before.total > 0) _votes(before, context.t('30 days ago', '30 दिन पहले')),
      if (_open) const SizedBox(height: 10),
      AnimatedSize(
        duration: Duration(milliseconds: context.moves ? 320 : 1),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: Column(children: [
          if (_open)
            for (final name in names) _IndicatorRow(name, technicals[name], widget.then?.technicals[name], widget.stock),
          const SizedBox(height: 14, width: double.infinity),
        ]),
      ),
      if (names.isNotEmpty)
        SizedBox(
          width: double.infinity,
          child: Semantics(
            expanded: _open,
            child: PrimaryButton(
              _open ? context.t('Hide the indicators', 'संकेतक छिपाएँ') : context.t('See all ${names.length} indicators', 'सभी ${names.length} संकेतक देखें'),
              quiet: true,
              onTap: () => setState(() => _open = !_open),
            ),
          ),
        ),
    ]);
  }

  /// One bar of votes, and what its colours mean.
  Widget _votes(Reading reading, String? when) {
    final _Group(:parts, :colours) = widget;
    final votes = [
      (reading.up, parts.$1, colours.$1),
      (reading.total - reading.up - reading.down, parts.$2, context.c.line),
      (reading.down, parts.$3, colours.$2),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(height: when == null ? 12 : 14),
      if (when != null) ...[Text(when, style: Type.strong), const SizedBox(height: 4)],
      Row(children: [
        for (final (i, (count, _, colour)) in votes.where((v) => v.$1 > 0).indexed) ...[
          if (i > 0) const SizedBox(width: 3),
          Expanded(
            flex: count,
            child: Container(height: 22, decoration: BoxDecoration(color: colour, borderRadius: BorderRadius.circular(6))),
          ),
        ],
      ]),
      const SizedBox(height: 8),
      Wrap(spacing: 16, runSpacing: 2, children: [
        for (final (count, words, colour) in votes)
          if (count > 0)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 9, height: 9, decoration: BoxDecoration(color: colour, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text('$count $words', style: Type.small),
            ]),
      ]),
    ]);
  }
}

class _IndicatorRow extends StatefulWidget {
  const _IndicatorRow(this.name, this.indicator, this.before, this.stock);

  final String name;
  final Json indicator;

  /// The same indicator 30 days ago.
  final Json? before;
  final Stock stock;

  @override
  State<_IndicatorRow> createState() => _IndicatorRowState();
}

class _IndicatorRowState extends State<_IndicatorRow> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final status = widget.indicator['status'] as String;
    final before = widget.before;
    final was = before == null ? null : statusWords[before['status']]!;
    final lesson = lessonFor(widget.name);
    final icon = const {'Up', 'High', 'Very high'}.contains(status)
        ? Icons.north_east_rounded
        : const {'Down', 'Low', 'Very low'}.contains(status)
            ? Icons.south_east_rounded
            : Icons.remove_rounded;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Semantics(
        expanded: _open,
        child: Tappable(
          onTap: () => setState(() => _open = !_open),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 54),
            child: Row(children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(widget.name, style: Type.body),
                    if (was != null)
                      Text(context.t('30 days ago: ${was.$1}', '30 दिन पहले: ${was.$2}'), style: Type.small.copyWith(color: c.muted)),
                  ]),
                ),
              ),
              const SizedBox(width: 10),
              Icon(icon, size: 18, color: c.muted),
              const SizedBox(width: 5),
              Text(context.t(statusWords[status]!.$1, statusWords[status]!.$2), style: Type.strong),
              AnimatedRotation(
                turns: _open ? 0.5 : 0,
                duration: const Duration(milliseconds: 220),
                child: Icon(Icons.expand_more_rounded, color: c.muted),
              ),
            ]),
          ),
        ),
      ),
      AnimatedSize(
        duration: Duration(milliseconds: context.moves ? 260 : 1),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: !_open
            ? const SizedBox(width: double.infinity)
            : Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (before != null) Text(context.t('Today', 'आज'), style: Type.strong),
                  _reason(widget.indicator),
                  if (before != null && before['value'] != null) ...[
                    const SizedBox(height: 10),
                    Text(context.t('30 days ago', '30 दिन पहले'), style: Type.strong),
                    _reason(before),
                  ],
                  if (lesson != null) ...[
                    const SizedBox(height: 12),
                    PrimaryButton(
                      context.t('Learn ${lesson.name} on ${widget.stock.ticker}', '${widget.stock.ticker} पर ${lesson.name} सीखें'),
                      onTap: () => openLesson(context, lesson, widget.stock),
                    ),
                  ],
                ]),
              ),
      ),
      Container(height: 1, color: c.line.withValues(alpha: 0.6)),
    ]);
  }

  Widget _reason(Json indicator) {
    final value = indicator['value'] as num?;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(context.t(indicator['reason']['en'], indicator['reason']['hi']), style: Type.body),
      if (value != null)
        Text(context.t('Reading: ${_short(value)}', 'मान: ${_short(value)}'), style: Type.body.copyWith(color: context.c.muted)),
    ]);
  }

  String _short(num v) => (v.abs() >= 1000 ? rupees(v).split('.').first : v.toStringAsFixed(v.abs() < 1 ? 2 : 1)).replaceFirst('-', '−');
}

/// Low to high, with a marker at the current price.
class _RangeLine extends StatelessWidget {
  const _RangeLine(this.title, this.low, this.high, this.current);

  final String title;
  final num low, high, current;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final at = high == low ? 0.5 : ((current - low) / (high - low)).clamp(0.0, 1.0);
    return Semantics(
      label: '$title: ${rupees(low)} – ${rupees(high)}',
      excludeSemantics: true,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(rupees(low), style: Type.figure)),
          Text(title, style: Type.small.copyWith(color: c.muted)),
          Expanded(child: Text(rupees(high), style: Type.figure, textAlign: TextAlign.end)),
        ]),
        const SizedBox(height: 6),
        SizedBox(
          height: 18,
          child: Stack(alignment: Alignment.center, children: [
            Container(height: 5, decoration: BoxDecoration(color: c.raised, borderRadius: BorderRadius.circular(3))),
            Align(
              alignment: Alignment(at * 2 - 1, 0),
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle, border: Border.all(color: c.ground, width: 3)),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// What the company earns and keeps.
class _Money extends StatelessWidget {
  const _Money(this.data);
  final Json data;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final hindi = context.app.hindi;
    final currency = data['currency'] as String;
    final years = List<Json>.from(data['years']);
    final top = years.fold(0.0, (m, y) => math.max(m, math.max(y['revenue'] as num, (y['profit'] as num).abs()).toDouble()));
    final last = years.lastOrNull;
    final kept = last == null || last['revenue'] == 0 ? null : (last['profit'] / last['revenue'] * 100) as double;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(
        kept == null
            ? context.t('The company’s accounts', 'कंपनी का हिसाब')
            : kept >= 0
                ? context.t('Of every 100 it earns, it keeps ${kept.toStringAsFixed(kept < 10 ? 1 : 0)}.',
                    'हर 100 की कमाई में से ${kept.toStringAsFixed(kept < 10 ? 1 : 0)} बचाती है।')
                : context.t('It spends more than it earns.', 'यह कमाई से ज़्यादा ख़र्च करती है।'),
        style: Type.title,
      ),
      if (last != null) ...[
        const SizedBox(height: 18),
        for (final y in years)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 46, child: Text('${y['year']}', style: Type.figure.copyWith(color: c.muted))),
              Expanded(
                child: Column(children: [
                  _bar(context, y['revenue'], top, c.text, amount(y['revenue'], currency, hindi: hindi)),
                  const SizedBox(height: 3),
                  _bar(context, y['profit'], top, c.accent, amount(y['profit'], currency, hindi: hindi)),
                ]),
              ),
            ]),
          ),
        Row(children: [
          for (final (colour, words) in [(c.text, context.t('Earned', 'कमाई')), (c.accent, context.t('Kept as profit', 'मुनाफ़ा'))]) ...[
            Container(width: 12, height: 12, decoration: BoxDecoration(color: colour, borderRadius: BorderRadius.circular(4))),
            const SizedBox(width: 6),
            Text(words, style: Type.small),
            const SizedBox(width: 18),
          ],
        ]),
      ],
      const SizedBox(height: 18),
      PrimaryButton(context.t('See the full accounts', 'पूरा हिसाब देखें'), quiet: true, onTap: () => _showAll(context)),
    ]);
  }

  Widget _bar(BuildContext context, num value, double top, Color colour, String label) => LayoutBuilder(
        builder: (context, box) {
          final room = box.maxWidth - 118;
          return Row(children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: context.moves ? 0 : null, end: math.max(3, value.abs() / top * room)),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutCubic,
              builder: (context, width, _) => Container(
                width: width,
                height: 14,
                decoration: BoxDecoration(
                  color: value < 0 ? null : colour,
                  border: value < 0 ? Border.all(color: colour, width: 2) : null,
                  borderRadius: const BorderRadius.horizontal(right: Radius.circular(4)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(label, style: Type.small)),
          ]);
        },
      );

  void _showAll(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (context) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.85,
          builder: (context, scroll) => ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(gutter, 26, gutter, 40),
            children: [
              for (final (title, key) in [
                (context.t('Income', 'आय'), 'incomeStatement'),
                (context.t('What it owns and owes', 'संपत्ति और देनदारी'), 'balanceSheet'),
                (context.t('Cash in and out', 'नकद का आना-जाना'), 'cashFlow'),
              ]) ...[
                Text(title, style: Type.title),
                const SizedBox(height: 8),
                for (final e in (data[key] as Json).entries)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(child: Text(e.key, style: Type.body.copyWith(color: context.c.muted))),
                      const SizedBox(width: 14),
                      Text('${e.value}', style: Type.figure),
                    ]),
                  ),
                const SizedBox(height: 30),
              ],
            ],
          ),
        ),
      );
}

class _News extends StatelessWidget {
  const _News(this.news);
  final List<Json> news;

  static const _moods = {
    'POSITIVE': ('Good news', 'अच्छी ख़बर'),
    'NEGATIVE': ('Bad news', 'बुरी ख़बर'),
    'MIXED': ('Mixed', 'मिली-जुली'),
    'NEUTRAL': ('Neutral', 'सामान्य'),
  };

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(context.t('In the news', 'ख़बरों में'), style: Type.title),
        const SizedBox(height: 6),
        for (final article in news)
          Tappable(
            onTap: () => launchUrl(Uri.parse(article['url']), mode: LaunchMode.externalApplication),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${article['title']}', style: Type.strong),
                    if (_moods[article['sentiment']] case final mood?)
                      Text(context.t(mood.$1, mood.$2), style: Type.small.copyWith(color: context.c.muted)),
                  ]),
                ),
                if (article['urlToImage'] case final String image) ...[
                  const SizedBox(width: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.network(image, width: 84, height: 64, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox.shrink()),
                  ),
                ],
              ]),
            ),
          ),
      ]);
}
