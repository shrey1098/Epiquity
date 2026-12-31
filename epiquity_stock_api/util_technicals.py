"""
Technical indicators and the Buy / Sell / Hold signal read from each one.

Every indicator returns {'value', 'status', 'reason': {'en', 'hi'}}. `status` is one
of Strong Buy, Buy, Hold, Sell, Strong Sell or No signal.

Thresholds must not depend on the share price: a stock at 50 and one at 5,000
have to be judged by the same rule.
"""
import math

import ta

from util_stocks import get_history

# Calendar days of history to load, so the averages inside weekly MACD and TSI have settled
HISTORY_DAYS = 3 * 365

# The slowest indicator (KST) needs 53 candles. With fewer, the ta library quietly
# substitutes the average price and returns a meaningless number.
MIN_CANDLES = 60

STRONG_BUY, BUY, HOLD = "Strong Buy", "Buy", "Hold"
SELL, STRONG_SELL, NO_SIGNAL = "Sell", "Strong Sell", "No signal"


def signal(value, status, en, hi):
    value = float(value)
    if not math.isfinite(value):
        return {"value": None, "status": NO_SIGNAL,
                "reason": {"en": "Not enough price history to calculate this.",
                           "hi": "इसे निकालने के लिए अभी पर्याप्त पुराना डेटा नहीं है।"}}
    return {"value": value, "status": status, "reason": {"en": en, "hi": hi}}


def by_sign(value, positive, negative):
    """Buy above zero, Sell below it. positive and negative are (English, Hindi)."""
    if value > 0:
        return signal(value, BUY, *positive)
    if value < 0:
        return signal(value, SELL, *negative)
    return signal(value, HOLD, "It is exactly at zero, so neither buyers nor sellers are ahead.",
                  "यह ठीक शून्य पर है, यानी न ख़रीदार आगे हैं, न बेचने वाले।")


def get_stock_tech(symbol):
    return analyse(get_history(symbol, HISTORY_DAYS))


def weekly(df):
    """Daily candles joined into weekly ones."""
    weeks = df.resample("W-FRI").agg(
        {"Open": "first", "High": "max", "Low": "min", "Close": "last", "Volume": "sum"}).dropna()
    # The current week is dated by its last day so far, not by a Friday still to come
    weeks.index = weeks.index[:-1].append(df.index[-1:])
    return weeks


def analyse(df):
    """
    All indicators for a frame of daily candles, oldest first.

    Trend is read from weekly candles and price from daily ones. On the same candles the
    two would say the same thing twice: any stock falling this month also looks oversold.
    """
    return {**evaluate(TREND, weekly(df)), **evaluate(PRICE, df), **evaluate(RISK, df)}


def evaluate(indicators, df):
    if len(df) < MIN_CANDLES:
        return {name: signal(math.nan, NO_SIGNAL, "", "") for name in indicators}
    candles = df["High"], df["Low"], df["Close"], df["Volume"]
    return {name: indicator(*candles) for name, indicator in indicators.items()}


# Momentum


def awesomeOscillator(high, low):
    ao = ta.momentum.awesome_oscillator(high, low)
    now, before = ao.iloc[-1], ao.iloc[-2]
    if now > 0 and now > before:
        return signal(now, BUY, "Recent prices are above the longer average, and the gap is growing.",
                      "हाल के दाम लंबे औसत से ऊपर हैं, और फ़ासला बढ़ रहा है।")
    if now < 0 and now < before:
        return signal(now, SELL, "Recent prices are below the longer average, and the gap is growing.",
                      "हाल के दाम लंबे औसत से नीचे हैं, और फ़ासला बढ़ रहा है।")
    return signal(now, HOLD, "Momentum is fading, so the current direction may not last.",
                  "रफ़्तार कम हो रही है, इसलिए मौजूदा दिशा शायद न टिके।")


def rsi_signal(rsi):
    if rsi <= 15:
        return signal(rsi, STRONG_BUY, "At 15 or less, the stock has been sold very heavily and may bounce back.",
                      "15 या उससे नीचे मतलब शेयर बहुत ज़्यादा बेचा गया है और वापस उछल सकता है।")
    if rsi <= 30:
        return signal(rsi, BUY, "At 30 or less, the stock looks oversold: it fell fast and may bounce back.",
                      "30 या उससे नीचे मतलब शेयर तेज़ी से गिरा है और वापस उछल सकता है।")
    if rsi >= 85:
        return signal(rsi, STRONG_SELL, "At 85 or more, the stock has been bought very heavily and may drop back.",
                      "85 या उससे ऊपर मतलब शेयर बहुत ज़्यादा ख़रीदा गया है और वापस गिर सकता है।")
    if rsi >= 70:
        return signal(rsi, SELL, "At 70 or more, the stock looks overbought: it rose fast and may drop back.",
                      "70 या उससे ऊपर मतलब शेयर तेज़ी से चढ़ा है और वापस गिर सकता है।")
    return signal(rsi, HOLD, "Between 30 and 70, the stock is neither overbought nor oversold.",
                  "30 और 70 के बीच मतलब शेयर न बहुत ज़्यादा ख़रीदा गया है, न बेचा गया है।")


