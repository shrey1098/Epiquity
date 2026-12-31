import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_flutter/core/app_state.dart';
import 'package:frontend_flutter/core/format.dart';
import 'package:frontend_flutter/core/words.dart';
import 'package:frontend_flutter/main.dart';
import 'package:frontend_flutter/widgets/position_map.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_server.dart';

/// Some toys and the loading blocks never stop moving, so pumpAndSettle would not return.
Future<void> settle(WidgetTester tester, [int milliseconds = 2400]) async {
  for (var i = 0; i < milliseconds ~/ 80; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).first);
  await settle(tester, 320);
  await tester.tap(find.text(text).first);
  await settle(tester);
}

Future<AppState> open(WidgetTester tester, FakeServer server,
    {bool signedIn = true, bool hindi = false, Size size = const Size(400, 860), double textScale = 1}) async {
  final state = await server.state(signedIn: signedIn, hindi: hindi);
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(EpiquityApp(state));
  await settle(tester);
  return state;
}

void main() {
  setUpAll(() async {
    // The real font, so that layouts are tested at their real widths
    final font = FontLoader('Anek')..addFont(rootBundle.load('fonts/AnekDevanagari.ttf'));
    await font.load();
  });

  testWidgets('signs in and sends the token in a header, not in the address', (tester) async {
    final server = FakeServer();
    await open(tester, server, signedIn: false);
    await tapText(tester, 'I have an account');
    await tester.enterText(find.byType(TextField).first, 'a@b.co');
    await tester.enterText(find.byType(TextField).last, 'long-enough');
    await tapText(tester, 'Sign in');
    expect(find.text('Where your stocks stand'), findsOneWidget);
    final request = server.requests.last;
    expect(request.headers['Authorization'], 'Bearer secret');
    expect(request.url.toString(), isNot(contains('secret')));
  });

  testWidgets('says what is wrong when sign-in fails', (tester) async {
    await open(tester, FakeServer(failing: {'register/login': 401}), signedIn: false);
    await tapText(tester, 'I have an account');
    await tapText(tester, 'Sign in');
    expect(find.text('Enter your full email address.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'a@b.co');
    await tester.enterText(find.byType(TextField).last, 'long-enough');
    await tapText(tester, 'Sign in');
    expect(find.text('That email and password don’t match.'), findsOneWidget);
  });

  testWidgets('a stock without data stays in the list', (tester) async {
    await open(tester, FakeServer(watched: ['TCS.NS', 'BROKEN.NS']));
    await tester.scrollUntilVisible(find.text('BROKEN'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('BROKEN'), findsOneWidget);
  });

  testWidgets('a new user adds a first stock with one tap', (tester) async {
    final server = FakeServer(watched: []);
    final state = await open(tester, server);
    await tapText(tester, 'HDFC Bank');
    expect(server.watched, ['HDFCBANK.NS']);
    expect(state.watching('HDFCBANK.NS'), isTrue);
    expect(find.byType(WatchlistMap), findsOneWidget);
  });

  testWidgets('a stock the server refuses is taken out again', (tester) async {
    final server = FakeServer(watched: []);
    final state = await open(tester, server);
    server.failing = {'watchlist': 500};
    await tapText(tester, 'HDFC Bank');
    expect(state.watching('HDFCBANK.NS'), isFalse);
    expect(find.text('This didn’t load. Try again in a moment.'), findsOneWidget);
  });

  testWidgets('offers a retry when the server is down, then recovers', (tester) async {
    final server = FakeServer(failing: {'watchlist': 502});
    await open(tester, server);
    server.failing = {};
    await tapText(tester, 'Try again');
    expect(find.text('Where your stocks stand'), findsOneWidget);
  });

  testWidgets('goes back to the welcome screen when the token is refused', (tester) async {
    final state = await open(tester, FakeServer(failing: {'watchlist': 401}));
    expect(state.signedIn, isFalse);
    expect(find.text('Create an account'), findsOneWidget);
  });

  testWidgets('search finds a stock, and says so when nothing matches', (tester) async {
    await open(tester, FakeServer());
    await tester.tap(find.byIcon(Icons.search_rounded));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'zzz');
    await settle(tester);
    expect(find.textContaining('Nothing on NSE matches'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'itc');
    await settle(tester);
    expect(find.text('ITC Limited'), findsOneWidget);
  });

  testWidgets('a full lesson: idea, chart, three guesses, record', (tester) async {
    final state = await open(tester, FakeServer());
    await tapText(tester, 'Learn');
    await tapText(tester, 'How far has it been stretched?');
    await tapText(tester, 'See it on TCS');
    expect(find.text('RSI on TCS'), findsOneWidget);
    await tapText(tester, 'Now test it');
    for (final button in ['Next guess', 'Next guess', null]) {
      await tapText(tester, 'Higher');
      expect(find.text('You were right, and so was RSI.'), findsOneWidget);
      if (button != null) await tapText(tester, button);
    }
    expect((state.guesses, state.rightGuesses, state.rightSignals), (3, 3, 3));
    await tapText(tester, 'See the full record');
    expect(find.text('RSI was right 3 times out of 3.'), findsOneWidget);
    await tapText(tester, 'Next lesson');
    expect(state.isDone('rsi'), isTrue);
    expect(find.text('Is the move gaining speed?'), findsWidgets);
  });

  // Overflowing text fails a widget test, so walking through is enough
  for (final (name, size, scale, hindi) in [
    ('a small phone in English', const Size(320, 568), 1.0, false),
    ('a small phone in Hindi', const Size(320, 568), 1.0, true),
    ('large text in Hindi', const Size(360, 740), 1.6, true),
    ('a wide window', const Size(1280, 800), 1.0, false),
  ]) {
    testWidgets('fits $name', (tester) async {
      await open(tester, FakeServer(), size: size, textScale: scale, hindi: hindi);
      await tapText(tester, 'Company TCS.NS');
      for (var i = 0; i < 12; i++) {
        await tester.drag(find.byType(Scrollable).last, const Offset(0, -300), warnIfMissed: false);
        await settle(tester, 240);
      }
      await tapText(tester, hindi ? 'पूरा हिसाब देखें' : 'See the full accounts');
      expect(find.text(hindi ? 'आय' : 'Income'), findsOneWidget);
    });

    testWidgets('lessons fit $name', (tester) async {
      await open(tester, FakeServer(), size: size, textScale: scale, hindi: hindi);
      await tapText(tester, hindi ? 'सीखें' : 'Learn');
      await tapText(tester, 'RSI');
      for (final next in hindi
          ? ['TCS पर देखें', 'अब इसे परखें', 'पूरा रिकॉर्ड देखें', 'अगला पाठ']
          : ['See it on TCS', 'Now test it', 'See the full record', 'Next lesson']) {
        await tapText(tester, next);
      }
      expect(find.text(hindi ? 'क्या रफ़्तार बढ़ रही है?' : 'Is the move gaining speed?'), findsWidgets);
    });
  }

  test('every pair of readings has a verdict', () {
    for (final trend in ['Up', 'Sideways', 'Down']) {
      for (final price in ['Oversold', 'Normal', 'Overbought']) {
        expect(verdicts, contains((trend, price)));
      }
    }
  });

  test('numbers are written the Indian way', () {
    expect(rupees(1234567.5), '12,34,567.50');
    expect(signed(-21.7), '−21.70');
    expect(amount(2.7e12, 'INR', hindi: false), '₹2.7 lakh cr');
    expect(amount(-4.2e9, 'INR', hindi: true), '−₹420 करोड़');
    expect(amount(1.9e10, 'USD', hindi: false), r'$19.0B');
  });

  test('knows NSE hours wherever the phone is', () {
    expect(marketOpen(DateTime.utc(2026, 12, 30, 3, 45)), isTrue);
    expect(marketOpen(DateTime.utc(2026, 12, 30, 10, 0)), isFalse);
    expect(marketOpen(DateTime.utc(2027, 1, 2, 6)), isFalse);
  });
}
