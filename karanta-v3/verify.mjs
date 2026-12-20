import { chromium } from "playwright-core";
import chromiumBin from "@sparticuz/chromium";
import { pathToFileURL } from "node:url";
import assert from "node:assert/strict";
const browser = await chromium.launch({
  args: chromiumBin.args,
  executablePath: await chromiumBin.executablePath(),
});
const p = await browser.newPage();
p.setDefaultTimeout(3500);
p.on("pageerror", console.error);
p.on("requestfailed", (r) => console.log("failed", r.url().slice(0, 90)));
const url = process.argv[2] || pathToFileURL("public/v3/index.html").href;
for (const w of [390, 1440, 768, 320, 360, 375, 1024, 1200]) {
  await p.setViewportSize({ width: w, height: w < 768 ? 844 : 1024 });
  await p.goto(url);
  await p.waitForSelector("h1");
  for (let stage of ["home", "lesson"]) {
    await p.evaluate(() => document.fonts.ready);
    await p.waitForTimeout(100);
    console.log(
      w,
      stage,
      await p.evaluate(() => [
        document.body.scrollWidth,
        document.querySelector("h1").innerText,
        document.querySelector("audio")?.duration,
      ]),
    );
    if ([390, 1440, 768, 320].includes(w))
      await p.screenshot({ path: w + stage + ".png" });
    assert(
      await p.evaluate(
        () => document.documentElement.scrollWidth <= innerWidth,
      ),
    );
    if (stage === "home") await p.getByText("Essayer une leçon").click();
  }
  await p.locator("#listen").click();
  await p.waitForFunction(
    () => document.querySelector("audio").currentTime > 0,
  );
  await p.locator("#listen").click();
  await p.getByText("Sur le sac", { exact: true }).click();
  await p.waitForSelector(".wrong");
  await p.getByText("Dans le sac", { exact: true }).click();
  await p.getByText("Essayer une autre phrase").click();
  await p.getByText("Sur le sac", { exact: true }).click();
  await p.getByText("Terminer la séance").click();
  await p.waitForSelector("h2");
  await p.getByText("Retrouver ma progression").click();
  await p.getByText("Terminée · En autonomie").waitFor();
  await p.getByRole("navigation").getByText("Accueil").click();
  await p.getByText("Essayer une leçon").waitFor();
}
await browser.close();
