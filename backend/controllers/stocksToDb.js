import { Stocks } from '../models/stocks.js';
import { getStocksDictAllEndpoint, makeRequest } from '../stock_api_endpoints/endpoints.js';

// Load the stock list into the database. Safe to run again: existing stocks are updated.
const stocksToDb = async (req, res) => {
    try {
        const { stocks } = await makeRequest(getStocksDictAllEndpoint(res.locals.apiToken));
        await Stocks.bulkWrite(stocks.map((stock) => ({
            updateOne: {
                filter: { yahooFinanceSymbol: stock.yahooFinanceSymbol },
                update: { $set: stock },
                upsert: true,
            },
        })));
        return res.status(200).json({ message: 'Stocks added to db', count: await Stocks.countDocuments() });
    } catch (error) {
        console.error(error);
        return res.status(502).json({ message: 'Could not load stocks' });
    }
};

export { stocksToDb };
