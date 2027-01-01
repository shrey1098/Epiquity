import 'package:material_ui/material_ui.dart';

import '../core/app_state.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/theme.dart';

/// Six questions about one stock, from three kinds of evidence that can disagree. The last
/// two have no answer here, because only the reader knows it. Nothing is added up into a
/// score: a score would hide the disagreement, and would read as advice.
class Sides extends StatelessWidget {
  const Sides({super.key, required this.position, required this.price, required this.accounts});

  final Position position;
  final double price;

  /// Null when Yahoo has none.
  final Json? accounts;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final (i, (title, questions)) in [
          (
            context.t('The price', 'दाम'),
            [
              (context.t('Which way has it gone for months?', 'महीनों से किस ओर गया है?'), _trend(context)),
              (context.t('Did it move fast in the last few days?', 'क्या हाल के दिनों में तेज़ी से चला?'), _speed(context)),
            ]
          ),
          (
            context.t('The company', 'कंपनी'),
            [
              (context.t('Did its profit grow last year?', 'क्या पिछले साल मुनाफ़ा बढ़ा?'), _profit(context)),
              (context.t('How many years of profit does a share cost?', 'एक शेयर का दाम कितने साल के मुनाफ़े के बराबर है?'), _cost(context)),
            ]
          ),
          (
            context.t('You', 'आप'),
            [
              (context.t('Do you know why the price moved?', 'क्या आपको पता है कि दाम क्यों बदला?'), context.t('Only you can answer. Read the news first.', 'इसका जवाब सिर्फ़ आपके पास है। पहले ख़बरें पढ़ें।')),
              (context.t('When will you need this money?', 'यह पैसा आपको कब चाहिए?'), context.t('Only you can answer. If it’s soon, you may have to sell at a bad time.', 'इसका जवाब सिर्फ़ आपके पास है। जल्दी चाहिए, तो शायद ग़लत समय पर बेचना पड़े।')),
            ]
          ),
        ].indexed) ...[
          if (i > 0) const SizedBox(height: 22),
          Text(title, style: Type.heading),
          const SizedBox(height: 2),
          for (final (question, answer) in questions)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: context.c.line.withValues(alpha: 0.6)))),
              child: MergeSemantics(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(question, style: Type.body.copyWith(color: context.c.muted)),
                  Text(answer, style: Type.strong),
                ]),
              ),
            ),
        ],
      ]);

  String _tooNew(BuildContext context) => context.t('Too new to say', 'अभी नया है, कहना मुश्किल');

  String _trend(BuildContext context) => switch (position.trend.label) {
        'Up' => context.t('Up', 'ऊपर'),
        'Down' => context.t('Down', 'नीचे'),
        'Sideways' => context.t('Neither way', 'किसी ओर नहीं'),
        _ => _tooNew(context),
      };

  String _speed(BuildContext context) => switch (position.price.label) {
        'Overbought' => context.t('Yes, it rose fast', 'हाँ, तेज़ी से चढ़ा'),
        'Oversold' => context.t('Yes, it fell fast', 'हाँ, तेज़ी से गिरा'),
        'Normal' => context.t('No', 'नहीं'),
        _ => _tooNew(context),
      };

  String _profit(BuildContext context) {
    final years = List<Json>.from(accounts?['years'] ?? const []);
    if (years.isEmpty) return context.t('No accounts to show', 'हिसाब उपलब्ध नहीं है');
    final now = (years.last['profit'] as num).toDouble();
    if (now < 0) return context.t('It lost money', 'घाटा हुआ');
    if (years.length < 2) return context.t('It made a profit. There is no earlier year to compare.', 'मुनाफ़ा हुआ। तुलना के लिए पिछला साल उपलब्ध नहीं है।');
    final before = (years[years.length - 2]['profit'] as num).toDouble();
    if (before <= 0) return context.t('Yes, after a loss the year before', 'हाँ, उससे पहले साल घाटा था');
    final change = (now / before - 1) * 100;
    final size = '${change.abs().toStringAsFixed(change.abs() < 10 ? 1 : 0)}%';
    return change >= 0 ? context.t('Yes, by $size', 'हाँ, $size') : context.t('No, it fell $size', 'नहीं, $size घटा');
  }

  String _cost(BuildContext context) {
    final profit = (accounts?['perShare']?['profit'] as num?)?.toDouble();
    if (profit == null) return context.t('No accounts to show', 'हिसाब उपलब्ध नहीं है');
    if (profit <= 0) return context.t('There was no profit to compare with', 'तुलना के लिए मुनाफ़ा नहीं हुआ');
    final years = price / profit;
    final count = years < 10 ? years.toStringAsFixed(1) : whole(years);
    return context.t('$count years', '$count साल');
  }
}
