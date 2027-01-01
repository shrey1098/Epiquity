import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/api.dart';
import '../core/app_state.dart';
import '../core/costs.dart';
import '../core/format.dart';
import '../core/lessons.dart';
import '../core/models.dart';
import '../core/ride.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import '../widgets/guess.dart';
import '../widgets/lesson_frame.dart';
import '../widgets/sides.dart';
import 'hold_screen.dart';

/// A lesson in three steps: feel the idea, commit to a guess about something real, then
/// one question on a new case.
class BasicScreen extends StatefulWidget {
  const BasicScreen({super.key, required this.lesson, required this.stock});

  final BasicLesson lesson;
  final Stock stock;

  @override
  State<BasicScreen> createState() => _BasicScreenState();
}

class _BasicScreenState extends State<BasicScreen> {
  int _step = 0;
  final _answered = <int>{};

  void _done() => setState(() => _answered.add(_step));

  void _next() {
    HapticFeedback.lightImpact();
    _step < 2 ? setState(() => _step++) : finishLesson(context, widget.lesson, widget.stock);
  }

  @override
  Widget build(BuildContext context) => LessonFrame(
        steps: 3,
        step: _step,
        onBack: (step) => setState(() => _step = step),
        button: switch (_step) {
          0 => context.t('Try it for real', 'असल में आज़माएँ'),
          1 => context.t('Check yourself', 'ख़ुद को परखें'),
          _ => lastWords(context, widget.lesson),
        },
        waiting: _step > 0 && !_answered.contains(_step),
        onNext: _next,
        child: switch (_step) {
          0 => LessonIdea(widget.lesson),
          1 => switch (widget.lesson.id) {
              'own' => _Own(widget.stock, onDone: _done),
              'why' => _Why(onDone: _done),
              'basket' => _Fifty(onDone: _done),
              'dear' => _Dear(widget.stock, onDone: _done),
              'together' => _Another(widget.stock, onDone: _done),
              _ => _Wait(onDone: _done),
            },
          _ => _Keep(widget.lesson, onDone: _done),
        },
      );
}

/// The answer to a guess: one large line, then the reason.
class _Answer extends StatelessWidget {
  const _Answer({required this.title, required this.body, this.more});

  final String title, body;
  final Widget? more;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: Type.display),
          const SizedBox(height: 8),
          Text(body, style: Type.body.copyWith(fontSize: 18)),
          ?more,
        ]),
      );
}

class _Note extends StatelessWidget {
  const _Note(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: Type.small.copyWith(color: context.c.muted));
}

/// A bar with its name and amount above it.
class _Bar extends StatelessWidget {
  const _Bar(this.name, this.value, this.part, {this.strong = false});

  final String name, value;
  final double part;
  final bool strong;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: Text(name, style: Type.body)),
            const SizedBox(width: 12),
            Text(value, style: Type.figure),
          ]),
          const SizedBox(height: 4),
          LayoutBuilder(
            builder: (context, box) => TweenAnimationBuilder<double>(
              tween: Tween(begin: context.moves ? 0 : part, end: part),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (context, t, _) => Container(
                // A sliver stays visible, however small the part
                width: math.max(4, box.maxWidth * t),
                height: 22,
                decoration: BoxDecoration(
                  color: strong ? context.c.accent : context.c.line,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ),
        ]),
      );
}

// What you own

/// The price of one share next to what the company earned for it.
class _Own extends StatefulWidget {
  const _Own(this.stock, {required this.onDone});

  final Stock stock;
  final VoidCallback onDone;

  @override
  State<_Own> createState() => _OwnState();
}

class _OwnState extends State<_Own> {
  static const _spare = Stock('TCS.NS', 'Tata Consultancy Services');
  double _guess = 0.5;
  bool _locked = false;

  Future<PerShare> _load() async {
    final api = context.appNow.api;
    final share = await api.perShare(widget.stock) ?? await api.perShare(_spare);
    return share ?? (throw const ApiException(404, null));
  }

