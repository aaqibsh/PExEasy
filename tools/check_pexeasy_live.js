// Checks the PExEasy website and app in one browser engine, as a visitor
// would: the main pages answer, and the app starts, opens the HIV example and
// shows its ICERs. The app is opened twice in one browser profile, as a first
// visit and as a return visit. When the app does not start, the check reports
// what the page's service worker and frames were doing, with a screenshot, so
// that a broken app can be told apart from a slow one.
//
//   node tools/check_pexeasy_live.js <site address ending in /, or folder> [engine] [shots]
//
// Given the address of the published site, it checks that site. Given the
// folder of a built site (docs, with the app in docs/app), it serves the
// folder on this computer and checks it: the website's workflow does so
// before each publication (D157). engine is chromium, firefox or webkit
// (Safari's engine), chromium by default; screenshots go to the folder shots
// (live-check by default). Playwright must be installed (npm install -g
// playwright, with NODE_PATH="$(npm root -g)"). The ICERs expected are those
// of the HIV example, which tools/check_pexeasy_web.R compares with R before
// a release.
const fs = require("fs");
const http = require("http");
const path = require("path");
const playwright = require("playwright");

const START_TIMEOUT = 300000;
const STEP_TIMEOUT = 120000;
const POLL = 500;
// Firefox reports the service worker's answer to R.wasm, the one file it
// compiles while it downloads, as failed, though the app starts and works:
// that one error, in Firefox only, is noted but not counted (D418).
const FIREFOX_WASM_ERROR = new RegExp(
  "^\\[JavaScript Error: \"Failed to load \u2018[^\u2019]*/shinylive/webr/R\\.wasm\u2019\\. " +
  "A ServiceWorker intercepted the request and encountered an unexpected error\\.\" " +
  "\\{file: \"[^\"]*/shinylive-sw\\.js\" line: [0-9]+\\}\\]$");
const HIV = {
  name: "HIV: combination versus monotherapy",
  icer: [["Monotherapy", "-"], ["Combination", "6,276"]]
};
const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));
const lines = [];
let failed = false;

function report(ok, text) {
  lines.push((ok ? "ok    " : "FAIL  ") + text);
  console.log(lines[lines.length - 1]);
  if (!ok) failed = true;
}

function note(text) {
  lines.push("      " + text);
  console.log(lines[lines.length - 1]);
}

async function waitUntil(what, read, check, timeout = STEP_TIMEOUT) {
  const t0 = Date.now();
  for (;;) {
    const value = await read().catch(() => undefined);
    if (value !== undefined && check(value)) return value;
    if (Date.now() - t0 > timeout) {
      throw new Error("expected " + what + " within " + timeout / 1000 + " s; found " +
                      JSON.stringify(value));
    }
    await sleep(POLL);
  }
}

