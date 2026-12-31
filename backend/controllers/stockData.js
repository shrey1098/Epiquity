import { makeRequest, getStocksApiEndpoint } from "../stock_api_endpoints/endpoints.js";
import { Stocks } from "../models/stocks.js";

const sendError = (res, error) => {
    console.error(error);
    if (error.status === 404) {
        return res.status(404).json({ message: "Stock not found" });
    }
    return res.status(502).json({ message: "Could not load stock data" });
};

// Forward a request to the stock API and return its answer unchanged
const forward = async (req, res, operation) => {
    const { symbol } = req.query;
    if (!symbol) {
        return res.status(400).json({ message: "Symbol not provided" });
    }
    try {
        return res.status(200).json(await makeRequest(getStocksApiEndpoint(symbol, operation)));
    } catch (error) {
        return sendError(res, error);
    }
};

const getStockPriceRange = (req, res) => {
    const params = new URLSearchParams({ range: req.query.range || 60, close: req.query.close === "true" });
    return forward(req, res, `price?${params}`);
};

const getStockPrice = (req, res) => forward(req, res, "price");

const getStockTechnicals = (req, res) => forward(req, res, "technicals");

const getStockFinancials = (req, res) => forward(req, res, "financials");

const getStockSummary = (req, res) => forward(req, res, "summary");

const getStockLesson = (req, res) => forward(req, res, `lesson/${encodeURIComponent(req.query.indicator)}`);

const getStockAllInfo = async (req, res) => {
    const { symbol } = req.query;
    if (!symbol) {
        return res.status(400).json({ message: "Symbol not provided" });
    }
    try {
        // Must match exactly: a partial match for TI.NS finds MARUTI.NS
        const stock = await Stocks.findOne({ yahooFinanceSymbol: String(symbol).toUpperCase() });
        // An index such as ^NSEI has numbers but is not a company in the database
        if (!stock && !String(symbol).startsWith("^")) {
            return res.status(404).json({ message: "Stock not found" });
        }
        const numbers = await makeRequest(getStocksApiEndpoint(stock?.yahooFinanceSymbol ?? symbol, "allinfo"));
        return res.status(200).json({
            name: stock?.name,
            tickername: stock?.symbol,
            marketcap: stock?.marketCap,
            industry: stock?.industry,
            sector: stock?.sector,
            Numbers: numbers,
        });
    } catch (error) {
        return sendError(res, error);
    }
};

export { getStockPriceRange, getStockPrice, getStockTechnicals, getStockFinancials, getStockSummary, getStockLesson, getStockAllInfo };
