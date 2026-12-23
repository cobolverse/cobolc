// node tools/web/smoke.cjs URL: the page, in Chromium. It must load without
// errors, fill in its numbers, and its live compiler must turn fib's IR into
// COBOL (the real translator, in WebAssembly, in the browser). A translation
// that fails must not leave the last one's COBOL on the page, the check against
// native must work in the middle of a game (when DOOM was built), and a phone
// must not scroll sideways.
const { chromium } = require("playwright");
(async () => {
  const url = process.argv[2];
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1280, height: 900 } });
  const problems = [];
  page.on("pageerror", (e) => problems.push(`page error: ${e.message}`));
  page.on("console", (m) => { if (m.type() === "error") problems.push(`console: ${m.text()}`); });
  page.on("requestfailed", (r) => { if (new URL(r.url()).hostname === "localhost") problems.push(`failed: ${r.url()}`); });
  await page.goto(url, { waitUntil: "networkidle" });
  const steps = await page.locator("#stages .stage-btn").count();
  if (steps < 5) problems.push(`pipeline shows ${steps} stages`);
  const incidents = await page.locator(".incident").count();
  if (incidents < 5) problems.push(`${incidents} incidents`);
  await page.click("#translate");
  await page.waitForFunction(() => /Done\.|stopped/.test(document.querySelector("#translate-status").textContent), null, { timeout: 120000 });
  const status = await page.textContent("#translate-status");
  const cob = await page.textContent("#cob-out");
  if (!/^Done\./.test(status) || !cob.includes('PROGRAM-ID. CFN-0001 AS "c_fib"')) problems.push(`live compiler: ${status}`);
  // C in the IR box, then IR with no main(): both must clear fib's COBOL
  for (const [src, want] of [["int main(void) { return 42; }\n", /takes IR, not C/], ["define i32 @f() {\n  ret i32 1\n}\n", /no main\(\)/]]) {
    await page.click("#translate");
    await page.waitForFunction(() => /PROGRAM-ID/.test(document.querySelector("#cob-out").textContent), null, { timeout: 60000 });
    const good = await page.inputValue("#ir");
    await page.fill("#ir", src);
    await page.click("#translate");
    await page.waitForFunction(() => document.querySelector("#translate-status.err"), null, { timeout: 60000 });
    const err = await page.textContent("#translate-status");
    if (!want.test(err)) problems.push(`a failed translation says: ${err}`);
    if (/PROGRAM-ID/.test(await page.textContent("#cob-out"))) problems.push(`old COBOL is still there under: ${err}`);
    if (await page.isVisible("#ir-reset")) {
      await page.click("#ir-reset");
      await page.waitForFunction(() => document.querySelector("#ir").value.includes("@fib"));
    } else await page.fill("#ir", good);
  }
  const doom = await page.evaluate(async () => (await fetch("wasm/doom.wasm.gz", { method: "HEAD" })).ok).catch(() => false);
  if (doom) {
    const playing = () => page.waitForFunction((n) => window.__doom.running() && Number(document.querySelector("#st-frames").textContent.replace(/,/g, "")) > n, 5, { timeout: 180000 });
    await page.click("#doom-play");
    await playing();
    await page.click("#doom-check");
    await page.waitForFunction(() => document.querySelector("#verify-result").textContent, null, { timeout: 240000 });
    const verdict = await page.textContent("#verify-result");
    if (!/identical/.test(verdict)) problems.push(`verify, mid-game: ${verdict}`);
    await playing();
    console.log(`DOOM, checked in the middle of a game: ${verdict}`);
  }
  const phone = await browser.newPage({ viewport: { width: 390, height: 844 } });
  await phone.goto(url, { waitUntil: "networkidle" });
  const over = await phone.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth);
  if (over > 0) problems.push(`on a phone the page is ${over}px too wide`);
  console.log(`page: ${steps} pipeline stages, ${incidents} incidents; live compiler: ${status}`);
  await browser.close();
  if (problems.length) { console.error(problems.join("\n")); process.exit(1); }
})();
