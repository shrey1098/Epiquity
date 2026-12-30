import { Stocks } from '../models/stocks.js';

const stockSearch = async (req, res) => {
    try {
        // find stocks which contain the search term and return 10 results
        const term = String(req.query.q || '').replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
        const stocks = await Stocks.find({
            $or: [
                { symbol: { $regex: term, $options: 'i' } },
                { name: { $regex: term, $options: 'i' } },
            ],
        }).limit(10);
        res.status(200).json(stocks);
    } catch (error) {
        console.error(error);
        res.status(400).json({ message: 'Bad Request' });
    }
}

export { stockSearch };
