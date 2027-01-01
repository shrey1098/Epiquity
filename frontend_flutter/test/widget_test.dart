import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_flutter/core/app_state.dart';
import 'package:frontend_flutter/core/costs.dart';
import 'package:frontend_flutter/core/format.dart';
import 'package:frontend_flutter/core/lessons.dart';
import 'package:frontend_flutter/core/ride.dart';
import 'package:frontend_flutter/core/theme.dart';
import 'package:frontend_flutter/core/words.dart';
import 'package:frontend_flutter/main.dart';
import 'package:frontend_flutter/widgets/range.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_server.dart';

/// Some toys and the loading blocks never stop moving, so pumpAndSettle would not return.
Future<void> settle(WidgetTester tester, [int milliseconds = 2400]) async {
  for (var i = 0; i < milliseconds ~/ 80; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}

/// The page in front, not a sideways row on it.
final page = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down);

Future<void> tapText(WidgetTester tester, String text) async {
  // Lists only build what is near the screen
  for (var i = 0; i < 40 && find.text(text).evaluate().isEmpty; i++) {
    await tester.drag(page.last, const Offset(0, -150), warnIfMissed: false);
    await settle(tester, 160);
  }
  await tester.ensureVisible(find.text(text).first);
  await settle(tester, 320);
  await tester.tap(find.text(text).first);
  await settle(tester);
}