  @override
  Widget build(BuildContext context) => Loader<PerShare>(
        height: 420,
        load: _load,
        builder: (context, share) {
          final name = share.stock.ticker, price = share.price;
          final guess = price * _guess;
          final year = monthOf(share.yearEnd, hindi: context.app.hindi);
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (share.stock.symbol != widget.stock.symbol) ...[
              Text(
                context.t('There are no yearly accounts for ${widget.stock.ticker}, so here is $name.',
                    '${widget.stock.ticker} का सालाना हिसाब उपलब्ध नहीं है, इसलिए यहाँ $name है।'),
                style: Type.body.copyWith(color: context.c.muted),
              ),
              const SizedBox(height: 12),
            ],
            if (!_locked) ...[
              Text(context.t('One share of $name costs ₹${rupees(price)}. How much profit did the company make for it last year?',
                  '$name का एक शेयर ₹${rupees(price)} का है। पिछले साल इस एक शेयर पर कितना मुनाफ़ा हुआ?'), style: Type.title),
              const SizedBox(height: 26),
              Text('₹${whole(guess)}', style: Type.price),
              const SizedBox(height: 6),
              SliderTheme(
                data: SliderThemeData(
                  trackHeight: 10,
                  activeTrackColor: context.c.accent,
                  inactiveTrackColor: context.c.raised,
                  thumbColor: context.c.accent,
                  overlayColor: context.c.accent.withValues(alpha: 0.2),
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 15),
                  // Lines the track up with the text
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: Slider(
                  value: _guess,
                  semanticFormatterCallback: (value) => '₹${whole(price * value)}',
                  onChanged: (value) => setState(() => _guess = value),
                ),
              ),
              const SizedBox(height: 14),
              PrimaryButton(context.t('That’s my guess', 'यह मेरा अंदाज़ा है'), onTap: () {
                HapticFeedback.mediumImpact();
                setState(() => _locked = true);
                widget.onDone();
              }),
            ] else
              _Answer(
                title: share.profit < 0
                    ? context.t('The company lost ₹${rupees(-share.profit)}.', 'कंपनी को ₹${rupees(-share.profit)} का घाटा हुआ।')
                    : context.t('The company made ₹${rupees(share.profit)}.', 'कंपनी ने ₹${rupees(share.profit)} कमाए।'),
                body: share.profit < 0
                    ? context.t('You said ₹${whole(guess)}. People still pay ₹${rupees(price)}, because they expect profits later.',
                        'आपने ₹${whole(guess)} कहा था। लोग फिर भी ₹${rupees(price)} देते हैं, क्योंकि उन्हें आगे मुनाफ़े की उम्मीद है।')
                    : share.profit < price
                        ? context.t('You said ₹${whole(guess)}. The rest of the price is a bet on the years to come.',
                            'आपने ₹${whole(guess)} कहा था। बाक़ी दाम आने वाले सालों पर दाँव है।')
                        : context.t('You said ₹${whole(guess)}. Earning more than the price is rare. It often means one unusual year.',
                            'आपने ₹${whole(guess)} कहा था। दाम से ज़्यादा मुनाफ़ा कम ही होता है। अक्सर इसका मतलब है एक असामान्य साल।'),
                more: Padding(
                  padding: const EdgeInsets.only(top: 26),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    _Bar(context.t('What you pay', 'आप देते हैं'), '₹${rupees(price)}', price / math.max(price, share.profit)),
                    if (share.profit > 0)
                      _Bar(context.t('What the company made', 'कंपनी ने कमाया'), '₹${rupees(share.profit)}', share.profit / math.max(price, share.profit), strong: true),
                    if (share.dividend case final paid? when paid > 0)
                      _Bar(context.t('What it paid out to owners', 'मालिकों को बाँटा'), '₹${rupees(paid)}', math.min(1, paid / math.max(price, share.profit)), strong: true),
                    const SizedBox(height: 4),
                    if (share.shares case final all? when all >= 1e7)
                      Text(
                        context.t('You would own 1 of about ${whole(all / 1e7)} crore shares.', 'आप लगभग ${whole(all / 1e7)} करोड़ शेयरों में से 1 के मालिक होंगे।'),
                        style: Type.body,
                      ),
                    const SizedBox(height: 10),
                    _Note(context.t('Profit for the year to $year.', '$year तक के साल का मुनाफ़ा।')),
                  ]),
                ),
              ),
          ]);
        },
      );
}

// Why prices move

typedef _News = ({DateTime date, Words headline, Words reason});

