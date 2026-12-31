import express from 'express';
import rateLimit from 'express-rate-limit';
import passport from "passport";
import { registerUserEmail, loginUserEmail } from '../controllers/register.js';
import { googleEnabled } from '../controllers/googleregister.js';
import { decryptToken } from '../utils/tokenHandler.js';

const router = express.Router();

router.post('/email', (req, res) => {
// Usage: POST /api/register/email
// Body: {username, password, email}
// Response: {message, apiToken, username}
    registerUserEmail(req, res);
}
);
// Slows down password guessing
const loginLimit = rateLimit({ windowMs: 15 * 60 * 1000, limit: 20, message: { message: 'Too many attempts. Try again in 15 minutes.' } });

router.post('/login', loginLimit, (req, res) => {
// Usage: POST /api/register/login
// Body: {email, password}
// Response: {apiToken, username}
    loginUserEmail(req, res);
}
);
router.get('/email', (req, res) => {
// Usage: GET /api/register/email
// render html page with form to register
    res.sendFile('/emailRegister.html', {root: './views'});
}
);

router.get('/methods', (req, res) => {
// Usage: GET /api/register/methods
// Response: {google}: whether to offer Google sign-in
    res.status(200).json({ google: googleEnabled });
}
);

router.use('/google', (req, res, next) => {
    if (!googleEnabled) {
        return res.status(503).json({ message: 'Google sign-in is not configured' });
    }
    next();
});

router.get('/google', passport.authenticate('google', {scope: ['openid', 'profile', 'email']}));

router.get('/google/callback',
    passport.authenticate('google', { failureRedirect: '/api/register/email' }),
    (req, res) => {
        // The app reads the token out of this page: see readJS in authScreen.dart
        res.status(200).json({ apiToken: decryptToken(req.user.apiToken) });
    });

export { router as registerRouter };
