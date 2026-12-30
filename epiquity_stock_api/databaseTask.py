import pandas as pd
import yfinance as yf

STOCKS_CSV = 'nseStocksData.csv'


def add_sector_industry():
    """
    Look up the sector and industry of every stock and save them to finaldata2.csv
    """
    stocks = pd.read_csv(STOCKS_CSV)
    for row, symbol in stocks['yahooFinanceSymbol'].items():
        info = yf.Ticker(symbol).info
        if info.get('sector'):
            stocks.loc[row, 'sector'] = info['sector']
            stocks.loc[row, 'industry'] = info.get('industry')
        else:
            print('no sector found for', symbol)
    stocks.to_csv('finaldata2.csv', index=False)


def write_to_db():
    return pd.read_csv(STOCKS_CSV).fillna('').to_dict(orient='records')