/// Four real days. The size of each move comes from the saved prices.
final List<_News> _news = [
  (
    date: DateTime(2019, 9, 20),
    headline: ('The government cuts the tax that companies pay.', 'सरकार ने कंपनियों पर लगने वाला टैक्स घटाया।'),
    reason: (
      'Companies would keep more of their profit, and almost nobody saw it coming.',
      'कंपनियों के पास ज़्यादा मुनाफ़ा बचता, और लगभग किसी को इसकी उम्मीद नहीं थी।'
    ),
  ),
  (
    date: DateTime(2020, 3, 23),
    headline: ('Covid is spreading. Trains stop and states shut down.', 'कोविड फैल रहा है। ट्रेनें रुकीं, राज्य बंद हुए।'),
    reason: (
      'Nobody knew how long shops and factories would stay shut. It was the worst day in these seven years.',
      'किसी को नहीं पता था कि दुकानें और फ़ैक्टरियाँ कब तक बंद रहेंगी। इन सात सालों का यह सबसे बुरा दिन था।'
    ),
  ),
  (
    date: DateTime(2020, 3, 25),
    headline: ('The first day of lockdown. The whole country stays home.', 'लॉकडाउन का पहला दिन। पूरा देश घर में है।'),
    reason: (
      'The fear was already in the price. That same day the US agreed on a huge rescue plan, and markets rose around the world.',
      'डर पहले से दाम में शामिल था। उसी दिन अमेरिका ने एक बहुत बड़ी राहत योजना पर सहमति बनाई, और दुनिया भर के बाज़ार चढ़े।'
    ),
  ),
  (
    date: DateTime(2024, 6, 4),
    headline: ('Votes are counted. The ruling alliance wins again.', 'वोट गिने गए। सत्ता वाला गठबंधन फिर जीता।'),
    reason: (
      'It won fewer seats than the exit polls had promised. The market had jumped the day before, expecting more.',
      'उसे एग्ज़िट पोल के अनुमान से कम सीटें मिलीं। बाज़ार एक दिन पहले ही ज़्यादा की उम्मीद में उछल चुका था।'
    ),
  ),
];

class _Why extends StatefulWidget {
  const _Why({required this.onDone});
  final VoidCallback onDone;

  @override
  State<_Why> createState() => _WhyState();
}

class _WhyState extends State<_Why> {
  int _round = 0, _right = 0;
  bool? _saidUp;

  void _answer(bool up, double move) {
    final right = up == move > 0;
    right ? HapticFeedback.heavyImpact() : HapticFeedback.vibrate();
    setState(() {
      _saidUp = up;
      if (right) _right++;
    });
    if (_round == _news.length - 1) widget.onDone();
  }

  @override
  Widget build(BuildContext context) => Loader<List<Day>>(
        height: 420,
        load: niftyDays,
        builder: (context, days) {
          final c = context.c;
          final spots = [for (final n in _news) days.indexWhere((d) => d.$1 == n.date)];
          double move(int i) => (days[spots[i]].$2 / days[spots[i] - 1].$2 - 1) * 100;
          final news = _news[_round], last = _round == _news.length - 1;
          final change = move(_round);
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              context.t('${day(news.date, hindi: false)}. Day ${_round + 1} of ${_news.length}', '${day(news.date, hindi: true)}। दिन ${_round + 1} / ${_news.length}'),
              style: Type.body.copyWith(color: c.muted),
            ),
            const SizedBox(height: 6),
            Text(context.t(news.headline.$1, news.headline.$2), style: Type.display),
            const SizedBox(height: 22),
            if (_saidUp == null) ...[
              Text(context.t('Where did the NIFTY 50 end that day?', 'उस दिन NIFTY 50 कहाँ बंद हुआ?'), style: Type.heading),
              const SizedBox(height: 14),
              HigherLower(chosen: null, onChoose: (up) => _answer(up, change)),
            ] else ...[
              Semantics(
                liveRegion: true,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Move('${change < 0 ? '−' : '+'}${change.abs().toStringAsFixed(1)}%', change: change, style: Type.price),
                  const SizedBox(height: 8),
                  Text(
                    _saidUp == change > 0 ? context.t('You were right.', 'आप सही थे।') : context.t('Not this time.', 'इस बार नहीं।'),
                    style: Type.heading,
                  ),
                  const SizedBox(height: 4),
                  Text(context.t(news.reason.$1, news.reason.$2), style: Type.body.copyWith(fontSize: 18)),
                ]),
              ),
              const SizedBox(height: 22),
              if (!last)
                PrimaryButton(context.t('Next day', 'अगला दिन'), onTap: () => setState(() {
                      _round++;
                      _saidUp = null;
                    }))
              else ...[
                Semantics(
                  image: true,
                  label: context.t('The NIFTY 50 since 2019, with the four days marked', '2019 से NIFTY 50, चारों दिन अंकित'),
                  child: CustomPaint(size: const Size(double.infinity, 150), painter: _Moments(days, spots, c)),
                ),
                const SizedBox(height: 14),
                Text(
                  context.t('You got $_right of ${_news.length}. Good or bad news alone won’t tell you. What people expected matters more.',
                      'आपके ${_news.length} में से $_right सही रहे। सिर्फ़ अच्छी-बुरी ख़बर से पता नहीं चलता। लोगों को क्या उम्मीद थी, यह ज़्यादा मायने रखता है।'),
                  style: Type.body,
                ),
              ],
            ],
          ]);
        },
      );
}

