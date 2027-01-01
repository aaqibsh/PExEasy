// Check the web version of PExEasy in a headless browser (D117).
//
// Usage, from the root of the package:
//   node tools/check_pexeasy_web.js <appdir> <expected.json> [engine]
// tools/check_pexeasy_web.R builds the app, writes expected.json (what R
// computes from the same sources) and runs this script in each engine asked.
// The engine is chromium (of Chrome and Edge; the default), firefox or
// webkit (of Safari).
//
// The built app is served on this computer only and opened in the headless
// browser, where the check does what a visitor would: it reads the welcome
// and the Help page's card About PExEasy (D152), opens three examples, one
// of them a decision tree, runs the one-way analysis of two of
// them, reads a tornado diagram at the pointer, runs a PSA, reads its
// acceptability curves at the pointer, downloads the report and the methods,
// saves the model and opens it again, makes a survival curve from its
// parameters and adds it, reads points off a Kaplan-Meier figure, traces a
// curve of another by its colour, adds a set of samples from a file and runs
// the PSA that draws it, reads a PSA made elsewhere from files, opens a
// simulation file and downloads the model file and R script that Run
// simulation gives for it (D146), and makes a link, shown with its note on
// who can open it (D73), and opens it in a new page. What the
// app shows must be what R computes, and opening a model must not ask first
// once its changes are saved, nor leave a step to undo or a change to save.
// A console error, a page error or a request to another host fails the
// check, during a step or in the quiet second after it, except an error of
// a document that the page has since left (Shinylive reloads a new
// visitor's first document, see newPage()), which is reported but not
// counted. The first failure stops the check, with exit status 1.
// Playwright reports the requests of Shinylive's service worker only in
// Chromium: in Firefox and WebKit the rule on other hosts does not see them,
// and the run in Chromium checks them.
//
// Needs Node.js 18 or later and its Playwright package with each engine to
// check in:
//   npm install -g playwright
//   npx playwright install chromium firefox webkit

"use strict";
const fs = require("fs");
const http = require("http");
const os = require("os");
const path = require("path");
const { execSync } = require("child_process");

const START_TIMEOUT = 300000; // webR starts in about 25 s on a fast computer
const STEP_TIMEOUT = 120000;
const POLL = 250;
const QUIET = 1000; // after each step, for problems the page reports late
const RELOAD_WAIT = 15000; // for the page to leave the document of an error
// The engines the check runs in, as Playwright names them, with the browsers
// that use them.
const ENGINES = {
  chromium: "Chromium (Chrome, Edge)", firefox: "Firefox", webkit: "WebKit (Safari)"
};

class CheckFailure extends Error {}
let step = "setup";
let engine = null; // the engine of this run, once known
// Firefox reports the service worker's answer to R.wasm, the one file it
// compiles while it downloads, as failed, though the app starts and works:
// that one error, in Firefox only, is reported but not counted (D418).
const FIREFOX_WASM_ERROR = new RegExp(
  "^\\[JavaScript Error: \"Failed to load \u2018[^\u2019]*/shinylive/webr/R\\.wasm\u2019\\. " +
  "A ServiceWorker intercepted the request and encountered an unexpected error\\.\" " +
  "\\{file: \"[^\"]*/shinylive-sw\\.js\" line: [0-9]+\\}\\]$");
// Console errors, page errors and requests to other hosts, as they happen,
// with the step they happened in.
const problems = [];

function fail(message) {
  throw new CheckFailure(message);
}

// Fails if the page reported a problem, with each problem of the step of the
// first one (at most 5). They come together: an R error at the start is two
// console errors, the second with R's message, so it waits a second first.
// An error of a document that the page has since left is reported but not
// counted (see newPage()); as the page may still be leaving it, an error of
// the document on show counts once that document has stayed RELOAD_WAIT
// more.
async function checkProblems() {
  if (problems.length === 0) return;
  await sleep(1000);
  const t0 = Date.now();
  while (problems.some((p) => p.left !== undefined && !p.left()) &&
         Date.now() - t0 < RELOAD_WAIT) {
    await sleep(POLL);
  }
  const left = problems.filter((p) => p.left !== undefined && p.left());
  for (const p of left) {
    console.log("Not counted, the page has since left its document: " + p.message);
  }
  problems.splice(0, problems.length, ...problems.filter((p) => !left.includes(p)));
  if (problems.length === 0) return;
  step = problems[0].step;
  fail(problems.filter((p) => p.step === step).slice(0, 5).map((p) => p.message).join("; "));
}

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
const seconds = (t0) => ((Date.now() - t0) / 1000).toFixed(1);
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);

function show(value) {
  const empty = value === undefined || value === null || value === "" ||
    (Array.isArray(value) && value.length === 0);
  return empty ? "nothing" : JSON.stringify(value);
}

// Reads a value until check() accepts it, and returns it. Stops at once on a
// problem the page reported; after the timeout, fails with what was expected
// and what was found last.
async function waitUntil(expected, read, check, timeout = STEP_TIMEOUT) {
  const t0 = Date.now();
  for (;;) {
    await checkProblems();
    const value = await read().catch(() => undefined);
    if (value !== undefined && check(value)) return value;
    if (Date.now() - t0 > timeout) {
      fail("expected " + expected + " within " + timeout / 1000 + " s; found " + show(value));
    }
    await sleep(POLL);
  }
}

