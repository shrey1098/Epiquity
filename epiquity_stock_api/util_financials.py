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
    # Many banks have no "Total Revenue" on Yahoo
    revenue = next((row for row in ("Total Revenue", "Operating Revenue") if row in statement.index), None)
    if revenue is None or "Net Income" not in statement.index:
        return []
    years = statement.loc[[revenue, "Net Income"]].dropna(axis="columns").iloc[:, ::-1]
    return [{"year": year.year, "revenue": float(v[revenue]), "profit": float(v["Net Income"])}
            for year, v in years.items()]


def rupees_per(currency: str) -> float | None:
    """What one unit of a currency costs in rupees now, or None if Yahoo does not say."""
    if currency == "INR":
        return 1.0
    closes = yf.Ticker(f"{currency}INR=X").history(period="5d").get("Close", pd.Series(dtype=float)).dropna()
    return None if closes.empty else float(closes.iloc[-1])


def per_share(statement: pd.DataFrame, currency: str) -> dict | None:
    """
    Profit and dividend of the latest year for one share, in rupees. Some companies
    (Infosys) report in dollars, while their shares trade in rupees.
    """
    for year in statement.columns:
        latest = statement[year].dropna()
        profit = latest.get("Diluted EPS", latest.get("Basic EPS"))
        if profit is None:
            continue
        rate = rupees_per(currency)
        if rate is None:
            return None
        dividend = latest.get("Dividend Per Share")
        shares = latest.get("Diluted Average Shares", latest.get("Basic Average Shares"))
        return {
            "yearEnd": year.strftime("%Y-%m-%d"),
            "profit": float(profit) * rate,
            "dividend": None if dividend is None else float(dividend) * rate,
            "shares": None if shares is None else float(shares),
        }
    return None


@cached(TTLCache(maxsize=2000, ttl=6 * 60 * 60), lock=Lock())
def get_stock_fins(symbol: str) -> dict:
    """
    Get stock financials for a given symbol.
    """
    ticker = yf.Ticker(symbol)
    income = ticker.income_stmt
    currency = ticker.info.get("financialCurrency", "INR")
    result = {
        "years": yearly_results(income),
        "perShare": per_share(income, currency),
        "currency": currency,
        "incomeStatement": format_statement(income),
        "balanceSheet": format_statement(ticker.balance_sheet),
        "cashFlow": format_statement(ticker.cashflow),
    }
    if not any(result[name] for name in ("incomeStatement", "balanceSheet", "cashFlow")):
        raise StockDataError(f"No financial statements for {symbol}")
    return result
