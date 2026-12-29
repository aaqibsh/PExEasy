// PExEasy: the digitiser of page 6a, which reads a Kaplan-Meier curve off
// its figure (D128). The figure stays in the browser: this script shows it,
// sends R the positions clicked, in the image's pixels, and to trace a
// curve the runs of its colour in each column, and draws what R sends back.
// Both the desktop and the web version load it.
(function () {
  "use strict";

  var ZOOMS = [0.25, 0.33, 0.5, 0.67, 1, 1.5, 2, 3, 4, 6, 8];
  // A figure's pixels take 4 bytes each in the browser's memory.
  var MAX_PIXELS = 40e6;
  var TYPES = /^image\/(png|jpeg|gif|webp|bmp)$/;
  var TYPE_NAMES = "a PNG, JPEG, GIF, WebP or BMP image";
  var SVG = "http://www.w3.org/2000/svg";
  var LABELS = ["T1", "T2", "S1", "S2"];
  // A trace finds the background among at most this many pixels, and takes
  // as the curve's colour one this far from it at least (of 441, the
  // largest distance between two colours), so that a click beside the
  // curve, on the background or a faint grid line, finds no curve.
  var MAX_COUNTED = 250000;
  var MIN_CONTRAST = 48;

  // The figure shown: width, height, its object URL and the image loaded.
  var image = null;
  var zoom = 1;
  var nothing = function () {
    return { axes: [], points: [], bad: null, map: null, region: null };
  };
  var drawn = nothing(); // as R sent it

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
      image = { width: width, height: height, url: url, element: img };
      drawn = nothing();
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
    var region = drawn.region;
    if (region) {
      svg.appendChild(svgElement("rect", {
        x: region[0], y: region[1], width: region[2] - region[0] + 1,
        height: region[3] - region[1] + 1, "class": "pex-dg-region"
      }));
    }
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

  // The squared distance between the colour of the pixel at `i` and `color`.
  function distance2(data, i, color) {
    var r = data[i] - color[0];
    var g = data[i + 1] - color[1];
    var b = data[i + 2] - color[2];
    return r * r + g * g + b * b;
  }

  // For a trace from a click, the runs of the curve's colour in each column
  // of the region R sent, as [top, bottom, top, bottom, ...] in the image's
  // rows (both ends in the run). The region is drawn on white, as the page
  // shows it. The background is its most common colour, the curve's colour
  // the pixel within 3 pixels of the click farthest from it, and a pixel is
  // the curve's when nearer that colour than half the way to the
  // background. R follows the curve in the runs.
  function curveRuns(point) {
    var region = drawn.region;
    var width = region[2] - region[0] + 1;
    var height = region[3] - region[1] + 1;
    var runs = [];
    var x, y, i;
    for (x = 0; x < width; x++) runs.push([]);
    var canvas = document.createElement("canvas");
    canvas.width = width;
    canvas.height = height;
    var context = canvas.getContext("2d", { willReadFrequently: true });
    context.fillStyle = "#ffffff";
    context.fillRect(0, 0, width, height);
    context.drawImage(image.element, region[0], region[1], width, height, 0, 0, width, height);
    var data = context.getImageData(0, 0, width, height).data;

    var stride = Math.max(1, Math.ceil(Math.sqrt(width * height / MAX_COUNTED)));
    var counts = new Map();
    var most = 0;
    var background = [255, 255, 255];
    for (y = 0; y < height; y += stride) {
      for (x = 0; x < width; x += stride) {
        i = (y * width + x) * 4;
        var key = (data[i] << 16) | (data[i + 1] << 8) | data[i + 2];
        var n = (counts.get(key) || 0) + 1;
        counts.set(key, n);
        if (n > most) {
          most = n;
          background = [data[i], data[i + 1], data[i + 2]];
        }
      }
    }

    var cx = Math.floor(point.x) - region[0];
    var cy = Math.floor(point.y) - region[1];
    var far = -1;
    var color = null;
    for (y = Math.max(0, cy - 3); y <= Math.min(height - 1, cy + 3); y++) {
      for (x = Math.max(0, cx - 3); x <= Math.min(width - 1, cx + 3); x++) {
        i = (y * width + x) * 4;
        var d = distance2(data, i, background);
        if (d > far) {
          far = d;
          color = [data[i], data[i + 1], data[i + 2]];
        }
      }
    }
    if (far < MIN_CONTRAST * MIN_CONTRAST) return runs;
    var limit = far / 4; // half the distance to the background, squared
    for (x = 0; x < width; x++) {
      var top = -1;
      for (y = 0; y <= height; y++) {
        var on = y < height && distance2(data, (y * width + x) * 4, color) <= limit;
        if (on && top < 0) top = y;
        if (!on && top >= 0) {
          runs[x].push(top + region[1], y - 1 + region[1]);
          top = -1;
        }
      }
    }
    return runs;
  }

  window.Shiny.addCustomMessageHandler("pex-digitize", function (message) {
    drawn = {
      axes: message.axes || [],
      points: message.points || [],
      bad: typeof message.bad === "number" ? message.bad : null,
      map: message.map || null,
      region: message.region || null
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
    // R sends a region only in Trace a curve, with axes that allow a trace;
    // a click once another mode is chosen, before R answers, is a click.
    var mode = document.querySelector("input[name='dg_mode']:checked");
    if (drawn.region && mode && mode.value === "trace") {
      window.Shiny.setInputValue("dg_trace", { x: point.x, y: point.y, runs: curveRuns(point) },
                                 { priority: "event" });
      return;
    }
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

  // While the digitiser is shown, a file let go outside its box, and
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

  // A screenshot pasted while the digitiser is shown, unless the focus is in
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
