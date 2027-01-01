import json
import os
from typing import Union
from urllib import error, parse, request

import pandas as pd
from fastapi import FastAPI, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from databaseTask import write_to_db
from lessons import LESSONS, get_lesson
from position import month_ago, position, trail
from util_financials import get_stock_fins
from util_stocks import StockDataError, get_history, get_stock_price_current, get_stock_price_range
from util_technicals import HISTORY_DAYS, analyse, get_stock_tech

BACKEND_URL = os.environ.get("BACKEND_URL", "http://localhost:3000")

app = FastAPI()

origins = [
    "http://localhost",
    "http://localhost:8080",
]
app.add_middleware(
    CORSMiddleware,
    allow_origins=origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.exception_handler(StockDataError)
def stock_data_error(_: Request, exc: StockDataError):
    return JSONResponse(status_code=404, content={"error": str(exc)})


@app.get("/api/stocks/search")
def search_stocks(q: Union[str, None] = None):
    return {"query": q}


@app.get("/api/stocks/{symbol}/price")
def get_stock_price(symbol: str, range: Union[int, None] = None, close: bool = False):
    """
    Get stock price for a given symbol and range.
    if no range is given, it will return the current price.
    """
    if range:
        return get_stock_price_range(symbol, range, close)
    return {"symbol": symbol, "price": get_stock_price_current(symbol)}


@app.get("/api/stocks/{symbol}/technicals")
def get_stock_technicals(symbol: str):
    """
    Get stock technicals for a given symbol.
    """
    return get_stock_tech(symbol)


@app.get("/api/stocks/{symbol}/financials")
def get_stock_financials(symbol: str):
    """
    Get stock financials for a given symbol.
    """
    return get_stock_fins(symbol)


@app.get("/api/stocks/{symbol}/summary")
def get_stock_summary(symbol: str):
    """
    Enough for one row in a list: price, the last 60 closes and the current position.
    """
    history = get_history(symbol, HISTORY_DAYS)
    return {
        "symbol": symbol,
        "price": get_stock_price_current(symbol),
        "spark": history["Close"].tail(60).round(2).tolist(),
        "position": position(analyse(history)),
    }


@app.get("/api/stocks/{symbol}/allinfo")
def get_stock_allinfo(symbol: str):
    """
    Everything about today except the financials, which are slower to load. And the same
    readings from a month ago, to compare with what the price did since.
    """
    history = get_history(symbol, HISTORY_DAYS)
    technicals = analyse(history)
    today = history.iloc[-1]
    year = history.loc[history.index[-1] - pd.DateOffset(years=1):]
    return {
        "price": get_stock_price_current(symbol),
        "today": {"open": today["Open"], "high": today["High"], "low": today["Low"], "volume": today["Volume"]},
        "year": {"high": year["High"].max(), "low": year["Low"].min()},
        "technical": technicals,
        "position": {**position(technicals), "trail": trail(history)},
        "monthAgo": month_ago(history, pd.Timestamp.now(tz="Asia/Kolkata").tz_localize(None).normalize()),
    }


@app.get("/api/stocks/{symbol}/lesson/{indicator}")
def get_stock_lesson(symbol: str, indicator: str):
    if indicator not in LESSONS:
        raise HTTPException(status_code=404, detail="Unknown lesson")
    return get_lesson(symbol, indicator)


def is_admin(api_token: str) -> bool:
    url = f"{BACKEND_URL}/dbauth?{parse.urlencode({'apiToken': api_token})}"
    try:
        with request.urlopen(url, timeout=10) as response:
            return json.load(response).get("isAdmin") is True
    except error.HTTPError:
        return False


@app.get("/stocks/dict/all")
def get_all_stocks(apiToken: Union[str, None] = None):
    """
    Get all stocks. Admins only.
    """
    if not apiToken or not is_admin(apiToken):
        raise HTTPException(status_code=403, detail="Not authorised")
    return {"message": "success", "stocks": write_to_db()}
