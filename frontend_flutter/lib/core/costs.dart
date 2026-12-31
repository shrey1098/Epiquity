/// What it costs to buy shares and sell them on another day, on NSE, with a broker that
/// charges nothing itself. Checked in December 2026. These change: look at them again
/// after every Budget (1 February).
library;

/// Securities transaction tax, on the way in and on the way out.
const transactionTax = 0.001;

/// Stamp duty, only when buying.
const stampDuty = 0.00015;

/// The exchange and SEBI, both ways, with 18% GST. Sources differ on the last digit, which
/// is less than a rupee on ₹10,000.
const exchangeFees = 0.000031 * 1.18;

/// The demat charge for each sale. Brokers ask about ₹13 to ₹16, with GST.
const dematFee = 15.0;

/// Tax on a profit. "Short" is a share held for 12 months or less.
const shortTermTax = 0.20, longTermTax = 0.125, longTermFree = 125000.0;

double roundTrip(double amount) => amount * (2 * transactionTax + stampDuty + 2 * exchangeFees) + dematFee;

/// What is left of [amount] after buying and selling all of it [times] times, at a price
/// that never moves.
double leftAfter(double amount, int times) {
  for (var i = 0; i < times; i++) {
    amount -= roundTrip(amount);
  }
  return amount;
}

double taxOn(double profit, {required bool long}) =>
    long ? (profit - longTermFree).clamp(0, double.infinity) * longTermTax : profit * shortTermTax;
