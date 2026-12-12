// PEx Easy: while the model has changes that are not saved (D83), mark the
// Save buttons and ask before the page is closed or reloaded. R sends
// "pex-unsaved" with true or false whenever that changes. Both the desktop
// and the web version load this script.
(function () {
  "use strict";

  var unsaved = false;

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

  // Browsers show their own question and ignore any text of the page's.
  window.addEventListener("beforeunload", function (event) {
    if (!unsaved) return;
    event.preventDefault();
    event.returnValue = "";
  });
})();
