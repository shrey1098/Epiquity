import 'package:material_ui/material_ui.dart';

import '../core/api.dart';
import '../core/app_state.dart';
import '../core/format.dart';
import '../core/lessons.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../core/words.dart';
import '../widgets/common.dart';
import '../widgets/range.dart';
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
      body: IndexedStack(index: _tab, children: const [_Today(), LearnScreen()]),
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
                  decoration: BoxDecoration(color: c.text, borderRadius: BorderRadius.circular(21)),
                  child: Icon(Icons.search_rounded, color: c.ground, size: 26),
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
    final nifty = _nifty;
    final next = lessons.where((l) => !app.isDone(l.id)).firstOrNull;
    final position = nifty?.position;
    final verdict = verdicts[(position?.trend.label, position?.price.label)];
    final sky = skyFor(position?.price.label, 0);
    final ink = textOn(sky);
    final failed = _problem != null && (nifty == null || stocks == null);

    return SkyStatus(
      sky: sky,
      child: RefreshIndicator(
        onRefresh: _load,
        color: c.ground,
        backgroundColor: c.text,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics()),
          padding: const EdgeInsets.only(bottom: 130),
          children: [
            ColoredBox(
              color: sky,
              child: SafeArea(
                bottom: false,
                child: PageColumn(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(child: Text('Epiquity', style: Type.title.copyWith(color: ink))),
                      LanguageButton(on: sky),
                      const SizedBox(width: 10),
                      RoundButton(icon: Icons.person_outline_rounded, label: context.t('Account', 'खाता'), on: sky, onTap: () => _account(context)),
                    ]),
                    const SizedBox(height: 26),
                    // Four lines, so that nothing jumps when the words arrive
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 214),
                      child: nifty == null
                          ? null
                          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(
                                marketOpen(DateTime.now())
                                    ? context.t('The market, open now', 'बाज़ार, अभी खुला है')
                                    : context.t('The market, closed now', 'बाज़ार, अभी बंद है'),
                                style: Type.heading.copyWith(color: ink),
                              ),
                              const SizedBox(height: 6),
                              if (verdict != null) Poster(context.t(verdict.$1.$1, verdict.$1.$2), size: 58, colour: ink),
                            ]),
                    ),
                  ]),
                ),
              ),
            ),
            if (failed)
              Padding(padding: const EdgeInsets.only(top: 28), child: PageColumn(child: Problem(error: _problem!, onRetry: _load)))
            else if (nifty != null && stocks != null)
              MountainRange(
                stocks: [Stock(Stock.nifty.symbol, Stock.nifty.name, summary: nifty), ...stocks],
                sky: sky,
                onOpen: (stock, from) => openStock(context, stock, from: from),
              )
            else
              const Padding(padding: EdgeInsets.only(top: 28), child: PageColumn(child: LoadingBlock(height: 320))),
            if (stocks != null && !failed) ...[
              if (stocks.length < 4)
                PageColumn(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const SizedBox(height: 32),
                    Text(
                      stocks.isEmpty ? context.t('Add a company you know.', 'कोई कंपनी जोड़ें जिसे आप जानते हैं।') : context.t('Add another', 'एक और जोड़ें'),
                      style: stocks.isEmpty ? Type.display : Type.heading,
                    ),
                    const SizedBox(height: 14),
                    const _Suggestions(),
                  ]),
                ),
              if (next != null && stocks.isNotEmpty)
                PageColumn(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const SizedBox(height: 36),
                    Text(context.t('Your next lesson', 'आपका अगला पाठ'), style: Type.title),
                    const SizedBox(height: 6),
                    LessonRow(next, stocks.first),
                  ]),
                ),
            ],
          ],
        ),
      ),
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
