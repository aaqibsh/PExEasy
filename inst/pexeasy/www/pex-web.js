// PEx Easy web version: file downloads.
//
// In the web version (tools/build_pexeasy_web.R) R runs inside the page, and
// Shinylive's service worker passes the app's requests to it. Chromium sends
// the request of a link with a download attribute, which Shiny's download
// buttons have, straight to the web host instead, where the file does not
// exist. So fetch the file through the service worker and save it from
// memory. Only the web version loads this script.
(function () {
  "use strict";

  // Shiny names the file in the Content-Disposition header. PEx Easy file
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
})();
