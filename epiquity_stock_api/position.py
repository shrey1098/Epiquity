"""
Where a stock stands, as two separate readings.

trend: which way has it moved for months?  score -1 (all indicators say down) to 1 (all up)
price: has it moved too fast lately?       score -1 (all say oversold) to 1 (all say overbought)

They are kept apart because the two kinds of indicator disagree by nature: a fast fall
reads as "down" to one and "due a bounce" to the other. Added together they cancel out.
"""
from util_technicals import NO_SIGNAL, PRICE, TREND, analyse

# A share of the votes beyond this counts as a clear reading
CLEAR = 1 / 3

TRAIL_POINTS, TRAIL_STEP = 10, 2


def reading(technicals, names, words):
    """words: (label when Sell wins, label when neither does, label when Buy wins)"""
    votes = [technicals[name]["status"] for name in names if technicals[name]["status"] != NO_SIGNAL]
    if not votes:
        return {"label": None, "score": None, "buy": 0, "sell": 0, "total": 0}
    buy, sell = sum("Buy" in v for v in votes), sum("Sell" in v for v in votes)
    balance = (buy - sell) / len(votes)
    label = words[2] if balance >= CLEAR else words[0] if balance <= -CLEAR else words[1]
    return {"label": label, "score": round(balance, 2), "buy": buy, "sell": sell, "total": len(votes)}


def position(technicals):
    trend = reading(technicals, TREND, ("Down", "Sideways", "Up"))
    price = reading(technicals, PRICE, ("Overbought", "Normal", "Oversold"))
    if price["score"] is not None:
        # Buy votes mean oversold, which belongs at the low end of the scale
        price["score"] = -price["score"] + 0.0
    return {"trend": trend, "price": price}


def trail(df):
    """The last few positions as [price score, trend score], oldest first, ending today."""
    points = []
    for back in range(TRAIL_POINTS - 1, -1, -1):
        place = position(analyse(df.iloc[:max(len(df) - back * TRAIL_STEP, 0)]))
        scores = [place["price"]["score"], place["trend"]["score"]]
        if None not in scores:
            points.append(scores)
    return points
