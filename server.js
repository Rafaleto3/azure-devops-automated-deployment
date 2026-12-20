const http = require("node:http");
const fs = require("node:fs");
const path = require("node:path");
const {health, version} = require("./src/status");

const html = fs.readFileSync(path.join(__dirname, "public/index.html"));
const createServer = () => http.createServer((req, res) => {
  const securityHeaders = {
    "X-Content-Type-Options": "nosniff",
    "Referrer-Policy": "no-referrer",
    "Cache-Control": "no-store"
  };
  const send = (code, type, body) => {
    res.writeHead(code, {...securityHeaders, "Content-Type": type});
    res.end(req.method === "HEAD" ? undefined : body);
  };
  if (req.method !== "GET" && req.method !== "HEAD") return send(405, "application/json", '{"error":"method not allowed"}');
  const pathname = String(req.url).split("?")[0];
  if (pathname === "/api/healthz") return send(200, "application/json", JSON.stringify(health()));
  if (pathname === "/api/version") return send(200, "application/json", JSON.stringify(version()));
  if (pathname === "/") return send(200, "text/html; charset=utf-8", html);
  return send(404, "application/json", '{"error":"not found"}');
});
if (require.main === module) createServer().listen(Number(process.env.PORT || 8080), "0.0.0.0", () => console.log("demo listening"));
module.exports = {createServer};
