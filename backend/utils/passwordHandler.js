import { randomBytes, scrypt, timingSafeEqual } from "crypto";
import { promisify } from "util";

const scryptAsync = promisify(scrypt);

// Returns "salt:hash"
const hashPassword = async (password) => {
    const salt = randomBytes(16).toString("hex");
    const hash = await scryptAsync(password, salt, 64);
    return `${salt}:${hash.toString("hex")}`;
};

const verifyPassword = async (password, stored) => {
    const [salt, hash] = stored.split(":");
    return timingSafeEqual(Buffer.from(hash, "hex"), await scryptAsync(password, salt, 64));
};

export { hashPassword, verifyPassword };
