"""
Where a stock stands, as two separate readings.

trend: which way has it moved for months?  score -1 (all indicators say down) to 1 (all up)
price: has it moved too fast lately?       score -1 (all say oversold) to 1 (all say overbought)

They are kept apart because the two kinds of indicator disagree by nature: a fast fall
reads as "down" to one and "low" to the other.
"""
import pandas as pd

from util_technicals import DOWN, HIGH, LOW, NO_READING, PRICE, TREND, UP, VERY_HIGH, VERY_LOW, analyse

# A share of the votes beyond this counts as a clear reading
CLEAR = 1 / 3

TRAIL_POINTS, TRAIL_STEP = 10, 2

DAYS_BACK = 30


def reading(technicals, names, words):
    """words: (label when down or low wins, label when neither does, label when up or high wins)"""
    votes = [technicals[name]["status"] for name in names if technicals[name]["status"] != NO_READING]
    if not votes:
        return {"label": None, "score": None, "up": 0, "down": 0, "total": 0}
    up, down = sum(v in (UP, HIGH, VERY_HIGH) for v in votes), sum(v in (DOWN, LOW, VERY_LOW) for v in votes)
    balance = (up - down) / len(votes)
    label = words[2] if balance >= CLEAR else words[0] if balance <= -CLEAR else words[1]
    return {"label": label, "score": round(balance, 2), "up": up, "down": down, "total": len(votes)}


def position(technicals):
    trend = reading(technicals, TREND, ("Down", "Sideways", "Up"))
    price = reading(technicals, PRICE, ("Oversold", "Normal", "Overbought"))
    return {"trend": trend, "price": price}


def month_ago(df, today):
    """
    What could be read on the last trading day at least 30 days before `today`, from the
    prices known by then. None when the stock was too new.
    """
    past = df.loc[:today - pd.Timedelta(days=DAYS_BACK)]
    technicals = analyse(past)
    place = position(technicals)
    if place["price"]["label"] is None:
        return None
    return {"date": past.index[-1].strftime("%Y-%m-%d"), "price": round(float(past["Close"].iloc[-1]), 2),
            "technical": technicals, "position": place}


def trail(df):
    """The last few positions as [price score, trend score], oldest first, ending today."""
    points = []
    for back in range(TRAIL_POINTS - 1, -1, -1):
        place = position(analyse(df.iloc[:max(len(df) - back * TRAIL_STEP, 0)]))
        scores = [place["price"]["score"], place["trend"]["score"]]
        if None not in scores:
            points.append(scores)
    return points
