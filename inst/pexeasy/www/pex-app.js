// PExEasy: the view (D85), the mark of unsaved changes (D83), the copy of the model kept in the browser (D83), the keys of Undo
// and Redo (D38) and the number boxes of Build a model step by step (D124).
// Both the desktop and the web version load this script, in the page's head.
(function () {
  "use strict";

  // The view is a class on the html element: pex-view-expert (the default)
  // or pex-view-guided; pex.css hides the guided notes in the first and the
  // expert-only options in the second. The choice is kept in a cookie, which
  // belongs to the host and not the port, so the desktop app, which takes a
  // new port at each start, remembers it too. The server never learns the
  // view.
  var VIEWS = ["expert", "guided"];

  // A sandboxed frame refuses cookies: the page then opens in the expert
  // view, and the rest of this script still runs.
  function savedView() {
    try {
      var match = document.cookie.match(/(?:^|;\s*)pexeasy_view=(expert|guided)(?:;|$)/);
      return match ? match[1] : null;
    } catch (e) {
      return null;
    }
  }

  // Kept for a year; Safari keeps a cookie set by a script for 7 days, so
  // each visit saves the choice again.
  function saveView(view) {
    try {
      document.cookie = "pexeasy_view=" + view + "; max-age=31536000; path=/; SameSite=Lax";
    } catch (e) {
      // The choice then lasts until the page is closed.
    }
  }

  function showView(view) {
    VIEWS.forEach(function (v) {
      document.documentElement.classList.toggle("pex-view-" + v, v === view);
    });
    document.querySelectorAll(".pex-view-switch [data-pex-view]").forEach(function (button) {
      var current = button.getAttribute("data-pex-view") === view;
      button.classList.toggle("active", current);
      button.setAttribute("aria-pressed", current ? "true" : "false");
    });
    // Shiny before 1.14, which the web version runs, checks whether an output
    // is hidden only when it hears "shown" or "hidden", as conditionalPanel()
    // sends. Without these, the outputs of the options the expert view shows
    // again would stay suspended (a disabled download, a blank plot).
    if (window.jQuery) {
      window.jQuery(".pex-expert").trigger(view === "expert" ? "shown" : "hidden");
    }
  }

  // Before the page is drawn, so that it does not change once shown.
  showView(savedView() || "expert");

  document.addEventListener("click", function (event) {
    var button = event.target.closest("[data-pex-view]");
    if (!button) return;
    var view = button.getAttribute("data-pex-view");
    saveView(view);
    showView(view);
    var dialog = button.closest(".modal");
    if (dialog && window.bootstrap) window.bootstrap.Modal.getOrCreateInstance(dialog).hide();
  });

  document.addEventListener("DOMContentLoaded", function () {
    var view = savedView();
    showView(view || "expert");
    if (view) saveView(view);
    var dialog = document.getElementById("pex-welcome");
    if (!view && dialog && window.bootstrap) {
      // Once a view is chosen, keyboard users continue from the switch.
      dialog.addEventListener("hidden.bs.modal", function () {
        var current = document.querySelector(".pex-view-switch [aria-pressed='true']");
        if (current) current.focus();
      });
      window.bootstrap.Modal.getOrCreateInstance(dialog).show();
    }
  });

  // While the model has changes that are not saved, mark the Save buttons and
  // ask before the page is closed or reloaded. R sends "pex-unsaved" with
  // true or false whenever that changes.
  var unsaved = false;

  // The model drawn with the mouse (D312): clicks on the transitions'
  // diagram go to R as diagram_click; R marks the state an arrow starts from
  // with "pex-diagram-from" until the arrow's other end is clicked.
  document.addEventListener("click", function (event) {
    var target = event.target;
    if (!target.closest || !target.closest("#diagram svg")) return;
    var edge = target.closest(".pex-edge");
    var node = target.closest(".pex-node");
    var click = edge ? { kind: "edge", from: edge.getAttribute("data-from"),
                         to: edge.getAttribute("data-to") }
      : node ? { kind: "state", state: node.getAttribute("data-state") } : { kind: "blank" };
    click.at = Date.now();
    window.Shiny.setInputValue("diagram_click", click, { priority: "event" });
  });

  window.Shiny.addCustomMessageHandler("pex-diagram-from", function (state) {
    document.querySelectorAll("#diagram .pex-node").forEach(function (node) {
      node.classList.toggle("pex-from", state !== "" && node.getAttribute("data-state") === state);
    });
  });

  window.Shiny.addCustomMessageHandler("pex-unsaved", function (value) {
    unsaved = value === true;
    document.querySelectorAll(".pex-save").forEach(function (button) {
      button.classList.toggle("pex-unsaved", unsaved);
      if (unsaved) {
        button.setAttribute("title", "The model has changes that are not saved.");
      } else {
        button.removeAttribute("title");
      }
    });
  });

  // The model being worked on is kept in this browser (D83, D143): R sends
  // "pex-keep" with the saved file's text, without page 6a's data, after the
  // user's changes, or "" to forget it. The copy of the last visit, read
  // before any is kept, is sent to R once connected, which offers it. A
  // browser that refuses storage (a sandboxed frame, a full store) keeps
  // nothing, and a copy that cannot be replaced is removed rather than
  // offered later as the last model. The page's origin includes the port, so
  // the desktop app, which takes a new port at each start, finds no copy.
  var KEPT = "pexeasy_last_model";
  var kept = null;
  try {
    kept = window.localStorage.getItem(KEPT);
  } catch (e) {
    kept = null;
  }

  window.Shiny.addCustomMessageHandler("pex-keep", function (text) {
    try {
      if (typeof text !== "string" || text === "") {
        window.localStorage.removeItem(KEPT);
      } else {
        window.localStorage.setItem(KEPT, JSON.stringify({
          json: text, time: new Date().toLocaleString()
        }));
      }
    } catch (e) {
      try {
        window.localStorage.removeItem(KEPT);
      } catch (e2) {
        // Storage is refused: nothing is kept.
      }
    }
  });

  window.jQuery(document).one("shiny:connected", function () {
    var item = null;
    try {
      item = kept ? JSON.parse(kept) : null;
    } catch (e) {
      item = null;
    }
    if (item && typeof item.json === "string") {
      window.Shiny.setInputValue("kept_model", {
        json: item.json, time: typeof item.time === "string" ? item.time : ""
      }, { priority: "event" });
    }
  });

  // Named versions (D307) are also kept in this browser (D344): R sends
  // "pex-versions" with {op: "save", name, json}, {op: "forget", name} or
  // {op: "forget_all"}, and the versions of earlier visits go to R once
  // connected (input stored_versions: {items: [{name, json, time}]}, an
  // object because Shiny flattens an array of objects). A store too full for
  // a version keeps the others and tells R (input versions_full). As with
  // the last model, the desktop app's new port at each start finds none.
  var VERSIONS = "pexeasy_versions";
  function readVersions() {
    try {
      var all = JSON.parse(window.localStorage.getItem(VERSIONS) || "{}");
      return all && typeof all === "object" && !Array.isArray(all) ? all : {};
    } catch (e) {
      return {};
    }
  }

  window.Shiny.addCustomMessageHandler("pex-versions", function (msg) {
    if (msg.op === "forget_all") {
      keepAuthor = false;
      try {
        window.localStorage.removeItem(VERSIONS);
        window.localStorage.removeItem(AUTHOR);
      } catch (e) {
        // Storage is refused: nothing was kept.
      }
      return;
    }
    var all = readVersions();
    if (msg.op === "save" && typeof msg.json === "string") {
      // Who kept the version (item 245) is kept with it.
      all[msg.name] = { json: msg.json, time: new Date().toLocaleString(),
                        author: typeof msg.author === "string" ? msg.author : "" };
    } else if (msg.op === "forget") {
      delete all[msg.name];
    }
    try {
      window.localStorage.setItem(VERSIONS, JSON.stringify(all));
    } catch (e) {
      window.Shiny.setInputValue("versions_full", Date.now(), { priority: "event" });
    }
  });

  // Templates of the user's own (item 130), kept as the versions are:
  // "pex-templates" with {op: "save", name, json}, {op: "forget", name} or
  // {op: "forget_all"}; those of earlier visits go to R once connected
  // (input stored_templates).
  var TEMPLATES = "pexeasy_templates";
  function readStore(key) {
    try {
      var all = JSON.parse(window.localStorage.getItem(key) || "{}");
      return all && typeof all === "object" && !Array.isArray(all) ? all : {};
    } catch (e) {
      return {};
    }
  }
  window.Shiny.addCustomMessageHandler("pex-templates", function (msg) {
    if (msg.op === "forget_all") {
      try { window.localStorage.removeItem(TEMPLATES); } catch (e) { /* none kept */ }
      return;
    }
    var all = readStore(TEMPLATES);
    if (msg.op === "save" && typeof msg.json === "string") {
      all[msg.name] = { json: msg.json, time: new Date().toLocaleString() };
    } else if (msg.op === "forget") {
      delete all[msg.name];
    }
    try {
      window.localStorage.setItem(TEMPLATES, JSON.stringify(all));
    } catch (e) {
      window.Shiny.setInputValue("versions_full", Date.now(), { priority: "event" });
    }
  });
  window.jQuery(document).one("shiny:connected", function () {
    var all = readStore(TEMPLATES);
    var list = Object.keys(all).filter(function (name) {
      return all[name] && typeof all[name].json === "string";
    }).map(function (name) {
      return { name: name, json: all[name].json, time: all[name].time || "" };
    });
    if (list.length > 0) {
      window.Shiny.setInputValue("stored_templates", { items: list }, { priority: "event" });
    }
  });

  window.jQuery(document).one("shiny:connected", function () {
    var all = readVersions();
    var list = Object.keys(all).filter(function (name) {
      return all[name] && typeof all[name].json === "string";
    }).map(function (name) {
      return { name: name, json: all[name].json, time: all[name].time || "",
               author: all[name].author || "" };
    });
    if (list.length > 0) {
      window.Shiny.setInputValue("stored_versions", { items: list }, { priority: "event" });
    }
  });

  // The name kept with each version (item 245): remembered by this browser
  // and put back in its box at the next visit.
  var AUTHOR = "pexeasy_author";
  var keepAuthor = true;
  window.jQuery(document).one("shiny:connected", function () {
    var name = "";
    try { name = window.localStorage.getItem(AUTHOR) || ""; } catch (e) { name = ""; }
    var box = document.getElementById("ver_author");
    if (box && name && !box.value) {
      box.value = name;
      window.jQuery(box).trigger("change");
    }
  });
  window.jQuery(document).on("change", "#ver_author", function () {
    if (!keepAuthor) return;
    try { window.localStorage.setItem(AUTHOR, this.value || ""); } catch (e) { /* refused */ }
  });

  // R numbers each flush that puts values in inputs and sends the number
  // once the flush has gone (D118). Shiny handles the messages in order and
  // an input reports a value R put there while handling it, so the answer
  // follows those reports; priority "event" sends it, and the reports still
  // waiting, at once.
  window.Shiny.addCustomMessageHandler("pex-sync", function (n) {
    window.Shiny.setInputValue("pex_sync", n, { priority: "event" });
  });

  // The number boxes of Build a model step by step (D124). A box whose text
  // is not a number, such as "10%", has no value in the browser, so Shiny's
  // own binding would report it as blank, which the dialogue reads as 0; this
  // binding reports the text instead, and the dialogue refuses it. Its priority
  // puts it before Shiny's own.
  var numberBox = new window.Shiny.InputBinding();
  window.jQuery.extend(numberBox, {
    find: function (scope) {
      return window.jQuery(scope).find("input.pex-wz-number");
    },
    getValue: function (el) {
      if (el.validity && el.validity.badInput) return "not a number";
      var text = el.value.trim();
      return text === "" ? null : Number(text);
    },
    subscribe: function (el, callback) {
      window.jQuery(el).on("input.pexWizard", function () { callback(true); });
      window.jQuery(el).on("change.pexWizard", function () { callback(false); });
    },
    unsubscribe: function (el) {
      window.jQuery(el).off(".pexWizard");
    },
    // R fills in boxes, such as step 3's from a life table (D192).
    receiveMessage: function (el, data) {
      if (Object.prototype.hasOwnProperty.call(data, "value")) {
        el.value = data.value === null ? "" : String(data.value);
        window.jQuery(el).trigger("change");
      }
    },
    getRatePolicy: function () {
      return { policy: "debounce", delay: 250 };
    }
  });
  window.Shiny.inputBindings.register(numberBox, "pexeasy.wizardNumber", 10);

  // Ctrl+Z undoes and Ctrl+Y or Ctrl+Shift+Z redoes a change of the model
  // (Cmd on a Mac) when no text is being edited (D38, D143): in a table's
  // cell, a box or an open dialogue the browser keeps its own undo of the
  // typing, and the model behind a dialogue does not change.
  document.addEventListener("keydown", function (event) {
    if (!(event.ctrlKey || event.metaKey) || event.altKey || !event.key) return;
    var key = event.key.toLowerCase();
    var redo = key === "y" || (key === "z" && event.shiftKey);
    if (key !== "z" && !redo) return;
    var target = event.target;
    if (target.closest &&
        target.closest("input, textarea, select, [contenteditable], .modal")) return;
    var button = document.getElementById(redo ? "redo" : "undo");
    if (!button || button.disabled) return;
    event.preventDefault();
    button.click();
  });

  // Browsers show their own question and ignore any text of the page's.
  window.addEventListener("beforeunload", function (event) {
    if (!unsaved) return;
    event.preventDefault();
    event.returnValue = "";
  });

  // Shiny's notifications, such as the app's errors and what an action did,
  // are read by screen readers as they appear (D240): Shiny adds their panel
  // to the page with the first one, and removes it with the last, so each new
  // panel becomes a polite live region.
  document.addEventListener("DOMContentLoaded", function () {
    new MutationObserver(function () {
      var panel = document.getElementById("shiny-notification-panel");
      if (panel && !panel.hasAttribute("aria-live")) {
        panel.setAttribute("role", "status");
        panel.setAttribute("aria-live", "polite");
      }
    }).observe(document.body, { childList: true });
  });
  // Password-locked model files (item 251). The browser locks and opens them
  // (WebCrypto): AES-256-GCM with a key from the password by PBKDF2 with
  // HMAC-SHA-256, the format R reads and writes (R/pex_lock_f.R). The
  // password boxes have no id, so Shiny never sends the password to R.
  // lock-core-start
  var LOCK_MARKER = "PExEasy locked model 1";
  var LOCK_ITERATIONS = 600000;
  // The most a file may ask for, as in R (.pex_lock_max_iterations, D417).
  var LOCK_MAX_ITERATIONS = 2000000;

  function lockB64(bytes) {
    var parts = [];
    for (var i = 0; i < bytes.length; i += 0x8000) {
      parts.push(String.fromCharCode.apply(null, bytes.subarray(i, i + 0x8000)));
    }
    return btoa(parts.join(""));
  }

  function lockBytes(text) {
    var s = atob(text);
    var out = new Uint8Array(s.length);
    for (var i = 0; i < s.length; i++) out[i] = s.charCodeAt(i);
    return out;
  }

  function lockKey(password, salt, iterations) {
    var subtle = window.crypto.subtle;
    return subtle.importKey("raw", new TextEncoder().encode(password), "PBKDF2", false,
                            ["deriveKey"]).then(function (base) {
      return subtle.deriveKey({ name: "PBKDF2", salt: salt, iterations: iterations,
                                hash: "SHA-256" }, base, { name: "AES-GCM", length: 256 },
                              false, ["encrypt", "decrypt"]);
    });
  }

  // Resolves with the locked file's text.
  function lockText(text, password) {
    var salt = window.crypto.getRandomValues(new Uint8Array(16));
    var iv = window.crypto.getRandomValues(new Uint8Array(12));
    return lockKey(password, salt, LOCK_ITERATIONS).then(function (key) {
      return window.crypto.subtle.encrypt(
        { name: "AES-GCM", iv: iv, additionalData: new TextEncoder().encode(LOCK_MARKER) },
        key, new TextEncoder().encode(text));
    }).then(function (data) {
      return JSON.stringify({ pexeasy_locked: LOCK_MARKER, cipher: "AES-256-GCM",
                              kdf: "PBKDF2-SHA256", iterations: LOCK_ITERATIONS,
                              salt: lockB64(salt), iv: lockB64(iv),
                              data: lockB64(new Uint8Array(data)) });
    });
  }

  // Resolves with the model file's text; rejects with a message.
  function unlockText(locked, password) {
    var damaged = "This locked file is damaged, or of a kind this version of PExEasy does " +
      "not know.";
    var env, salt, iv, data;
    try {
      env = JSON.parse(locked);
      salt = lockBytes(env.salt);
      iv = lockBytes(env.iv);
      data = lockBytes(env.data);
    } catch (e) {
      return Promise.reject(damaged);
    }
    var n = Number(env.iterations);
    if (env.pexeasy_locked !== LOCK_MARKER || env.cipher !== "AES-256-GCM" ||
        env.kdf !== "PBKDF2-SHA256" || !(n >= 1 && n <= LOCK_MAX_ITERATIONS && Math.round(n) === n) ||
        salt.length < 8 || iv.length !== 12 || data.length <= 16) {
      return Promise.reject(damaged);
    }
    return lockKey(password, salt, n).then(function (key) {
      return window.crypto.subtle.decrypt(
        { name: "AES-GCM", iv: iv, additionalData: new TextEncoder().encode(LOCK_MARKER) },
        key, data);
    }).then(function (plain) {
      return new TextDecoder().decode(plain);
    }, function () {
      throw "The password is wrong, or the file was changed.";
    });
  }
  // lock-core-end

  var NO_CRYPTO = "This browser cannot lock or open locked files here: open PExEasy at its " +
    "https address, or on this computer (localhost).";

  function lockNotify(message, type) {
    window.Shiny.notifications.show({ html: message, type: type || "error", duration: 8000 });
  }

  // Saved from memory, as the web version saves Shiny's downloads.
  function saveBlob(blob, name) {
    var url = URL.createObjectURL(blob);
    var link = document.createElement("a");
    link.href = url;
    link.download = name;
    document.body.appendChild(link);
    link.click();
    link.remove();
    setTimeout(function () { URL.revokeObjectURL(url); }, 60000);
  }

  // "pex-lock-save" with the model file's text and the file's name.
  window.Shiny.addCustomMessageHandler("pex-lock-save", function (msg) {
    var box = document.querySelector(".pex-lock-password");
    var again = document.querySelector(".pex-lock-confirm");
    var password = box ? box.value : "";
    if (!window.crypto || !window.crypto.subtle) return lockNotify(NO_CRYPTO);
    if (Array.from(password).length < 8) {
      return lockNotify("The password needs at least 8 characters.");
    }
    if (!again || again.value !== password) {
      return lockNotify("The two passwords are not the same.");
    }
    lockText(msg.json, password).then(function (text) {
      saveBlob(new Blob([text], { type: "application/json" }), msg.name);
      box.value = "";
      again.value = "";
      window.Shiny.setInputValue("lock_saved", Date.now(), { priority: "event" });
    }, function () {
      lockNotify("The file could not be locked.");
    });
  });

  // "pex-unlock" with a locked file's text; the dialogue's Open button or Enter
  // opens it, and the model file's text goes to R (unlocked_json).
  var lockedFile = null;
  window.Shiny.addCustomMessageHandler("pex-unlock", function (text) {
    lockedFile = text;
  });

  function unlockNow() {
    var box = document.querySelector(".pex-unlock-password");
    var said = document.querySelector(".pex-unlock-error");
    function show(message) {
      if (said) said.textContent = message;
    }
    if (!lockedFile || !box) return;
    if (!window.crypto || !window.crypto.subtle) return show(NO_CRYPTO);
    show("Opening the file...");
    unlockText(lockedFile, box.value).then(function (text) {
      box.value = "";
      lockedFile = null;
      show("");
      window.Shiny.setInputValue("unlocked_json", text, { priority: "event" });
    }, function (message) {
      show(typeof message === "string" ? message : "The file could not be opened.");
    });
  }

  document.addEventListener("click", function (event) {
    if (event.target.closest(".pex-unlock-go")) unlockNow();
  });
  document.addEventListener("keydown", function (event) {
    if (event.key === "Enter" && event.target.classList &&
        event.target.classList.contains("pex-unlock-password")) {
      event.preventDefault();
      unlockNow();
    }
  });
})();
