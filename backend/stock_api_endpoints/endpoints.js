import fetch from "node-fetch";
import { config } from "../config.js";

const getStocksApiEndpoint = (symbol, operation) =>
    `${config.stockApiUrl}/api/stocks/${encodeURIComponent(symbol)}/${operation}`;

const getStocksDictAllEndpoint = (apiToken) =>
    `${config.stockApiUrl}/stocks/dict/all?apiToken=${encodeURIComponent(apiToken)}`;

const makeRequest = async (url) => {
    const response = await fetch(url);
    if (!response.ok) {
        const error = new Error(`Stock API returned ${response.status}`);
        error.status = response.status;
        throw error;
    }
    return response.json();
};

export { getStocksDictAllEndpoint, getStocksApiEndpoint, makeRequest };
