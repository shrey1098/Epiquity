import { User } from "../models/user.js";
import { hashToken } from "../utils/tokenHandler.js";

// The app sends "Authorization: Bearer <token>". ?apiToken=<token> also works, but ends up in logs.
const verifyToken = async (req, res, next) => {
    const apiToken = req.get("Authorization")?.replace(/^Bearer /, "") || req.query.apiToken;
    if (typeof apiToken !== "string" || !apiToken) {
        return res.status(401).json({ message: 'apiToken not provided' });
    }
    try {
        const user = await User.findOne({ apiToken: hashToken(apiToken) });
        if (!user) {
            return res.status(401).json({ message: 'user not found' });
        }
        res.locals._id = user._id;
        res.locals.isAdmin = user.isAdmin;
        res.locals.apiToken = apiToken;
        next();
    } catch (error) {
        console.error(error);
        return res.status(500).json({ message: 'Could not check the token' });
    }
};

export { verifyToken };