const TYPES = {
  ".css": "text/css; charset=utf-8", ".html": "text/html; charset=utf-8",
  ".ico": "image/x-icon", ".js": "text/javascript; charset=utf-8",
  ".cjs": "text/javascript; charset=utf-8", ".mjs": "text/javascript; charset=utf-8",
  ".json": "application/json; charset=utf-8", ".map": "application/json; charset=utf-8",
  ".otf": "font/otf", ".png": "image/png", ".svg": "image/svg+xml", ".ttf": "font/ttf",
  ".txt": "text/plain; charset=utf-8", ".wasm": "application/wasm",
  ".woff": "font/woff", ".woff2": "font/woff2", ".xml": "application/xml; charset=utf-8"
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
        "Content-Length": stats.size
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

async function checkPages(base) {
  const wanted = [
    ["", "PExEasy"],
    ["img/app-results.webp", null],
    ["articles/features.html", null],
    ["articles/examples.html", "app/index.html#example=hiv"],
    ["articles/r-users.html", null],
    ["articles/about.html", null],
    ["articles/pexeasy.html", null],
    ["articles/pexeasy_validation.html", null],
    ["reference/index.html", null],
    ["app/", null],
    ["app/app.json", null],
    ["sitemap.xml", null]
  ];
  for (const [page, text] of wanted) {
    const response = await fetch(base + page);
    const body = await response.text();
    const has = text === null || body.includes(text);
    report(response.status === 200 && has,
           "GET /" + page + ": " + response.status + ", " +
           (response.headers.get("content-type") || "no type") + ", " + body.length + " bytes" +
           (text === null ? "" : (has ? ", has " : ", lacks ") + JSON.stringify(text)));
  }
}

// What the service worker of the page is doing, as the page sees it.
async function workerState(page) {
  return page.evaluate(async () => {
    if (!("serviceWorker" in navigator)) return "this browser offers no service workers";
    const state = (worker) => (worker ? worker.state : "none");
    const controller = navigator.serviceWorker.controller;
    const registrations = (await navigator.serviceWorker.getRegistrations()).map((r) =>
      r.scope + " (active " + state(r.active) + ", waiting " + state(r.waiting) +
      ", installing " + state(r.installing) + ")");
    return "controller: " + (controller ? controller.scriptURL + " " + controller.state : "none") +
      "; registrations: " + (registrations.length ? registrations.join(", ") : "none");
  }).catch((e) => "unreadable (" + String(e.message).split("\n")[0] + ")");
}

async function frameState(page) {
  const frames = [];
  for (const frame of page.frames()) {
    const title = await frame.title().catch(() => "unreadable");
    frames.push(frame.url() + " [" + title + "]");
  }
  return frames.join(" | ");
}

async function openApp(context, base, visit, folder, engine) {
  const host = new URL(base).host;
  const page = await context.newPage();
  const events = [];
  const others = new Set();
  page.on("console", (message) => {
    const known = engine === "firefox" && message.type() === "error" &&
      FIREFOX_WASM_ERROR.test(message.text());
    events.push((known ? "not counted (D418), Firefox's console error" :
                 "console " + message.type()) + ": " + message.text().slice(0, 300));
  });
  page.on("pageerror", (error) => events.push("page error: " + error.message.slice(0, 300)));
  page.on("requestfailed", (request) => events.push("request failed: " + request.url() + " (" +
                                                   (request.failure() || {}).errorText + ")"));
  page.on("response", (response) => {
    if (response.status() >= 400) events.push("HTTP " + response.status() + ": " + response.url());
  });
  page.on("request", (request) => {
    try {
      const url = new URL(request.url());
      if (/^(https?|wss?):$/.test(url.protocol) && url.host !== host) others.add(url.host);
    } catch (e) {
      // not a web address
    }
  });

  const t0 = Date.now();
  let frame = null;
  try {
    await page.goto(base + "app/", { waitUntil: "commit" });
    frame = await waitUntil("the app to start", async () => {
      for (const f of page.frames()) {
        const connected = await f.evaluate(() =>
          Boolean(window.Shiny && window.Shiny.shinyapp && window.Shiny.shinyapp.isConnected())
        ).catch(() => false);
        if (connected) return f;
      }
      return null;
    }, (f) => f !== null, START_TIMEOUT);
    report(true, visit + ": the app started in " + ((Date.now() - t0) / 1000).toFixed(1) + " s");
  } catch (e) {
    report(false, visit + ": " + e.message);
  }
  note(visit + ": service worker, " + (await workerState(page)));
  note(visit + ": frames, " + (await frameState(page)));
  if (frame === null) {
    const file = path.join(folder, engine + "-" + visit.replace(/\W+/g, "-") + ".png");
    await page.screenshot({ path: file, fullPage: true }).catch(() => undefined);
    note(visit + ": screenshot " + file);
    for (const event of events.slice(0, 60)) note(visit + ": " + event);
    await page.close();
    return false;
  }

  try {
    // A first visit asks for a view; the dialogue takes a choice once it has
    // finished appearing. A return visit keeps the view chosen before.
    if (visit === "first visit") {
      await waitUntil("the welcome dialogue", () => frame.evaluate(() => {
        const dialog = document.querySelector("#pex-welcome.show .modal-dialog");
        return dialog !== null && getComputedStyle(dialog).transform === "none";
      }), (shown) => shown);
      await frame.click('#pex-welcome button[data-pex-view="expert"]');
    }
    await waitUntil("the expert view", () => frame.evaluate(() =>
      document.documentElement.classList.contains("pex-view-expert") &&
      document.querySelector(".modal-backdrop") === null), (ready) => ready);
    const escape = (text) => text.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
    const openTab = (name) => frame.locator("a.nav-link", {
      hasText: new RegExp("^" + escape(name) + "$")
    }).first().click({ timeout: STEP_TIMEOUT });
    await openTab("Build");
    await openTab("1. Start");
    await waitUntil("the examples", () => frame.evaluate(() =>
      Boolean(document.getElementById("example").selectize)), (ready) => ready);
    await frame.evaluate(() => document.getElementById("example").selectize.setValue("hiv"));
    await waitUntil("the app to receive example = hiv", () => frame.evaluate(() => {
      const values = window.Shiny.shinyapp.$inputValues;
      const key = Object.keys(values).find((k) => k.split(":")[0] === "example");
      return key === undefined ? null : values[key];
    }), (value) => value === "hiv");
    await frame.click("#load_example");
    await waitUntil("the model " + JSON.stringify(HIV.name), () => frame.evaluate(() =>
      document.getElementById("set_name").value), (name) => name === HIV.name);
    await openTab("Results");
    const icers = await waitUntil("the ICERs " + JSON.stringify(HIV.icer), async () =>
      (await frame.evaluate(() => Array.from(
        document.querySelectorAll("#res_incremental tbody tr"),
        (row) => Array.from(row.cells, (cell) => cell.innerText.trim())
      ))).map((row) => [row[0], row[row.length - 1]]),
    (found) => JSON.stringify(found) === JSON.stringify(HIV.icer));
    report(true, visit + ": the HIV example's ICERs, " +
           icers.map((row) => row.join(" ")).join(", "));
  } catch (e) {
    report(false, visit + ": " + e.message);
    const shown = await frame.evaluate(() => Array.from(document.querySelectorAll(".modal.show"),
      (modal) => modal.id || "a dialogue without id")).catch(() => ["unreadable"]);
    note(visit + ": dialogues open, " + (shown.length ? shown.join(", ") : "none"));
    const file = path.join(folder, engine + "-" + visit.replace(/\W+/g, "-") + ".png");
    await page.screenshot({ path: file, fullPage: true }).catch(() => undefined);
    note(visit + ": screenshot " + file);
  }
  note(visit + ": hosts other than " + host + ", " +
       (others.size === 0 ? "none" : [...others].join(", ")));
  const errors = events.filter((event) => /^(console error|page error)/.test(event));
  for (const event of events.filter((e) => e.startsWith("not counted (D418)"))) {
    note(visit + ": " + event);
  }
  report(errors.length === 0, visit + ": console and page errors, " +
         (errors.length === 0 ? "none" : errors.join(" | ")));
  await page.close();
  return true;
}

(async () => {
  const [target = "", engine = "chromium", shots = "live-check"] = process.argv.slice(2);
  const engines = ["chromium", "firefox", "webkit"];
  const address = /^https:\/\/.+\/$/.test(target);
  const folder = !address && target !== "" && fs.existsSync(target) &&
    fs.statSync(target).isDirectory();
  if (!(address || folder) || !engines.includes(engine)) {
    console.error("usage: node tools/check_pexeasy_live.js <https address ending in /, or " +
                  "folder of a built site> [chromium|firefox|webkit] [shots]");
    process.exit(2);
  }
  fs.mkdirSync(shots, { recursive: true });
  const server = folder ? await serve(path.resolve(target)) : null;
  const base = folder ? "http://127.0.0.1:" + server.address().port + "/" : target;
  console.log("Checking " + (folder ? target + ", served at " : "") + base + " in " + engine);
  try {
    await checkPages(base);
  } catch (e) {
    report(false, "the pages: " + e.message);
  }
  const browser = await playwright[engine].launch();
  const context = await browser.newContext({ viewport: { width: 1440, height: 1000 } });
  try {
    if (await openApp(context, base, "first visit", shots, engine)) {
      await openApp(context, base, "return visit", shots, engine);
    }
  } catch (e) {
    report(false, e.message);
  }
  await browser.close();
  if (server) server.close();
  console.log("\n" + engine + ": " + (failed ? "FAILED" : "passed"));
  process.exit(failed ? 1 : 0);
})();