Future<AppState> open(WidgetTester tester, FakeServer server,
    {bool signedIn = true, bool hindi = false, bool knowsBasics = false, Size size = const Size(400, 860), double textScale = 1}) async {
  final state = await server.state(signedIn: signedIn, hindi: hindi, done: [if (knowsBasics) for (final l in basics) l.id]);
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

  // A cached file belongs to the test that loaded it, and never arrives in the next one
  setUp(rootBundle.clear);

  testWidgets('signs in and sends the token in a header, not in the address', (tester) async {
    final server = FakeServer();
    await open(tester, server, signedIn: false);
    await tapText(tester, 'Sign in');
    await tester.enterText(find.byType(TextField).first, 'a@b.co');
    await tester.enterText(find.byType(TextField).last, 'long-enough');
    await tapText(tester, 'Sign in');
    expect(find.byType(MountainRange), findsOneWidget);
    final request = server.requests.last;
    expect(request.headers['Authorization'], 'Bearer secret');
    expect(request.url.toString(), isNot(contains('secret')));
  });

  testWidgets('says what is wrong when sign-in fails', (tester) async {
    await open(tester, FakeServer(failing: {'register/login': 401}), signedIn: false);
    await tapText(tester, 'Sign in');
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
    expect(find.text('HDFCBANK'), findsOneWidget);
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
    expect(find.byType(MountainRange), findsOneWidget);
  });

  testWidgets('goes back to the welcome screen when the token is refused', (tester) async {
    final state = await open(tester, FakeServer(failing: {'watchlist': 401}));
    expect(state.signedIn, isFalse);
    expect(find.text('Can you hold?'), findsOneWidget);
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

  test('no reading or verdict tells you what to do, or what comes next', () {
    final advice = RegExp(r'\b(buy|sell|hold|bullish|bearish|will|should)\b|ख़रीदें|बेचें|रुकें', caseSensitive: false);
    final words = [
      for (final (en, hi) in [...statusWords.values, ...trendWords.values, ...priceWords.values]) ...[en, hi],
      for (final ((a, b), (d, e)) in verdicts.values) ...[a, b, d, e],
    ];
    expect(words.where(advice.hasMatch), isEmpty);
  });

  testWidgets('a full lesson: idea, chart, three guesses, record', (tester) async {
    final state = await open(tester, FakeServer(), knowsBasics: true);
    await tapText(tester, 'Learn');
    await tapText(tester, 'Learn RSI');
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

  testWidgets('the basics cope with a stock that has no accounts, and one that lost money', (tester) async {
    for (final (symbol, own, dear) in [
      ('BROKEN.NS', 'There are no yearly accounts for BROKEN, so here is TCS.', 'BROKEN is not here, because it has no profit to compare with.'),
      ('LOSS.NS', null, 'LOSS is not here, because it has no profit to compare with.'),
    ]) {
      await open(tester, FakeServer(watched: [symbol]));
      await tapText(tester, 'Learn');
      await tapText(tester, 'Start this lesson');
      await tapText(tester, 'Try it for real');
      if (own != null) expect(find.text(own), findsOneWidget);
      await tapText(tester, 'That’s my guess');
      expect(find.text(own == null ? 'The company lost ₹12.50.' : 'The company made ₹24.71.'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Close').last);
      await settle(tester);
      await tapText(tester, 'Is a ₹100 share cheap?');
      await tapText(tester, 'Try it for real');
      expect(find.text(dear), findsOneWidget);
      await tapText(tester, 'MARUTI');
      expect(find.textContaining('MARUTI has the highest price, yet it is cheaper'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('signals of today and of 30 days ago stand side by side', (tester) async {
    await open(tester, FakeServer());
    await tapText(tester, 'TCS');
    expect(find.text('The price fell 5.0% in 30 days.', skipOffstage: false), findsOneWidget);
    expect(find.textContaining('₹2,600.00 on 2 Dec 2026', skipOffstage: false), findsOneWidget);
    await tapText(tester, 'See all 1 indicators');
    expect(find.text('5 up'), findsOneWidget);
    expect(find.text('6 up'), findsOneWidget);
    expect(find.text('30 days ago: Flat'), findsOneWidget);
    await tapText(tester, 'MACD');
    expect(find.text('Reading: 25.0'), findsNWidgets(2));
    await tester.pumpWidget(const SizedBox());

    await open(tester, FakeServer(watched: ['NEW.NS']));
    await tapText(tester, 'NEW');
    expect(find.textContaining('30 days', skipOffstage: false), findsNothing);
  });

  testWidgets('no signal stands alone: the lesson, and the three sides of a stock', (tester) async {
    for (final (symbol, name, profit, years) in [
      ('TCS.NS', 'TCS', 'No, it fell 2.0%', '100 years'),
      ('LOSS.NS', 'LOSS', 'No, it fell 2.0%', 'There was no profit to compare with'),
      ('NEW.NS', 'NEW', 'No accounts to show', 'No accounts to show'),
    ]) {
      final state = await open(tester, FakeServer(watched: [symbol]), knowsBasics: true);
      await tapText(tester, name);
      expect(find.text('No signal is enough by itself', skipOffstage: false), findsOneWidget);
      await tapText(tester, 'Why one signal isn’t enough');
      await tapText(tester, 'Try it for real');
      expect(find.textContaining('6 of 9 trend signals say $name'), findsOneWidget);
      await tapText(tester, 'One more trend signal');
      for (final words in ['Up', 'Yes, it fell fast', profit, years]) {
        expect(find.text(words), findsWidgets);
      }
      await tapText(tester, 'Check yourself');
      await tapText(tester, 'Find out why the two disagree');
      await tapText(tester, 'Finish');
      expect(state.isDone('together'), isTrue);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the news round marks the real direction of each day', (tester) async {
    await open(tester, FakeServer());
    await tapText(tester, 'Learn');
    await tapText(tester, 'Why did it fall on good news?');
    await tapText(tester, 'Try it for real');
    for (final (i, (guess, move)) in [('Higher', '+5.3%'), ('Lower', '−13.0%'), ('Higher', '+6.6%'), ('Lower', '−5.9%')].indexed) {
      if (i > 0) await tapText(tester, 'Next day');
      await tapText(tester, guess);
      expect(find.text(move), findsOneWidget);
      expect(find.text('You were right.'), findsOneWidget);
    }
    expect(find.textContaining('You got 4 of 4.'), findsOneWidget);
  });

  test('fees and tax', () {
    expect(roundTrip(10000), closeTo(37.2, 0.1));
    expect(leftAfter(10000, 0), 10000);
    expect(leftAfter(10000, 52), closeTo(8170, 1));
    expect(taxOn(2000, long: false), 400);
    expect(taxOn(2000, long: true), 0);
    expect(taxOn(225000, long: true), 12500);
  });

  test('every lesson has its own id, and every check a right answer', () {
    expect({for (final l in lessons) l.id}, hasLength(lessons.length));
    for (final l in lessons.whereType<BasicLesson>()) {
      expect(l.check.right, inInclusiveRange(0, l.check.answers.length - 1));
    }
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
      await tapText(tester, 'TCS');
      await tapText(tester, hindi ? 'सभी 1 संकेतक देखें' : 'See all 1 indicators');
      for (var i = 0; i < 12; i++) {
        await tester.drag(find.byType(Scrollable).last, const Offset(0, -300), warnIfMissed: false);
        await settle(tester, 240);
      }
      await tapText(tester, hindi ? 'पूरा हिसाब देखें' : 'See the full accounts');
      expect(find.text(hindi ? 'आय' : 'Income'), findsOneWidget);
    });

    testWidgets('the basics fit $name', (tester) async {
      final state = await open(tester, FakeServer(), size: size, textScale: scale, hindi: hindi);
      await tapText(tester, hindi ? 'सीखें' : 'Learn');
      await tapText(tester, hindi ? 'यह पाठ शुरू करें' : 'Start this lesson');
      Future<void> tap(String english, String inHindi) => tapText(tester, hindi ? inHindi : english);
      for (final lesson in basics) {
        await tap('Try it for real', 'असल में आज़माएँ');
        switch (lesson.id) {
          case 'own':
            await tap('That’s my guess', 'यह मेरा अंदाज़ा है');
          case 'why':
            for (var i = 0; i < 4; i++) {
              if (i > 0) await tap('Next day', 'अगला दिन');
              await tap('Higher', 'ऊपर');
            }
          case 'basket':
            await tapText(tester, '17');
            await settle(tester, 4800);
            await tap('Pick another', 'दूसरी चुनें');
          case 'dear':
            await tapText(tester, 'MARUTI');
          case 'costs':
            await tapText(tester, '₹40');
        }
        await tap('Check yourself', 'ख़ुद को परखें');
        final answer = lesson.check.answers.first;
        await tap(answer.$1, answer.$2);
        expect(find.text(hindi ? lesson.keep.$2 : lesson.keep.$1), findsOneWidget);
        await (lesson == basics.last ? tap('Finish', 'पूरा करें') : tap('Next lesson', 'अगला पाठ'));
        expect(state.isDone(lesson.id), isTrue);
      }
      await tester.drag(page.last, const Offset(0, 3000));
      await settle(tester);
      expect(find.text(hindi ? 'RSI सीखें' : 'Learn RSI'), findsOneWidget);
    });

    testWidgets('using signals together fits $name', (tester) async {
      await open(tester, FakeServer(), size: size, textScale: scale, hindi: hindi);
      await tapText(tester, 'TCS');
      for (final next in hindi
          ? ['एक संकेत काफ़ी क्यों नहीं', 'असल में आज़माएँ', 'कंपनी कितना कमाती है', 'ख़ुद को परखें', 'पता करेंगे कि दोनों अलग बात क्यों कह रहे हैं', 'पूरा करें']
          : ['Why one signal isn’t enough', 'Try it for real', 'What the company earns', 'Check yourself', 'Find out why the two disagree', 'Finish']) {
        await tapText(tester, next);
      }
      expect(find.text(hindi ? 'फ़ैसला करने से पहले' : 'Before you decide', skipOffstage: false), findsOneWidget);
    });

    testWidgets('lessons fit $name', (tester) async {
      await open(tester, FakeServer(), size: size, textScale: scale, hindi: hindi, knowsBasics: true);
      await tapText(tester, hindi ? 'सीखें' : 'Learn');
      await tapText(tester, hindi ? 'RSI सीखें' : 'Learn RSI');
      for (final next in hindi
          ? ['TCS पर देखें', 'अब इसे परखें', 'पूरा रिकॉर्ड देखें', 'अगला पाठ']
          : ['See it on TCS', 'Now test it', 'See the full record', 'Next lesson']) {
        await tapText(tester, next);
      }
      expect(find.text(hindi ? 'क्या रफ़्तार बढ़ रही है?' : 'Is the move gaining speed?'), findsWidgets);
    });
  }

  for (final (name, size, scale, hindi) in [
    ('a small phone', const Size(320, 568), 1.0, false),
    ('large text in Hindi', const Size(360, 740), 1.6, true),
  ]) {
    testWidgets('the ride works on $name', (tester) async {
      await open(tester, FakeServer(), signedIn: false, size: size, textScale: scale, hindi: hindi);
      final hint = find.text(hindi ? 'दबाएँ और थामे रखें' : 'Press and hold');

      // A quick touch is not a sale
      await tester.tap(hint);
      await settle(tester, 320);
      expect(find.text(hindi ? 'अँगूठा दबाए रखें' : 'Keep your thumb down'), findsOneWidget);

      final thumb = await tester.startGesture(size.center(Offset.zero));
      await settle(tester, 4000);
      expect(find.text(hindi ? 'बेचने के लिए छोड़ें' : 'Let go to sell'), findsOneWidget);
      await thumb.up();
      await settle(tester, 1000);
      expect(find.textContaining(hindi ? 'आपके बिना' : 'Without you'), findsOneWidget);
      await settle(tester, 14000);
      await tapText(tester, hindi ? 'इसे फिर से थामें' : 'Hold it again');
      expect(hint, findsOneWidget);
    });
  }

  testWidgets('holding to the end says what you sat through', (tester) async {
    await open(tester, FakeServer(), signedIn: false);
    await tester.startGesture(const Offset(200, 500));
    await settle(tester, 26000);
    expect(find.textContaining('You held. ₹10,000 became ₹'), findsOneWidget);
    expect(find.textContaining('had to sit through a fall of 38%'), findsOneWidget);
    expect(find.text('You sold'), findsNothing);
  });

  testWidgets('a stock with too little history cannot be ridden', (tester) async {
    await open(tester, FakeServer());
    await tapText(tester, 'TCS');
    await tapText(tester, 'Could you have held it?');
    expect(find.textContaining('TCS is too new'), findsOneWidget);
  });

  test('a ride knows its value, its worst fall and its lowest day', () {
    final ride = Ride([for (final (i, price) in [100.0, 120.0, 60.0, 90.0, 150.0].indexed) (DateTime(2026, 1, 1 + i), price)]);
    expect(ride.value(1), 12000);
    expect(ride.worstFall, 0.5);
    expect(ride.lowest, 2);
    expect(ride.heldToTheEnd, isTrue);
    ride.soldAt = 1;
    expect((ride.sold, ride.end, ride.daysToLowest), (12000, 15000, 1));
  });

  test('text is readable on every colour a price can have', () {
    for (final price in ['Oversold', 'Normal', 'Overbought', null]) {
      for (var i = 0; i <= 100; i++) {
        final sky = skyFor(price, i / 100);
        expect(contrast(sky, textOn(sky)), greaterThan(4.5), reason: '$price at $i');
      }
    }
  });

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