/// The whole line, with the four days on it.
class _Moments extends CustomPainter {
  _Moments(this.days, this.spots, this.c);

  final List<Day> days;
  final List<int> spots;
  final Palette c;

  @override
  void paint(Canvas canvas, Size size) {
    final prices = [for (final d in days) d.$2];
    final low = prices.reduce(math.min), high = prices.reduce(math.max);
    Offset at(int i) => Offset(8 + i / (days.length - 1) * (size.width - 16), size.height - 12 - (prices[i] - low) / (high - low) * (size.height - 24));
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < days.length; i += 2) {
      path.lineTo(at(i).dx, at(i).dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round
        ..color = c.muted,
    );
    // Two of the days are close together, so no ring may cover a dot
    for (final (radius, colour) in [(9.0, c.ground), (6.0, c.accent)]) {
      for (final i in spots) {
        canvas.drawCircle(at(i), radius, Paint()..color = colour);
      }
    }
  }

  @override
  bool shouldRepaint(_Moments old) => old.c != c;
}

// One or fifty

/// Month-end values of ₹10,000 put into each company of the NIFTY 50 on 31 December 2021.
class _Companies {
  _Companies(Json j)
      : nifty = List<num>.from(j['nifty']),
        all = [for (final e in (j['companies'] as Json).entries) (e.key, List<num>.from(e.value))]
          ..sort((a, b) => a.$2.last.compareTo(b.$2.last));

  /// Lowest end value first.
  final List<(String, List<num>)> all;
  final List<num> nifty;

  static Future<_Companies> load() async => _Companies(jsonDecode(await rootBundle.loadString('assets/fifty.json')));
}

class _Fifty extends StatefulWidget {
  const _Fifty({required this.onDone});
  final VoidCallback onDone;

  @override
  State<_Fifty> createState() => _FiftyState();
}

