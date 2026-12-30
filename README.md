# Epiquity

Research NSE stocks and learn the analysis as you go: every indicator comes with a
Buy / Hold / Sell signal, the reason for it, and a lesson.

| Folder | What it is |
|---|---|
| `frontend_flutter` | The app (Flutter 3.0) |
| `backend` | Accounts, watchlists, search and news (Express, MongoDB) |
| `epiquity_stock_api` | Prices, statements and signals (FastAPI, Yahoo Finance) |

## Run it

You need MongoDB, Node 18 or later, Python 3.12 and Flutter 3.0.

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

Load the stock list once: register a user, set `isAdmin: true` on it in the `users`
collection, then open `http://localhost:3000/stockstodb?apiToken=<token>`.

Google sign-in and news stay off until their keys are set in `backend/.env`.

## Test it

```sh
cd epiquity_stock_api && pip install -r requirements-dev.txt && pytest
cd backend && npm test
cd frontend_flutter && flutter test
```

`python backtest.py` in `epiquity_stock_api` checks the overall rating against past
prices. Run it after changing any signal.
