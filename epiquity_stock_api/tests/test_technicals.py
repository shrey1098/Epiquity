import inspect
import json

import numpy as np
import pandas as pd
import pytest
import ta

import util_technicals as t


def candles(close, volume=1000):
    close = pd.Series(close, dtype=float, index=pd.date_range("2025-01-01", periods=len(close)))
    return pd.DataFrame({"Open": close, "High": close * 1.01, "Low": close * 0.99, "Close": close, "Volume": volume})


def random_walk(seed=1, days=900):
    steps = np.random.default_rng(seed).normal(0, 0.015, days)
    df = candles(100 * np.exp(np.cumsum(steps)))
    # Close somewhere different within the day's range each day
    df["High"] *= 1 + np.random.default_rng(seed + 1).uniform(0, 0.02, days)
    return df


@pytest.mark.parametrize("module, function, call, cases", [
    ("momentum", "rsi", lambda: t.relativeStrengthIndex(None, 14), {
        10: "Very low", 15: "Very low", 25: "Low", 30: "Low", 50: "Middle",
        70: "High", 72: "High", 84: "High", 84.95: "High", 86: "Very high"}),
    ("momentum", "williams_r", lambda: t.williamsR(None, None, None), {
        -100: "Low", -85: "Low", -50: "Middle", -10: "High", 0: "High"}),
    ("momentum", "tsi", lambda: t.trueStrengthIndex(None), {
        -60: "Down", -10: "Down", 0: "Flat", 10: "Up", 30: "Up"}),
    ("momentum", "ultimate_oscillator", lambda: t.ultimateOscillator(None, None, None), {
        5: "Low", 10.05: "Low", 30: "Low", 50: "Middle", 70: "High", 95: "High"}),
    ("momentum", "stoch", lambda: t.stochasticOscillator(None, None, None), {10: "Low", 50: "Middle", 90: "High"}),
    ("momentum", "roc", lambda: t.rateOfChange(None), {-5: "Down", 0: "Flat", 5: "Up", 120: "Up"}),
    ("trend", "cci", lambda: t.commodityChannelIndex(None, None, None), {
        -150: "Low", -50.05: "Middle", 50.05: "Middle", 150: "High"}),
    ("volume", "chaikin_money_flow", lambda: t.chaikinMoneyFlow(None, None, None, None), {
        -0.2: "Down", 0: "Flat", 0.2: "Up"}),
])
def test_thresholds(monkeypatch, module, function, call, cases):
    for value, expected in cases.items():
        monkeypatch.setattr(getattr(ta, module), function, lambda *_, v=value, **__: pd.Series([v]))
        assert call()["status"] == expected, value


def test_readings_do_not_depend_on_share_price():
    cheap = random_walk()
    dear = cheap.copy()
    dear[["Open", "High", "Low", "Close"]] *= 100
    assert [s["status"] for s in t.analyse(cheap).values()] == [s["status"] for s in t.analyse(dear).values()]


def test_direction_of_trend_indicators():
    curve = 0.0002 * np.arange(900) ** 2
    rising, falling = t.analyse(candles(200 + curve)), t.analyse(candles(200 - curve))
    for name in t.TREND.keys() - {"Accumulation Distribution", "Chaikin Money Flow"}:
        assert (rising[name]["status"], falling[name]["status"]) == ("Up", "Down"), name


def test_ease_of_movement_uses_volume():
    df = random_walk()
    args = df["High"], df["Low"]
    assert t.easeOfMovement(*args, df["Volume"])["value"] != t.easeOfMovement(*args, df["Volume"] * 2)["value"]


def test_no_reading_says_what_to_do_or_what_comes_next():
    source = inspect.getsource(t).split('"""', 2)[2].lower()
    for word in ("buy\"", "sell\"", "hold\"", "may ", "will ", "should", "likely", "bullish", "bearish", "सकता", "सकती"):
        assert word not in source, word


def test_shape_the_app_relies_on():
    for result in t.analyse(random_walk()).values():
        assert set(result) == {"value", "status", "reason"}
        assert result["reason"]["en"] and result["reason"]["hi"]


@pytest.mark.parametrize("days", [0, 1, 30, 59])
def test_new_listing_gives_no_reading_and_valid_json(days):
    results = t.analyse(random_walk(days=days))
    assert {r["status"] for r in results.values()} == {"No reading"} and len(results) == 16
    json.dumps(results, allow_nan=False)


def test_minimum_history_is_enough_for_every_indicator():
    results = t.evaluate(t.INDICATORS, random_walk(days=t.MIN_CANDLES))
    assert all(r["value"] is not None for r in results.values())


def test_trend_is_weekly_and_price_is_daily():
    # A long climb with a sharp dip in the last two weeks
    close = np.concatenate([100 + (np.arange(890) / 50) ** 2, np.linspace(414, 395, 10)])
    results = t.analyse(candles(close))
    assert results["True Strength Index"]["status"] == "Up"
    assert results["Relative Strength Index"]["status"] in ("Low", "Very low")


def test_new_listing_gets_price_before_trend():
    results = t.analyse(random_walk(days=100))
    assert results["Relative Strength Index"]["value"] is not None
    assert results["MACD"]["status"] == "No reading"


def test_the_current_week_is_dated_by_its_last_day():
    days = pd.bdate_range("2026-12-07", "2026-12-30")
    df = pd.DataFrame({c: range(len(days)) for c in ["Open", "High", "Low", "Close", "Volume"]}, index=days)
    dates = [str(d.date()) for d in t.weekly(df).index]
    assert dates == ["2026-12-11", "2026-12-18", "2026-12-25", "2026-12-30"]
