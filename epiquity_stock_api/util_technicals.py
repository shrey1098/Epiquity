"""
Technical indicators and the Buy / Sell / Hold signal read from each one.

Every indicator returns {'value', 'reason', 'status'}. `status` is one of
Strong Buy, Buy, Hold, Sell, Strong Sell or No signal. The app relies on `value`
being first and `status` last.

Thresholds must not depend on the share price: a stock at 50 and one at 5,000
have to be judged by the same rule.
"""
import math

import ta

from util_stocks import get_history

# Calendar days of history to load, so the averages inside MACD and TSI have settled
HISTORY_DAYS = 365

# The slowest indicator (KST) needs 53 trading days. With fewer, the ta library
# quietly substitutes the average price and returns a meaningless number.
MIN_CANDLES = 60

STRONG_BUY, BUY, HOLD = "Strong Buy", "Buy", "Hold"
SELL, STRONG_SELL, NO_SIGNAL = "Sell", "Strong Sell", "No signal"


def signal(value, status, reason):
    value = float(value)
    if not math.isfinite(value):
        return {"value": None, "reason": "Not enough price history to calculate this.", "status": NO_SIGNAL}
    return {"value": value, "reason": reason, "status": status}


def by_sign(value, positive, negative):
    """Buy above zero, Sell below it."""
    if value > 0:
        return signal(value, BUY, positive)
    if value < 0:
        return signal(value, SELL, negative)
    return signal(value, HOLD, "It is exactly at zero, so neither buyers nor sellers are ahead.")


def get_stock_tech(symbol):
    return analyse(get_history(symbol, HISTORY_DAYS))


def analyse(df):
    """All indicators for a frame of daily candles, oldest first."""
    if len(df) < MIN_CANDLES:
        return {name: signal(math.nan, NO_SIGNAL, "") for name in INDICATORS}
    candles = df["High"], df["Low"], df["Close"], df["Volume"]
    return {name: indicator(*candles) for name, indicator in INDICATORS.items()}


def overall_rating(technicals):
    """
    One rating for the stock: Buy votes minus Sell votes, as a share of the
    indicators that gave a signal. score runs from -1 (all Sell) to 1 (all Buy).
    """
    statuses = [t["status"] for t in technicals.values() if t["status"] != NO_SIGNAL]
    buy = sum(s in (BUY, STRONG_BUY) for s in statuses)
    sell = sum(s in (SELL, STRONG_SELL) for s in statuses)
    hold = len(statuses) - buy - sell
    if not statuses:
        return {"score": None, "buy": 0, "hold": 0, "sell": 0,
                "reason": "Not enough price history to rate this stock.", "status": NO_SIGNAL}

    score = (buy - sell) / len(statuses)
    if score > 0.5:
        status = STRONG_BUY
    elif score > 0.1:
        status = BUY
    elif score < -0.5:
        status = STRONG_SELL
    elif score < -0.1:
        status = SELL
    else:
        status = HOLD
    return {"score": round(score, 2), "buy": buy, "hold": hold, "sell": sell,
            "reason": f"Of {len(statuses)} indicators, {buy} say Buy, {hold} say Hold and {sell} say Sell.",
            "status": status}


# Momentum


def awesomeOscillator(high, low):
    ao = ta.momentum.awesome_oscillator(high, low)
    now, before = ao.iloc[-1], ao.iloc[-2]
    if now > 0 and now > before:
        return signal(now, BUY, "Recent prices are above the longer average, and the gap is growing.")
    if now < 0 and now < before:
        return signal(now, SELL, "Recent prices are below the longer average, and the gap is growing.")
    return signal(now, HOLD, "Momentum is fading, so the current direction may not last.")


def relativeStrengthIndex(close, window):
    rsi = ta.momentum.rsi(close, window).iloc[-1]
    if rsi <= 15:
        return signal(rsi, STRONG_BUY, "At 15 or less, the stock has been sold very heavily and may bounce back.")
    if rsi <= 30:
        return signal(rsi, BUY, "At 30 or less, the stock looks oversold: it fell fast and may bounce back.")
    if rsi >= 85:
        return signal(rsi, STRONG_SELL, "At 85 or more, the stock has been bought very heavily and may drop back.")
    if rsi >= 70:
        return signal(rsi, SELL, "At 70 or more, the stock looks overbought: it rose fast and may drop back.")
    return signal(rsi, HOLD, "Between 30 and 70, the stock is neither overbought nor oversold.")


def rateOfChange(close):
    roc = ta.momentum.roc(close).iloc[-1]
    if roc >= 100:
        return signal(roc, SELL, "The price has at least doubled in 12 trading days, which rarely lasts.")
    return by_sign(roc, "The price is higher than it was 12 trading days ago.",
                   "The price is lower than it was 12 trading days ago.")


def stochasticOscillator(high, low, close):
    so = ta.momentum.stoch(high, low, close).iloc[-1]
    if so <= 30:
        return signal(so, BUY, "The price is near the bottom of its 14-day range and may bounce back.")
    if so >= 70:
        return signal(so, SELL, "The price is near the top of its 14-day range and may drop back.")
    return signal(so, HOLD, "The price is near the middle of its 14-day range.")


