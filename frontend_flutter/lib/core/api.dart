import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';
import 'models.dart';

class ApiException implements Exception {
  const ApiException(this.status, this.message);

  /// 0 when the server could not be reached.
  final int status;
  final String? message;
}

class Api {
  Api({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  String? token;

  /// Called when the server no longer accepts the token.
  void Function()? onSignedOut;

  Future<dynamic> _send(String method, String path, {Map<String, String>? query, Json? body}) async {
    final request = http.Request(method, Uri.parse('$apiUrl/api/$path').replace(queryParameters: query));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final http.Response response;
    try {
      response = await http.Response.fromStream(await _client.send(request).timeout(const Duration(seconds: 25)));
    } catch (_) {
      throw const ApiException(0, null);
    }
    dynamic data;
    try {
      data = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      data = null;
    }
    if (response.statusCode >= 400) {
      if (response.statusCode == 401 && token != null) onSignedOut?.call();
      throw ApiException(response.statusCode, data is Map ? (data['message'] ?? data['error'])?.toString() : null);
    }
    return data;
  }

  Future<String> register(String name, String email, String password) async =>
      (await _send('POST', 'register/email', body: {'username': name, 'email': email, 'password': password}))['apiToken'];

  Future<String> signIn(String email, String password) async =>
      (await _send('POST', 'register/login', body: {'email': email, 'password': password}))['apiToken'];

  Future<bool> googleEnabled() async => (await _send('GET', 'register/methods'))['google'] == true;

  Future<List<Stock>> search(String text) async =>
      [for (final j in await _send('GET', 'search', query: {'q': text})) Stock.fromSearch(j)];

  Future<List<Stock>> watchlist() async => [for (final j in await _send('GET', 'watchlist')) Stock.fromWatchlist(j)];

  Future<void> watch(String symbol) => _send('POST', 'watchlist', body: {'yahooFinanceSymbol': symbol});

  Future<void> unwatch(String symbol) => _send('DELETE', 'watchlist', body: {'yahooFinanceSymbol': symbol});

  Future<Price> price(String symbol) async => Price((await _stock('price', symbol))['price']);

  Future<Summary> summary(String symbol) async => Summary(await _stock('summary', symbol));

  Future<Json> details(String symbol) async => await _stock('allinfo', symbol);

  /// Null for an index, a very new company, or one whose accounts Yahoo does not have.
  Future<Json?> accounts(String symbol) async {
    try {
      return await _stock('financials', symbol);
    } on ApiException catch (e) {
      if (e.status == 404) return null;
      rethrow;
    }
  }

  /// Null when there are no yearly accounts.
  Future<PerShare?> perShare(Stock stock) async {
    final [books as Json?, now as Price] = await Future.wait([accounts(stock.symbol), price(stock.symbol)]);
    final Json? share = books?['perShare'];
    return share == null ? null : PerShare(stock, now.value, share);
  }

  Future<LessonData> lesson(String symbol, String indicator) async =>
      LessonData(await _stock('lesson', symbol, {'indicator': indicator}));

  Future<List<Json>> news(String symbol) async =>
      List<Json>.from(await _send('GET', 'getnews', query: {'symbol': symbol}));

  Future<List<(DateTime, double)>> history(String symbol, int days) async {
    final Json data = await _stock('pricerange', symbol, {'range': '$days', 'close': 'true'});
    return [for (final e in data.entries) (DateTime.parse(e.key), (e.value as num).toDouble())];
  }

  Future<dynamic> _stock(String path, String symbol, [Map<String, String> query = const {}]) =>
      _send('GET', 'stockdata/$path', query: {'symbol': symbol, ...query});
}
