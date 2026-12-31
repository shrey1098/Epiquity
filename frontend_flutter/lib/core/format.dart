import 'package:intl/intl.dart';

final _rupees = NumberFormat('#,##,##0.00', 'en_IN');
final _whole = NumberFormat('#,##,##0', 'en_IN');

String rupees(num value) => _rupees.format(value);

String signed(num value, [String suffix = '']) =>
    '${value < 0 ? '−' : '+'}${_rupees.format(value.abs())}$suffix';

/// Large amounts the way Indian readers say them. Some companies report in dollars.
String amount(num value, String currency, {required bool hindi}) {
  final sign = value < 0 ? '−' : '';
  final v = value.abs();
  if (currency != 'INR') {
    final symbol = currency == 'USD' ? r'$' : '$currency ';
    return v >= 1e9 ? '$sign$symbol${(v / 1e9).toStringAsFixed(1)}B' : '$sign$symbol${(v / 1e6).toStringAsFixed(0)}M';
  }
  final crore = v / 1e7;
  return crore >= 1e5
      ? '$sign₹${(crore / 1e5).toStringAsFixed(1)} ${hindi ? 'लाख करोड़' : 'lakh cr'}'
      : '$sign₹${_whole.format(crore)} ${hindi ? 'करोड़' : 'cr'}';
}

const _hindiMonths = ['जन', 'फ़र', 'मार्च', 'अप्रैल', 'मई', 'जून', 'जुल', 'अग', 'सित', 'अक्टू', 'नव', 'दिस'];

String day(DateTime date, {required bool hindi}) =>
    hindi ? '${date.day} ${_hindiMonths[date.month - 1]} ${date.year}' : DateFormat('d MMM yyyy').format(date);

/// NSE hours: Monday to Friday, 9:15 to 15:30 in India.
bool marketOpen(DateTime now) {
  final ist = now.toUtc().add(const Duration(hours: 5, minutes: 30));
  final minutes = ist.hour * 60 + ist.minute;
  return ist.weekday <= DateTime.friday && minutes >= 9 * 60 + 15 && minutes < 15 * 60 + 30;
}

String whole(num value) => _whole.format(value);

String monthOf(DateTime date, {required bool hindi}) =>
    hindi ? '${_hindiMonths[date.month - 1]} ${date.year}' : DateFormat('MMMM yyyy').format(date);
