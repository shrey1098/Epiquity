"""
Latest annual financial statements, from Yahoo Finance through yfinance.
"""
from threading import Lock

import pandas as pd
import yfinance as yf
from cachetools import TTLCache, cached

from util_stocks import StockDataError

# Rows that are not amounts of money, so must not be scaled to thousands.
PER_SHARE_ROWS = ("EPS", "Tax Rate")


def format_statement(statement: pd.DataFrame) -> dict:
    """
    Turn a statement (rows = line items, columns = year ends, newest first) into
    {line item: text} for the latest year. Amounts are in thousands, as on Yahoo.
    """
    if statement.empty:
        return {}
    year_end = statement.columns[0]
    # yfinance lists the headline items (Total Revenue, ...) last
    latest = statement[year_end].dropna().iloc[::-1]
    result = {"Year ending (amounts in thousands)": year_end.strftime("%d %b %Y")}
    for item, value in latest.items():
        if any(word in item for word in PER_SHARE_ROWS):
            result[item] = f"{value:,.2f}"
        else:
            result[item] = f"{value / 1000:,.0f}"
    return result


def yearly_results(statement: pd.DataFrame) -> list:
    """Revenue and profit for each year, oldest first."""
    rows = ("Total Revenue", "Net Income")
    if not all(row in statement.index for row in rows):
        return []
    years = statement.loc[list(rows)].dropna(axis="columns").iloc[:, ::-1]
    return [{"year": year.year, "revenue": float(v["Total Revenue"]), "profit": float(v["Net Income"])}
            for year, v in years.items()]


@cached(TTLCache(maxsize=2000, ttl=6 * 60 * 60), lock=Lock())
def get_stock_fins(symbol: str) -> dict:
    """
    Get stock financials for a given symbol.
    """
    ticker = yf.Ticker(symbol)
    income = ticker.income_stmt
    result = {
        "years": yearly_results(income),
        "currency": ticker.info.get("financialCurrency", "INR"),
        "incomeStatement": format_statement(income),
        "balanceSheet": format_statement(ticker.balance_sheet),
        "cashFlow": format_statement(ticker.cashflow),
    }
    if not any(result[name] for name in ("incomeStatement", "balanceSheet", "cashFlow")):
        raise StockDataError(f"No financial statements for {symbol}")
    return result
