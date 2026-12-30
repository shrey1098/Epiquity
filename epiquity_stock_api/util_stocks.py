"""
Stock prices, from Yahoo Finance through yfinance.
"""
from threading import Lock

import pandas as pd
import yfinance as yf
from cachetools import TTLCache, cached


class StockDataError(Exception):
    """Yahoo returned no usable data for a symbol."""


# The app polls prices every few seconds, so cache briefly to avoid being rate limited by Yahoo.
@cached(TTLCache(maxsize=2000, ttl=30), lock=Lock())
def get_history(symbol: str, days: int) -> pd.DataFrame:
    """
    Daily candles for the last `days` calendar days, oldest first.
    """
    start = pd.Timestamp.now(tz="Asia/Kolkata").normalize() - pd.Timedelta(days=days)
    d_f = yf.Ticker(symbol).history(start=start, auto_adjust=False)
    if d_f.empty:
        raise StockDataError(f"No price data for {symbol}")
    d_f = d_f[["Open", "High", "Low", "Close", "Volume"]].dropna()
    d_f.index = d_f.index.tz_localize(None)
    return d_f


def get_stock_price_current(symbol: str) -> dict:
    """
    Latest price, and its change from the previous close.
    """
    close = get_history(symbol, 15)["Close"]
    if len(close) < 2:
        raise StockDataError(f"Not enough price data for {symbol}")
    current, previous = float(close.iloc[-1]), float(close.iloc[-2])
    change = current - previous
    return {
        "price": round(current, 2),
        "change": round(change, 2),
        "change_percent": round(change / previous * 100, 2),
    }


def get_stock_price_range(symbol: str, days: int, close: bool = False) -> dict:
    """
    Prices for the last `days` days, keyed by ISO date.
    close=True gives {date: close}, otherwise {column: {date: value}}.
    """
    d_f = get_history(symbol, days).copy()
    d_f.index = d_f.index.strftime("%Y-%m-%d")
    return d_f["Close"].to_dict() if close else d_f.to_dict()