class _FiftyState extends State<_Fifty> with SingleTickerProviderStateMixin {
  late final _years = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200));

  /// Which company hides behind which door.
  late List<int> _doors;
  int? _door;

  @override
  void initState() {
    super.initState();
    _shuffle();
  }

  void _shuffle() => _doors = [for (var i = 0; i < 48; i++) i]..shuffle();

  @override
  void dispose() {
    _years.dispose();
    super.dispose();
  }

  Future<void> _open(int door) async {
    HapticFeedback.mediumImpact();
    setState(() => _door = door);
    context.moves ? await _years.forward(from: 0) : _years.value = 1;
    if (!mounted) return;
    HapticFeedback.heavyImpact();
    widget.onDone();
  }

  void _again() => setState(() {
        _shuffle();
        _door = null;
        _years.value = 0;
      });

  @override
  Widget build(BuildContext context) => Loader<_Companies>(
        height: 420,
        load: _Companies.load,
        builder: (context, data) => _door == null ? _choose(context) : _race(context, data),
      );

  Widget _choose(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(context.t('It’s the last day of 2021. Pick one big Indian company for ₹10,000.', '2021 का आख़िरी दिन है। ₹10,000 के लिए एक बड़ी भारतीय कंपनी चुनें।'), style: Type.title),
        const SizedBox(height: 8),
        Text(context.t('All of these were in the NIFTY 50 that day. The names are hidden.', 'उस दिन ये सब NIFTY 50 में थीं। नाम छिपे हुए हैं।'), style: Type.body.copyWith(color: context.c.muted)),
        const SizedBox(height: 20),
        GridView.count(
          crossAxisCount: 6,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (var i = 0; i < _doors.length; i++)
              Tappable(
                label: context.t('Company ${i + 1}', 'कंपनी ${i + 1}'),
                onTap: () => _open(i),
                child: DecoratedBox(
                  decoration: BoxDecoration(color: context.c.surface, borderRadius: BorderRadius.circular(14)),
                  child: Center(child: MediaQuery.withNoTextScaling(child: ButtonText('${i + 1}', style: Type.heading))),
                ),
              ),
          ],
        ),
      ]);

  Widget _race(BuildContext context, _Companies data) {
    final yours = _doors[_door!];
    final (name, values) = data.all[yours];
    final end = values.last, index = data.nifty.last;
    final best = data.all.last, worst = data.all.first;
    final lost = data.all.where((e) => e.$2.last < 10000).length, ahead = data.all.where((e) => e.$2.last > index).length;
    return AnimatedBuilder(
      animation: _years,
      builder: (context, _) {
        final month = _years.value * (values.length - 1), done = _years.isCompleted;
        num now(List<num> line) => line[month.floor()] + (line[month.ceil()] - line[month.floor()]) * (month - month.floor());
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            done
                ? context.t('You picked $name.', 'आपने $name चुना।')
                : monthOf(DateTime(2021, 12 + month.round()), hindi: context.app.hindi),
            style: Type.title,
          ),
          Text('₹${whole(now(values))}', style: Type.price),
          const SizedBox(height: 14),
          Semantics(
            image: true,
            label: context.t('What ₹10,000 became in each company. The dashed line is the NIFTY 50.', 'हर कंपनी में ₹10,000 का क्या हुआ। टूटी रेखा NIFTY 50 है।'),
            child: CustomPaint(
              size: const Size(double.infinity, 250),
              painter: _Bars([for (final e in data.all) now(e.$2).toDouble()], now(data.nifty).toDouble(), yours, best.$2.last.toDouble(), context.c),
            ),
          ),
          const SizedBox(height: 18),
          if (done)
            _Answer(
              title: context.t('The fifty together: ₹${whole(index)}.', 'पचासों एक साथ: ₹${whole(index)}।'),
              body: end > index
                  ? context.t('You did better than the index. You also could have picked ${worst.$1}, and had ₹${whole(worst.$2.last)}.',
                      'आप इंडेक्स से आगे रहे। पर आप ${worst.$1} भी चुन सकते थे, और आपके पास ₹${whole(worst.$2.last)} होते।')
                  : context.t('The index did better than your pick. The best one, ${best.$1}, reached ₹${whole(best.$2.last)}.',
                      'इंडेक्स आपकी कंपनी से आगे रहा। सबसे अच्छी, ${best.$1}, ₹${whole(best.$2.last)} तक पहुँची।'),
              more: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    context.t('Of ${data.all.length} companies, $ahead beat the index and $lost lost money. In 2021 nobody could tell you which.',
                        '${data.all.length} कंपनियों में से $ahead इंडेक्स से आगे रहीं और $lost में घाटा हुआ। 2021 में कोई नहीं बता सकता था कि कौन-सी।'),
                    style: Type.body,
                  ),
                  const SizedBox(height: 18),
                  PrimaryButton(context.t('Pick another', 'दूसरी चुनें'), quiet: true, onTap: _again),
                  const SizedBox(height: 18),
                  _Note(context.t(
                      'Price only, without dividends, to 30 December 2026. HDFC and Tata Motors are left out, because one merged and the other split in two. These were already India’s giants. Smaller companies swing more.',
                      'सिर्फ़ दाम, लाभांश के बिना, 30 दिसंबर 2026 तक। HDFC और टाटा मोटर्स शामिल नहीं हैं, क्योंकि एक का विलय हुआ और दूसरी दो हिस्सों में बँटी। ये पहले से भारत की सबसे बड़ी कंपनियाँ थीं। छोटी कंपनियाँ और ज़्यादा हिलती हैं।')),
                ]),
              ),
            )
          else
            Text(context.t('Every bar is one company. The dashed line is all fifty together.', 'हर पट्टी एक कंपनी है। टूटी रेखा पचासों एक साथ है।'), style: Type.body.copyWith(color: context.c.muted)),
        ]);
      },
    );
  }
}

class _Bars extends CustomPainter {
  _Bars(this.values, this.index, this.yours, this.top, this.c);

  final List<double> values;
  final double index, top;
  final int yours;
  final Palette c;

  @override
  void paint(Canvas canvas, Size size) {
    final wide = size.width / values.length;
    // Halfway, a company can be above where the best one ends
    double y(double v) => size.height * (1 - math.min(1, v / top));
    for (final (i, v) in values.indexed) {
      canvas.drawRRect(
        RRect.fromLTRBAndCorners(i * wide + 1, y(v), (i + 1) * wide - 1, size.height, topLeft: const Radius.circular(3), topRight: const Radius.circular(3)),
        Paint()..color = i == yours ? c.accent : c.line,
      );
    }
    for (var x = 0.0; x < size.width; x += 11) {
      canvas.drawLine(
        Offset(x, y(index)),
        Offset(math.min(x + 6, size.width), y(index)),
        Paint()
          ..strokeWidth = 2.5
          ..color = c.text,
      );
    }
  }

  @override
  bool shouldRepaint(_Bars old) => true;
}

// Cheap or expensive

/// Up to four real companies: first their prices, then what those prices buy.
class _Dear extends StatefulWidget {
  const _Dear(this.stock, {required this.onDone});

  final Stock stock;
  final VoidCallback onDone;

  @override
  State<_Dear> createState() => _DearState();
}