// Playwright from where Node finds packages, or else from npm's global
// folder, where "npm install -g" puts it but require() does not look.
function loadPlaywright() {
  // The requests that Shinylive's service worker makes must be seen too:
  // reported by default since Playwright 1.4x, before that with this switch.
  process.env.PW_EXPERIMENTAL_SERVICE_WORKER_NETWORK_EVENTS = "1";
  delete process.env.PLAYWRIGHT_DISABLE_SERVICE_WORKER_NETWORK;
  try {
    return require("playwright");
  } catch (e) {
    // Not where Node looks: try npm's global folder.
  }
  try {
    const root = execSync("npm root -g", {
      encoding: "utf8", stdio: ["ignore", "pipe", "ignore"]
    });
    return require(path.join(root.trim(), "playwright"));
  } catch (e) {
    fail('Node cannot find the playwright package. Install it with "npm install -g playwright", ' +
         'then each engine to check in, such as "npx playwright install chromium".');
  }
}

const TYPES = {
  ".css": "text/css; charset=utf-8", ".html": "text/html; charset=utf-8",
  ".ico": "image/x-icon", ".js": "text/javascript; charset=utf-8",
  ".json": "application/json; charset=utf-8", ".map": "application/json; charset=utf-8",
  ".mjs": "text/javascript; charset=utf-8", ".otf": "font/otf", ".png": "image/png",
  ".svg": "image/svg+xml", ".ttf": "font/ttf", ".txt": "text/plain; charset=utf-8",
  ".wasm": "application/wasm", ".woff": "font/woff", ".woff2": "font/woff2"
};

// Serves the files in root to this computer only, at a free port.
function serve(root) {
  const server = http.createServer((req, res) => {
    const answer = (status, headers) => {
      res.writeHead(status, headers);
      res.end();
    };
    if (req.method !== "GET" && req.method !== "HEAD") return answer(405);
    let url, file;
    try {
      url = new URL(req.url, "http://127.0.0.1");
      file = path.join(root, decodeURIComponent(url.pathname));
    } catch (e) {
      return answer(400);
    }
    // Nothing outside root, whatever the path says.
    if (file.includes("\0") || (file !== root && !file.startsWith(root + path.sep))) {
      return answer(403);
    }
    const send = (target) => fs.stat(target, (err, stats) => {
      if (err) return answer(404);
      if (stats.isDirectory()) {
        if (!url.pathname.endsWith("/")) {
          return answer(301, { Location: url.pathname + "/" + url.search });
        }
        return send(path.join(target, "index.html"));
      }
      res.writeHead(200, {
        "Content-Type": TYPES[path.extname(target).toLowerCase()] || "application/octet-stream",
        "Content-Length": stats.size,
        "Cache-Control": "no-store"
      });
      if (req.method === "HEAD") return res.end();
      fs.createReadStream(target).on("error", () => res.destroy()).pipe(res);
    });
    send(file);
  });
  return new Promise((resolve, reject) => {
    server.on("error", reject);
    server.listen(0, "127.0.0.1", () => resolve(server));
  });
}

// A new browser context, as a new visitor (no cookie, so the welcome dialogue
// shows), with the page's problems recorded. A page error names the page
// (`name`) and the script and line that raised it. Shinylive reloads a new
// visitor's first document once its service worker is ready, and Firefox
// and WebKit report the download of the app's files that the reload cuts
// off as an error of that document. So each console or page error keeps the
// number of navigations of the page so far, and it is of a document that the
// page has since left once a later navigation has opened a new document.
// Playwright reports a change of address within a document as a navigation
// too (the app takes the model out of a link's address), so a document
// counts as opened with the first navigation since the last
// DOMContentLoaded, when its own DOMContentLoaded comes: the first, as a
// document may also change its address before its DOMContentLoaded.
async function newPage(browser, host, name) {
  const context = await browser.newContext({
    acceptDownloads: true, viewport: { width: 1440, height: 1000 }
  });
  const page = await context.newPage();
  const outside = (address) => {
    let url;
    try {
      url = new URL(address);
    } catch (e) {
      return; // not a web address
    }
    if (/^(https?|wss?):$/.test(url.protocol) && url.host !== host) {
      problems.push({ step, message: "the page contacted another host: " + address });
    }
  };
  context.on("request", (request) => outside(request.url()));
  page.on("websocket", (socket) => outside(socket.url()));
  let navigations = 0;
  let first = null; // the first navigation since the last DOMContentLoaded
  const opened = []; // the navigations that opened a document
  page.on("framenavigated", (frame) => {
    if (frame !== page.mainFrame()) return;
    navigations += 1;
    if (first === null) first = navigations;
  });
  page.on("domcontentloaded", () => {
    if (first !== null) opened.push(first);
    first = null;
  });
  const record = (message) => {
    const at = navigations;
    problems.push({ step, message, left: () => opened.some((n) => n > at) });
  };
  page.on("console", (message) => {
    if (message.type() !== "error") return;
    if (engine === "firefox" && FIREFOX_WASM_ERROR.test(message.text())) {
      console.log("Not counted, Firefox's error of the service worker for R.wasm (D418): " +
                  message.text());
      return;
    }
    const where = message.location().url.replace("http://" + host, "");
    record("console error: " + message.text() + (where ? " (" + where + ")" : ""));
  });
  page.on("pageerror", (error) => {
    const url = /http:\/\/[^\s)]+/.exec(String(error.stack || ""));
    const at = url ? " (at " + url[0].replace("http://" + host, "") + ")" : "";
    record("page error in the " + name + at + ": " + error.message);
  });
  return page;
}

