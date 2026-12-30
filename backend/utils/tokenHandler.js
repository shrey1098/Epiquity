import { createCipheriv, createDecipheriv, randomBytes } from "crypto";
import { config } from "../config.js";

const algorithm = "aes-256-cbc";

// Tokens are sent in URLs, so they must not contain characters such as "+"
const generateToken = () => randomBytes(24).toString("base64url");

// Tokens are encrypted, not hashed, so that Google sign-in can return an existing token
const hashToken = (token) => {
    const cipher = createCipheriv(algorithm, config.developerSecret, config.initVector);
    return cipher.update(token, "utf-8", "hex") + cipher.final("hex");
};

const decryptToken = (encryptedToken) => {
    const decipher = createDecipheriv(algorithm, config.developerSecret, config.initVector);
    return decipher.update(encryptedToken, "hex", "utf-8") + decipher.final("utf-8");
};

export { generateToken, hashToken, decryptToken };
