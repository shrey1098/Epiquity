import { fakeResponse } from "./setup.js";
import assert from "node:assert/strict";
import { beforeEach, test } from "node:test";

const { User } = await import("../models/user.js");
const { registerUserEmail, loginUserEmail } = await import("../controllers/register.js");
const { findOrCreateGoogleUser } = await import("../controllers/googleregister.js");
const { requireAdmin } = await import("../middlewares/requireAdmin.js");
const { generateToken, hashToken, decryptToken } = await import("../utils/tokenHandler.js");

let saved;
beforeEach(() => {
    saved = undefined;
    User.findOne = async () => null;
    User.prototype.save = async function () { await this.validate(); saved = this; };
});

const register = async (body) => {
    const res = fakeResponse();
    await registerUserEmail({ body }, res);
    return res;
};

test("email sign-up returns a working token and never stores the password itself", async () => {
    const res = await register({ username: "a", password: "secret", email: "a@b.co" });
    assert.equal(res.code, 201);
    assert.equal(hashToken(res.body.apiToken), saved.apiToken);
    assert.ok(!saved.password.includes("secret"));
});

test("email sign-up rejects bad input", async () => {
    const good = { username: "a", password: "p", email: "a@b.co" };
    for (const bad of [{ email: "a.b" }, { email: "a@b" }, { email: { $ne: null } }, { password: "" }, { isAdmin: true }]) {
        assert.equal((await register({ ...good, ...bad })).code, 400, JSON.stringify(bad));
    }
    assert.equal(saved, undefined);
});

test("sign-in returns the same token, and only for the right password", async () => {
    const { body } = await register({ username: "a", password: "secret", email: "a@b.co" });
    const signIn = async (user, password) => {
        User.findOne = async () => user;
        const res = fakeResponse();
        await loginUserEmail({ body: { email: "a@b.co", password } }, res);
        return res;
    };
    assert.equal((await signIn(saved, "secret")).body.apiToken, body.apiToken);
    assert.equal((await signIn(saved, "wrong")).code, 401);
    assert.equal((await signIn(null, "secret")).code, 401);
    assert.equal((await signIn({ googleId: "1" }, "secret")).code, 401);
    assert.equal((await signIn({ password: "old-plaintext" }, "old-plaintext")).code, 401);
});

test("a new Google user gets the token that was saved", async () => {
    const profile = { id: "1", name: { givenName: "x" }, _json: { email: "x@x.co" } };
    const user = await new Promise((resolve, reject) =>
        findOrCreateGoogleUser("", "", profile, (err, result) => (err ? reject(err) : resolve(result))));
    assert.equal(user, saved);
    assert.equal(hashToken(decryptToken(user.apiToken)), saved.apiToken);
});

test("only admins pass requireAdmin", () => {
    for (const [isAdmin, allowed] of [[true, true], [false, false], [undefined, false]]) {
        const res = fakeResponse();
        res.locals.isAdmin = isAdmin;
        let passed = false;
        requireAdmin({}, res, () => { passed = true; });
        assert.equal(passed, allowed);
        assert.equal(res.code, allowed ? undefined : 403);
    }
});

test("tokens survive being put in a URL", () => {
    for (let i = 0; i < 200; i++) {
        const token = generateToken();
        assert.equal(new URLSearchParams(`apiToken=${token}`).get("apiToken"), token);
    }
});