def trueStrengthIndex(close):
    tsi = ta.momentum.tsi(close).iloc[-1]
    if tsi >= 5:
        return signal(tsi, BUY, "At 5 or more, the smoothed trend of daily price changes is upward.")
    if tsi <= -5:
        return signal(tsi, SELL, "At -5 or less, the smoothed trend of daily price changes is downward.")
    return signal(tsi, HOLD, "Between -5 and 5, there is no clear trend.")


def ultimateOscillator(high, low, close):
    uo = ta.momentum.ultimate_oscillator(high, low, close).iloc[-1]
    if uo <= 30:
        return signal(uo, BUY, "At 30 or less, the stock looks oversold over 7, 14 and 28 days.")
    if uo >= 70:
        return signal(uo, SELL, "At 70 or more, the stock looks overbought over 7, 14 and 28 days.")
    return signal(uo, HOLD, "Between 30 and 70, the stock is neither overbought nor oversold.")


def williamsR(high, low, close):
    # Runs from -100 (at the 14-day low) to 0 (at the 14-day high)
    wr = ta.momentum.williams_r(high, low, close).iloc[-1]
    if wr >= -20:
        return signal(wr, SELL, "At -20 or more, the price is close to its 14-day high and looks overbought.")
    if wr <= -80:
        return signal(wr, BUY, "At -80 or less, the price is close to its 14-day low and looks oversold.")
    return signal(wr, HOLD, "Between -80 and -20, the stock is neither overbought nor oversold.")


# Volume


def accumulationDistribution(high, low, close, volume):
    # The level depends on where the data starts, so only its direction means anything
    adi = ta.volume.acc_dist_index(high, low, close, volume)
    now, before = adi.iloc[-1], adi.iloc[-7]
    if now > before:
        return signal(now, BUY, "The line rose over the last week: more volume on days that closed strong.")
    if now < before:
        return signal(now, SELL, "The line fell over the last week: more volume on days that closed weak.")
    return signal(now, HOLD, "The line has not moved over the last week.")


def chaikinMoneyFlow(high, low, close, volume):
    # Runs from -1 to 1
    cmf = ta.volume.chaikin_money_flow(high, low, close, volume).iloc[-1]
    if cmf >= 0.05:
        return signal(cmf, BUY, "At 0.05 or more, money has been flowing into the stock over 20 days.")
    if cmf <= -0.05:
        return signal(cmf, SELL, "At -0.05 or less, money has been flowing out of the stock over 20 days.")
    return signal(cmf, HOLD, "Close to zero, buying and selling pressure are balanced.")


def easeOfMovement(high, low, volume):
    emv = ta.volume.sma_ease_of_movement(high, low, volume).iloc[-1]
    return by_sign(emv, "The price has been rising easily, without needing heavy volume.",
                   "The price has been falling easily, without needing heavy volume.")


def forceIndex(close, volume):
    fi = ta.volume.force_index(close, volume).iloc[-1]
    return by_sign(fi, "Price moves weighted by volume show buyers in control.",
                   "Price moves weighted by volume show sellers in control.")


def onBalanceVolume(close, volume):
    obv = ta.volume.on_balance_volume(close, volume)
    now, before = obv.iloc[-1], obv.iloc[-10]
    if now > before:
        return signal(now, BUY, "More volume on rising days than on falling days recently.")
    if now < before:
        return signal(now, SELL, "More volume on falling days than on rising days recently.")
    return signal(now, HOLD, "Volume on rising and falling days is balanced.")


# Volatility


def averageTrueRange(high, low, close):
    # Says how much the price moves, never which way, so it must not vote Buy or Sell
    atr = ta.volatility.average_true_range(high, low, close).iloc[-1]
    percent = atr / close.iloc[-1] * 100
    return signal(atr, NO_SIGNAL, f"The price typically moves {percent:.1f}% a day. This measures risk, not direction.")


def boolingerBands(close):
    upper = ta.volatility.bollinger_hband(close).iloc[-1]
    lower = ta.volatility.bollinger_lband(close).iloc[-1]
    position = (close.iloc[-1] - lower) / (upper - lower) * 100
    if position <= 0:
        return signal(position, BUY, "The price is below its lower band, which is unusually low.")
    if position >= 100:
        return signal(position, SELL, "The price is above its upper band, which is unusually high.")
    return signal(position, HOLD, "The price is inside its usual band.")


