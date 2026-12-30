import { config } from "./config.js";
//express
import express from 'express';
import session from "express-session"
//middleware
import morgan from 'morgan';
import cors from 'cors';
import { verifyToken } from './middlewares/verifyToken.js';
import { requireAdmin } from './middlewares/requireAdmin.js';
// import db connction
import { connectDB } from './db/connect.js';
// router imports
import passport from 'passport';
import { stocksToDbRouter } from './routes/stocksToDb.js';
import { stockSearchRouter } from './routes/stockSearch.js';
import { registerRouter } from './routes/register.js';
import { watchlistRouter } from "./routes/watchlist.js";
import { stockDataRouter } from "./routes/stockData.js";
import { getNewsRouter } from "./routes/getNews.js";


const app = express();

// middleware
app.use(session({ secret: config.sessionSecret, resave: false, saveUninitialized: false }));
app.use(passport.initialize());
app.use(passport.session());
app.use(morgan('dev'));
app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));


// routes
app.get('/', (req, res) => {
    res.redirect('/api/docs');
    }
);
app.get('/api/docs', (req, res) => {
    res.sendFile('/docs.html', {root: './views'});
    }
);
app.use('/stockstodb', stocksToDbRouter);
app.use('/api/search/', stockSearchRouter);
app.use('/api/register/', registerRouter);
app.use('/api/watchlist/', watchlistRouter);
app.use('/api/stockdata/', stockDataRouter);
app.use('/api/getnews/', getNewsRouter);
// The stock API calls this to check that a token belongs to an admin
app.get('/dbauth', verifyToken, requireAdmin, (req, res) => {
    res.status(200).json({ message: "Authorised", isAdmin: true });
});


// connect to database and start server
const start = async () => {
    try {
        await connectDB(config.mongoUri);
        console.log('MongoDB Connected...');
        app.listen(config.port, () => {
            console.log(`Server started on port ${config.port}`);
        }
        );
    } catch (error) {
        console.error(error);
    }
}
start();
