// Screenshots of the app for the website's home page (pkgdown/assets/img).
//
// Start the app with the HIV example, for example
//   Rscript -e 'devtools::load_all(); shiny::runApp(pexeasy_app(pex_example("hiv")), port = 7788)'
// then run
//   node tools/pex_site_shots.js http://127.0.0.1:7788 <folder>
// which writes app-results.png, app-diagram.png, app-tornado.png and app-psa.png
// at twice the screen's resolution. The site uses them as WebP files 1800
// (results) or 1400 (the others) pixels wide, in pkgdown/assets/img.
const { chromium } = require("playwright");

(async () => {
  const [url, out] = process.argv.slice(2);
  if (!url || !out) {
    console.error("Usage: node tools/pex_site_shots.js <app address> <folder>");
    process.exit(2);
  }
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1360, height: 820 }, deviceScaleFactor: 2 });
  await page.goto(url, { waitUntil: "networkidle" });
  await page.waitForTimeout(3000);
  await page.click('.modal.show button:has-text("Expert view")');
  await page.waitForTimeout(800);

  await page.click('.navbar a.nav-link:has-text("Results")');
  await page.waitForTimeout(4000);
  await page.screenshot({ path: out + "/app-results.png" });

  await page.click('.navbar a.nav-link:has-text("Build")');
  await page.waitForTimeout(1500);
  await page.click('.tab-pane.active .nav-link:has-text("6. Transitions")');
  await page.waitForTimeout(2500);
  const diagram = page.locator(".card:has(#diagram)").first();
  await diagram.scrollIntoViewIfNeeded();
  await page.waitForTimeout(1200);
  await diagram.screenshot({ path: out + "/app-diagram.png" });

  await page.click('.navbar a.nav-link:has-text("Sensitivity")');
  await page.waitForTimeout(1200);
  await page.click('.tab-pane.active .nav-link:has-text("One-way (DSA)")');
  await page.click("#run_dsa");
  await page.waitForTimeout(7000);
  const tornado = page.locator("#dsa_plot").first();
  await tornado.scrollIntoViewIfNeeded();
  await tornado.screenshot({ path: out + "/app-tornado.png" });

  await page.click('.tab-pane.active .nav-link:has-text("Probabilistic (PSA)")');
  await page.click("#run_psa");
  await page.waitForTimeout(15000);
  const plane = page.locator("#psa_ce");
  const ceac = page.locator("#psa_ceac");
  await plane.scrollIntoViewIfNeeded();
  await page.waitForTimeout(2500);
  const a = await plane.boundingBox();
  const c = await ceac.boundingBox();
  const x = Math.min(a.x, c.x) - 8;
  const y = Math.min(a.y, c.y) - 8;
  await page.screenshot({
    path: out + "/app-psa.png",
    clip: { x, y, width: c.x + c.width - x + 8,
            height: Math.max(a.y + a.height, c.y + c.height) - y + 8 }
  });
  await browser.close();
})();
