// PEx Easy grid: an editable table bound to a Shiny input.
//
// The server sends {columns, rows, n, context, options} with
// session$sendInputMessage(), where rows holds one array per column. After
// every edit the grid reports {rows, context, nonce} as JSON text, with rows
// as an array of row objects. Cell text is only ever set through .value and
// .textContent, never parsed as HTML.
(function () {
  "use strict";

  var NUMBER = /^[-+]?(\d+\.?\d*|\.\d+)([eE][-+]?\d+)?$/;
  var NUMBER_HELP = "Not a number. Use digits, a point for decimals and e for " +
    "powers of ten, for example 0.05, 1500 or 3e-05.";
  var DELETE_WARNING = {
    states: "Its transitions, costs and utilities are removed from every strategy.",
    strategies: "Its transitions, costs and utilities (in a simulation, its own reactions) " +
      "are removed.",
    cost_categories: "Its costs are removed from every state.",
    events: "Reactions that name it stay, and 8. Check lists them.",
    items: "Reactions and outcomes that name it stay, and 8. Check lists them."
  };
  var nonce = 0;

  function asArray(x) {
    if (Array.isArray(x)) return x;
    return x === null || x === undefined ? [] : [x];
  }

  function text(v) {
    return v === null || v === undefined ? "" : String(v);
  }

  function toRows(cols, n, columns, hasIds) {
    var rows = [];
    for (var i = 0; i < n; i++) {
      var row = {};
      columns.forEach(function (c) {
        var v = asArray(cols[c.key])[i];
        row[c.key] = c.type === "check" ? v === true : text(v);
      });
      if (hasIds) row[".id"] = text(asArray(cols[".id"])[i]);
      rows.push(row);
    }
    return rows;
  }

  // The choice a new row gets in a select column.
  function firstChoice(c) {
    return c.initial !== null ? c.initial : text(c.options[0]);
  }

  // A choice counts only in a column marked so, and only when it differs
  // from a new row's.
  function isBlank(g, row) {
    return g.columns.every(function (c) {
      if (c.type === "check") return row[c.key] !== true;
      if (c.type === "select") return !c.counts || row[c.key] === firstChoice(c);
      return text(row[c.key]).trim() === "";
    });
  }

  function newRow(el) {
    var g = el._pex;
    var row = {};
    g.columns.forEach(function (c) {
      row[c.key] = c.type === "check" ? false : c.type === "select" ? firstChoice(c) : "";
    });
    if (g.hasIds) {
      el._pexNextId = (el._pexNextId || 0) + 1;
      row[".id"] = "n" + el._pexNextId;
    }
    return row;
  }

  function commit(el) {
    var g = el._pex;
    var rows = g.canAdd ? g.rows.filter(function (r) { return !isBlank(g, r); }) : g.rows;
    nonce += 1;
    el._pexValue = JSON.stringify({ rows: rows, context: g.context, nonce: nonce });
    $(el).trigger("pexgrid:change");
  }

  // Long numbers are shown with 7 significant digits (and all their integer
  // digits) until the cell is edited; the exact text is kept and sent back.
  function shortNumber(t) {
    var s = t.trim();
    if (s.length <= 9 || !NUMBER.test(s)) return t;
    var x = Number(s);
    if (!isFinite(x) || x === 0) return t;
    var digits = Math.floor(Math.log10(Math.abs(x))) + 1;
    var short = String(Number(x.toPrecision(Math.min(15, Math.max(7, digits)))));
    return short.length < s.length ? short : t;
  }

  function markNumber(node, raw) {
    var t = raw.trim();
    var bad = t !== "" && !NUMBER.test(t);
    node.classList.toggle("pex-invalid", bad);
    node.title = bad ? NUMBER_HELP : node.value !== raw ? "Exact value: " + raw : "";
  }

  function focusCell(el, i, j) {
    var node = el.querySelector('[data-row="' + i + '"][data-col="' + j + '"]');
    if (!node) return;
    node.focus();
    if (node.tagName === "INPUT" && node.type === "text") node.select();
  }

  function pasteValue(col, value) {
    var t = value.trim();
    if (col.type === "check") return /^(true|yes|y|x|1)$/i.test(t);
    if (col.type === "select") {
      var lower = t.toLowerCase();
      var hit = col.options.filter(function (o, k) {
        return o.toLowerCase() === lower || label(col, k).toLowerCase() === lower;
      });
      return hit.length ? hit[0] : t;
    }
    return t;
  }

  // A block copied from a spreadsheet fills the cells from the one pasted
  // into, adding rows to lists when needed.
  function onPaste(el, ev, i, j) {
    var clip = ev.clipboardData || window.clipboardData;
    var data = clip ? clip.getData("text") : "";
    if (!/[\t\n\r]/.test(data)) return;
    ev.preventDefault();
    var g = el._pex;
    var lines = data.replace(/\r\n?/g, "\n").replace(/\n+$/, "").split("\n");
    lines.forEach(function (line, k) {
      var r = i + k;
      if (r >= g.rows.length) {
        if (!g.canAdd) return;
        g.rows.push(newRow(el));
      }
      line.split("\t").forEach(function (value, m) {
        var col = g.columns[j + m];
        if (col && col.type !== "label") g.rows[r][col.key] = pasteValue(col, value);
      });
    });
    draw(el);
    commit(el);
    focusCell(el, i, j);
  }

  function onKey(el, ev, i, j, col) {
    var target = null;
    if (ev.key === "Enter" && col.type !== "check") target = i + 1;
    else if (ev.key === "ArrowDown" && col.type !== "select") target = i + 1;
    else if (ev.key === "ArrowUp" && col.type !== "select") target = i - 1;
    if (target === null) return;
    ev.preventDefault();
    if (target < 0) return;
    if (target >= el._pex.rows.length) ev.target.blur();
    else focusCell(el, target, j);
  }

  function deleteRow(el, i) {
    var g = el._pex;
    var row = g.rows[i];
    var blank = isBlank(g, row);
    var warning = DELETE_WARNING[g.context.section];
    if (!blank && warning && !window.confirm('Delete "' + text(row.name) + '"? ' + warning)) {
      return;
    }
    g.rows.splice(i, 1);
    draw(el);
    if (!blank) commit(el);
  }

  function addRow(el) {
    var g = el._pex;
    g.rows.push(newRow(el));
    draw(el);
    focusCell(el, g.rows.length - 1, 0);
  }

  // The label shown for option k of a select column.
  function label(col, k) {
    return col.labels.length === col.options.length ? col.labels[k] : col.options[k];
  }

  function makeCell(el, col, value, i, j) {
    var node;
    if (col.type === "label") {
      node = document.createElement("span");
      node.className = "pex-grid-label";
      node.textContent = value;
      return node;
    }
    if (col.type === "check") {
      node = document.createElement("input");
      node.type = "checkbox";
      node.className = "form-check-input";
      node.checked = value === true;
    } else if (col.type === "select") {
      node = document.createElement("select");
      node.className = "form-select form-select-sm";
      // A value that is not one of the options, such as a deleted name, is
      // shown as it is.
      if (col.options.indexOf(value) < 0) {
        var own = document.createElement("option");
        own.value = value;
        own.textContent = value;
        node.appendChild(own);
      }
      col.options.forEach(function (o, k) {
        var opt = document.createElement("option");
        opt.value = o;
        opt.textContent = label(col, k);
        node.appendChild(opt);
      });
      node.value = value;
    } else {
      node = document.createElement("input");
      node.type = "text";
      node.className = "form-control form-control-sm pex-" + col.type;
      node.autocomplete = "off";
      node.spellcheck = col.type === "text";
      node.value = value;
      if (col.type === "number") {
        node.inputMode = "decimal";
        node.value = shortNumber(value);
        markNumber(node, value);
        node.addEventListener("focus", function () {
          var raw = el._pex.rows[i][col.key];
          if (node.value === raw) return;
          node.value = raw;
          // Replacing the text moved the cursor to the end; select it all, as
          // the browser does when tabbing into a cell, so typing replaces it.
          node.select();
        });
        node.addEventListener("blur", function () {
          var raw = el._pex.rows[i][col.key];
          node.value = shortNumber(raw);
          markNumber(node, raw);
        });
        node.addEventListener("input", function () { markNumber(node, node.value); });
      }
    }
    // Lists and check boxes take a pasted block too, so a block copied from a
    // spreadsheet can start at any column.
    node.addEventListener("paste", function (ev) { onPaste(el, ev, i, j); });
    node.dataset.row = i;
    node.dataset.col = j;
    node.setAttribute("aria-label", col.label + ", row " + (i + 1));
    node.addEventListener("change", function () {
      el._pex.rows[i][col.key] = col.type === "check" ? node.checked : node.value;
      commit(el);
    });
    node.addEventListener("keydown", function (ev) { onKey(el, ev, i, j, col); });
    return node;
  }

  function draw(el) {
    var g = el._pex;
    var table = document.createElement("table");
    table.className = "pex-grid-table";
    var head = table.createTHead().insertRow();
    g.columns.forEach(function (c) {
      var th = document.createElement("th");
      th.className = "pex-col-" + c.type;
      th.textContent = c.label;
      head.appendChild(th);
    });
    if (g.canAdd) head.appendChild(document.createElement("th"));
    var body = table.createTBody();
    g.rows.forEach(function (row, i) {
      var tr = body.insertRow();
      g.columns.forEach(function (c, j) {
        var td = tr.insertCell();
        td.className = "pex-col-" + c.type + " pex-key-" + c.key;
        td.appendChild(makeCell(el, c, row[c.key], i, j));
      });
      if (g.canAdd) {
        var del = document.createElement("button");
        del.type = "button";
        del.className = "pex-grid-del";
        del.title = "Delete this row";
        del.setAttribute("aria-label", "Delete row " + (i + 1));
        del.textContent = "\u00d7";
        del.addEventListener("click", function () { deleteRow(el, i); });
        tr.insertCell().appendChild(del);
      }
    });
    if (g.rows.length === 0) {
      var empty = body.insertRow().insertCell();
      empty.colSpan = g.columns.length + (g.canAdd ? 1 : 0);
      empty.className = "pex-grid-empty";
      empty.textContent = g.canAdd ? "Nothing here yet. Press \u201cAdd row\u201d." : "Nothing to show.";
    }
    var wrap = document.createElement("div");
    wrap.className = "pex-grid-wrap";
    wrap.appendChild(table);
    el.replaceChildren(wrap);
    if (g.canAdd) {
      var add = document.createElement("button");
      add.type = "button";
      add.className = "btn btn-sm btn-outline-primary pex-grid-add";
      add.textContent = "+ Add row";
      add.addEventListener("click", function () { addRow(el); });
      el.appendChild(add);
    }
  }

  var binding = new Shiny.InputBinding();
  $.extend(binding, {
    find: function (scope) {
      return $(scope).find(".pex-grid");
    },
    getValue: function (el) {
      return el._pexValue === undefined ? null : el._pexValue;
    },
    subscribe: function (el, callback) {
      $(el).on("pexgrid:change.pexgrid", function () { callback(false); });
    },
    unsubscribe: function (el) {
      $(el).off(".pexgrid");
    },
    receiveMessage: function (el, data) {
      var columns = asArray(data.columns).map(function (c) {
        return {
          key: c.key, label: text(c.label), type: c.type,
          options: asArray(c.options).map(text), labels: asArray(c.labels).map(text),
          counts: c.counts === true,
          initial: c.initial === undefined || c.initial === null ? null : text(c.initial)
        };
      });
      var cols = data.rows || {};
      var hasIds = cols[".id"] !== undefined;
      el._pex = {
        columns: columns,
        rows: toRows(cols, data.n || 0, columns, hasIds),
        context: data.context,
        canAdd: !!(data.options && data.options.add),
        hasIds: hasIds
      };
      draw(el);
    }
  });
  Shiny.inputBindings.register(binding, "pexeasy.grid");
})();