def relativeStrengthIndex(close, window):
    return rsi_signal(ta.momentum.rsi(close, window).iloc[-1])


def rateOfChange(close):
    roc = ta.momentum.roc(close).iloc[-1]
    if roc >= 100:
        return signal(roc, SELL, "The price has at least doubled in 12 weeks, which rarely lasts.",
                      "दाम 12 हफ़्तों में दोगुना या उससे ज़्यादा हो गया है, जो कम ही टिकता है।")
    return by_sign(roc, ("The price is higher than it was 12 weeks ago.",
                         "दाम 12 हफ़्ते पहले से ऊपर है।"),
                   ("The price is lower than it was 12 weeks ago.",
                    "दाम 12 हफ़्ते पहले से नीचे है।"))


def stochastic_signal(so):
    if so <= 30:
        return signal(so, BUY, "The price is near the bottom of its 14-day range and may bounce back.",
                      "दाम अपने 14 दिन के दायरे के निचले हिस्से में है और वापस उछल सकता है।")
    if so >= 70:
        return signal(so, SELL, "The price is near the top of its 14-day range and may drop back.",
                      "दाम अपने 14 दिन के दायरे के ऊपरी हिस्से में है और वापस गिर सकता है।")
    return signal(so, HOLD, "The price is near the middle of its 14-day range.",
                  "दाम अपने 14 दिन के दायरे के बीच में है।")


def stochasticOscillator(high, low, close):
    return stochastic_signal(ta.momentum.stoch(high, low, close).iloc[-1])


def trueStrengthIndex(close):
    tsi = ta.momentum.tsi(close).iloc[-1]
    if tsi >= 5:
        return signal(tsi, BUY, "At 5 or more, the smoothed trend of weekly price changes is upward.",
                      "5 या उससे ऊपर मतलब हर हफ़्ते के बदलावों का औसत रुझान ऊपर की ओर है।")
    if tsi <= -5:
        return signal(tsi, SELL, "At -5 or less, the smoothed trend of weekly price changes is downward.",
                      "-5 या उससे नीचे मतलब हर हफ़्ते के बदलावों का औसत रुझान नीचे की ओर है।")
    return signal(tsi, HOLD, "Between -5 and 5, there is no clear trend.",
                  "-5 और 5 के बीच मतलब कोई साफ़ रुझान नहीं है।")


def ultimateOscillator(high, low, close):
    uo = ta.momentum.ultimate_oscillator(high, low, close).iloc[-1]
    if uo <= 30:
        return signal(uo, BUY, "At 30 or less, the stock looks oversold over 7, 14 and 28 days.",
                      "30 या उससे नीचे मतलब 7, 14 और 28 दिनों में शेयर ज़्यादा बेचा गया है।")
    if uo >= 70:
        return signal(uo, SELL, "At 70 or more, the stock looks overbought over 7, 14 and 28 days.",
                      "70 या उससे ऊपर मतलब 7, 14 और 28 दिनों में शेयर ज़्यादा ख़रीदा गया है।")
    return signal(uo, HOLD, "Between 30 and 70, the stock is neither overbought nor oversold.",
                  "30 और 70 के बीच मतलब शेयर न बहुत ज़्यादा ख़रीदा गया है, न बेचा गया है।")


def williamsR(high, low, close):
    # Runs from -100 (at the 14-day low) to 0 (at the 14-day high)
    wr = ta.momentum.williams_r(high, low, close).iloc[-1]
    if wr >= -20:
        return signal(wr, SELL, "At -20 or more, the price is close to its 14-day high and looks overbought.",
                      "-20 या उससे ऊपर मतलब दाम 14 दिन के सबसे ऊँचे स्तर के पास है और महँगा लग रहा है।")
    if wr <= -80:
        return signal(wr, BUY, "At -80 or less, the price is close to its 14-day low and looks oversold.",
                      "-80 या उससे नीचे मतलब दाम 14 दिन के सबसे निचले स्तर के पास है और ज़्यादा बेचा गया लग रहा है।")
    return signal(wr, HOLD, "Between -80 and -20, the stock is neither overbought nor oversold.",
                  "-80 और -20 के बीच मतलब शेयर न बहुत ज़्यादा ख़रीदा गया है, न बेचा गया है।")