def donchianChannel(high, low, close):
    # 0 = at the 20-day low, 100 = at the 20-day high
    upper = ta.volatility.donchian_channel_hband(high, low, close).iloc[-1]
    lower = ta.volatility.donchian_channel_lband(high, low, close).iloc[-1]
    if upper == lower:
        return signal(50, HOLD, "The price has not moved in 20 days.")
    position = (close.iloc[-1] - lower) / (upper - lower) * 100
    if position >= 95:
        return signal(position, STRONG_SELL, "The price is at the top of its 20-day range and may drop back.")
    if position >= 80:
        return signal(position, SELL, "The price is near the top of its 20-day range and may drop back.")
    if position <= 5:
        return signal(position, STRONG_BUY, "The price is at the bottom of its 20-day range and may bounce back.")
    if position <= 20:
        return signal(position, BUY, "The price is near the bottom of its 20-day range and may bounce back.")
    return signal(position, HOLD, "The price is away from both ends of its 20-day range.")


# Trend


def averageDirectionalMovement(high, low, close):
    adx = ta.trend.adx(high, low, close).iloc[-1]
    up = ta.trend.adx_pos(high, low, close).iloc[-1]
    down = ta.trend.adx_neg(high, low, close).iloc[-1]
    if adx < 20:
        return signal(adx, HOLD, "Below 20, there is no real trend in either direction.")
    if up > down:
        return signal(adx, BUY, "There is a clear trend, and it is upward.")
    return signal(adx, SELL, "There is a clear trend, and it is downward.")


def aroonIndicator(high, low):
    up = ta.trend.aroon_up(high, low).iloc[-1]
    down = ta.trend.aroon_down(high, low).iloc[-1]
    return by_sign(up - down, "The latest 25-day high is more recent than the latest low.",
                   "The latest 25-day low is more recent than the latest high.")


def commodityChannelIndex(high, low, close):
    cci = ta.trend.cci(high, low, close).iloc[-1]
    if cci >= 100:
        return signal(cci, SELL, "At 100 or more, the price is unusually far above its average and may drop back.")
    if cci <= -100:
        return signal(cci, BUY, "At -100 or less, the price is unusually far below its average and may bounce back.")
    return signal(cci, HOLD, "Between -100 and 100, the price is within its usual distance from average.")


def detrendedPriceOscillator(close):
    dpo = ta.trend.dpo(close).iloc[-1]
    return by_sign(dpo, "The price is above its average cycle.", "The price is below its average cycle.")


def exponentialMovingAverage(close):
    ema = ta.trend.ema_indicator(close).iloc[-1]
    if close.iloc[-1] > ema:
        return signal(ema, BUY, "The price is above its 14-day average.")
    if close.iloc[-1] < ema:
        return signal(ema, SELL, "The price is below its 14-day average.")
    return signal(ema, HOLD, "The price is exactly at its 14-day average.")


def ichimoku(high, low):
    a = ta.trend.ichimoku_a(high, low).iloc[-1]
    b = ta.trend.ichimoku_b(high, low).iloc[-1]
    return by_sign(a - b, "The short-term midpoint is above the longer-term one.",
                   "The short-term midpoint is below the longer-term one.")


def kstOscillator(close):
    kst = ta.trend.kst(close).iloc[-1]
    average = ta.trend.kst_sig(close).iloc[-1]
    if kst > average:
        return signal(kst, BUY, "Combined momentum over four time spans is above its own average.")
    if kst < average:
        return signal(kst, SELL, "Combined momentum over four time spans is below its own average.")
    return signal(kst, HOLD, "Momentum is level with its own average.")


def movingAverageConvergenceDivergence(close):
    macd = ta.trend.macd(close).iloc[-1]
    average = ta.trend.macd_signal(close).iloc[-1]
    if macd > average:
        return signal(macd, BUY, "MACD is above its signal line: upward momentum is building.")
    if macd < average:
        return signal(macd, SELL, "MACD is below its signal line: downward momentum is building.")
    return signal(macd, HOLD, "MACD is level with its signal line.")


# The indicators shown in the app, in order
INDICATORS = {
    "Awesome Oscillator": lambda high, low, close, volume: awesomeOscillator(high, low),
    "Relative Strength Index": lambda high, low, close, volume: relativeStrengthIndex(close, 14),
    "Rate Of Change": lambda high, low, close, volume: rateOfChange(close),
    "Stochastic Oscillator": lambda high, low, close, volume: stochasticOscillator(high, low, close),
    "True Strength Index": lambda high, low, close, volume: trueStrengthIndex(close),
    "Ultimate Oscillator": lambda high, low, close, volume: ultimateOscillator(high, low, close),
    "Williams R%": lambda high, low, close, volume: williamsR(high, low, close),
    "Ease Of Movement": lambda high, low, close, volume: easeOfMovement(high, low, volume),
    "Accumulation Distribution": accumulationDistribution,
    "Chaikin Money Flow": chaikinMoneyFlow,
    "Force Index": lambda high, low, close, volume: forceIndex(close, volume),
    "Average True Range": lambda high, low, close, volume: averageTrueRange(high, low, close),
    "Donchian Channel": lambda high, low, close, volume: donchianChannel(high, low, close),
    "Commodity Channel Index": lambda high, low, close, volume: commodityChannelIndex(high, low, close),
    "KST Oscillator": lambda high, low, close, volume: kstOscillator(close),
    "MACD": lambda high, low, close, volume: movingAverageConvergenceDivergence(close),
}
