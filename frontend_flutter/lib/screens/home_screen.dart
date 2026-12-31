import 'package:material_ui/material_ui.dart';

import '../core/api.dart';
import '../core/app_state.dart';
import '../core/format.dart';
import '../core/lessons.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../core/words.dart';
import '../widgets/common.dart';
import '../widgets/position_map.dart';
import '../widgets/price_chart.dart';
import '../widgets/rolling_number.dart';
import 'learn_screen.dart';
import 'search_screen.dart';
import 'stock_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(index: _tab, children: const [_Today(), LearnScreen()]),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.only(bottom: 14),
        child: Center(
          heightFactor: 1,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            margin: const EdgeInsets.symmetric(horizontal: gutter),
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: c.line),
              boxShadow: [BoxShadow(color: Palette.ink.withValues(alpha: 0.22), blurRadius: 28, offset: const Offset(0, 10))],
            ),
            child: Row(children: [
              _item(0, Icons.stacked_line_chart_rounded, context.t('Stocks', 'शेयर')),
              const SizedBox(width: 6),
              _item(1, Icons.school_rounded, context.t('Learn', 'सीखें')),
              const SizedBox(width: 6),
              Tappable(
                label: context.t('Search stocks', 'शेयर खोजें'),
                onTap: () => openSearch(context),
                child: Container(
                  width: 62,
                  height: 52,
                  decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(21)),
                  child: const Icon(Icons.search_rounded, color: Palette.ink, size: 26),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _item(int index, IconData icon, String text) {
    final on = _tab == index;
    final c = context.c;
    return Expanded(
      child: Semantics(
        selected: on,
        child: Tappable(
          onTap: () => setState(() => _tab = index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            height: 52,
            decoration: BoxDecoration(color: on ? c.raised : c.surface, borderRadius: BorderRadius.circular(21)),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 22, color: on ? c.text : c.muted),
              const SizedBox(width: 7),
              Flexible(child: ButtonText(text, style: Type.strong.copyWith(color: on ? c.text : c.muted))),
            ]),
          ),
        ),
      ),
    );
  }
}

/// The market, then your own stocks.
class _Today extends StatefulWidget {
  const _Today();

  @override
  State<_Today> createState() => _TodayState();
}

class _TodayState extends State<_Today> {
  Summary? _nifty;
  ApiException? _problem;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final app = context.appNow;
    setState(() => _problem = null);
    try {
      await Future.wait([
        app.loadWatchlist(),
        app.api.summary(Stock.nifty.symbol).then((s) => mounted ? setState(() => _nifty = s) : null),
      ]);
    } on ApiException catch (e) {
      if (mounted) setState(() => _problem = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = context.c;
    final stocks = app.watchlist;
    final next = lessons.where((l) => !app.isDone(l.id)).firstOrNull;

    return RefreshIndicator(
      onRefresh: _load,
      color: Palette.ink,
      backgroundColor: c.accent,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(top: 14, bottom: 130),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: gutter),
                child: Row(children: [
                  Expanded(child: Text('Epiquity', style: Type.title)),
                  const LanguageButton(),
                  const SizedBox(width: 10),
                  RoundButton(icon: Icons.person_outline_rounded, label: context.t('Account', 'खाता'), onTap: () => _account(context)),
                ]),
              ),
              if (_problem case final problem? when _nifty == null || stocks == null)
                Padding(padding: const EdgeInsets.all(gutter), child: Problem(error: problem, onRetry: _load)),
              _market(),
              const SizedBox(height: 38),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: gutter),
                child: stocks == null
                    ? (_problem == null ? const LoadingBlock(height: 320) : null)
                    : stocks.isEmpty
                        ? _FirstStocks()
                        : _Watchlist(stocks),
              ),
              if (next != null && (stocks?.isNotEmpty ?? false)) ...[
                const SizedBox(height: 40),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: gutter),
                  child: LessonCard(next, stocks!.first),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _market() {
    final nifty = _nifty;
    final c = context.c;
    if (nifty == null) {
      return _problem != null
          ? const SizedBox.shrink()
          : const Padding(padding: EdgeInsets.fromLTRB(gutter, 24, gutter, 0), child: LoadingBlock(height: 270));
    }
    final verdict = verdicts[(nifty.position.trend.label, nifty.position.price.label)];
    return Tappable(
      onTap: () => openStock(context, Stock('^NSEI', 'NIFTY 50', summary: nifty)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(gutter, 22, gutter, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              marketOpen(DateTime.now())
                  ? context.t('NIFTY 50, market open', 'NIFTY 50, बाज़ार खुला है')
                  : context.t('NIFTY 50, market closed', 'NIFTY 50, बाज़ार बंद है'),
              style: Type.heading.copyWith(color: c.muted),
            ),
            SizedBox(height: 72 * MediaQuery.textScalerOf(context).scale(1), child: RollingNumber(rupees(nifty.price.value), style: Type.price)),
            Move('${signed(nifty.price.change)} (${signed(nifty.price.percent, '%')})', change: nifty.price.change),
          ]),
        ),
        const SizedBox(height: 8),
        PriceChart(values: nifty.spark, height: 130, label: context.t('NIFTY over the last 60 days', 'पिछले 60 दिनों में NIFTY')),
        if (verdict != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(gutter, 8, gutter, 0),
            child: Text(context.t(verdict.$1.$1, verdict.$1.$2), style: Type.heading),
          ),
      ]),
    );
  }

  void _account(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        builder: (sheet) {
          final app = sheet.app;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(gutter),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(sheet.t('Your guesses', 'आपके अंदाज़े'), style: Type.title),
                const SizedBox(height: 6),
                Text(
                  app.guesses == 0
                      ? sheet.t('You haven’t guessed yet. Every lesson has three.', 'आपने अभी कोई अंदाज़ा नहीं लगाया। हर पाठ में तीन हैं।')
                      : sheet.t('You got ${app.rightGuesses} of ${app.guesses} right. The indicators got ${app.rightSignals}.',
                          '${app.guesses} में से आपके ${app.rightGuesses} सही रहे। संकेतकों के ${app.rightSignals}।'),
                  style: Type.body,
                ),
                const SizedBox(height: 24),
                PrimaryButton(sheet.t('Sign out', 'साइन आउट करें'), quiet: true, onTap: () {
                  Navigator.of(sheet).pop();
                  sheet.appNow.signOut();
                }),
              ]),
            ),
          );
        },
      );
}

