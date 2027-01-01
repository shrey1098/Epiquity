import json

import pytest

from lessons import CLEAR, LESSONS, OUTCOME_CANDLES, WEEKLY, lesson_data
from test_technicals import random_walk
from util_stocks import StockDataError
from util_technicals import MIN_CANDLES, analyse, weekly

NAMES = {"rsi": "Relative Strength Index", "macd": "MACD", "stochastic": "Stochastic Oscillator",
         "donchian": "Donchian Channel", "cmf": "Chaikin Money Flow"}


@pytest.mark.parametrize("indicator", LESSONS)
def test_lesson_agrees_with_the_stock_screen(indicator):
    df = random_walk(days=1500)
    data = lesson_data(df, indicator)
    assert data["status"][-1] == analyse(df)[NAMES[indicator]]["status"]
    assert set(data["status"]) == set(data["reasons"])
    assert {len(data["dates"]), len(data["close"]), len(data["status"]), *map(len, data["lines"].values())} == {
        len(weekly(df)) if indicator in WEEKLY else len(df)}
    json.dumps(data, allow_nan=False)


@pytest.mark.parametrize("indicator", LESSONS)
def test_events_are_new_readings_with_the_real_outcome(indicator):
    df = random_walk(days=1500)
    data = lesson_data(df, indicator)
    if indicator in WEEKLY:
        df = weekly(df)
    assert data["events"]
    for event in data["events"]:
        i = event["index"]
        assert event["status"] == CLEAR.get(data["status"][i]) != CLEAR.get(data["status"][i - 1])
        assert event["change"] == pytest.approx((df["Close"].iloc[i + OUTCOME_CANDLES] / df["Close"].iloc[i] - 1) * 100, abs=0.01)


def test_new_listing_has_no_lesson():
    with pytest.raises(StockDataError):
        lesson_data(random_walk(days=MIN_CANDLES), "rsi")
