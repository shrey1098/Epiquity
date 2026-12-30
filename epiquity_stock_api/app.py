import json
import os
from typing import Union
from urllib import error, parse, request

from fastapi import FastAPI, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from databaseTask import write_to_db
from util_financials import get_stock_fins
from util_stocks import StockDataError, get_history, get_stock_price_current, get_stock_price_range
from util_technicals import get_stock_tech, overall_rating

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


@app.get("/api/stocks/{symbol}/allinfo")
def get_stock_allinfo(symbol: str):
    """
    Get stock all info for a given symbol.
    """
    technicals = get_stock_tech(symbol)
    try:
        financials = get_stock_fins(symbol)
    except StockDataError:
        # Indexes and new listings have prices but no statements
        financials = {"incomeStatement": {}, "balanceSheet": {}, "cashFlow": {}}
    return {
        "price": get_stock_price_current(symbol),
        "pricerange": get_history(symbol, 30).to_dict(orient="records"),
        "financials": financials,
        "technical": technicals,
        "rating": overall_rating(technicals),
    }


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
