// Import first in every test: settings must exist before config.js loads.
// NEWS and GOOGLE keys are left out, so tests can never call those services.
Object.assign(process.env, {
    MONGO_URI: "unused",
    DEVELOPER_SECRET: "0123456789abcdef0123456789abcdef",
    INIT_VECTOR: "0123456789abcdef",
    SESSION_SECRET: "test",
    GOOGLE_CLIENT_ID: "",
    NEWS_API_KEY: "",
});

export const fakeResponse = () => ({
    locals: {},
    status(code) { this.code = code; return this; },
    json(body) { this.body = body; return this; },
});
