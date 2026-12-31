import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/api.dart';
import '../core/app_state.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import 'stock_screen.dart';

void openSearch(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SearchScreen(), fullscreenDialog: true));

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  Timer? _wait;
  String _text = '';

  List<Stock> _found = Stock.popular;
  ApiException? _problem;

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  void _changed(String value) {
    _text = value.trim();
    _wait?.cancel();
    if (_text.isEmpty) {
      setState(() => _found = Stock.popular);
    } else {
      _wait = Timer(const Duration(milliseconds: 250), _search);
    }
  }

  Future<void> _search() async {
    final text = _text;
    setState(() => _problem = null);
    try {
      final found = await context.appNow.api.search(text);
      // A slow answer must not replace a newer one
      if (mounted && text == _text) setState(() => _found = found);
    } on ApiException catch (e) {
      if (mounted && text == _text) setState(() => _problem = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final found = _found;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(gutter, 12, gutter, 8),
                child: Row(children: [
                  Expanded(
                    child: TextField(
                      autofocus: true,
                      onChanged: _changed,
                      textInputAction: TextInputAction.search,
                      style: Type.title.copyWith(color: c.text),
                      decoration: InputDecoration(
                        hintText: context.t('Company or symbol', 'कंपनी या सिंबल'),
                        hintStyle: Type.title.copyWith(color: c.muted),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  RoundButton(icon: Icons.close_rounded, label: context.t('Close', 'बंद करें'), onTap: () => Navigator.of(context).pop()),
                ]),
              ),
              Container(height: 1, color: c.line),
              Expanded(
                child: _problem != null
                    ? Padding(padding: const EdgeInsets.all(gutter), child: Problem(error: _problem!, onRetry: _search))
                    : found.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(gutter),
                            child: Text(
                              context.t('Nothing on NSE matches “$_text”. Try part of the company’s name.',
                                  'NSE पर “$_text” से कुछ नहीं मिला। कंपनी के नाम का कोई हिस्सा लिखकर देखें।'),
                              style: Type.body,
                            ),
                          )
                        : ListView(
                            padding: const EdgeInsets.fromLTRB(gutter, 10, gutter, 40),
                            children: [
                              if (_text.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  child: Text(context.t('Well-known companies', 'जानी-मानी कंपनियाँ'), style: Type.small.copyWith(color: c.muted)),
                                ),
                              for (final stock in found)
                                Tappable(
                                  onTap: () => openStock(context, stock),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 11),
                                    child: Row(children: [
                                      Expanded(
                                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                          Text(stock.name, style: Type.heading, maxLines: 1, overflow: TextOverflow.ellipsis),
                                          Text(stock.ticker, style: Type.small.copyWith(color: c.muted)),
                                        ]),
                                      ),
                                      Icon(Icons.chevron_right_rounded, color: c.muted),
                                    ]),
                                  ),
                                ),
                            ],
                          ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
