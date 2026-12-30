"""
Checks whether the overall rating predicts anything, on 30 large NSE stocks.

Every 10 trading days it rates each stock using only the data available then, and
looks at the price 20 trading days later. "excess" is the return minus the average
of all 30 stocks over the same days: a useful rating has a clearly positive excess
for Buy and a clearly negative one for Sell.

Run: python backtest.py
"""
from multiprocessing import Pool

import pandas as pd
import yfinance as yf

from util_technicals import analyse, overall_rating

SYMBOLS = """RELIANCE TCS HDFCBANK INFY ICICIBANK HINDUNILVR ITC SBIN BHARTIARTL KOTAKBANK LT AXISBANK
ASIANPAINT MARUTI SUNPHARMA TITAN WIPRO NTPC ONGC TATASTEEL POWERGRID CIPLA DRREDDY HEROMOTOCO BPCL
COALINDIA GRASIM HINDALCO JSWSTEEL TECHM""".split()
WINDOW, STEP, HORIZON = 250, 10, 20


def rate_history(prices):
    rows = []
    for i in range(WINDOW, len(prices) - HORIZON, STEP):
        rating = overall_rating(analyse(prices.iloc[i - WINDOW:i + 1]))
        later = prices["Close"].iloc[i + HORIZON] / prices["Close"].iloc[i] - 1
        rows.append((prices.index[i], rating["status"], rating["score"], later))
    return rows


if __name__ == "__main__":
    data = yf.download([f"{s}.NS" for s in SYMBOLS], period="6y", group_by="ticker", auto_adjust=True, progress=False)
    with Pool() as pool:
        histories = pool.map(rate_history, [data[f"{s}.NS"].dropna() for s in SYMBOLS])
    result = pd.DataFrame([row for h in histories for row in h], columns=["date", "status", "score", "later"])
    result["excess"] = result["later"] - result.groupby("date")["later"].transform("mean")
    summary = result.groupby("status").agg(ratings=("later", "size"), later=("later", "mean"), excess=("excess", "mean"))
    print((summary * [1, 100, 100]).round(2).rename(columns={"later": "return %", "excess": "excess %"}))
    print("Correlation of score with excess return:", round(result["score"].corr(result["excess"]), 3))
