import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../core/ride.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import '../widgets/hold_ride.dart';

/// NIFTY 50 closing prices from July 2019, through the fall of 2020. They ship with the app
/// so that the first screen works before anyone has an account or a connection.
Future<List<Day>> niftyDays() async => [
      for (final MapEntry(:key, :value) in (jsonDecode(await rootBundle.loadString('assets/nifty.json')) as Json).entries)
        (DateTime.parse(key), (value as num).toDouble()),
    ];

void openHold(BuildContext context, Stock stock) => Navigator.of(context)
    .push(MaterialPageRoute<void>(builder: (_) => HoldScreen(stock), fullscreenDialog: true));

/// The ride on one stock's last five years.
class HoldScreen extends StatelessWidget {
  const HoldScreen(this.stock, {super.key});
  final Stock stock;

  @override
  Widget build(BuildContext context) {
    Widget close(Color? sky) => Align(
          alignment: Alignment.centerRight,
          child: RoundButton(icon: Icons.close_rounded, label: context.t('Close', 'बंद करें'), on: sky, onTap: () => Navigator.of(context).pop()),
        );
    Widget plain(Widget child) => SafeArea(
          child: PageColumn(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const SizedBox(height: 10), close(null), const SizedBox(height: 20), child])),
        );
    return Scaffold(
      body: Loader<List<Day>>(
        load: () => context.appNow.api.history(stock.symbol, 1826),
        frame: plain,
        builder: (context, days) => days.length < 250
            ? plain(Text(
                context.t('${stock.ticker} is too new. This needs at least a year of prices.', '${stock.ticker} अभी नया है। इसके लिए कम से कम एक साल के दाम चाहिए।'),
                style: Type.title,
              ))
            : HoldRide(
                days: days,
                title: context.t('Can you hold ${stock.ticker}?', 'क्या आप ${stock.ticker} थाम सकते हैं?'),
                intro: context.t('You put in ₹10,000. Keep your thumb down to stay in. Let go to sell.',
                    'आपने ₹10,000 लगाए। बने रहने के लिए अँगूठा दबाए रखें। बेचने के लिए छोड़ दें।'),
                name: stock.name,
                top: close,
                actions: const [],
              ),
      ),
    );
  }
}