class _DearState extends State<_Dear> {
  /// A high price with an ordinary P/E, a low price with a very high one, and two between.
  static const _others = [
    Stock('MARUTI.NS', 'Maruti Suzuki'),
    Stock('ETERNAL.NS', 'Eternal, which owns Zomato'),
    Stock('SBIN.NS', 'State Bank of India'),
    Stock('ITC.NS', 'ITC'),
  ];
  String? _chosen;

  Future<List<PerShare>> _load() async {
    final api = context.appNow.api;
    final stocks = [widget.stock, ..._others.where((s) => s.symbol != widget.stock.symbol)];
    ApiException? problem;
    final shares = await Future.wait([
      for (final s in stocks)
        api.perShare(s).onError<ApiException>((e, _) {
          problem = e;
          return null;
        }),
    ]);
    // A loss has no P/E
    final useful = shares.whereType<PerShare>().where((s) => s.profit > 0).take(4).toList();
    if (useful.length < 2) throw problem ?? const ApiException(404, null);
    return useful..sort((a, b) => b.price.compareTo(a.price));
  }

  @override
  Widget build(BuildContext context) => Loader<List<PerShare>>(
        height: 420,
        load: _load,
        builder: (context, shares) {
          String years(PerShare s) => s.years < 10 ? s.years.toStringAsFixed(1) : whole(s.years);
          final dearest = shares.reduce((a, b) => a.years > b.years ? a : b), highest = shares.first;
          final chosen = shares.where((s) => s.stock.symbol == _chosen).firstOrNull;
          if (chosen == null) {
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.t('Which of these is the most expensive for what it earns?', 'कमाई के हिसाब से इनमें सबसे महँगा कौन है?'), style: Type.title),
              const SizedBox(height: 18),
              for (final s in shares)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Tappable(
                    onTap: () {
                      final right = s == dearest;
                      right ? HapticFeedback.heavyImpact() : HapticFeedback.vibrate();
                      setState(() => _chosen = s.stock.symbol);
                      widget.onDone();
                    },
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 68),
                      padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
                      decoration: BoxDecoration(color: context.c.surface, borderRadius: BorderRadius.circular(18)),
                      child: Row(children: [
                        Expanded(child: Text(s.stock.ticker, style: Type.title)),
                        const SizedBox(width: 12),
                        Text('₹${rupees(s.price)}', style: Type.figure),
                      ]),
                    ),
                  ),
                ),
              if (shares.every((s) => s.stock.symbol != widget.stock.symbol)) ...[
                const SizedBox(height: 6),
                _Note(context.t('${widget.stock.ticker} is not here, because it has no profit to compare with.', '${widget.stock.ticker} यहाँ नहीं है, क्योंकि तुलना के लिए उसका मुनाफ़ा उपलब्ध नहीं है।')),
              ],
            ]);
          }
          return _Answer(
            title: context.t('${dearest.stock.ticker}: ${years(dearest)} years of profit.', '${dearest.stock.ticker}: ${years(dearest)} साल का मुनाफ़ा।'),
            body: chosen == dearest
                ? context.t('You were right. Here is what each price buys.', 'आप सही थे। देखें कि हर दाम में क्या मिलता है।')
                : context.t('You said ${chosen.stock.ticker}, which costs ${years(chosen)} years of profit.', 'आपने ${chosen.stock.ticker} कहा था, जिसका दाम ${years(chosen)} साल के मुनाफ़े के बराबर है।'),
            more: Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final s in shares)
                  _Bar('${s.stock.ticker}, ₹${rupees(s.price)}', context.t('${years(s)} years', '${years(s)} साल'), s.years / dearest.years, strong: s == dearest),
                const SizedBox(height: 4),
                Text(
                  highest == dearest
                      ? context.t('Here the highest price is also the dearest. That is a coincidence: split each share in two and the price halves, but the years stay the same.',
                          'यहाँ सबसे ऊँचा दाम ही सबसे महँगा भी निकला। यह संयोग है: हर शेयर के दो टुकड़े कर दें तो दाम आधा हो जाएगा, पर साल उतने ही रहेंगे।')
                      : context.t('${highest.stock.ticker} has the highest price, yet it is cheaper for what it earns.', '${highest.stock.ticker} का दाम सबसे ऊँचा है, फिर भी कमाई के हिसाब से वह सस्ता है।'),
                  style: Type.body.copyWith(fontSize: 18),
                ),
                if (dearest.years > 60) ...[
                  const SizedBox(height: 10),
                  Text(
                    context.t('Nobody plans to wait ${years(dearest)} years. People pay that because they expect the profit to grow many times over. If it doesn’t, the price has a long way to fall.',
                        '${years(dearest)} साल कोई इंतज़ार नहीं करेगा। लोग इतना इसलिए देते हैं क्योंकि उन्हें मुनाफ़ा कई गुना बढ़ने की उम्मीद है। ऐसा न हुआ, तो दाम बहुत नीचे जा सकता है।'),
                    style: Type.body,
                  ),
                ],
                const SizedBox(height: 10),
                _Note(context.t('Today’s price divided by the profit of the last full year.', 'आज का दाम, पिछले पूरे साल के मुनाफ़े से भाग देकर।')),
              ]),
            ),
          );
        },
      );
}

