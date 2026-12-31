import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'models.dart';

/// Who is signed in, the language, the watchlist and lesson progress.
class AppState extends ChangeNotifier {
  AppState(this.api, this._prefs) {
    api.onSignedOut = signOut;
  }

  static const _secure = FlutterSecureStorage();

  final Api api;
  final SharedPreferences _prefs;

  static Future<AppState> load(Api api) async {
    final state = AppState(api, await SharedPreferences.getInstance());
    api.token = await _secure.read(key: 'token');
    return state;
  }

  bool get signedIn => api.token != null;

  Future<void> signedInWith(String token) async {
    api.token = token;
    await _secure.write(key: 'token', value: token);
    notifyListeners();
  }

  Future<void> signOut() async {
    api.token = null;
    _watchlist = null;
    await _secure.delete(key: 'token');
    notifyListeners();
  }

  bool get hindi => _prefs.getBool('hindi') ?? false;

  void toggleLanguage() {
    _prefs.setBool('hindi', !hindi);
    notifyListeners();
  }

  // Watchlist

  List<Stock>? _watchlist;
  List<Stock>? get watchlist => _watchlist;

  Future<void> loadWatchlist() async {
    _watchlist = await api.watchlist();
    notifyListeners();
  }

  bool watching(String symbol) => _watchlist?.any((s) => s.symbol == symbol) ?? false;

  /// Shows the change at once, and undoes it if the server refuses.
  Future<void> toggleWatch(Stock stock) async {
    final before = _watchlist ?? [];
    final remove = watching(stock.symbol);
    _watchlist = remove ? before.where((s) => s.symbol != stock.symbol).toList() : [...before, stock];
    notifyListeners();
    try {
      await (remove ? api.unwatch(stock.symbol) : api.watch(stock.symbol));
      if (!remove && stock.summary == null) await loadWatchlist();
    } on ApiException {
      _watchlist = before;
      notifyListeners();
      rethrow;
    }
  }

  // Lessons

  bool isDone(String lesson) => _prefs.getStringList('done')?.contains(lesson) ?? false;

  void markDone(String lesson) {
    if (isDone(lesson)) return;
    _prefs.setStringList('done', [...?_prefs.getStringList('done'), lesson]);
    notifyListeners();
  }

  int get guesses => _prefs.getInt('guesses') ?? 0;
  int get rightGuesses => _prefs.getInt('rightGuesses') ?? 0;
  int get rightSignals => _prefs.getInt('rightSignals') ?? 0;

  void addGuess({required bool right, required bool signalRight}) {
    _prefs.setInt('guesses', guesses + 1);
    if (right) _prefs.setInt('rightGuesses', rightGuesses + 1);
    if (signalRight) _prefs.setInt('rightSignals', rightSignals + 1);
    notifyListeners();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);
}

extension AppOf on BuildContext {
  AppState get app => dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// For use outside build, where a context must not subscribe.
  AppState get appNow => getInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// Text in the chosen language.
  String t(String en, String hi) => app.hindi ? hi : en;
}