// The frame that runs the app (Shinylive puts it in an iframe), once
// connected.
async function findApp(page) {
  for (const frame of page.frames()) {
    const connected = await frame.evaluate(() =>
      Boolean(window.Shiny && window.Shiny.shinyapp && window.Shiny.shinyapp.isConnected())
    ).catch(() => false);
    if (connected) return frame;
  }
  return null;
}

// Opens the page, waits for the app and chooses the expert view in the
// welcome dialogue, after checking its paragraphs if given. Returns the app's
// frame. Opening the page waits only until the browser commits to it, as
// Shinylive may reload a new visitor's page before it loads.
async function startApp(page, url, welcome = null) {
  await page.goto(url, { waitUntil: "commit" });
  const frame = await waitUntil("the app to start", () => findApp(page), (f) => f !== null,
                               START_TIMEOUT);
  await waitUntil("the welcome dialogue", () => frame.evaluate(() =>
    document.querySelector("#pex-welcome.show") !== null), (shown) => shown);
  if (welcome !== null) {
    await waitUntil("R's paragraphs in the welcome " + show(welcome),
                    () => paragraphs(frame, "#pex-welcome .modal-body"),
                    (p) => same(p, welcome));
  }
  await frame.click('#pex-welcome button[data-pex-view="expert"]');
  await waitUntil("the expert view", () => frame.evaluate(() =>
    document.documentElement.classList.contains("pex-view-expert") &&
    document.querySelector(".modal-backdrop") === null), (ready) => ready);
  return frame;
}

const escapeRegExp = (text) => text.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");

// Opens pages of the navigation bar, then of a page's own navigation.
async function openTab(frame, ...names) {
  for (const name of names) {
    const exact = new RegExp("^" + escapeRegExp(name) + "$");
    await frame.locator("a.nav-link", { hasText: exact }).first().click({ timeout: STEP_TIMEOUT });
  }
}

// Waits until the app has sent the server this value of an input. Shiny
// keeps the values it sent in Shiny.shinyapp.$inputValues, under the input's
// name and, for some inputs, its type ("psa_n:shiny.number").
function sent(frame, id, value) {
  return waitUntil("the app to send " + id + " = " + show(value), () => frame.evaluate((id) => {
    const values = window.Shiny.shinyapp.$inputValues;
    const key = Object.keys(values).find((k) => k.split(":")[0] === id);
    return key === undefined ? null : values[key];
  }, id), (v) => v === value);
}

// The body rows of a table, as lists of cell texts.
const tableRows = (frame, id) => frame.evaluate((id) =>
  Array.from(document.querySelectorAll("#" + id + " tbody tr"),
             (row) => Array.from(row.cells, (cell) => cell.innerText.trim())), id);

// Whether a plot output shows a drawn image.
const drawn = (frame, id) => frame.evaluate((id) => {
  const img = document.querySelector("#" + id + " img");
  return img !== null && img.complete && img.naturalWidth > 0;
}, id);

// Points at a plot a third and then two thirds of the way across, halfway
// down (with `down`, a third and then two thirds of the way down, halfway
// across), and waits each time until the line under it is one of R's lines
// (lines, in the order of the horizontal axis, or from the top), the second
// further right (or further down); then moves the pointer off the plot
// (above it, or below it at the top of the window) and waits for the line
// that asks to point at it (D123). Returns the two lines read.
async function readPlot(page, frame, id, lines, idle, down = false) {
  const image = frame.locator("#" + id + " img");
  await image.scrollIntoViewIfNeeded({ timeout: STEP_TIMEOUT });
  const box = await image.boundingBox();
  if (box === null) fail("the plot " + id + " is not on the page");
  const read = () => frame.evaluate((id) =>
    document.getElementById(id + "_readout").innerText.trim(), id);
  const found = [];
  for (const along of [1 / 3, 2 / 3]) {
    const before = found.length === 0 ? -1 : lines.indexOf(found[found.length - 1]);
    await page.mouse.move(box.x + (down ? 0.5 : along) * box.width,
                          box.y + (down ? along : 0.5) * box.height);
    found.push(await waitUntil("one of R's lines under " + id + " after " + show(found),
                               read, (text) => lines.indexOf(text) > before));
  }
  const off = box.y >= 10 ? box.y - 10 : box.y + box.height + 10;
  await page.mouse.move(box.x + box.width / 2, off);
  await waitUntil(show(idle) + " under " + id, read, (text) => text === idle);
  return found;
}

// The texts of the paragraphs in the element the selector finds, or in the
// card of that header, with runs of spaces made one, as R's (D152); null
// until exactly one is shown.
const paragraphs = (frame, selector, header = null) => frame.evaluate(([selector, header]) => {
  const found = Array.from(document.querySelectorAll(selector)).filter((box) => {
    const title = box.querySelector(".card-header");
    return header === null || (title !== null && title.textContent.trim() === header);
  });
  if (found.length !== 1 || found[0].offsetParent === null) return null;
  return Array.from(found[0].querySelectorAll("p"),
                    (p) => p.textContent.replace(/\s+/g, " ").trim());
}, [selector, header]);

const modelName = (frame) => frame.evaluate(() => document.getElementById("set_name").value);

// Waits until the model of this name is open. No step leaves changes that
// are not saved (the PSA's settings are saved with the model), so the app
// must not ask before replacing the model (D83).
async function opened(frame, name) {
  const found = await waitUntil("the model " + show(name) + " to open", async () => ({
    asked: await frame.evaluate(() => {
      const replace = document.getElementById("confirm_replace");
      return replace !== null && replace.offsetParent !== null;
    }),
    name: await modelName(frame)
  }), (x) => x.asked || x.name === name);
  if (found.asked) fail("the app asked before replacing a model whose changes were saved");
}

