import { User } from "../models/user.js";
import { hashToken, generateToken, decryptToken } from "../utils/tokenHandler.js";
import { hashPassword, verifyPassword } from "../utils/passwordHandler.js";

const registerUserEmail = async (req, res) => {
    const { username, password, email } = req.body;
    if (req.body.isAdmin) {
        return res.status(400).json({ message: "Not allowed" });
    }
    // Checking for strings also stops objects such as {"$ne": null} reaching the database query
    if (![username, password, email].every((field) => typeof field === "string" && field)) {
        return res.status(400).json({ message: "username, password and email are required" });
    }
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
        return res.status(400).json({ message: "Invalid email" });
    }
    try {
        if (await User.findOne({ email })) {
            return res.status(400).json({ error: "Email already in use" });
        }
        const apiToken = generateToken();
        const user = new User({
            username,
            password: await hashPassword(password),
            email,
            apiToken: hashToken(apiToken),
            dateJoined: new Date(),
        });
        await user.save();
        return res.status(201).json({ message: "User created successfully", apiToken, username });
    } catch (error) {
        console.error(error);
        return res.status(500).json({ message: "Could not create user" });
    }
};

const loginUserEmail = async (req, res) => {
    const { email, password } = req.body;
    if (typeof email !== "string" || typeof password !== "string") {
        return res.status(400).json({ message: "email and password are required" });
    }
    try {
        const user = await User.findOne({ email });
        // Google users have no password. Accounts from before passwords were hashed have no ":"
        const valid = user?.password?.includes(":") && await verifyPassword(password, user.password);
        if (!valid) {
            return res.status(401).json({ message: "Wrong email or password" });
        }
        return res.status(200).json({ apiToken: decryptToken(user.apiToken), username: user.username });
    } catch (error) {
        console.error(error);
        return res.status(500).json({ message: "Could not sign in" });
    }
};

export { registerUserEmail, loginUserEmail };
