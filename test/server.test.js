const {test, before, after} = require("node:test");
const assert = require("node:assert/strict");
const {createServer} = require("../server");
let server, base;
before(async () => {
  process.env.APP_VERSION = "test-release";
  server = createServer();
  await new Promise(resolve => server.listen(0, "127.0.0.1", resolve));
  base = "http://127.0.0.1:" + server.address().port;
});
after(() => new Promise(resolve => server.close(resolve)));
test("service health", async () => {
  const r = await fetch(base + "/api/healthz");
  assert.equal(r.status, 200);
  assert.deepEqual(await r.json(), {status:"ok"});
});
test("release identity", async () => {
  const r = await fetch(base + "/api/version");
  assert.equal(r.headers.get("cache-control"), "no-store");
  assert.equal((await r.json()).version, "test-release");
});
test("UI available", async () => {
  const r = await fetch(base);
  assert.match(await r.text(), /Cloud Migration Demo/);
});
test("unknown route and write requests rejected", async () => {
  assert.equal((await fetch(base + "/unknown")).status, 404);
  assert.equal((await fetch(base + "/api/version",{method:"POST"})).status, 405);
});
test("Vercel handlers use the same service contract", () => {
  for (const [handler, expected] of [[require("../api/healthz"), {status:"ok"}], [require("../api/version"), {version:"test-release",platform:"container"}]]) {
    const response = {setHeader(k,v){assert.equal(k,"Cache-Control");assert.equal(v,"no-store")},status(n){assert.equal(n,200);return this},json(value){assert.deepEqual(value,expected)}};
    handler({},response);
  }
});