// Once a model is open and the browser has had a quiet second to report the
// values the app put on the page, the model has no step to undo and no
// change to save: those reports are not edits (D118).
async function checkUnchanged(frame) {
  await sleep(QUIET);
  const found = await frame.evaluate(() => ({
    undo: document.getElementById("undo").disabled,
    marked: document.getElementById("dl_json_nav").classList.contains("pex-unsaved")
  }));
  if (!found.undo) fail("opening the model left a step to undo");
  if (found.marked) fail("opening the model marked it as changed");
  return "nothing to undo or save";
}

// The number of PSA samples in its box, which opening a model sets from the
// model's analysis settings (D83).
const psaSamples = (frame) => frame.evaluate(() => document.getElementById("psa_n").value);

async function openExample(frame, key, model) {
  await openTab(frame, "Build", "1. Start");
  await waitUntil("the examples", () => frame.evaluate(() =>
    Boolean(document.getElementById("example").selectize)), (ready) => ready);
  await frame.evaluate((key) => document.getElementById("example").selectize.setValue(key), key);
  await sent(frame, "example", key);
  await frame.click("#load_example");
  await opened(frame, model.name);
}

async function openFile(frame, file) {
  await openTab(frame, "Build", "1. Start");
  await frame.setInputFiles("#open_file", file);
}

// The strategy and the ICER of each row of the incremental table (Results).
async function checkIcers(frame, model, timeout = STEP_TIMEOUT) {
  await openTab(frame, "Results");
  await waitUntil("the ICERs " + show(model.icer), async () =>
    (await tableRows(frame, "res_incremental")).map((row) => [row[0], row[row.length - 1]]),
    (found) => same(found, model.icer), timeout);
  return show(model.name) + ", ICERs " + model.icer.map((row) => row.join(" ")).join(", ");
}

// Clicks a download button and returns the file's path and text.
async function download(page, frame, id, folder) {
  const [file] = await Promise.all([
    page.waitForEvent("download", { timeout: STEP_TIMEOUT }),
    frame.click("#" + id)
  ]);
  const target = path.join(folder, id + path.extname(file.suggestedFilename()));
  await file.saveAs(target);
  return { path: target, text: fs.readFileSync(target, "utf8") };
}

async function run(name, fn) {
  step = name;
  const t0 = Date.now();
  const detail = await fn();
  await sleep(QUIET);
  await checkProblems();
  console.log(name + ": " + detail + " (" + seconds(t0) + " s)");
}