# Volume


def accumulationDistribution(high, low, close, volume):
    # The level depends on where the data starts, so only its direction means anything
    adi = ta.volume.acc_dist_index(high, low, close, volume)
    now, before = adi.iloc[-1], adi.iloc[-7]
    if now > before:
        return signal(now, BUY, "The line rose over the last six weeks: more volume in weeks that closed strong.",
                      "पिछले छह हफ़्तों में यह लाइन चढ़ी: मज़बूत बंद होने वाले हफ़्तों में ज़्यादा सौदे हुए।")
    if now < before:
        return signal(now, SELL, "The line fell over the last six weeks: more volume in weeks that closed weak.",
                      "पिछले छह हफ़्तों में यह लाइन गिरी: कमज़ोर बंद होने वाले हफ़्तों में ज़्यादा सौदे हुए।")
    return signal(now, HOLD, "The line has not moved over the last six weeks.", "पिछले छह हफ़्तों में यह लाइन वहीं की वहीं रही।")


def money_flow_signal(cmf):
    # Runs from -1 to 1
    if cmf >= 0.05:
        return signal(cmf, BUY, "At 0.05 or more, money has been flowing into the stock over 20 weeks.",
                      "0.05 या उससे ऊपर मतलब 20 हफ़्तों से शेयर में पैसा आ रहा है।")
    if cmf <= -0.05:
        return signal(cmf, SELL, "At -0.05 or less, money has been flowing out of the stock over 20 weeks.",
                      "-0.05 या उससे नीचे मतलब 20 हफ़्तों से शेयर से पैसा निकल रहा है।")
    return signal(cmf, HOLD, "Close to zero, buying and selling pressure are balanced.",
                  "शून्य के पास मतलब ख़रीद और बिक्री का दबाव बराबर है।")


def chaikinMoneyFlow(high, low, close, volume):
    return money_flow_signal(ta.volume.chaikin_money_flow(high, low, close, volume).iloc[-1])


def easeOfMovement(high, low, volume):
    emv = ta.volume.sma_ease_of_movement(high, low, volume).iloc[-1]
    return by_sign(emv, ("The price has been rising easily, without needing heavy volume.",
                         "दाम आसानी से चढ़ रहा है, इसके लिए भारी सौदों की ज़रूरत नहीं पड़ रही।"),
                   ("The price has been falling easily, without needing heavy volume.",
                    "दाम आसानी से गिर रहा है, इसके लिए भारी सौदों की ज़रूरत नहीं पड़ रही।"))


def forceIndex(close, volume):
    fi = ta.volume.force_index(close, volume).iloc[-1]
    return by_sign(fi, ("Price moves weighted by volume show buyers in control.",
                        "दाम और सौदों को साथ देखें तो ख़रीदार हावी हैं।"),
                   ("Price moves weighted by volume show sellers in control.",
                    "दाम और सौदों को साथ देखें तो बेचने वाले हावी हैं।"))


# Volatility


def averageTrueRange(high, low, close):
    # Says how much the price moves, never which way, so it must not vote Buy or Sell
    atr = ta.volatility.average_true_range(high, low, close).iloc[-1]
    percent = atr / close.iloc[-1] * 100
    return signal(atr, NO_SIGNAL, f"The price typically moves {percent:.1f}% a day. This measures risk, not direction.",
                  f"दाम आम तौर पर एक दिन में {percent:.1f}% हिलता है। यह जोखिम बताता है, दिशा नहीं।")


def donchian_signal(position):
    if position >= 95:
        return signal(position, STRONG_SELL, "The price is at the top of its 20-day range and may drop back.",
                      "दाम अपने 20 दिन के दायरे की छत पर है और वापस गिर सकता है।")
    if position >= 80:
        return signal(position, SELL, "The price is near the top of its 20-day range and may drop back.",
                      "दाम अपने 20 दिन के दायरे की छत के पास है और वापस गिर सकता है।")
    if position <= 5:
        return signal(position, STRONG_BUY, "The price is at the bottom of its 20-day range and may bounce back.",
                      "दाम अपने 20 दिन के दायरे के फ़र्श पर है और वापस उछल सकता है।")
    if position <= 20:
        return signal(position, BUY, "The price is near the bottom of its 20-day range and may bounce back.",
                      "दाम अपने 20 दिन के दायरे के फ़र्श के पास है और वापस उछल सकता है।")
    return signal(position, HOLD, "The price is away from both ends of its 20-day range.",
                  "दाम अपने 20 दिन के दायरे के दोनों सिरों से दूर है।")


