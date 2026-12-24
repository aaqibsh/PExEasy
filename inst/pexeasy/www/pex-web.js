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

  // Tell R where the simulation engine is (D181): the folder wasm next to
  // the page that holds the app's frame (app/wasm), or, if the browser does
  // not reveal that page, in the folder above the frame. R looks there only
  // once a simulation is open.
  jQuery(document).on("shiny:connected", function () {
    var page = hostLocation();
    var base = page ? page.href : new URL("..", window.location.href).href;
    window.Shiny.setInputValue("pex_engine_repo", new URL("wasm", base).href);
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
    if (!event.target.closest(".pex-share-copy")) return;
    var input = document.querySelector(".pex-share-url");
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
