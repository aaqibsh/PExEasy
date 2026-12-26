// PExEasy web version: file downloads, links to the website and links that
// hold a model.
//
// In the web version (tools/build_pexeasy_web.R) R runs inside the page, and
// Shinylive's service worker passes the app's requests to it. Chromium sends
// the request of a link with a download attribute, which Shiny's download
// buttons have, straight to the web host instead, where the file does not
// exist. So fetch the file through the service worker and save it from
// memory. Only the web version loads this script.
(function () {
  "use strict";

  // Shiny names the file in the Content-Disposition header. PExEasy file
  // names hold only letters, digits, "_", "-" and the extension.
  function fileName(response) {
    var header = response.headers.get("Content-Disposition") || "";
    var match = /filename="([^"]+)"/.exec(header);
    return match ? match[1] : "pexeasy_download";
  }

  function save(blob, name) {
    var url = URL.createObjectURL(blob);
    var link = document.createElement("a");
    link.href = url;
    link.download = name;
    document.body.appendChild(link);
    link.click();
    link.remove();
    // Some browsers read the file after click() returns.
    setTimeout(function () { URL.revokeObjectURL(url); }, 60000);
  }

  function showError(message) {
    window.Shiny.notifications.show({ html: message, type: "error", duration: null });
  }

  document.addEventListener("click", function (event) {
    var link = event.target.closest("a.shiny-download-link");
    if (!link || !link.getAttribute("href")) return;
    event.preventDefault();
    fetch(link.href).then(function (response) {
      if (!response.ok) {
        showError("The file could not be created (error " + response.status +
                  "). Check the model for errors and try again.");
        return;
      }
      return response.blob().then(function (blob) {
        save(blob, fileName(response));
      });
    }).catch(function () {
      showError("The file could not be downloaded. Reload the page and try again.");
    });
  });

  // Links to pages of the website (data-pex-site) are relative to the page
  // that hosts the app, but Shinylive runs the app in a frame at another
  // address. So resolve them against the page that holds the frame. If the
  // browser does not reveal that page's address, the links keep their href.
  function siteLinks() {
    var base;
    try {
      base = window.parent.location.href;
    } catch (e) {
      return;
    }
    document.querySelectorAll("a[data-pex-site]").forEach(function (link) {
      link.href = new URL(link.getAttribute("data-pex-site"), base).href;
    });
  }
  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", siteLinks);
  } else {
    siteLinks();
  }

  // Links that hold a model (D73) carry it after "#model=", a part of the
  // address that browsers do not send to the web host. The address is that
  // of the page that holds the app's frame (app/), or, if the browser does
  // not reveal it, the folder above the frame.
  function hostLocation() {
    try {
      return window.parent.location;
    } catch (e) {
      return null;
    }
  }

  function notify(message) {
    window.Shiny.notifications.show({ html: message, type: "message", duration: 4000 });
  }

  // A link from the website's examples opens one: "#example=" and its name.
  jQuery(document).on("shiny:connected", function () {
    var page = hostLocation();
    if (!page || page.hash.indexOf("#example=") !== 0) return;
    window.Shiny.setInputValue("example_link", page.hash.slice(9));
    window.parent.history.replaceState(null, "", page.pathname + page.search);
  });

  // Send the model in the address to R, then take it out of the address, so
  // that the address never holds an older model than the one on the screen.
  jQuery(document).on("shiny:connected", function () {
    var page = hostLocation();
    if (!page || page.hash.indexOf("#model=") !== 0) return;
    var payload = page.hash.slice(7);
    try {
      payload = decodeURIComponent(payload);
    } catch (e) {
      // R says that the link was changed.
    }
    window.Shiny.setInputValue("shared_model", payload);
    window.parent.history.replaceState(null, "", page.pathname + page.search);
  });

  // A link to the Present page alone (item 218) carries its model after
  // "#present=": R opens it on that page, without the build pages.
  jQuery(document).on("shiny:connected", function () {
    var page = hostLocation();
    if (!page || page.hash.indexOf("#present=") !== 0) return;
    var payload = page.hash.slice(9);
    try {
      payload = decodeURIComponent(payload);
    } catch (e) {
      // R says that the link was changed.
    }
    window.Shiny.setInputValue("present_model", payload);
    window.parent.history.replaceState(null, "", page.pathname + page.search);
  });

  // Tell R where the simulation engine is (D181): the folder wasm next to
  // the page that holds the app's frame (app/wasm), or, if the browser does
  // not reveal that page, in the folder above the frame. R looks there only
  // once a simulation is open.
  jQuery(document).on("shiny:connected", function () {
    var page = hostLocation();
    var base = page ? page.href : new URL("..", window.location.href).href;
    window.Shiny.setInputValue("pex_engine_repo", new URL("wasm", base).href);
  });

  // Several browser workers for a simulation's PSA (D331): each is a webR of
  // its own that installs the simulation engine from the site's wasm folder
  // and runs the samples R gives it; they close when the PSA ends, as each
  // holds an R in memory. The job (the prepared model and its samples'
  // values) travels as base64 text of R's serialize(), and so do the
  // results. R hears how many workers to use: the browser's cores less one,
  // at most 4, or one on a device of little memory.
  jQuery(document).on("shiny:connected", function () {
    var cores = navigator.hardwareConcurrency || 2;
    var most = navigator.deviceMemory && navigator.deviceMemory < 4 ? 1 : 4;
    window.Shiny.setInputValue("pex_pool_size", Math.max(1, Math.min(most, cores - 1)));
  });
  function webrBase() {
    var page = hostLocation();
    var base = page ? page.href : new URL("..", window.location.href).href;
    return new URL("shinylive/webr/", base).href;
  }
  // Shinylive gives the app's frame a cross-origin embedder policy, which
  // stops a worker started from a file that is served without one, as webR
  // starts its own when it is made. A worker started from a script in memory
  // takes the frame's policy, so webR's is started from one that imports
  // webR's file.
  function newWebR(mod, base) {
    var NativeWorker = window.Worker;
    window.Worker = function (url, options) {
      var source = "importScripts(" +
        JSON.stringify(new URL(String(url), window.location.href).href) + ");";
      return new NativeWorker(
        URL.createObjectURL(new Blob([source], { type: "text/javascript" })), options);
    };
    try {
      return new mod.WebR({ baseUrl: base });
    } finally {
      window.Worker = NativeWorker;
    }
  }
  async function startWorker(base, repo) {
    var mod = await import(base + "webr.js");
    var w = newWebR(mod, base);
    try {
      await w.init();
      await w.evalRVoid(
        "suppressWarnings(webr::install('PExEasy', repos = repo, quiet = TRUE)); " +
        "loadNamespace('PExEasy')", { env: { repo: repo } });
    } catch (e) {
      w.close();
      throw e;
    }
    return w;
  }
  async function runJob(w, job, rows) {
    var shelter = await new w.Shelter();
    try {
      var raw = await new shelter.RRaw(job);
      var res = await shelter.evalR(
        "serialize(PExEasy:::.pex_des_worker_job(" +
        "c(unserialize(job), list(rows = as.integer(rows)))), NULL)",
        { env: { job: raw, rows: [].concat(rows) } });
      return toBase64(await res.toTypedArray());
    } finally {
      shelter.purge();
    }
  }
  function fromBase64(text) {
    var s = atob(text);
    var bytes = new Uint8Array(s.length);
    for (var i = 0; i < s.length; i++) bytes[i] = s.charCodeAt(i);
    return bytes;
  }
  function toBase64(bytes) {
    var s = "";
    for (var i = 0; i < bytes.length; i += 0x8000) {
      s += String.fromCharCode.apply(null, bytes.subarray(i, i + 0x8000));
    }
    return btoa(s);
  }
  window.Shiny.addCustomMessageHandler("pex-pool-run", function (msg) {
    var base = webrBase();
    var job = fromBase64(msg.job);
    var workers = [];
    var over = false;
    function finish(value) {
      if (over) return;
      over = true;
      workers.forEach(function (w) { w.close(); });
      window.Shiny.setInputValue("pex_pool_result", value, { priority: "event" });
    }
    Promise.all(msg.rows.map(async function (rows) {
      var w = await startWorker(base, msg.repo);
      if (over) {
        w.close();
        throw new Error("stopped");
      }
      workers.push(w);
      return runJob(w, job, rows);
    })).then(function (results) {
      finish({ id: msg.id, results: results });
    }, function (e) {
      finish({ id: msg.id, error: String((e && e.message) || e) });
    });
  });

  // R sends the part of a new link after "#model=", or "" when the model
  // has changed since the link was made.
  window.Shiny.addCustomMessageHandler("pex-share-link", function (payload) {
    var box = document.querySelector(".pex-share");
    if (!box) return;
    var page = hostLocation();
    var address = page ? page.origin + page.pathname + page.search
                       : new URL("..", window.location.href).href;
    box.querySelector(".pex-share-url").value = payload ? address + "#model=" + payload : "";
    var present = box.querySelector(".pex-share-present-url");
    if (present) present.value = payload ? address + "#present=" + payload : "";
    box.hidden = !payload;
  });

  // Clicking the link selects all of it.
  document.addEventListener("focusin", function (event) {
    var target = event.target;
    if (target.classList && target.classList.contains("pex-share-url")) target.select();
  });

  // Copy the link. Shinylive's frame may not allow the Clipboard API, so try
  // the older copy command first; the link stays selected either way.
  document.addEventListener("click", function (event) {
    var button = event.target.closest(".pex-share-copy");
    if (!button) return;
    // The link of the button's own row: the model's, or the Present page's.
    var row = button.closest(".pex-share-row");
    var input = (row && row.querySelector("input")) || document.querySelector(".pex-share-url");
    if (!input || !input.value) return;
    input.focus();
    input.select();
    var copied = false;
    try {
      copied = document.execCommand("copy");
    } catch (e) {
      copied = false;
    }
    var byHand = "Press Ctrl+C (Cmd+C on a Mac) to copy the selected link.";
    if (copied) {
      notify("Link copied.");
    } else if (navigator.clipboard) {
      navigator.clipboard.writeText(input.value).then(function () {
        notify("Link copied.");
      }, function () {
        notify(byHand);
      });
    } else {
      notify(byHand);
    }
  });
})();
