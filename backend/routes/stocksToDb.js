import express from 'express';
import { stocksToDb } from '../controllers/stocksToDb.js';
import { verifyToken } from '../middlewares/verifyToken.js';
import { requireAdmin } from '../middlewares/requireAdmin.js';

const router = express.Router();

// add stocks data to db
// Usage: GET /stockstodb?apiToken=<admin token>
router.get('/', verifyToken, requireAdmin, stocksToDb);

export { router as stocksToDbRouter };
