import numpy as np
import pandas as pd
import pytest

from position import month_ago, position, trail
from test_technicals import candles, random_walk
from util_technicals import MIN_CANDLES, NO_READING, PRICE, TREND, analyse


def votes(trend, price):
    """Technicals where every trend indicator says one thing and every price indicator another."""
    return {**{name: {"status": trend} for name in TREND}, **{name: {"status": price} for name in PRICE}}


@pytest.mark.parametrize("trend, price, labels, scores", [
    ("Up", "High", ("Up", "Overbought"), (1, 1)),
    ("Down", "Very low", ("Down", "Oversold"), (-1, -1)),
    ("Flat", "Middle", ("Sideways", "Normal"), (0, 0)),
    (NO_READING, NO_READING, (None, None), (None, None)),
])
def test_two_separate_readings(trend, price, labels, scores):
    result = position(votes(trend, price))
    assert (result["trend"]["label"], result["price"]["label"]) == labels
    assert (result["trend"]["score"], result["price"]["score"]) == scores


def test_the_readings_can_differ():
    days = np.arange(890)
    climb_then_dip = np.concatenate([100 + (days / 50) ** 2, np.linspace(415, 408, 10)])
    fall_then_jump = np.concatenate([600 - (days / 50) ** 2, np.linspace(285, 292, 10)])
    for prices, expected in ((climb_then_dip, ("Up", "Oversold")), (fall_then_jump, ("Down", "Overbought"))):
        result = position(analyse(candles(prices)))
        assert (result["trend"]["label"], result["price"]["label"]) == expected


def test_trail_ends_at_todays_position():
    df = random_walk()
    today = position(analyse(df))
    points = trail(df)
    assert len(points) == 10 and points[-1] == [today["price"]["score"], today["trend"]["score"]]


def test_month_ago_knows_nothing_that_came_later():
    df = random_walk()
    today = df.index[-1]
    past = month_ago(df, today)
    known = df.loc[:today - pd.Timedelta(days=30)]
    assert past["date"] == known.index[-1].strftime("%Y-%m-%d")
    assert past["position"] == position(analyse(known))
    crash = df.copy()
    crash.loc[crash.index > known.index[-1]] *= 0.5
    assert repr(month_ago(crash, today)) == repr(past)


def test_month_ago_of_a_new_listing():
    for days in (10, MIN_CANDLES):
        df = random_walk(days=days)
        assert month_ago(df, df.index[-1]) is None


def test_trail_of_a_new_listing():
    assert trail(random_walk(days=10)) == []
    assert 0 < len(trail(random_walk(days=MIN_CANDLES * 7 + 4))) < 10
