// PEx Easy: the digitizer of page 6a, which reads a Kaplan-Meier curve off
// its figure (D128). The figure stays in the browser: this script shows it,
// sends R the positions clicked, in the image's pixels, and draws what R
// sends back. Both the desktop and the web version load it.
(function () {
  "use strict";

  var ZOOMS = [0.25, 0.33, 0.5, 0.67, 1, 1.5, 2, 3, 4, 6, 8];
  // A figure's pixels take 4 bytes each in the browser's memory.
  var MAX_PIXELS = 40e6;
  var TYPES = /^image\/(png|jpeg|gif|webp|bmp)$/;
  var TYPE_NAMES = "a PNG, JPEG, GIF, WebP or BMP image";
  var SVG = "http://www.w3.org/2000/svg";
  var LABELS = ["T1", "T2", "S1", "S2"];

  var image = null; // the figure shown: width, height and its object URL
  var zoom = 1;
  var drawn = { axes: [], points: [], bad: null, map: null }; // as R sent it

  function parts() {
    var root = document.querySelector(".pex-digitizer");
    if (!root) return null;
    return {
      root: root,
      view: root.querySelector(".pex-dg-view"),
      stage: root.querySelector(".pex-dg-stage"),
      img: root.querySelector(".pex-dg-img"),
      overlay: root.querySelector(".pex-dg-overlay"),
      readout: root.querySelector(".pex-dg-readout"),
      zoomText: root.querySelector(".pex-dg-zoom")
    };
  }

  // A message of this script, on the line under the figure.
  function say(text) {
    var p = parts();
    if (p) p.readout.textContent = text;
  }

  function load(file) {
    if (!file || !TYPES.test(file.type)) {
      say("That file is not " + TYPE_NAMES + ": choose one, or paste a screenshot.");
      return;
    }
    var url = URL.createObjectURL(file);
    var img = new Image();
    var unread = function () {
      URL.revokeObjectURL(url);
      say("This image could not be read: choose " + TYPE_NAMES + ".");
    };
    img.onload = function () {
      var width = img.naturalWidth;
      var height = img.naturalHeight;
      if (!width || !height) {
        unread();
        return;
      }
      if (width * height > MAX_PIXELS) {
        URL.revokeObjectURL(url);
        say("This image is too large (" + width + " by " + height + " pixels): crop it to " +
            "the figure, or shrink it.");
        return;
      }
      var p = parts();
      if (!p) return;
      if (image) URL.revokeObjectURL(image.url);
      image = { width: width, height: height, url: url };
      drawn = { axes: [], points: [], bad: null, map: null };
      p.img.src = url;
      p.root.classList.add("pex-dg-has-image");
      say("");
      fit();
      window.Shiny.setInputValue("dg_image", { width: width, height: height },
                                 { priority: "event" });
    };
    img.onerror = unread;
    img.src = url;
  }

  // Zoom, keeping the middle of the view where it was.
  function setZoom(z) {
    var p = parts();
    if (!p || !image) return;
    var view = p.view;
    var middleX = (view.scrollLeft + view.clientWidth / 2) / zoom;
    var middleY = (view.scrollTop + view.clientHeight / 2) / zoom;
    zoom = z;
    p.stage.style.width = image.width * zoom + "px";
    p.stage.style.height = image.height * zoom + "px";
    p.stage.classList.toggle("pex-dg-pixelated", zoom > 1);
    p.zoomText.textContent = Math.round(zoom * 100) + "%";
    view.scrollLeft = middleX * zoom - view.clientWidth / 2;
    view.scrollTop = middleY * zoom - view.clientHeight / 2;
    draw();
  }

  // The whole figure in the view, at most at 100% and at least at the
  // smallest zoom.
  function fit() {
    var p = parts();
    if (!p || !image) return;
    var width = p.view.clientWidth - 2;
    var height = parseFloat(window.getComputedStyle(p.view).maxHeight) - 2;
    var z = width > 0 ? Math.min(1, width / image.width) : 1;
    if (height > 0) z = Math.min(z, height / image.height);
    setZoom(Math.max(ZOOMS[0], z));
  }

  function step(direction) {
    var next = null;
    ZOOMS.forEach(function (z) {
      if (direction > 0 && z > zoom * 1.001 && next === null) next = z;
      if (direction < 0 && z < zoom / 1.001) next = z;
    });
    if (next !== null) setZoom(next);
  }

  function svgElement(name, attributes) {
    var element = document.createElementNS(SVG, name);
    Object.keys(attributes).forEach(function (key) {
      element.setAttribute(key, attributes[key]);
    });
    return element;
  }

  // The axes' clicks and the points, in the image's pixels, with sizes that
  // stay the same on the screen at any zoom.
  function draw() {
    var p = parts();
    if (!p || !image) return;
    var svg = p.overlay;
    var unit = 1 / zoom;
    svg.setAttribute("viewBox", "0 0 " + image.width + " " + image.height);
    while (svg.firstChild) svg.removeChild(svg.firstChild);
    drawn.axes.forEach(function (a, i) {
      if (!a) return;
      var size = 8 * unit;
      var d = "M" + (a[0] - size) + " " + a[1] + "H" + (a[0] + size) +
        "M" + a[0] + " " + (a[1] - size) + "V" + (a[1] + size);
      svg.appendChild(svgElement("path", { d: d, "class": "pex-dg-halo" }));
      svg.appendChild(svgElement("path", { d: d, "class": "pex-dg-axis" }));
      var label = svgElement("text", {
        x: a[0] + 4 * unit, y: a[1] - 4 * unit, "font-size": 12 * unit, "class": "pex-dg-label"
      });
      label.textContent = LABELS[i];
      svg.appendChild(label);
    });
    drawn.points.forEach(function (point, i) {
      var bad = i === drawn.bad;
      var attributes = { cx: point[0], cy: point[1], r: (bad ? 6 : 4) * unit };
      attributes["class"] = "pex-dg-halo";
      svg.appendChild(svgElement("circle", attributes));
      attributes["class"] = bad ? "pex-dg-bad" : "pex-dg-point";
      svg.appendChild(svgElement("circle", attributes));
    });
  }

  function imagePoint(event, stage) {
    var rect = stage.getBoundingClientRect();
    return {
      x: (event.clientX - rect.left) / rect.width * image.width,
      y: (event.clientY - rect.top) / rect.height * image.height
    };
  }

  // A number as written on the line, without the sign of a rounded 0.
  function fixed(x, digits) {
    var text = x.toFixed(digits);
    return /^-0(\.0*)?$/.test(text) ? text.slice(1) : text;
  }

  // The time and survival at a pixel, by the map R sent.
  function reading(point) {
    var m = drawn.map;
    if (!m) return "";
    var dx = point.x - m.o[0];
    var dy = point.y - m.o[1];
    return "Time " + fixed(m.m[0] * dx + m.m[1] * dy, m.digits[0]) + ", survival " +
      fixed(m.m[2] * dx + m.m[3] * dy, m.digits[1]);
  }

  window.Shiny.addCustomMessageHandler("pex-digitize", function (message) {
    drawn = {
      axes: message.axes || [],
      points: message.points || [],
      bad: typeof message.bad === "number" ? message.bad : null,
      map: message.map || null
    };
    draw();
  });

  document.addEventListener("click", function (event) {
    var button = event.target.closest(".pex-digitizer [data-pex-dg]");
    if (button) {
      var action = button.getAttribute("data-pex-dg");
      if (action === "choose") {
        // Made when asked and never put in the page, so that Shiny does not
        // bind it and send the image to the server.
        var input = document.createElement("input");
        input.type = "file";
        input.accept = "image/png,image/jpeg,image/gif,image/webp,image/bmp";
        input.addEventListener("change", function () {
          if (input.files.length > 0) load(input.files[0]);
        });
        input.click();
      } else if (action === "fit") {
        fit();
      } else {
        step(action === "in" ? 1 : -1);
      }
      return;
    }
    var stage = event.target.closest(".pex-dg-stage");
    if (!stage || !image) return;
    var point = imagePoint(event, stage);
    window.Shiny.setInputValue("dg_click", { x: point.x, y: point.y, r: 8 / zoom },
                               { priority: "event" });
  });

  document.addEventListener("mousemove", function (event) {
    var stage = event.target.closest(".pex-dg-stage");
    if (!stage || !image) return;
    say(reading(imagePoint(event, stage)));
  });

  document.addEventListener("mouseout", function (event) {
    var stage = event.target.closest(".pex-dg-stage");
    if (stage && !stage.contains(event.relatedTarget)) say("");
  });

  function hasFiles(event) {
    var types = event.dataTransfer ? event.dataTransfer.types : null;
    return !!types && Array.prototype.indexOf.call(types, "Files") >= 0;
  }

  function shown() {
    var p = parts();
    return !!p && p.root.offsetParent !== null;
  }

  // While the digitizer is shown, a file let go outside its box, and
  // outside any other place that takes files, is refused: the browser
  // would open it in place of the app.
  document.addEventListener("dragover", function (event) {
    if (!hasFiles(event)) return;
    var view = event.target.closest(".pex-dg-view");
    if (view) {
      event.preventDefault();
      view.classList.add("pex-dg-drop");
    } else if (shown() && !event.defaultPrevented) {
      event.preventDefault();
      event.dataTransfer.dropEffect = "none";
    }
  });

  document.addEventListener("dragleave", function (event) {
    var view = event.target.closest(".pex-dg-view");
    if (view && !view.contains(event.relatedTarget)) view.classList.remove("pex-dg-drop");
  });

  document.addEventListener("drop", function (event) {
    if (!hasFiles(event)) return;
    var view = event.target.closest(".pex-dg-view");
    if (view) {
      event.preventDefault();
      view.classList.remove("pex-dg-drop");
      load(event.dataTransfer.files[0]);
    } else if (shown() && !event.defaultPrevented) {
      event.preventDefault();
    }
  });

  function isTextBox(element) {
    if (!element) return false;
    if (element.isContentEditable || element.tagName === "TEXTAREA") return true;
    return element.tagName === "INPUT" &&
      /^(|text|search|number|email|url|tel|password)$/.test(element.type || "");
  }

  // A screenshot pasted while the digitizer is shown, unless the focus is in
  // a box of text, where a paste is the box's.
  document.addEventListener("paste", function (event) {
    if (!shown() || isTextBox(event.target)) return;
    var items = event.clipboardData ? event.clipboardData.items : [];
    for (var i = 0; i < items.length; i++) {
      if (items[i].kind === "file" && TYPES.test(items[i].type)) {
        event.preventDefault();
        load(items[i].getAsFile());
        return;
      }
    }
  });
})();
