import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:frontend_flutter/main.dart';
import 'package:frontend_flutter/screens/technicals.dart';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('a new user sees sign-in and no token is stored', (tester) async {
    final calls = <String>[];
    const MethodChannel('plugins.it_nomads.com/flutter_secure_storage')
        .setMockMethodCallHandler((call) async {
      calls.add(call.method);
      return null;
    });
    await tester.pumpWidget(const EpiquityApp());
    await tester.pumpAndSettle();
    expect(find.text('Register with google'), findsOneWidget);
    expect(calls, ['read']);
  });

  testWidgets('an indicator explains its signal when tapped', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: IndicatorTile(name: 'MACD', indicator: {
          'value': null,
          'reason': 'Not enough price history.',
          'status': 'No signal',
        }),
      ),
    ));
    expect(find.text('Not enough price history.'), findsNothing);
    await tester.tap(find.text('MACD'));
    await tester.pumpAndSettle();
    expect(find.text('Not enough price history.'), findsOneWidget);
    expect(find.text('Why "No signal"?'), findsOneWidget);
  });

  test('strong signals are coloured like normal ones', () {
    expect(signalColor('Strong Buy'), Colors.green);
    expect(signalColor('Strong Sell'), Colors.red);
    expect(signalColor('No signal'), Colors.grey);
  });
}
