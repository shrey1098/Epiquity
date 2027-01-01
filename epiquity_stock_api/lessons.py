"""
Data for the lessons: one indicator, worked through on the history of a real stock.
"""
import math

import ta

from util_stocks import StockDataError, get_history
from util_technicals import (DOWN, HIGH, LOW, MIN_CANDLES, UP, VERY_HIGH, VERY_LOW, donchian_position, donchian_signal, macd_signal,
                             money_flow_signal, rsi_signal, stochastic_signal, weekly)

# How many candles after an event we check what the price did
OUTCOME_CANDLES = 10


def rsi(high, low, close, volume):
    return {"RSI": ta.momentum.rsi(close, 14)}, rsi_signal


def macd(high, low, close, volume):
    return {"MACD": ta.trend.macd(close), "Signal": ta.trend.macd_signal(close)}, macd_signal


def stochastic(high, low, close, volume):
    return {"Stochastic": ta.momentum.stoch(high, low, close)}, stochastic_signal


def donchian(high, low, close, volume):
    return {"Position": donchian_position(high, low, close)}, donchian_signal


def cmf(high, low, close, volume):
    return {"CMF": ta.volume.chaikin_money_flow(high, low, close, volume)}, money_flow_signal


LESSONS = {"rsi": rsi, "macd": macd, "stochastic": stochastic, "donchian": donchian, "cmf": cmf}
# Trend indicators are read from weekly candles, as on the stock screen
WEEKLY = {"macd", "cmf"}


# Very low counts as low and very high as high. Anything else is not clear enough to be an event.
CLEAR = {UP: UP, DOWN: DOWN, LOW: LOW, VERY_LOW: LOW, HIGH: HIGH, VERY_HIGH: HIGH}


def lesson_data(df, indicator):
    if indicator in WEEKLY:
        df = weekly(df)
    if len(df) < MIN_CANDLES * 2:
        raise StockDataError("Not enough price history for a lesson")
    lines, read = LESSONS[indicator](df["High"], df["Low"], df["Close"], df["Volume"])
    signals = [read(*values) for values in zip(*lines.values())]
    statuses = [s["status"] for s in signals]
    close = df["Close"].tolist()

    # An event is the first candle of a new clear reading
    events = []
    for i in range(MIN_CANDLES, len(df) - OUTCOME_CANDLES):
        now = CLEAR.get(statuses[i])
        if now and now != CLEAR.get(statuses[i - 1]):
            events.append({"index": i, "status": now, "change": round((close[i + OUTCOME_CANDLES] / close[i] - 1) * 100, 2)})

    return {
        "candle": "week" if indicator in WEEKLY else "day",
        "dates": df.index.strftime("%Y-%m-%d").tolist(),
        "close": [round(c, 2) for c in close],
        "lines": {name: [None if math.isnan(v) else round(v, 3) for v in line] for name, line in lines.items()},
        "status": statuses,
        "reasons": {s["status"]: s["reason"] for s in signals},
        "events": events,
        "outcomeCandles": OUTCOME_CANDLES,
    }


def get_lesson(symbol, indicator):
    years = 7 if indicator in WEEKLY else 3
    return lesson_data(get_history(symbol, years * 365), indicator)