// Signals together

/// One more thing to look at after the trend signals. Then every side of the stock.
class _Another extends StatefulWidget {
  const _Another(this.stock, {required this.onDone});

  final Stock stock;
  final VoidCallback onDone;

  @override
  State<_Another> createState() => _AnotherState();
}

class _AnotherState extends State<_Another> {
  static const _right = 1;
  int? _chosen;

  Future<(Json, Json?)> _load() async {
    final api = context.appNow.api;
    final [details, accounts] = await Future.wait<Json?>([api.details(widget.stock.symbol), api.accounts(widget.stock.symbol)]);
    return (details!['Numbers'] as Json, accounts);
  }

  @override
  Widget build(BuildContext context) => Loader<(Json, Json?)>(
        height: 420,
        load: _load,
        builder: (context, loaded) {
          final (numbers, accounts) = loaded;
          final position = Position(numbers['position']);
          final Reading(:up, :total) = position.trend;
          final name = widget.stock.ticker;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              total == 0
                  ? context.t('$name is too new for trend signals. What could still tell you something about it?', '$name ट्रेंड संकेतों के लिए बहुत नया है। फिर भी क्या देखकर कुछ पता चल सकता है?')
                  : context.t('$up of $total trend signals say $name has been going up. You can look at one more thing. Which tells you the most that’s new?',
                      '$total में से $up ट्रेंड संकेत कहते हैं कि $name ऊपर जा रहा है। आप एक चीज़ और देख सकते हैं। सबसे ज़्यादा नई बात किससे पता चलेगी?'),
              style: Type.title,
            ),
            const SizedBox(height: 18),
            Answers(
              [
                context.t('One more trend signal', 'एक और ट्रेंड संकेत'),
                context.t('What the company earns', 'कंपनी कितना कमाती है'),
                context.t('The same signals tomorrow', 'कल यही संकेत'),
              ],
              right: _right,
              chosen: _chosen,
              onChoose: (i) {
                i == _right ? HapticFeedback.heavyImpact() : HapticFeedback.vibrate();
                setState(() => _chosen = i);
                widget.onDone();
              },
            ),
            if (_chosen != null) ...[
              const SizedBox(height: 14),
              _Answer(
                title: context.t('Look from another side.', 'दूसरी तरफ़ से देखें।'),
                body: context.t('Signals only know past prices and trades. They can’t see profits, news, or your plans. Here is $name from three sides. None of them tells you what the price will do next.',
                    'संकेत सिर्फ़ पुराने दाम और सौदे जानते हैं। वे मुनाफ़ा, ख़बरें या आपकी योजना नहीं देख सकते। यह रहा $name, तीन तरफ़ से। इनमें से कोई नहीं बताता कि दाम आगे कहाँ जाएगा।'),
                more: Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: Sides(position: position, price: Price(numbers['price']).value, accounts: accounts),
                ),
              ),
            ],
          ]);
        },
      );
}

// Fees and tax

/// Sell now or wait a month, then the bill for one trade.
class _Wait extends StatefulWidget {
  const _Wait({required this.onDone});
  final VoidCallback onDone;

  @override
  State<_Wait> createState() => _WaitState();
}

class _WaitState extends State<_Wait> {
  static const _profit = 2000.0;
  int? _chosen;

