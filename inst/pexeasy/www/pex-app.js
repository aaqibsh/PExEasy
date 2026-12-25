// PExEasy: the view (D85), the language (D231), the mark of unsaved changes
// (D83), the copy of the model kept in the browser (D83), the keys of Undo
// and Redo (D38) and the number boxes of Build a model step by step (D124).
// Both the desktop and the web version load this script, in the page's head,
// after pex-i18n.js.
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

  // The language (D231). The menus, card titles, sections, buttons, dialog
  // titles and tips are translated here, from pex-i18n.js's dictionary of
  // their English texts; every other text, R's included, stays in English.
  // The server never learns the language. The choice is kept in a cookie,
  // like the view, and in English nothing is done to the page.
  var LANGUAGES = ["en", "es", "fr", "pt"];
  var PARTS = ".nav-link, .card-header, .accordion-button, .btn, .modal-title, " +
    ".sidebar-title, .pex-guided-title";
  var NOT_TEXT = "select, option, textarea, input, script, style, pre, code, " +
    ".selectize-control, [contenteditable]";
  var TIPS = ["title", "aria-label"];
  var LANGUAGE_COOKIE = new RegExp("(?:^|;\\s*)pexeasy_lang=(" + LANGUAGES.join("|") +
                                   ")(?:;|$)");
  var words = {};
  var language = "en";
  var translatedOnce = false;
  var observer = null;
  // The English text of each text node and tip seen, and what was last
  // written there: a text that differs from it is a new English text from R.
  var englishText = new WeakMap();
  var writtenText = new WeakMap();
  var englishTips = new WeakMap();
  var writtenTips = new WeakMap();

  LANGUAGES.forEach(function (code) {
    words[code] = Object.create(null);
  });
  Object.keys(window.PEX_I18N || {}).forEach(function (text) {
    var entry = window.PEX_I18N[text];
    LANGUAGES.forEach(function (code) {
      if (code !== "en" && entry && typeof entry[code] === "string" && entry[code] !== "") {
        words[code][text] = entry[code];
      }
    });
  });

  function translated(text) {
    var key = text.trim();
    var table = words[language];
    if (key === "" || !(key in table)) return text;
    var at = text.indexOf(key);
    return text.slice(0, at) + table[key] + text.slice(at + key.length);
  }

  function translateText(node) {
    var now = node.nodeValue;
    if (writtenText.get(node) !== now) englishText.set(node, now);
    var text = translated(englishText.get(node));
    if (text !== now) node.nodeValue = text;
    writtenText.set(node, text);
  }

  function translateTips(element) {
    var english = englishTips.get(element) || {};
    var written = writtenTips.get(element) || {};
    TIPS.forEach(function (name) {
      var now = element.getAttribute(name);
      if (now === null) return;
      if (written[name] !== now) english[name] = now;
      var text = translated(english[name]);
      if (text !== now) element.setAttribute(name, text);
      written[name] = text;
    });
    englishTips.set(element, english);
    writtenTips.set(element, written);
  }

  function acceptText(node) {
    if (node.nodeType === Node.TEXT_NODE) return NodeFilter.FILTER_ACCEPT;
    return node.matches(NOT_TEXT) ? NodeFilter.FILTER_REJECT : NodeFilter.FILTER_SKIP;
  }

  // A node added or changed, with what it holds: its texts that lie in the
  // parts translated, and the tips of its elements.
  function translateWithin(node) {
    if (node.nodeType === Node.TEXT_NODE) {
      var parent = node.parentElement;
      if (parent && parent.closest(PARTS) && !parent.closest(NOT_TEXT)) translateText(node);
      return;
    }
    if (node.nodeType !== Node.ELEMENT_NODE) return;
    var parts = Array.prototype.slice.call(node.querySelectorAll(PARTS));
    if (node.closest(PARTS)) parts.push(node);
    parts.forEach(function (part) {
      if (part.closest(NOT_TEXT)) return;
      var walker = document.createTreeWalker(part, NodeFilter.SHOW_ELEMENT | NodeFilter.SHOW_TEXT,
                                             { acceptNode: acceptText });
      for (var text = walker.nextNode(); text; text = walker.nextNode()) translateText(text);
    });
    if (node.matches("[title], [aria-label]")) translateTips(node);
    node.querySelectorAll("[title], [aria-label]").forEach(translateTips);
  }

  function watchPage() {
    if (observer || !window.MutationObserver) return;
    observer = new window.MutationObserver(function (records) {
      records.forEach(function (record) {
        if (record.type === "childList") {
          record.addedNodes.forEach(translateWithin);
        } else if (record.type === "characterData") {
          translateWithin(record.target);
        } else {
          translateTips(record.target);
        }
      });
    });
    observer.observe(document.body, {
      childList: true, subtree: true, characterData: true,
      attributes: true, attributeFilter: TIPS
    });
  }

  function showLanguage(code) {
    language = LANGUAGES.indexOf(code) >= 0 ? code : "en";
    document.documentElement.lang = language;
    document.querySelectorAll("select.pex-language").forEach(function (select) {
      select.value = language;
    });
    if (!document.body || (language === "en" && !translatedOnce)) return;
    translatedOnce = true;
    translateWithin(document.body);
    if (language !== "en") {
      watchPage();
    } else if (observer) {
      observer.disconnect();
      observer = null;
    }
  }

  function savedLanguage() {
    try {
      var match = document.cookie.match(LANGUAGE_COOKIE);
      return match ? match[1] : null;
    } catch (e) {
      return null;
    }
  }

  function saveLanguage(code) {
    try {
      document.cookie = "pexeasy_lang=" + code + "; max-age=31536000; path=/; SameSite=Lax";
    } catch (e) {
      // The choice then lasts until the page is closed.
    }
  }

  document.addEventListener("change", function (event) {
    var select = event.target.closest ? event.target.closest("select.pex-language") : null;
    if (!select) return;
    saveLanguage(select.value);
    showLanguage(select.value);
  });

  document.addEventListener("DOMContentLoaded", function () {
    var code = savedLanguage();
    if (code) saveLanguage(code);
    showLanguage(code || "en");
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
  // own binding would report it as blank, which the dialog reads as 0; this
  // binding reports the text instead, and the dialog refuses it. Its priority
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
  // cell, a box or an open dialog the browser keeps its own undo of the
  // typing, and the model behind a dialog does not change.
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
})();
