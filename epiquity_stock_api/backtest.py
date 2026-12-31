"""
Checks whether the trend and price readings predict anything, on 30 large NSE stocks.

Every 10 trading days it reads each stock using only the data available then, and
looks at the price 20 trading days later. "excess" is the return minus the average
of all 30 stocks over the same days: a reading is only useful as a prediction if
its excess is clearly away from zero.

Run: python backtest.py
"""
from multiprocessing import Pool

import pandas as pd
import yfinance as yf

from position import position
from util_technicals import analyse

SYMBOLS = """RELIANCE TCS HDFCBANK INFY ICICIBANK HINDUNILVR ITC SBIN BHARTIARTL KOTAKBANK LT AXISBANK
ASIANPAINT MARUTI SUNPHARMA TITAN WIPRO NTPC ONGC TATASTEEL POWERGRID CIPLA DRREDDY HEROMOTOCO BPCL
COALINDIA GRASIM HINDALCO JSWSTEEL TECHM""".split()
WINDOW, STEP, HORIZON = 740, 10, 20


def read_history(prices):
    rows = []
    for i in range(WINDOW, len(prices) - HORIZON, STEP):
        place = position(analyse(prices.iloc[i - WINDOW:i + 1]))
        later = prices["Close"].iloc[i + HORIZON] / prices["Close"].iloc[i] - 1
        rows.append((prices.index[i], place["trend"]["label"], place["price"]["label"], later))
    return rows


if __name__ == "__main__":
    data = yf.download([f"{s}.NS" for s in SYMBOLS], period="8y", group_by="ticker", auto_adjust=True, progress=False)
    with Pool() as pool:
        histories = pool.map(read_history, [data[f"{s}.NS"].dropna() for s in SYMBOLS])
    result = pd.DataFrame([row for h in histories for row in h], columns=["date", "trend", "price", "later"])
    result["excess"] = result["later"] - result.groupby("date")["later"].transform("mean")
    for by in (["trend"], ["price"], ["trend", "price"]):
        summary = result.groupby(by).agg(readings=("later", "size"), later=("later", "mean"), excess=("excess", "mean"))
        print((summary * [1, 100, 100]).round(2).rename(columns={"later": "return %", "excess": "excess %"}), "\n")
