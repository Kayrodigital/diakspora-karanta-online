const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const esbuild = require("esbuild");
const source = path.join(__dirname, "../src/features/v3/platform/releaseGuard.ts");
const bundle = esbuild.transformSync(fs.readFileSync(source, "utf8"), {
  loader: "ts",
  format: "cjs",
  define: { "import.meta": "{}" },
});
const m = { exports: {} };
new Function("module", "exports", bundle.code)(m, m.exports);
const { qaHostAllowed } = m.exports;
for (const host of [
  "karanta.diakspora.com",
  "diakspora-karanta-online.vercel.app",
  "evil.vercel.app",
  "diakspora-karanta-online-x.vercel.app.evil.test",
  "example.com",
]) assert.equal(qaHostAllowed(host, "preview"), false, host);
for (const host of [
  "localhost", "127.0.0.1", "[::1]",
  "diakspora-karanta-online-abc123-kayro-digital.vercel.app",
  "diakspora-karanta-online-git-feat-karanta-v3-l29-kayro-digital.vercel.app",
]) {
  assert.equal(qaHostAllowed(host, "preview"), true, host);
  assert.equal(qaHostAllowed(host, "production"), false, host);
}
assert.match(fs.readFileSync(path.join(__dirname, "../src/features/v3/platform/client.ts"),"utf8"), /!qaPreviewAllowed\(\)/);
assert.match(fs.readFileSync(path.join(__dirname, "../src/routes/v3.tsx"),"utf8"), /!qaPreviewAllowed\(\)/);
console.log("PASS QA host/deployment guard, legacy production host rejected");
