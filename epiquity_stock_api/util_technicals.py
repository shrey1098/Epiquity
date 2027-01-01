"""
Technical indicators and what each one reads.

A status says what the price has done, never what to do or what comes next. Keep it that
way: SEBI treats a named share with a hint about its future price as advice.

Every indicator returns {'value', 'status', 'reason': {'en', 'hi'}}. Trend
indicators read Up, Flat or Down. Price indicators read Very low, Low, Middle, High or
Very high. Both can be No reading.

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

# What a trend indicator can read, and what a price indicator can read
UP, FLAT, DOWN = "Up", "Flat", "Down"
VERY_LOW, LOW, MIDDLE, HIGH, VERY_HIGH = "Very low", "Low", "Middle", "High", "Very high"
NO_READING = "No reading"


def signal(value, status, en, hi):
    value = float(value)
    if not math.isfinite(value):
        return {"value": None, "status": NO_READING,
                "reason": {"en": "Not enough price history to calculate this.",
                           "hi": "इसे निकालने के लिए अभी पर्याप्त पुराना डेटा नहीं है।"}}
    return {"value": value, "status": status, "reason": {"en": en, "hi": hi}}


def by_sign(value, positive, negative):
    """Up above zero, Down below it. positive and negative are (English, Hindi)."""
    if value > 0:
        return signal(value, UP, *positive)
    if value < 0:
        return signal(value, DOWN, *negative)
    return signal(value, FLAT, "It is exactly at zero, so neither buyers nor sellers are ahead.",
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
        return {name: signal(math.nan, NO_READING, "", "") for name in indicators}
    candles = df["High"], df["Low"], df["Close"], df["Volume"]
    return {name: indicator(*candles) for name, indicator in indicators.items()}


# Momentum


def awesomeOscillator(high, low):
    ao = ta.momentum.awesome_oscillator(high, low)
    now, before = ao.iloc[-1], ao.iloc[-2]
    if now > 0 and now > before:
        return signal(now, UP, "Recent prices are above the longer average, and the gap is growing.",
                      "हाल के दाम लंबे औसत से ऊपर हैं, और फ़ासला बढ़ रहा है।")
    if now < 0 and now < before:
        return signal(now, DOWN, "Recent prices are below the longer average, and the gap is growing.",
                      "हाल के दाम लंबे औसत से नीचे हैं, और फ़ासला बढ़ रहा है।")
    return signal(now, FLAT, "The move is losing speed.",
                  "चाल की रफ़्तार कम हो रही है।")


def rsi_signal(rsi):
    if rsi <= 15:
        return signal(rsi, VERY_LOW, "At 15 or less, the stock has been sold very heavily.",
                      "15 या उससे नीचे मतलब शेयर बहुत ज़्यादा बेचा गया है।")
    if rsi <= 30:
        return signal(rsi, LOW, "At 30 or less, the price fell fast. Traders call this oversold.",
                      "30 या उससे नीचे मतलब दाम तेज़ी से गिरा है। इसे “ओवरसोल्ड” कहते हैं।")
    if rsi >= 85:
        return signal(rsi, VERY_HIGH, "At 85 or more, the stock has been bought very heavily.",
                      "85 या उससे ऊपर मतलब शेयर बहुत ज़्यादा ख़रीदा गया है।")
    if rsi >= 70:
        return signal(rsi, HIGH, "At 70 or more, the price rose fast. Traders call this overbought.",
                      "70 या उससे ऊपर मतलब दाम तेज़ी से चढ़ा है। इसे “ओवरबॉट” कहते हैं।")
    return signal(rsi, MIDDLE, "Between 30 and 70, the stock is neither overbought nor oversold.",
                  "30 और 70 के बीच मतलब शेयर न बहुत ज़्यादा ख़रीदा गया है, न बेचा गया है।")


def relativeStrengthIndex(close, window):
    return rsi_signal(ta.momentum.rsi(close, window).iloc[-1])


def rateOfChange(close):
    roc = ta.momentum.roc(close).iloc[-1]
    if roc >= 100:
        return signal(roc, UP, "The price has at least doubled in 12 weeks.",
                      "दाम 12 हफ़्तों में दोगुना या उससे ज़्यादा हो गया है।")
    return by_sign(roc, ("The price is higher than it was 12 weeks ago.",
                         "दाम 12 हफ़्ते पहले से ऊपर है।"),
                   ("The price is lower than it was 12 weeks ago.",
                    "दाम 12 हफ़्ते पहले से नीचे है।"))


def stochastic_signal(so):
    if so <= 30:
        return signal(so, LOW, "The price is near the bottom of its 14-day range.",
                      "दाम अपने 14 दिन के दायरे के निचले हिस्से में है।")
    if so >= 70:
        return signal(so, HIGH, "The price is near the top of its 14-day range.",
                      "दाम अपने 14 दिन के दायरे के ऊपरी हिस्से में है।")
    return signal(so, MIDDLE, "The price is near the middle of its 14-day range.",
                  "दाम अपने 14 दिन के दायरे के बीच में है।")


def stochasticOscillator(high, low, close):
    return stochastic_signal(ta.momentum.stoch(high, low, close).iloc[-1])


def trueStrengthIndex(close):
    tsi = ta.momentum.tsi(close).iloc[-1]
    if tsi >= 5:
        return signal(tsi, UP, "At 5 or more, the smoothed trend of weekly price changes is upward.",
                      "5 या उससे ऊपर मतलब हर हफ़्ते के बदलावों का औसत रुझान ऊपर की ओर है।")
    if tsi <= -5:
        return signal(tsi, DOWN, "At -5 or less, the smoothed trend of weekly price changes is downward.",
                      "-5 या उससे नीचे मतलब हर हफ़्ते के बदलावों का औसत रुझान नीचे की ओर है।")
    return signal(tsi, FLAT, "Between -5 and 5, there is no clear trend.",
                  "-5 और 5 के बीच मतलब कोई साफ़ रुझान नहीं है।")


def ultimateOscillator(high, low, close):
    uo = ta.momentum.ultimate_oscillator(high, low, close).iloc[-1]
    if uo <= 30:
        return signal(uo, LOW, "At 30 or less, the stock looks oversold over 7, 14 and 28 days.",
                      "30 या उससे नीचे मतलब 7, 14 और 28 दिनों में शेयर ज़्यादा बेचा गया है।")
    if uo >= 70:
        return signal(uo, HIGH, "At 70 or more, the stock looks overbought over 7, 14 and 28 days.",
                      "70 या उससे ऊपर मतलब 7, 14 और 28 दिनों में शेयर ज़्यादा ख़रीदा गया है।")
    return signal(uo, MIDDLE, "Between 30 and 70, the stock is neither overbought nor oversold.",
                  "30 और 70 के बीच मतलब शेयर न बहुत ज़्यादा ख़रीदा गया है, न बेचा गया है।")


def williamsR(high, low, close):
    # Runs from -100 (at the 14-day low) to 0 (at the 14-day high)
    wr = ta.momentum.williams_r(high, low, close).iloc[-1]
    if wr >= -20:
        return signal(wr, HIGH, "At -20 or more, the price is close to its 14-day high and looks overbought.",
                      "-20 या उससे ऊपर मतलब दाम 14 दिन के सबसे ऊँचे स्तर के पास है और महँगा लग रहा है।")
    if wr <= -80:
        return signal(wr, LOW, "At -80 or less, the price is close to its 14-day low and looks oversold.",
                      "-80 या उससे नीचे मतलब दाम 14 दिन के सबसे निचले स्तर के पास है और ज़्यादा बेचा गया लग रहा है।")
    return signal(wr, MIDDLE, "Between -80 and -20, the stock is neither overbought nor oversold.",
                  "-80 और -20 के बीच मतलब शेयर न बहुत ज़्यादा ख़रीदा गया है, न बेचा गया है।")


# Volume


def accumulationDistribution(high, low, close, volume):
    # The level depends on where the data starts, so only its direction means anything
    adi = ta.volume.acc_dist_index(high, low, close, volume)
    now, before = adi.iloc[-1], adi.iloc[-7]
    if now > before:
        return signal(now, UP, "The line rose over the last six weeks: more volume in weeks that closed strong.",
                      "पिछले छह हफ़्तों में यह लाइन चढ़ी: मज़बूत बंद होने वाले हफ़्तों में ज़्यादा सौदे हुए।")
    if now < before:
        return signal(now, DOWN, "The line fell over the last six weeks: more volume in weeks that closed weak.",
                      "पिछले छह हफ़्तों में यह लाइन गिरी: कमज़ोर बंद होने वाले हफ़्तों में ज़्यादा सौदे हुए।")
    return signal(now, FLAT, "The line has not moved over the last six weeks.", "पिछले छह हफ़्तों में यह लाइन वहीं की वहीं रही।")


def money_flow_signal(cmf):
    # Runs from -1 to 1
    if cmf >= 0.05:
        return signal(cmf, UP, "At 0.05 or more, money has been flowing into the stock over 20 weeks.",
                      "0.05 या उससे ऊपर मतलब 20 हफ़्तों से शेयर में पैसा आ रहा है।")
    if cmf <= -0.05:
        return signal(cmf, DOWN, "At -0.05 or less, money has been flowing out of the stock over 20 weeks.",
                      "-0.05 या उससे नीचे मतलब 20 हफ़्तों से शेयर से पैसा निकल रहा है।")
    return signal(cmf, FLAT, "Close to zero, buying and selling pressure are balanced.",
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
    # Says how much the price moves, never which way, so it must not vote
    atr = ta.volatility.average_true_range(high, low, close).iloc[-1]
    percent = atr / close.iloc[-1] * 100
    return signal(atr, NO_READING, f"The price typically moves {percent:.1f}% a day. This measures risk, not direction.",
                  f"दाम आम तौर पर एक दिन में {percent:.1f}% हिलता है। यह जोखिम बताता है, दिशा नहीं।")


def donchian_signal(position):
    if position >= 95:
        return signal(position, VERY_HIGH, "The price is at the top of its 20-day range.",
                      "दाम अपने 20 दिन के दायरे की छत पर है।")
    if position >= 80:
        return signal(position, HIGH, "The price is near the top of its 20-day range.",
                      "दाम अपने 20 दिन के दायरे की छत के पास है।")
    if position <= 5:
        return signal(position, VERY_LOW, "The price is at the bottom of its 20-day range.",
                      "दाम अपने 20 दिन के दायरे के फ़र्श पर है।")
    if position <= 20:
        return signal(position, LOW, "The price is near the bottom of its 20-day range.",
                      "दाम अपने 20 दिन के दायरे के फ़र्श के पास है।")
    return signal(position, MIDDLE, "The price is away from both ends of its 20-day range.",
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
        return signal(cci, HIGH, "At 100 or more, the price is unusually far above its average.",
                      "100 या उससे ऊपर मतलब दाम अपने औसत से असामान्य रूप से ऊपर है।")
    if cci <= -100:
        return signal(cci, LOW, "At -100 or less, the price is unusually far below its average.",
                      "-100 या उससे नीचे मतलब दाम अपने औसत से असामान्य रूप से नीचे है।")
    return signal(cci, MIDDLE, "Between -100 and 100, the price is within its usual distance from average.",
                  "-100 और 100 के बीच मतलब दाम औसत से अपनी सामान्य दूरी पर है।")


def kstOscillator(close):
    kst = ta.trend.kst(close).iloc[-1]
    average = ta.trend.kst_sig(close).iloc[-1]
    if kst > average:
        return signal(kst, UP, "Combined momentum over four time spans is above its own average.",
                      "चार अलग-अलग अवधियों की मिली-जुली रफ़्तार अपने औसत से ऊपर है।")
    if kst < average:
        return signal(kst, DOWN, "Combined momentum over four time spans is below its own average.",
                      "चार अलग-अलग अवधियों की मिली-जुली रफ़्तार अपने औसत से नीचे है।")
    return signal(kst, FLAT, "Momentum is level with its own average.", "रफ़्तार अपने औसत के बराबर है।")


def macd_signal(macd, average):
    if macd > average:
        return signal(macd, UP, "MACD is above its signal line: recent weeks were stronger than the ones before.",
                      "MACD अपनी सिग्नल लाइन से ऊपर है: हाल के हफ़्ते पहले से मज़बूत रहे।")
    if macd < average:
        return signal(macd, DOWN, "MACD is below its signal line: recent weeks were weaker than the ones before.",
                      "MACD अपनी सिग्नल लाइन से नीचे है: हाल के हफ़्ते पहले से कमज़ोर रहे।")
    return signal(macd, FLAT, "MACD is level with its signal line.", "MACD अपनी सिग्नल लाइन के बराबर है।")


def movingAverageConvergenceDivergence(close):
    return macd_signal(ta.trend.macd(close).iloc[-1], ta.trend.macd_signal(close).iloc[-1])


# Follow the direction the price has been moving in for months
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

# Say how low or high the price is against its own last few days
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