  @override
  Widget build(BuildContext context) {
    const amount = 10000.0;
    final tax = '₹${whole(taxOn(_profit, long: false))}';
    final bill = [
      (context.t('Transaction tax, 0.1% each way', 'लेन-देन टैक्स, हर बार 0.1%'), amount * 2 * transactionTax),
      (context.t('Demat charge when you sell', 'बेचने पर डीमैट शुल्क'), dematFee),
      (context.t('Stamp duty when you buy', 'ख़रीदने पर स्टाम्प ड्यूटी'), amount * stampDuty),
      (context.t('Exchange, SEBI and GST', 'एक्सचेंज, SEBI और GST'), amount * 2 * exchangeFees),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(
        context.t('You bought at ₹10,000 eleven months ago. Now it’s worth ₹12,000. How much more tax do you pay if you sell today, and not after a year?',
            'आपने ग्यारह महीने पहले ₹10,000 में ख़रीदा। अब इसकी क़ीमत ₹12,000 है। एक साल बाद की जगह आज बेचें, तो कितना ज़्यादा टैक्स लगेगा?'),
        style: Type.title,
      ),
      const SizedBox(height: 18),
      Answers(
        [context.t('Nothing, it’s the same', 'कुछ नहीं, दोनों बराबर हैं'), '₹40', tax],
        right: 2,
        chosen: _chosen,
        onChoose: (i) {
          i == 2 ? HapticFeedback.heavyImpact() : HapticFeedback.vibrate();
          setState(() => _chosen = i);
          widget.onDone();
        },
      ),
      if (_chosen != null) ...[
        const SizedBox(height: 14),
        _Answer(
          title: context.t('$tax today. Zero after a year.', 'आज $tax। एक साल बाद शून्य।'),
          body: context.t('Sell within 12 months and tax takes 20% of the profit. After that, your first ₹1,25,000 of profit each year is free, and the rest is taxed at 12.5%.',
              '12 महीने के अंदर बेचें तो मुनाफ़े का 20% टैक्स में जाता है। उसके बाद हर साल पहले ₹1,25,000 का मुनाफ़ा टैक्स-मुक्त है, और बाक़ी पर 12.5% लगता है।'),
          more: Padding(
            padding: const EdgeInsets.only(top: 28),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.t('And every time, win or lose', 'और हर बार, जीतें या हारें'), style: Type.title),
              const SizedBox(height: 4),
              Text(context.t('Buying and selling ₹10,000 of shares once:', '₹10,000 के शेयर एक बार ख़रीदना और बेचना:'), style: Type.body.copyWith(color: context.c.muted)),
              const SizedBox(height: 12),
              for (final (name, cost) in bill)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: Text(name, style: Type.body)),
                    const SizedBox(width: 12),
                    Text('₹${rupees(cost)}', style: Type.figure),
                  ]),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 14),
                child: Row(children: [
                  Expanded(child: Text(context.t('In all, about', 'कुल मिलाकर, लगभग'), style: Type.heading)),
                  Text('₹${whole(roundTrip(amount))}', style: Type.title),
                ]),
              ),
              _Note(context.t(
                  'Rates checked in December 2026, for a broker with no brokerage on shares held overnight. Some brokers charge more. A small cess is added to the tax. If your total income is below the tax-free limit, you may owe less or nothing. This is not tax advice.',
                  'दरें दिसंबर 2026 में जाँची गईं, ऐसे ब्रोकर के लिए जो एक दिन से ज़्यादा रखे शेयरों पर ब्रोकरेज नहीं लेता। कुछ ब्रोकर ज़्यादा लेते हैं। टैक्स पर थोड़ा सेस भी जुड़ता है। आपकी कुल आय टैक्स-मुक्त सीमा से कम हो, तो टैक्स कम या शून्य हो सकता है। यह टैक्स सलाह नहीं है।')),
            ]),
          ),
        ),
      ],
    ]);
  }
}

// The last step

class _Keep extends StatefulWidget {
  const _Keep(this.lesson, {required this.onDone});

  final BasicLesson lesson;
  final VoidCallback onDone;

  @override
  State<_Keep> createState() => _KeepState();
}

class _KeepState extends State<_Keep> {
  /// Shuffled, so that the place of an answer gives nothing away.
  late final _order = [for (var i = 0; i < widget.lesson.check.answers.length; i++) i]..shuffle();
  int? _chosen;

  @override
  Widget build(BuildContext context) {
    final check = widget.lesson.check;
    String say(Words words) => context.t(words.$1, words.$2);
    final right = _order.indexOf(check.right);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(say(check.question), style: Type.title),
      const SizedBox(height: 18),
      Answers(
        [for (final i in _order) say(check.answers[i])],
        right: right,
        chosen: _chosen,
        onChoose: (i) {
          i == right ? HapticFeedback.heavyImpact() : HapticFeedback.vibrate();
          setState(() => _chosen = i);
          widget.onDone();
        },
      ),
      // The lesson comes after the question, or it would be the answer
      if (_chosen != null) ...[
        const SizedBox(height: 6),
        Semantics(liveRegion: true, child: Text(say(check.why), style: Type.body.copyWith(fontSize: 18))),
        const SizedBox(height: 30),
        Poster(say(widget.lesson.keep), size: 46),
        const SizedBox(height: 22),
        Text(context.t('When this isn’t enough', 'जब इतना काफ़ी नहीं'), style: Type.heading),
        const SizedBox(height: 4),
        Text(say(widget.lesson.but), style: Type.body),
      ],
    ]);
  }
}
