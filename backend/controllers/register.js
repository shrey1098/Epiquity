import { User } from "../models/user.js";
import { hashToken, generateToken } from "../utils/tokenHandler.js";
import { hashPassword } from "../utils/passwordHandler.js";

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

export { registerUserEmail };
