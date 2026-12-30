// All settings come from environment variables. See .env.example.
import "dotenv/config";

const required = ["MONGO_URI", "DEVELOPER_SECRET", "INIT_VECTOR", "SESSION_SECRET"];
const missing = required.filter((name) => !process.env[name]);
if (missing.length > 0) {
    throw new Error(`Missing environment variables: ${missing.join(", ")}. See backend/.env.example`);
}

const config = {
    port: process.env.PORT || 3000,
    mongoUri: process.env.MONGO_URI,
    // Encrypts API tokens: 32 and 16 characters
    developerSecret: process.env.DEVELOPER_SECRET,
    initVector: process.env.INIT_VECTOR,
    sessionSecret: process.env.SESSION_SECRET,
    stockApiUrl: process.env.STOCK_API_URL || "http://localhost:8000",
    google: {
        clientID: process.env.GOOGLE_CLIENT_ID,
        clientSecret: process.env.GOOGLE_CLIENT_SECRET,
        callbackURL: process.env.GOOGLE_CALLBACK_URL || "http://localhost:3000/api/register/google/callback",
    },
    newsApiKey: process.env.NEWS_API_KEY,
    aws: {
        region: process.env.AWS_REGION || "ap-south-1",
        accessKeyId: process.env.AWS_ACCESS_KEY_ID,
        secretAccessKey: process.env.AWS_SECRET_ACCESS_KEY,
    },
};

export { config };