async function main() {
  const [appdir, expectedFile, name = "chromium"] = process.argv.slice(2);
  if (!appdir || !expectedFile) {
    fail("usage: node tools/check_pexeasy_web.js <appdir> <expected.json> " +
         "[chromium|firefox|webkit]");
  }
  if (!Object.hasOwn(ENGINES, name)) {
    fail("unknown engine " + show(name) + ": the engines are chromium, firefox and webkit.");
  }
  engine = name;
  const root = path.resolve(appdir);
  if (!fs.existsSync(path.join(root, "index.html"))) {
    fail(root + " has no index.html: build the web version first (tools/build_pexeasy_web.R).");
  }
  const expected = JSON.parse(fs.readFileSync(expectedFile, "utf8"));
  for (const key of ["hiv", "thr", "tree", "psa", "curve", "figure", "traced", "samples",
                     "external", "simulation", "link_note", "about"]) {
    if (!(key in expected)) {
      fail(expectedFile + " has no " + key + ": write it with tools/check_pexeasy_web.R.");
    }
  }
  const { hiv, thr, tree, psa, curve, figure, traced, samples, external, about } = expected;
  const browserType = loadPlaywright()[engine];
  const folder = fs.mkdtempSync(path.join(os.tmpdir(), "pexeasy-web-check-"));
  const t0 = Date.now();
  let server, browser;
  try {
    server = await serve(root);
    const host = "127.0.0.1:" + server.address().port;
    const url = "http://" + host + "/";
    console.log("Checking the web version in " + root + " with " + ENGINES[engine] +
                ", served at " + url);
    try {
      browser = await browserType.launch();
    } catch (e) {
      fail("Playwright cannot start " + engine + ": " + String(e.message).split("\n")[0] +
           ' (install it with "npx playwright install ' + engine + '")');
    }
    const page = await newPage(browser, host, "first page");
    let frame, saved, link;

    await run("start", async () => {
      frame = await startApp(page, url, about.welcome);
      return "the app started, its welcome as R's, and the expert view was chosen";
    });
    await run("About card", async () => {
      await openTab(frame, "Help");
      const card = await waitUntil("R's paragraphs in the card About PExEasy " +
                                   show(about.card), () => paragraphs(frame, ".card",
                                   "About PExEasy"), (p) => same(p, about.card));
      return "its " + card.length + " paragraphs as R's, from " + show(card[0].split(",")[0]);
    });
    await run("HIV example", async () => {
      await openExample(frame, "hiv", hiv);
      return (await checkIcers(frame, hiv)) + "; " + (await checkUnchanged(frame));
    });
    await run("one-way analysis", async () => {
      await openTab(frame, "Sensitivity", "One-way (DSA)");
      await frame.click("#run_dsa");
      const rows = await waitUntil("the table and the tornado diagram", async () =>
        (await drawn(frame, "dsa_plot")) ? (await tableRows(frame, "dsa_table")).length : 0,
        (n) => n > 0);
      const read = await readPlot(page, frame, "dsa_plot", hiv.tornado.readouts,
                                  hiv.tornado.idle, true);
      return rows + " parameters; the tornado diagram drawn and read as R reads it: " +
        read.join(" | ");
    });
    await run("PSA", async () => {
      await openTab(frame, "Sensitivity", "Probabilistic (PSA)");
      await waitUntil("the seed " + psa.seed,
                      () => frame.inputValue("#psa_seed", { timeout: POLL }),
                      (v) => v === String(psa.seed));
      await frame.fill("#psa_n", String(psa.n));
      await frame.press("#psa_n", "Tab");
      await sent(frame, "psa_n", psa.n);
      await frame.click("#run_psa");
      await waitUntil("R's summary " + show(psa.rows), () => tableRows(frame, "psa_summary"),
                      (rows) => same(rows, psa.rows));
      await waitUntil("the plane and the curves", async () =>
        (await drawn(frame, "psa_ce")) && (await drawn(frame, "psa_ceac")), (ok) => ok);
      const read = await readPlot(page, frame, "psa_ceac", psa.readouts, psa.idle);
      return psa.n + " samples, the summary as R's; the plane and the curves drawn; " +
        "the curves read as R reads them: " + read.join(" | ");
    });
    await run("report and methods", async () => {
      await openTab(frame, "Save and export");
      const report = (await download(page, frame, "dl_report", folder)).text;
      if (!report.includes(hiv.name_html)) {
        fail("the report does not name the model " + show(hiv.name_html));
      }
      if (/<script/i.test(report)) fail("the report has a <script> element");
      const sections = (report.match(/<h[23][ >]/g) || []).length;
      const images = (report.match(/<img /g) || []).length;
      if (sections === 0 || images === 0) {
        fail("the report has " + sections + " sections and " + images + " images");
      }
      const methods = (await download(page, frame, "dl_methods_md", folder)).text;
      const first = methods.split(/\r?\n/)[0];
      if (first !== hiv.methods_title) {
        fail("expected the methods to start with " + show(hiv.methods_title) +
             "; found " + show(first));
      }
      return "the report (" + sections + " sections, " + images + " images, no script); " +
        "the methods";
    });
    await run("model saved", async () => {
      saved = await download(page, frame, "dl_json", folder);
      let json;
      try {
        json = JSON.parse(saved.text);
      } catch (e) {
        fail("the saved model is not JSON: " + e.message);
      }
      const found = [json.format, json.type, json.name];
      const wanted = ["PExEasy model", "markov", hiv.name];
      if (!same(found, wanted)) {
        fail("expected a file of " + show(wanted) + "; found " + show(found));
      }
      // The example's analysis settings with the PSA's number of samples:
      // none of the app's own choices saved as the user's (D118).
      const settings = JSON.parse(fs.readFileSync(hiv.saved_file, "utf8")).analysis_settings;
      if (!same(json.analysis_settings, settings)) {
        fail("expected the analysis settings " + show(settings) + "; found " +
             show(json.analysis_settings));
      }
      return "a model file of " + saved.text.length + " characters, with R's analysis settings";
    });
    await run("link", async () => {
      await openTab(frame, "Save and export");
      await frame.click("#share_create");
      link = await waitUntil("a link to the model",
                             () => frame.inputValue(".pex-share-url", { timeout: POLL }),
                             (v) => v.startsWith(url + "#model="));
      // The note on who can open the link is shown with it (D73).
      await waitUntil("the note " + show(expected.link_note) + " shown with the link",
                      () => frame.evaluate(() => {
                        const note = document.querySelector(".pex-share-warning");
                        return note === null || note.getClientRects().length === 0 ? ""
                          : note.innerText.trim();
                      }), (text) => text === expected.link_note);
      return "a link of " + link.length + " characters, shown with the note on who can open it";
    });
    await run("THR example", async () => {
      await openExample(frame, "thr", thr);
      await waitUntil("THR's " + thr.psa_samples + " PSA samples", () => psaSamples(frame),
                      (v) => v === String(thr.psa_samples));
      return (await checkIcers(frame, thr)) + "; its PSA samples; " +
        (await checkUnchanged(frame));
    });
    await run("curve from its parameters", async () => {
      await openTab(frame, "Build", "6a. Fit survival curves");
      await frame.evaluate((unit) => document.getElementById("pc_unit").selectize.setValue(unit),
                           curve.unit);
      await sent(frame, "pc_unit", curve.unit);
      for (const [id, value] of Object.entries(curve.boxes)) {
        await frame.fill("#" + id, value);
        await sent(frame, id, value);
      }
      await frame.click("#pc_make");
      const text = (id) => frame.evaluate((id) => document.getElementById(id).innerText.trim(), id);
      await waitUntil("R's note " + show(curve.note), () => text("pc_note"),
                      (note) => note === curve.note);
      await waitUntil("the plot of the curve", () => drawn(frame, "pc_plot"), (ok) => ok);
      await waitUntil("R's parameters " + show(curve.parameters), async () =>
        (await tableRows(frame, "fit_params")).map((row) => [row[0], row[3]]),
        (rows) => same(rows, curve.parameters));
      await waitUntil("R's formula " + show(curve.formula), async () =>
        (await tableRows(frame, "fit_formulas")).map((row) => row[row.length - 1]),
        (rows) => same(rows, [curve.formula]));
      await frame.click("#fit_add");
      await waitUntil("the note " + show(curve.added), () => text("fit_add_note"),
                      (note) => note === curve.added);
      // Undo leaves the model as it was opened, so the next one opens
      // without asking.
      await frame.click("#undo");
      await waitUntil("nothing to undo or save", () => frame.evaluate(() => ({
        undo: document.getElementById("undo").disabled,
        marked: document.getElementById("dl_json_nav").classList.contains("pex-unsaved")
      })), (found) => found.undo && !found.marked);
      return "its note, parameters and formula as R's; added, then undone";
    });
    await run("figure read", async () => {
      await frame.check("input[name='fit_source'][value='published']");
      await sent(frame, "fit_source", "published");
      const text = (id) => frame.evaluate((id) => document.getElementById(id).innerText.trim(), id);
      const count = (selector) => frame.evaluate((s) => document.querySelectorAll(s).length,
                                                 selector);
      // Chosen as a visitor chooses it: the figure stays in the browser.
      const [chooser] = await Promise.all([page.waitForEvent("filechooser"),
                                           frame.click("[data-pex-dg='choose']")]);
      await chooser.setFiles(figure.file);
      await waitUntil("R's prompt " + show(figure.prompt), () => text("dg_prompt"),
                      (prompt) => prompt === figure.prompt);
      for (const [id, value] of Object.entries(figure.boxes)) {
        await frame.fill("#" + id, value);
        await sent(frame, id, value);
      }
      // The axes and points at R's pixels, sent as the page sends a click: a
      // real click lands on a whole pixel of the window.
      const click = (xy) => frame.evaluate((xy) => window.Shiny.setInputValue(
        "dg_click", { x: xy[0], y: xy[1], r: 8 }, { priority: "event" }), xy);
      for (let i = 0; i < figure.axes.length; i++) {
        await click(figure.axes[i]);
        await waitUntil((i + 1) + " of the axes' clicks drawn", () => count("path.pex-dg-axis"),
                        (k) => k === i + 1);
      }
      await waitUntil("Click points chosen", () => frame.evaluate(() =>
        document.querySelector("input[name='dg_mode']:checked").value), (v) => v === "add");
      const n = figure.points.length;
      for (let i = 0; i < n; i++) {
        await click(figure.points[i]);
        await waitUntil((i + 1) + " points drawn", () => count("circle.pex-dg-point"),
                        (k) => k === i + 1);
      }
      // A click of the pointer reaches R within a pixel of the window, and
      // Undo takes it back; the line under the figure reads the pointer with
      // R's decimals.
      const zoom = await frame.evaluate(() => {
        const img = document.querySelector(".pex-dg-img");
        window.pexCheckSet = window.Shiny.setInputValue;
        window.pexCheckClick = null;
        window.Shiny.setInputValue = function (name, value) {
          if (name === "dg_click") window.pexCheckClick = [value.x, value.y];
          return window.pexCheckSet.apply(this, arguments);
        };
        return img.getBoundingClientRect().width / img.naturalWidth;
      });
      const image = frame.locator(".pex-dg-img");
      const at = { x: figure.pointer[0] * zoom, y: figure.pointer[1] * zoom };
      await image.click({ position: at, timeout: STEP_TIMEOUT });
      await waitUntil((n + 1) + " points drawn", () => count("circle.pex-dg-point"),
                      (k) => k === n + 1);
      const got = await frame.evaluate(() => {
        window.Shiny.setInputValue = window.pexCheckSet;
        return window.pexCheckClick;
      });
      if (got === null || got.some((v, i) => Math.abs(v - figure.pointer[i]) > 1 / zoom)) {
        fail("expected a click at " + show(figure.pointer) + " of the figure; R got " + show(got));
      }
      await frame.click("#dg_undo");
      await waitUntil(n + " points drawn", () => count("circle.pex-dg-point"), (k) => k === n);
      await image.hover({ position: at, timeout: STEP_TIMEOUT });
      const number = (d) => (d > 0 ? "-?\\d+\\.\\d{" + d + "}" : "-?\\d+");
      const reading = new RegExp("^Time " + number(figure.digits[0]) + ", survival " +
                                 number(figure.digits[1]) + "$");
      const line = await waitUntil("the pointer read with R's decimals " + show(figure.digits),
                                   () => frame.evaluate(() =>
                                     document.querySelector(".pex-dg-readout").innerText.trim()),
                                   (t) => reading.test(t));
      await frame.click("#dg_put");
      await waitUntil("R's box " + show(figure.box), () => frame.inputValue("#rb_points"),
                      (box) => box === figure.box);
      await waitUntil("R's note " + show(figure.note), () => text("dg_note"),
                      (note) => note === figure.note);
      if ((await frame.isChecked("#rb_percent")) !== figure.percent) {
        fail("expected Percentages " + (figure.percent ? "ticked" : "unticked"));
      }
      return "the figure chosen; its axes and " + n + " points drawn; a click within a pixel, " +
        "undone; the pointer read (" + line + "); the box and the note as R's";
    });
    await run("figure traced", async () => {
      const text = (id) => frame.evaluate((id) => document.getElementById(id).innerText.trim(), id);
      const count = (selector) => frame.evaluate((s) => document.querySelectorAll(s).length,
                                                 selector);
      const [chooser] = await Promise.all([page.waitForEvent("filechooser"),
                                           frame.click("[data-pex-dg='choose']")]);
      await chooser.setFiles(traced.file);
      await waitUntil("R's prompt " + show(figure.prompt), () => text("dg_prompt"),
                      (prompt) => prompt === figure.prompt);
      for (const [id, value] of Object.entries(traced.boxes)) {
        await frame.fill("#" + id, value);
        await sent(frame, id, value);
      }
      for (let i = 0; i < traced.axes.length; i++) {
        await frame.evaluate((xy) => window.Shiny.setInputValue(
          "dg_click", { x: xy[0], y: xy[1], r: 8 }, { priority: "event" }), traced.axes[i]);
        await waitUntil((i + 1) + " of the axes' clicks drawn", () => count("path.pex-dg-axis"),
                        (k) => k === i + 1);
      }
      await waitUntil("Click points chosen", () => frame.evaluate(() =>
        document.querySelector("input[name='dg_mode']:checked").value), (v) => v === "add");
      await frame.check("input[name='dg_mode'][value='trace']");
      await sent(frame, "dg_mode", "trace");
      await waitUntil("R's prompt " + show("Click a curve to trace it: no points."),
                      () => text("dg_prompt"),
                      (prompt) => prompt === "Click a curve to trace it: no points.");
      await waitUntil("the dashed box of R's region " + show(traced.region), () =>
        frame.evaluate(() => {
          const r = document.querySelector("rect.pex-dg-region");
          if (r === null) return null;
          const n = (a) => Number(r.getAttribute(a));
          return [n("x"), n("y"), n("x") + n("width") - 1, n("y") + n("height") - 1];
        }), (region) => same(region, traced.region));
      // A real click on the curve: the page reads the pixels of its colour
      // in the region and sends them with the click.
      const zoom = await frame.evaluate(() => {
        const img = document.querySelector(".pex-dg-img");
        window.pexCheckSet = window.Shiny.setInputValue;
        window.pexCheckTrace = null;
        window.Shiny.setInputValue = function (name, value) {
          if (name === "dg_trace") window.pexCheckTrace = JSON.parse(JSON.stringify(value));
          return window.pexCheckSet.apply(this, arguments);
        };
        return img.getBoundingClientRect().width / img.naturalWidth;
      });
      await frame.locator(".pex-dg-img").click({
        position: { x: traced.click[0] * zoom, y: traced.click[1] * zoom }, timeout: STEP_TIMEOUT
      });
      await waitUntil("R's note " + show(traced.note), () => text("dg_note"),
                      (note) => note === traced.note);
      const got = await frame.evaluate(() => {
        window.Shiny.setInputValue = window.pexCheckSet;
        return window.pexCheckTrace;
      });
      if (got === null || [got.x, got.y].some((v, i) => Math.abs(v - traced.click[i]) > 1 / zoom)) {
        fail("expected a trace from a click at " + show(traced.click) + " of the figure; R got " +
             show(got === null ? null : [got.x, got.y]));
      }
      if (!same(got.runs, traced.runs)) {
        const k = got.runs.findIndex((r, i) => !same(r, traced.runs[i]));
        fail("expected the runs of the curve's colour that R drew; column " + k + " of the " +
             "region has " + show(got.runs[k]) + " for " + show(traced.runs[k]));
      }
      await waitUntil("R's prompt " + show(traced.prompt), () => text("dg_prompt"),
                      (prompt) => prompt === traced.prompt);
      await waitUntil(traced.points + " points drawn", () => count("circle.pex-dg-point"),
                      (k) => k === traced.points);
      await frame.click("#dg_put");
      await waitUntil("R's box " + show(traced.box), () => frame.inputValue("#rb_points"),
                      (box) => box === traced.box);
      await waitUntil("R's note " + show(traced.put_note), () => text("dg_note"),
                      (note) => note === traced.put_note);
      if ((await frame.isChecked("#rb_percent")) !== traced.percent) {
        fail("expected Percentages " + (traced.percent ? "ticked" : "unticked"));
      }
      return "the figure's axes set and Trace a curve chosen; the curve clicked, its pixels " +
        "read as R drew them, and " + traced.points + " points added; the box and the notes " +
        "as R's";
    });
    await run("set of samples", async () => {
      await openTab(frame, "Build", "5. Parameters");
      const text = (id) => frame.evaluate((id) => document.getElementById(id).innerText.trim(), id);
      // The panel's outputs show once it is open.
      await frame.click("button.accordion-button:has-text('Samples for the PSA')");
      await frame.setInputFiles("#smp_file", samples.file);
      await waitUntil("R's note " + show(samples.file_note), () => text("smp_file_note"),
                      (note) => note === samples.file_note);
      await frame.check("input[name='smp_value'][value='mean']");
      await sent(frame, "smp_value", "mean");
      await frame.click("#smp_add");
      await waitUntil("R's note " + show(samples.added), () => text("smp_note"),
                      (note) => note === samples.added);
      await waitUntil("R's table " + show(samples.table), () => tableRows(frame, "smp_table"),
                      (rows) => same(rows, samples.table));
      await openTab(frame, "Sensitivity", "Probabilistic (PSA)");
      await frame.click("#run_psa");
      await waitUntil("R's summary " + show(samples.psa_rows),
                      () => tableRows(frame, "psa_summary"),
                      (rows) => same(rows, samples.psa_rows));
      await waitUntil("R's note " + show(samples.psa_note), () => text("psa_note"),
                      (note) => samples.psa_note.every((line) => note.includes(line)));
      // Undo leaves the model as it was opened, so the next one opens
      // without asking.
      await frame.click("#undo");
      await waitUntil("nothing to undo or save", () => frame.evaluate(() => ({
        undo: document.getElementById("undo").disabled,
        marked: document.getElementById("dl_json_nav").classList.contains("pex-unsaved")
      })), (found) => found.undo && !found.marked);
      return "the file's note, the set and its table as R's; the PSA's summary and note as " +
        "R's; undone";
    });
    await run("PSA made elsewhere", async () => {
      await openTab(frame, "Sensitivity", "Probabilistic (PSA)");
      const text = (id) => frame.evaluate((id) => document.getElementById(id).innerText.trim(), id);
      // The panel's outputs, the file boxes among them, show once it is open.
      await frame.click("button.accordion-button:has-text('A PSA made elsewhere')");
      await frame.waitForSelector("#ext_parameters", { state: "attached", timeout: STEP_TIMEOUT });
      for (const [i, id] of ["ext_cost", "ext_effect", "ext_parameters"].entries()) {
        await frame.setInputFiles("#" + id, external.files[i]);
      }
      await waitUntil("R's notes " + show(external.files_notes), () => text("ext_files_note"),
                      (note) => external.files_notes.every((line) => note.includes(line)));
      await frame.click("#ext_use");
      await waitUntil("R's note " + show(external.note), () => text("ext_note"),
                      (note) => note === external.note);
      await waitUntil("R's summary " + show(external.rows), () => tableRows(frame, "psa_summary"),
                      (rows) => same(rows, external.rows));
      await waitUntil("R's note " + show(external.psa_note), () => text("psa_note"),
                      (note) => note === external.psa_note);
      return "the three files' notes, the note of Use these samples, the summary and the " +
        "PSA's note as R's";
    });
    await run("decision tree", async () => {
      await openExample(frame, "migraine_tree", tree);
      const icers = await checkIcers(frame, tree);
      await waitUntil("the paths " + show(tree.paths), () => tableRows(frame, "res_paths"),
                      (rows) => same(rows, tree.paths));
      const unchanged = await checkUnchanged(frame);
      await openTab(frame, "Sensitivity", "One-way (DSA)");
      await frame.click("#run_dsa");
      // The last model's table shows until this one's arrives: wait for its
      // parameters.
      const wanted = tree.dsa_parameters.slice().sort();
      const parameters = async () => (await drawn(frame, "dsa_plot"))
        ? (await tableRows(frame, "dsa_table")).map((row) => row[0]).sort() : [];
      await waitUntil("the one-way analysis of " + show(wanted), parameters,
                      (found) => same(found, wanted));
      return icers + "; its " + tree.paths.length + " paths as R's; " + unchanged +
        "; the one-way analysis of " + wanted.join(", ");
    });
    await run("saved model opened", async () => {
      await openFile(frame, saved.path);
      await opened(frame, hiv.name);
      await waitUntil("the saved " + psa.n + " PSA samples", () => psaSamples(frame),
                      (v) => v === String(psa.n));
      return (await checkIcers(frame, hiv)) + "; its " + psa.n + " PSA samples; " +
        (await checkUnchanged(frame));
    });
    await run("simulation opened", async () => {
      // With the site's simulation engine, Run simulation installs it and
      // runs the simulation in the browser, as R does (D181); without it, the
      // web version gives the files that run it in R on the user's computer
      // (D146).
      const simulation = expected.simulation;
      await openFile(frame, simulation.file);
      await opened(frame, simulation.name);
      const unchanged = await checkUnchanged(frame);
      await frame.click("#run_sim");
      if (fs.existsSync(path.join(appdir, "wasm", "engine.dcf"))) {
        return "installed the site's simulation engine and ran " +
          (await checkIcers(frame, simulation, START_TIMEOUT)) + "; " + unchanged;
      }
      await waitUntil("the dialogue " + show(simulation.title), () => frame.evaluate(() => {
        const title = document.querySelector("#shiny-modal .modal-title");
        return title === null ? "" : title.innerText.trim();
      }), (title) => title === simulation.title);
      // Each file ends with the line end that writeLines() adds.
      const json = await download(page, frame, "dl_json_run", folder);
      if (json.text.trimEnd() !== simulation.json.trimEnd()) {
        fail("the dialogue's model file is not R's file of the simulation");
      }
      const script = await download(page, frame, "dl_r_run", folder);
      if (script.text.trimEnd() !== simulation.script.trimEnd()) {
        fail("the dialogue's R script is not R's script of the simulation");
      }
      await frame.click("#shiny-modal .modal-footer button");
      await waitUntil("the dialogue to close", () => frame.evaluate(() =>
        document.querySelector(".modal-backdrop") === null), (closed) => closed);
      return show(simulation.name) + ", " + unchanged + "; the dialogue's model file (" +
        json.text.length + " characters) and R script (" + script.text.length +
        " characters), as R's";
    });
    await run("link opened", async () => {
      const page2 = await newPage(browser, host, "new page");
      const frame2 = await startApp(page2, link);
      return "in a new page, " + (await checkIcers(frame2, hiv)) + "; " +
        (await checkUnchanged(frame2));
    });
    console.log("All checks passed with " + ENGINES[engine] + " in " + seconds(t0) + " s.");
  } finally {
    // Whatever happens here must not replace the check's own result.
    if (browser) await browser.close().catch(() => {});
    if (server) {
      if (typeof server.closeAllConnections === "function") server.closeAllConnections();
      server.close();
    }
    try {
      fs.rmSync(folder, { recursive: true, force: true });
    } catch (e) {
      // Left in the temporary folder.
    }
  }
}

main().catch((e) => {
  const message = e instanceof CheckFailure ? e.message : (e && e.message) || String(e);
  console.error("FAILED" + (engine ? " in " + engine : "") + ": " + step + ": " + message);
  process.exitCode = 1;
});