class _FirstStocks extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(context.t('Start with a company you know.', 'किसी ऐसी कंपनी से शुरू करें जिसे आप जानते हैं।'), style: Type.display),
        const SizedBox(height: 18),
        const _Suggestions(),
      ]);
}

/// Well-known companies that are not in the watchlist yet. One tap adds them.
class _Suggestions extends StatelessWidget {
  const _Suggestions();

  @override
  Widget build(BuildContext context) => Wrap(spacing: 10, runSpacing: 10, children: [
        for (final stock in Stock.popular)
          if (!context.app.watching(stock.symbol))
            Tappable(
              onTap: () async {
                try {
                  await context.appNow.toggleWatch(stock);
                } on ApiException catch (e) {
                  if (context.mounted) showProblem(context, e);
                }
              },
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 13, 18, 13),
                decoration: BoxDecoration(color: context.c.surface, borderRadius: BorderRadius.circular(18)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.add_rounded, size: 21, color: context.c.text),
                  const SizedBox(width: 7),
                  Flexible(child: ButtonText(stock.name, style: Type.strong)),
                ]),
              ),
            ),
      ]);
}

class _Watchlist extends StatelessWidget {
  const _Watchlist(this.stocks);
  final List<Stock> stocks;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(context.t('Where your stocks stand', 'आपके शेयर कहाँ खड़े हैं'), style: Type.title),
      const SizedBox(height: 16),
      WatchlistMap(stocks: stocks, onOpen: (s) => openStock(context, s)),
      const SizedBox(height: 26),
      for (final stock in stocks)
        Tappable(
          onTap: () => openStock(context, stock),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 13),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(stock.ticker, style: Type.heading, overflow: TextOverflow.ellipsis),
                  Text(stock.name, style: Type.small.copyWith(color: c.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
                ]),
              ),
              if (stock.summary case final summary?) ...[
                const SizedBox(width: 12),
                Sparkline(summary.spark),
                const SizedBox(width: 16),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 92),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text(rupees(summary.price.value), style: Type.figure),
                    Move(signed(summary.price.percent, '%'), change: summary.price.change, style: Type.figure.copyWith(fontSize: 15)),
                  ]),
                ),
              ] else
                Text(context.t('Loading price', 'दाम आ रहा है'), style: Type.small.copyWith(color: c.muted)),
            ]),
          ),
        ),
      if (stocks.length < 4) ...[
        const SizedBox(height: 20),
        Text(context.t('Add another', 'एक और जोड़ें'), style: Type.heading),
        const SizedBox(height: 12),
        const _Suggestions(),
      ],
    ]);
  }
}
