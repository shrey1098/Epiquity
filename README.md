# Epiquity

Research NSE stocks and learn the analysis as you go, in English and Hindi. Every
indicator says what the price has done (up or down, low or high) and why. None says what
to do. Five of them have a lesson worked through on the stock you are looking at.

The app opens with "Can you hold?": keep your thumb down to stay invested through real
prices, let go to sell. It uses NIFTY 50 closing prices saved in
`frontend_flutter/assets/nifty.json`, and every stock page has the same ride on that
stock's own five years.

There are ten lessons. Five come before any chart: what a share is, why prices move, one
company or fifty, cheap or expensive, fees and tax. Each ends with a question on a new
case. The other five ask whether indicators work. The fee and tax rates are in
`frontend_flutter/lib/core/costs.dart`; check them after every Budget.
`assets/fifty.json` holds month-end values of ₹10,000 in 48 of the NIFTY 50 companies of
December 2021.

| Folder | What it is |
|---|---|
| `frontend_flutter` | The app (Flutter 3.50) |
| `backend` | Accounts, watchlists, search and news (Express, MongoDB) |
| `epiquity_stock_api` | Prices, statements and signals (FastAPI, Yahoo Finance) |

## Run it

You need MongoDB, Node 18 or later, Python 3.12 and Flutter 3.50.

```sh
# 1. Stock API, on port 8000
cd epiquity_stock_api
pip install -r requirements.txt
uvicorn app:app

# 2. Backend, on port 3000
cd backend
cp .env.example .env    # then fill it in
npm install
npm start

# 3. App
cd frontend_flutter
flutter run --dart-define=API_URL=http://10.0.2.2:3000
```

Release builds only talk to an `https` backend. Debug builds also accept `http`.

Load the stock list once: create an account in the app, set `isAdmin: true` on it in the
`users` collection, then sign in and load the list:

```sh
curl localhost:3000/api/register/login -H 'Content-Type: application/json' \
  -d '{"email":"you@example.com","password":"..."}'
curl localhost:3000/stockstodb -H 'Authorization: Bearer <apiToken from above>'
```

Google sign-in and news stay off until their keys are set in `backend/.env`.

## How a stock is read

There is no single rating. Two readings answer two questions:

- **Trend**, from weekly candles: has it been rising or falling for months?
- **Price**, from daily candles: has it moved too fast in the last few days?

Together they give nine verdicts, which are the nine tiles in the app. The groups are in
`util_technicals.py`, the readings in `position.py`, and the sentences in the app's
`lib/core/words.dart`.

Neither reading predicts prices. `backtest.py` checks this on past data, and the app says
so where it shows a reading. Many signals that agree did no better than a few, because
they come from the same prices. So the app never counts signals up into a rating. "Before
you decide" on each stock page puts the price, the company and the reader's own plans next
to each other instead.

The price is the latest one. The signals are shown twice: today's, and those of the last
trading day at least 30 days ago, worked out only from prices known by then. People can
compare the older ones with what the price did since.

## Test it

```sh
cd epiquity_stock_api && pip install -r requirements-dev.txt && pytest
cd backend && npm test
cd frontend_flutter && flutter test
```

`python backtest.py` in `epiquity_stock_api` checks both readings against past prices. Run
it after changing any reading.