def donchian_position(high, low, close):
    """Where the price sits in its 20-day range: 0 = at the low, 100 = at the high."""
    upper = ta.volatility.donchian_channel_hband(high, low, close)
    lower = ta.volatility.donchian_channel_lband(high, low, close)
    # A price that has not moved in 20 days is in the middle
    return ((close - lower) / (upper - lower) * 100).where(upper != lower, 50).where(upper.notna())


def donchianChannel(high, low, close):
    return donchian_signal(donchian_position(high, low, close).iloc[-1])


# Trend


def commodityChannelIndex(high, low, close):
    cci = ta.trend.cci(high, low, close).iloc[-1]
    if cci >= 100:
        return signal(cci, SELL, "At 100 or more, the price is unusually far above its average and may drop back.",
                      "100 या उससे ऊपर मतलब दाम अपने औसत से असामान्य रूप से ऊपर है और वापस गिर सकता है।")
    if cci <= -100:
        return signal(cci, BUY, "At -100 or less, the price is unusually far below its average and may bounce back.",
                      "-100 या उससे नीचे मतलब दाम अपने औसत से असामान्य रूप से नीचे है और वापस उछल सकता है।")
    return signal(cci, HOLD, "Between -100 and 100, the price is within its usual distance from average.",
                  "-100 और 100 के बीच मतलब दाम औसत से अपनी सामान्य दूरी पर है।")


def kstOscillator(close):
    kst = ta.trend.kst(close).iloc[-1]
    average = ta.trend.kst_sig(close).iloc[-1]
    if kst > average:
        return signal(kst, BUY, "Combined momentum over four time spans is above its own average.",
                      "चार अलग-अलग अवधियों की मिली-जुली रफ़्तार अपने औसत से ऊपर है।")
    if kst < average:
        return signal(kst, SELL, "Combined momentum over four time spans is below its own average.",
                      "चार अलग-अलग अवधियों की मिली-जुली रफ़्तार अपने औसत से नीचे है।")
    return signal(kst, HOLD, "Momentum is level with its own average.", "रफ़्तार अपने औसत के बराबर है।")


def macd_signal(macd, average):
    if macd > average:
        return signal(macd, BUY, "MACD is above its signal line: upward momentum is building.",
                      "MACD अपनी सिग्नल लाइन से ऊपर है: ऊपर की रफ़्तार बन रही है।")
    if macd < average:
        return signal(macd, SELL, "MACD is below its signal line: downward momentum is building.",
                      "MACD अपनी सिग्नल लाइन से नीचे है: नीचे की रफ़्तार बन रही है।")
    return signal(macd, HOLD, "MACD is level with its signal line.", "MACD अपनी सिग्नल लाइन के बराबर है।")


def movingAverageConvergenceDivergence(close):
    return macd_signal(ta.trend.macd(close).iloc[-1], ta.trend.macd_signal(close).iloc[-1])


# Follow the direction the price has been moving in for months: Buy means it is going up
TREND = {
    "MACD": lambda high, low, close, volume: movingAverageConvergenceDivergence(close),
    "Chaikin Money Flow": chaikinMoneyFlow,
    "Rate Of Change": lambda high, low, close, volume: rateOfChange(close),
    "True Strength Index": lambda high, low, close, volume: trueStrengthIndex(close),
    "Awesome Oscillator": lambda high, low, close, volume: awesomeOscillator(high, low),
    "KST Oscillator": lambda high, low, close, volume: kstOscillator(close),
    "Accumulation Distribution": accumulationDistribution,
    "Force Index": lambda high, low, close, volume: forceIndex(close, volume),
    "Ease Of Movement": lambda high, low, close, volume: easeOfMovement(high, low, volume),
}

# Expect a stretched price to snap back: Buy means it fell too fast, Sell that it rose too fast
PRICE = {
    "Relative Strength Index": lambda high, low, close, volume: relativeStrengthIndex(close, 14),
    "Stochastic Oscillator": lambda high, low, close, volume: stochasticOscillator(high, low, close),
    "Donchian Channel": lambda high, low, close, volume: donchianChannel(high, low, close),
    "Williams R%": lambda high, low, close, volume: williamsR(high, low, close),
    "Commodity Channel Index": lambda high, low, close, volume: commodityChannelIndex(high, low, close),
    "Ultimate Oscillator": lambda high, low, close, volume: ultimateOscillator(high, low, close),
}

RISK = {
    "Average True Range": lambda high, low, close, volume: averageTrueRange(high, low, close),
}

INDICATORS = {**TREND, **PRICE, **RISK}
