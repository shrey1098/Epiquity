// Use after verifyToken
const requireAdmin = (req, res, next) => {
    if (res.locals.isAdmin !== true) {
        return res.status(403).json({ message: "Not Authorised" });
    }
    next();
};

export { requireAdmin };
