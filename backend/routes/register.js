import express from 'express';
import passport from "passport";
import { registerUserEmail } from '../controllers/register.js';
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
router.get('/email', (req, res) => {
// Usage: GET /api/register/email
// render html page with form to register
    res.sendFile('/emailRegister.html', {root: './views'});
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
