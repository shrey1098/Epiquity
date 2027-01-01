import io
import json
from urllib.error import HTTPError

import pandas as pd
import pytest
from fastapi.testclient import TestClient

import app
import util_financials
import util_stocks
from test_technicals import random_walk

client = TestClient(app.app)


class FakeTicker:
    """Stands in for yfinance.Ticker, so tests never call Yahoo."""
    income_stmt = pd.DataFrame(
        {pd.Timestamp("2026-03-31"): [12.5, None, 5_000_000.0], pd.Timestamp("2025-03-31"): [1.0, 2.0, 3.0]},
        index=["Basic EPS", "Gross Profit", "Total Revenue"])
    balance_sheet = cashflow = pd.DataFrame()
    info = {"financialCurrency": "USD"}

    def __init__(self, symbol):
        self.symbol = symbol
        if symbol == "INDEX":
            self.income_stmt = pd.DataFrame()

    def history(self, **_):
        return pd.DataFrame() if self.symbol == "MISSING" else random_walk().tz_localize("Asia/Kolkata")


@pytest.fixture(autouse=True)
def fake_yahoo(monkeypatch):
    monkeypatch.setattr(util_stocks.yf, "Ticker", FakeTicker)
    monkeypatch.setattr(util_financials.yf, "Ticker", FakeTicker)
    util_stocks.get_history.cache.clear()
    util_financials.get_stock_fins.cache.clear()


def test_price():
    price = client.get("/api/stocks/ITC.NS/price").json()["price"]
    assert set(price) == {"price", "change", "change_percent"}


def test_price_range_is_keyed_by_date():
    prices = client.get("/api/stocks/ITC.NS/price?range=400&close=true").json()
    assert next(iter(prices)) == "2025-01-01"


def test_unknown_symbol_is_404():
    for path in ("price", "price?range=30", "technicals", "allinfo"):
        assert client.get(f"/api/stocks/MISSING/{path}").status_code == 404


def test_financials_use_latest_year_and_skip_blanks():
    statement = client.get("/api/stocks/ITC.NS/financials").json()["incomeStatement"]
    assert statement == {"Year ending (amounts in thousands)": "31 Mar 2026", "Total Revenue": "5,000", "Basic EPS": "12.50"}


def test_financials_by_year(monkeypatch):
    statement = pd.DataFrame({pd.Timestamp("2026-03-31"): [20.0, 2.0], pd.Timestamp("2025-03-31"): [10.0, 1.0],
                              pd.Timestamp("2024-03-31"): [None, 1.0]}, index=["Total Revenue", "Net Income"])
    monkeypatch.setattr(FakeTicker, "income_stmt", statement)
    result = client.get("/api/stocks/ITC.NS/financials").json()
    assert result["years"] == [{"year": 2025, "revenue": 10, "profit": 1}, {"year": 2026, "revenue": 20, "profit": 2}]
    assert result["currency"] == "USD"


def test_an_index_has_no_financials():
    assert client.get("/api/stocks/INDEX/financials").status_code == 404


def test_per_share_is_in_rupees(monkeypatch):
    monkeypatch.setattr(util_financials, "rupees_per", lambda currency: {"USD": 80.0}[currency])
    share = client.get("/api/stocks/ITC.NS/financials").json()["perShare"]
    assert share == {"yearEnd": "2026-03-31", "profit": 1000.0, "dividend": None, "shares": None}


def test_rupees_need_no_exchange_rate():
    assert util_financials.rupees_per("INR") == 1


def test_allinfo_and_summary():
    info = client.get("/api/stocks/ITC.NS/allinfo").json()
    summary = client.get("/api/stocks/ITC.NS/summary").json()
    assert len(info["technical"]) == 16 and len(info["position"]["trail"]) == 10
    assert info["year"]["low"] <= info["today"]["low"]
    assert info["monthAgo"] is None or set(info["monthAgo"]["technical"]) == set(info["technical"])
    assert len(summary["spark"]) == 60 and summary["position"]["trend"] == info["position"]["trend"]


def test_lesson():
    assert client.get("/api/stocks/ITC.NS/lesson/rsi").json()["events"] is not None
    assert client.get("/api/stocks/ITC.NS/lesson/nope").status_code == 404


@pytest.mark.parametrize("body, status", [({"isAdmin": True}, 200), ({"message": "Not Authorised"}, 403), (None, 403)])
def test_stock_list_is_admin_only(monkeypatch, body, status):
    def urlopen(url, timeout):
        if body is None:
            raise HTTPError(url, 404, "", {}, None)
        return io.BytesIO(json.dumps(body).encode())
    monkeypatch.setattr(app.request, "urlopen", urlopen)
    assert client.get("/stocks/dict/all?apiToken=x").status_code == status
    assert client.get("/stocks/dict/all").status_code == 403


def test_a_bank_without_total_revenue_uses_operating_revenue():
    year = pd.Timestamp("2026-03-31")
    bank = pd.DataFrame({year: [250.0, 70.0]}, index=["Operating Revenue", "Net Income"])
    assert util_financials.yearly_results(bank) == [{"year": 2026, "revenue": 250.0, "profit": 70.0}]
