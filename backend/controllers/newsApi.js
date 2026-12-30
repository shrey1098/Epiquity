import NewsAPI from "newsapi";
import { ComprehendClient, BatchDetectSentimentCommand } from "@aws-sdk/client-comprehend";
import { config } from "../config.js";
import { Stocks } from "../models/stocks.js";

const newsEnabled = Boolean(config.newsApiKey && config.aws.accessKeyId && config.aws.secretAccessKey);
const newsapi = newsEnabled && new NewsAPI(config.newsApiKey);
const comprehend = newsEnabled && new ComprehendClient({
    region: config.aws.region,
    credentials: { accessKeyId: config.aws.accessKeyId, secretAccessKey: config.aws.secretAccessKey },
});

const getNews = async (req, res) => {
    const symbol = req.query.symbol;
    if (!symbol) {
        return res.status(400).json({ message: "Symbol not provided" });
    }
    if (!newsEnabled) {
        return res.status(503).json({ message: "News is not configured" });
    }
    try {
        const stock = await Stocks.findOne({ yahooFinanceSymbol: String(symbol) });
        if (!stock) {
            return res.status(404).json({ message: "Stock not found" });
        }
        const response = await newsapi.v2.everything({
            q: stock.name,
            domains: 'moneycontrol.com, business-standard.com, businesstoday.in',
            language: 'en',
            sortBy: 'relevancy',
            page: 1,
            pageSize: 5,
        });
        // Comprehend rejects empty text and empty lists
        const articles = response.articles.filter((article) => article.content);
        if (articles.length === 0) {
            return res.status(200).json([]);
        }
        const sentiment = await comprehend.send(new BatchDetectSentimentCommand({
            TextList: articles.map((article) => article.content),
            LanguageCode: "en",
        }));
        const sentimentByIndex = new Map(sentiment.ResultList.map((result) => [result.Index, result.Sentiment]));
        return res.status(200).json(articles.map(({ title, description, content, urlToImage, url }, i) => (
            { title, description, content, urlToImage, url, sentiment: sentimentByIndex.get(i) }
        )));
    } catch (error) {
        console.error(error);
        return res.status(502).json({ message: "Could not load news" });
    }
};

export { getNews };
