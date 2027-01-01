import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:frontend_flutter/core/api.dart';
import 'package:frontend_flutter/core/app_state.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Answers like the backend does, and remembers the requests.
class FakeServer {
  FakeServer({this.watched = const ['TCS.NS'], this.failing = const {}});

  List<String> watched;

  /// Path to status, for requests that should fail.
  Map<String, int> failing;
  final requests = <http.Request>[];

  static Map<String, dynamic> price(double value, double change) =>
      {'price': value, 'change': change, 'change_percent': change / value * 100};

  static Map<String, dynamic> position({List<List<double>> trail = const []}) => {
        'trend': {'label': 'Up', 'score': 0.5, 'up': 6, 'down': 1, 'total': 9},
        'price': {'label': 'Oversold', 'score': -0.6, 'up': 0, 'down': 4, 'total': 6},
        'trail': trail,
      };

  static Map<String, dynamic> _indicator(String status) => {
        'value': 25.0,
        'status': status,
        'reason': {'en': 'Below 30 means it fell fast.', 'hi': '30 से नीचे मतलब तेज़ी से गिरा।'},
      };

  static Map<String, dynamic> lesson() {
    final close = [for (var i = 0; i < 200; i++) 100 + 10 * math.sin(i / 9)];
    return {
      'candle': 'day',
      'dates': [for (var i = 0; i < 200; i++) DateTime(2026, 1, 1 + i).toIso8601String().split('T').first],
      'close': close,
      'lines': {
        'RSI': [for (var i = 0; i < 200; i++) i < 14 ? null : 50 + 30 * math.sin(i / 9)]
      },
      'status': [for (var i = 0; i < 200; i++) i % 40 < 8 ? 'Low' : 'Middle'],
      'reasons': {
        'Low': {'en': 'It fell fast.', 'hi': 'तेज़ी से गिरा।'},
        'Middle': {'en': 'In between.', 'hi': 'बीच में।'},
      },
      'events': [
        {'index': 80, 'status': 'Low', 'change': 4.2},
        {'index': 120, 'status': 'Low', 'change': 1.5},
        {'index': 160, 'status': 'Low', 'change': 2.5},
      ],
      'outcomeCandles': 10,
    };
  }

  Future<http.Response> _answer(http.Request request) async {
    requests.add(request);
    final path = request.url.path.replaceFirst('/api/', '');
    if (failing[path] case final status?) return http.Response('{"message":"failed"}', status);
    final body = request.body.isEmpty ? null : jsonDecode(request.body) as Map;
    final spark = [for (var i = 0; i < 60; i++) 100.0 + i % 7];
    Object data;
    if (path == 'stockdata/financials' && request.url.queryParameters['symbol'] == 'NEW.NS') return http.Response('{"message":"none"}', 404);
    switch (path) {
      case 'register/methods':
        data = {'google': false};
      case 'register/login' || 'register/email':
        data = {'apiToken': 'secret'};
      case 'watchlist':
        final symbol = body?['yahooFinanceSymbol'];
        if (request.method == 'POST') watched = [...watched, symbol];
        if (request.method == 'DELETE') watched = watched.where((s) => s != symbol).toList();
        data = [
          for (final s in watched)
            {
              'symbol': s,
              'name': 'Company $s',
              // One stock without data must not break the list
              'summary': s == 'BROKEN.NS' ? null : {'price': price(2470.7, -21.7), 'spark': spark, 'position': position()},
            }
        ];
      case 'search':
        data = request.url.queryParameters['q'] == 'zzz'
            ? []
            : [
                {'yahooFinanceSymbol': 'ITC.NS', 'name': 'ITC Limited'}
              ];
      case 'stockdata/summary':
        data = {'price': price(25274.85, 120), 'spark': spark, 'position': position()};
      case 'stockdata/price':
        data = {'price': price(request.url.queryParameters['symbol'] == 'MARUTI.NS' ? 12000 : 2470.7, -21.7)};
      case 'stockdata/pricerange':
        data = {for (var i = 1; i < 28; i++) '2026-12-${'$i'.padLeft(2, '0')}': 2400.0 + i};
      case 'stockdata/allinfo':
        data = {
          'Numbers': {
            'monthAgo': request.url.queryParameters['symbol'] == 'NEW.NS'
                ? null
                : {
                    'date': '2026-12-02',
                    'price': 2600.0,
                    'technical': {'MACD': _indicator('Flat'), 'Relative Strength Index': _indicator('High')},
                    'position': {
                      'trend': {'label': 'Up', 'score': 0.5, 'up': 5, 'down': 0, 'total': 9},
                      'price': {'label': 'Overbought', 'score': 0.5, 'up': 3, 'down': 0, 'total': 6},
                    },
                  },
            'price': price(2470.7, -21.7),
            'today': {'low': 2444.9, 'high': 2496.0},
            'year': {'low': 1976.8, 'high': 3350.0},
            'technical': {
              'MACD': _indicator('Up'),
              'Relative Strength Index': _indicator('Very low'),
              'Average True Range': _indicator('No reading'),
            },
            'position': position(trail: [
              [0.6, 0.8],
              [0.1, 0.5],
              [-0.6, 0.5],
            ]),
          }
        };
      case 'stockdata/financials':
        data = {
          'currency': 'INR',
          'perShare': switch (request.url.queryParameters['symbol']) {
            'BROKEN.NS' => null,
            'LOSS.NS' => {'yearEnd': '2026-03-31', 'profit': -12.5, 'dividend': null, 'shares': 1e9},
            'MARUTI.NS' => {'yearEnd': '2026-03-31', 'profit': 1200, 'dividend': 140, 'shares': 3.1e8},
            _ => {'yearEnd': '2026-03-31', 'profit': 24.707, 'dividend': 10, 'shares': 3.6e9},
          },
          'years': [
            {'year': 2025, 'revenue': 2.5e12, 'profit': 5.0e11},
            {'year': 2026, 'revenue': 2.7e12, 'profit': 4.9e11}
          ],
          'incomeStatement': {'Total Revenue': '2,700'},
          'balanceSheet': {'Total Assets': '1,600'},
          'cashFlow': {'Free Cash Flow': '440'},
        };
      case 'stockdata/lesson':
        data = lesson();
      default:
        return http.Response('{"message":"off"}', 503);
    }
    return http.Response.bytes(utf8.encode(jsonEncode(data)), 200);
  }

  Future<AppState> state({bool signedIn = true, bool hindi = false, List<String> done = const []}) {
    SharedPreferences.setMockInitialValues({'hindi': hindi, 'done': done});
    FlutterSecureStorage.setMockInitialValues(signedIn ? {'token': 'secret'} : {});
    return AppState.load(Api(client: MockClient(_answer)));
  }
}
