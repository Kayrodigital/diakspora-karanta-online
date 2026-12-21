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
assert.match(fs.readFileSync(path.join(__dirname, "../src/features/v3/platform/client.ts"),"utf8"), /!releaseAllowed\(\)/);
assert.match(fs.readFileSync(path.join(__dirname, "../src/routes/v3.tsx"),"utf8"), /!releaseAllowed\(\)/);
console.log("PASS QA host/deployment guard, legacy production host rejected");
const {releaseMode,liveOrigin}=m.exports;
const target="karanta.diakspora.com";
const cfg={VITE_KARANTA_V3_RELEASE:"production",VITE_VERCEL_ENV:"production",VITE_SUPABASE_URL:liveOrigin,VITE_SUPABASE_PUBLISHABLE_KEY:"sb_publishable_test"};
assert.equal(releaseMode(target,cfg),"production");
for(const host of ["localhost","diakspora-karanta-online-abc-kayro-digital.vercel.app",target+".example.org"])
 assert.equal(releaseMode(host,cfg),"blocked");
for(const changes of [{VITE_SUPABASE_URL:"https://wtwrxxuqdvtfkkeimird.supabase.co"},{VITE_VERCEL_ENV:"preview"},{VITE_SUPABASE_PUBLISHABLE_KEY:""},{VITE_KARANTA_V3_RELEASE:undefined}])
 assert.equal(releaseMode(target,{...cfg,...changes}),"blocked");
assert.equal(releaseMode("localhost",{}),"qa");
console.log("PASS activation explicite, isolation QA et production, destination incorrecte refusée");
const {shareNotice}=m.exports;
const on={...cfg,VITE_KARANTA_LIVE_EMAILS:"enabled"};
assert.match(shareNotice(target,on),/^Les élèves recevront automatiquement un e-mail d’invitation\. Vous pouvez également partager le lien directement\.$/);
for(const v of [undefined,"","true","false","disabled"])
 assert.match(shareNotice(target,{...cfg,VITE_KARANTA_LIVE_EMAILS:v}),/^Partagez cette invitation/);
for(const vars of [{},{VITE_KARANTA_LIVE_EMAILS:"enabled"}]) assert.match(shareNotice("localhost",vars),/^En test/);
assert.doesNotMatch(shareNotice("localhost",on),/automatiquement|En test/);
console.log("PASS message de partage : automatique seulement si activé en production, test seulement en QA");
