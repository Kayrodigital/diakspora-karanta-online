import { chromium } from "playwright-core";
import bin from "@sparticuz/chromium";
import assert from "node:assert/strict";
import { pathToFileURL } from "node:url";
const browser = await chromium.launch({
  args: bin.args,
  proxy: process.env.HTTPS_PROXY
    ? { server: process.env.HTTPS_PROXY }
    : undefined,
  executablePath: await bin.executablePath(),
});
try {
  const page = await browser.newPage();
  const errors = [];
  page.on("pageerror", (e) => errors.push(e.message));
  page.on("requestfailed", (r) => {
    if (r.url().includes("supabase.co"))
      console.log("QA", r.failure()?.errorText);
  });
  page.on("request", (r) => {
    if (
      r.url().startsWith("https:") &&
      (!r
        .url()
        .startsWith(
          "https://wtwrxxuqdvtfkkeimird.supabase.co/rest/v1/subjects?",
        ) ||
        r.method() !== "GET")
    )
      errors.push("Unexpected request");
  });
  page.setDefaultTimeout(4500);
  const url = process.argv[2] || pathToFileURL("public/v3/index.html").href;
  const text = (t) => page.getByText(t, { exact: true });
  const click = (t) => text(t).first().click();
  const nav = (t) => page.getByRole("navigation").getByText(t).click();
  const width = async (w) => {
    await page.setViewportSize({ width: w, height: 900 });
    await page.evaluate(() => document.fonts.ready);
    await page.waitForTimeout(125);
    assert(
      await page.evaluate(
        () => document.documentElement.scrollWidth <= innerWidth,
      ),
      "overflow " + w,
    );
  };
  await page.goto(url + "#apprendre");
  await page.locator(".qaInfo button:enabled").waitFor({ timeout: 24000 });
  console.log(await page.locator(".qaInfo").innerText());
  for (const w of [320, 360, 375, 390, 768, 1024, 1200, 1440]) {
    await width(w);
    if ([390, 768, 1440].includes(w))
      await page.screenshot({ path: "catalog" + w + ".png", fullPage: true });
  }
  if (await text("Livre QA fictif").count()) {
    await click("Livre QA fictif");
    await page.getByRole("link", { name: /Séance QA fictive/ }).click();
    await text(
      "Aucune ressource accessible en visiteur pour cette séance.",
    ).waitFor();
    await page.locator("textarea").fill("qa test");
    await click("Marquer la présentation comme lue");
    await click("Retour au livre");
    await page.getByText(/Présentation lue/).waitFor();
    await click("Catalogue");
    console.log("QA path OK");
  } else if (process.env.REQUIRE_QA) throw Error("Missing published fixture");
  await click("En classe");
  assert.equal(await text("Comprendre une phrase").count(), 0);
  await click("Lecture arabe");
  await click("Retour au catalogue");
  assert.equal(await text("En classe").getAttribute("aria-pressed"), "true");
  await click("En solo");
  await click("Comprendre une phrase");
  await click("Essayer une leçon");
  await page.locator("#listen").waitFor();
  await nav("Mon espace");
  await click("Aminata");
  await page.locator("textarea").fill("A");
  await click("Moussa");
  assert.equal(await page.locator("textarea").inputValue(), "");
  await page.locator("textarea").fill("M");
  await click("Aminata");
  assert.equal(await page.locator("textarea").inputValue(), "A");
  await nav("Apprendre");
  await text("Mon espace · Aminata").waitFor();
  await page.reload();
  await text("Mon espace · Aminata").waitFor();
  await page.route("**/rest/v1/**", (r) => r.abort());
  await page.reload();
  await text("Réessayer").waitFor();
  await click("Comprendre une phrase");
  await text("Essayer une leçon").waitFor();
  assert.deepEqual(errors, []);
  console.log("Filters, profiles, notes, offline and widths OK");
} finally {
  await browser.close();
}
