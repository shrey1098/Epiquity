import { Watchlist } from "../models/watchlist.js";
import { Stocks } from "../models/stocks.js";
import { getStocksApiEndpoint, makeRequest } from "../stock_api_endpoints/endpoints.js";

const getWatchList = async (req, res) => {
    // all watchlist items for the user, each with its stock and current summary
    try {
        const watchlist = await Watchlist.find({ user: res.locals._id });
        const items = await Promise.all(watchlist.map(async (item) => {
            const stock = await Stocks.findById(item.stock);
            if (!stock) {
                return null;
            }
            // One stock without data must not hide the rest of the list
            const summary = await makeRequest(getStocksApiEndpoint(stock.yahooFinanceSymbol, 'summary')).catch((error) => {
                console.error(error);
                return null;
            });
            return {
                symbol: stock.yahooFinanceSymbol,
                name: stock.name,
                sector: stock.sector,
                addedPrice: item.price,
                addedOn: item.date,
                summary,
            };
        }));
        return res.status(200).json(items.filter(Boolean));
    }
    catch (error) {
        console.error(error);
        res.status(400).json({ message: 'Bad Request' });
    }
}

const postWatchList = async (req, res) => {
    // add a stock at its current price, or with ?updated=true refresh the saved price
    try {
        const { yahooFinanceSymbol } = req.body;
        const stock = await Stocks.findOne({ yahooFinanceSymbol: String(yahooFinanceSymbol) });
        if (!stock) {
            return res.status(400).json({ message: 'Stock not found' });
        }
        const existing = await Watchlist.findOne({ user: res.locals._id, stock: stock._id });
        if (existing && req.query.updated !== "true") {
            return res.status(400).json({ message: 'Stock already in watchlist' });
        }
        const { price } = await makeRequest(getStocksApiEndpoint(yahooFinanceSymbol, 'price'));
        if (existing) {
            existing.price = price.price;
            await existing.save();
            return res.status(200).json({ message: 'Stock updated' });
        }
        await Watchlist.create({ user: res.locals._id, stock: stock._id, price: price.price, date: new Date() });
        return res.status(200).json({ message: 'Stock added to watchlist' });
    }
    catch (error) {
        console.error(error);
        return res.status(400).json({ message: 'Bad Request' });
    }
}


const deleteWatchList = async (req, res) => {
    // delete watchlist item
    try {
        const stock = await Stocks.findOne({ yahooFinanceSymbol: String(req.body.yahooFinanceSymbol) });
        if(!stock){
            return res.status(400).json({ message: 'Stock not found' });
        }
        const watchlist = await Watchlist.findOneAndDelete({ user: res.locals._id, stock: stock._id });
        if(!watchlist){
            return res.status(400).json({ message: 'Stock not in watchlist' });
        }
        return res.status(200).json({ message: 'Stock removed from watchlist' });
    }
    catch (error) {
        console.error(error);
        return res.status(400).json({ message: 'Bad Request' });
    }
}

export { getWatchList, postWatchList, deleteWatchList };
