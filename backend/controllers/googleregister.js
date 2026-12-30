import passport from "passport";
import { Strategy as GoogleStrategy } from "passport-google-oauth20";
import { config } from "../config.js";
import { User } from "../models/user.js";
import { hashToken, generateToken } from "../utils/tokenHandler.js";

const googleEnabled = Boolean(config.google.clientID && config.google.clientSecret);

// Find the user for a Google profile, creating one on first sign-in
const findOrCreateGoogleUser = async (accessToken, refreshToken, profile, cb) => {
    try {
        let user = await User.findOne({ googleId: profile.id });
        if (!user) {
            user = new User({
                username: profile.name.givenName,
                email: profile._json.email,
                googleId: profile.id,
                apiToken: hashToken(generateToken()),
                dateJoined: new Date(),
                isVerified: true,
            });
            await user.save();
        }
        return cb(null, user);
    } catch (err) {
        return cb(err);
    }
};

if (googleEnabled) {
    passport.use(new GoogleStrategy(config.google, findOrCreateGoogleUser));
} else {
    console.warn("Google sign-in is off: GOOGLE_CLIENT_ID and GOOGLE_CLIENT_SECRET are not set");
}

passport.serializeUser(function (user, cb) {
    cb(null, user);
});
passport.deserializeUser(function (user, cb) {
    cb(null, user);
});

export { googleEnabled, findOrCreateGoogleUser };
