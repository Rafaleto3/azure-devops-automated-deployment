const release = () => process.env.APP_VERSION || process.env.VERCEL_GIT_COMMIT_SHA || "local";
const health = () => ({status: "ok"});
const version = () => ({version: release(), platform: process.env.VERCEL ? "vercel" : "container"});
module.exports = {health, version};
