// PExEasy grid: an editable table bound to a Shiny input.
//
// The server sends {columns, rows, n, context, options, version} with
// session$sendInputMessage(), where rows holds one array per column and
// version numbers the rows sent. After every edit the grid reports {rows,
// context, nonce, version} as JSON text, with rows as an array of row objects;
// the server refuses an edit of rows it has replaced since (D119). A message
// {columns, echo} answers the edit of nonce `echo`: the grid keeps its rows
// and takes the columns when the message answers its last edit (an answer to
// an earlier edit is out of date). Cell text is only ever set through .value
// and .textContent, never parsed as HTML.
(function () {
  "use strict";

  // Numbers in decimal notation only, the pattern by which R reads the cells
  // (.pex_number_pattern in pex_model_read_f.R, D133).
  var NUMBER = /^[-+]?([0-9]+[.]?[0-9]*|[.][0-9]+)([eE][-+]?[0-9]+)?$/;
  var NUMBER_HELP = "Not a number. Use digits, a point for decimals and e for " +
    "powers of ten, for example 0.05, 1500 or 3e-05.";
  var NUMBER_HELP_COMMA = "Not a number. Use digits, a comma for decimals and e for " +
    "powers of ten, for example 0,05, 1500 or 3e-05.";
  // The model's decimal mark (item 135), sent with every grid.
  var DECIMAL = ".";
  // Text with a decimal comma read with a point, as R reads it: a comma in
  // text without a point; text with both is no number, and so is a point
  // between groups of three digits, as in 1.500, which may be a thousands
  // separator (D417).
  function asDot(t) {
    if (DECIMAL !== ",") return t;
    if (t.indexOf(",") >= 0 && t.indexOf(".") >= 0) return "x";
    if (/^[-+]?[1-9][0-9]{0,2}([.][0-9]{3})+$/.test(t.trim())) return "x";
    return t.replace(",", ".");
  }
  var DELETE_WARNING = {
    states: "Its transitions, costs and utilities are removed from every strategy.",
    strategies: "Its transitions, costs and utilities (in a simulation, its own reactions) " +
      "are removed.",
    cost_categories: "Its costs are removed from every strategy.",
    events: "Reactions that name it stay, and 8. Check lists them.",
    items: "Reactions and outcomes that name it stay, and 8. Check lists them.",
    nodes: "Its probabilities and values are removed from every strategy; the nodes that " +
      "branch from it keep it as their parent, and 8. Check lists them."
  };
  var nonce = 0;

  function asArray(x) {
    if (Array.isArray(x)) return x;
    return x === null || x === undefined ? [] : [x];
  }

  // Formula help while typing (D308). A formula cell sends its text to R
  // (input pex_formula_probe) a moment after each change, and R answers with
  // "pex-formula-probe": a mistake underlines the cell and is shown in the
  // box under it, as is the formula's value in the first cycle. The box also
  // suggests the model's names and functions that start with the word being
  // typed; a click on one puts it in. R sends the names with
  // "pex-formula-names".
  var formulaNames = [];
  var probe = {node: null, nonce: 0, timer: null, status: ""};
  var hint = null;

  function hintBox() {
    if (hint) return hint;
    hint = document.createElement("div");
    hint.id = "pex-formula-hint";
    hint.className = "pex-formula-hint";
    hint.setAttribute("role", "status");
    hint.hidden = true;
    document.body.appendChild(hint);
    return hint;
  }

  function currentWord(node) {
    var match = /[A-Za-z_.][A-Za-z0-9_.]*$/.exec(node.value.slice(0, node.selectionStart || 0));
    return match ? match[0] : "";
  }

  function insertName(node, name) {
    var at = node.selectionStart || 0;
    var start = at - currentWord(node).length;
    node.value = node.value.slice(0, start) + name + node.value.slice(at);
    node.setSelectionRange(start + name.length, start + name.length);
    node.dispatchEvent(new Event("input", {bubbles: true}));
  }

  function showHint(node) {
    var box = hintBox();
    if (document.activeElement !== node) {
      box.hidden = true;
      return;
    }
    var word = currentWord(node).toLowerCase();
    var names = word === "" ? [] : formulaNames.filter(function (n) {
      return n.toLowerCase().indexOf(word) === 0 && n.toLowerCase() !== word;
    }).slice(0, 8);
    var status = document.createElement("div");
    status.className = node.classList.contains("pex-formula-bad") ? "pex-formula-error" : "";
    status.textContent = probe.node === node ? probe.status : "";
    var list = document.createElement("div");
    list.className = "pex-formula-names";
    names.forEach(function (n) {
      var button = document.createElement("button");
      button.type = "button";
      button.className = "pex-formula-name";
      button.textContent = n;
      button.addEventListener("mousedown", function (ev) {
        ev.preventDefault();
        insertName(node, n);
      });
      list.appendChild(button);
    });
    box.replaceChildren(status, list);
    box.hidden = status.textContent === "" && names.length === 0;
    var r = node.getBoundingClientRect();
    box.style.left = (r.left + window.scrollX) + "px";
    box.style.top = (r.bottom + window.scrollY + 2) + "px";
    box.style.minWidth = r.width + "px";
  }

  function sendProbe(el, node) {
    clearTimeout(probe.timer);
    probe.timer = setTimeout(function () {
      if (!window.Shiny || !window.Shiny.setInputValue) return;
      probe.node = node;
      probe.nonce += 1;
      window.Shiny.setInputValue("pex_formula_probe", {
        text: node.value, section: el._pex.context.section || "", nonce: probe.nonce
      }, {priority: "event"});
    }, 250);
  }

  function formulaHelp(el, node) {
    node.setAttribute("aria-describedby", "pex-formula-hint");
    node.addEventListener("focus", function () {
      sendProbe(el, node);
      showHint(node);
    });
    node.addEventListener("input", function () {
      sendProbe(el, node);
      showHint(node);
    });
    node.addEventListener("keyup", function (ev) {
      if (/^(Arrow|Home|End)/.test(ev.key)) showHint(node);
    });
    node.addEventListener("blur", function () {
      if (hint) hint.hidden = true;
    });
  }

  if (window.Shiny && window.Shiny.addCustomMessageHandler) {
    window.Shiny.addCustomMessageHandler("pex-formula-names", function (m) {
      formulaNames = asArray(m.names).concat(asArray(m.functions)).map(text);
    });
    window.Shiny.addCustomMessageHandler("pex-formula-probe", function (m) {
      if (m.nonce !== probe.nonce || !probe.node) return;
      var bad = m.ok === false;
      probe.node.classList.toggle("pex-formula-bad", bad);
      probe.node.setAttribute("aria-invalid", bad ? "true" : "false");
      probe.status = text(bad ? m.message : m.value);
      showHint(probe.node);
    });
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

  // The rows are sent as they were edited, before a linked select follows a
  // renamed name: the server renames the name in it too.
  function commit(el) {
    var g = el._pex;
    var rows = g.canAdd ? g.rows.filter(function (r) { return !droppable(el, r); }) : g.rows;
    if (g.hasIds) el._pexKnown = idSet(rows);
    nonce += 1;
    el._pexSent = nonce;
    el._pexValue = JSON.stringify({
      rows: rows, context: g.context, nonce: nonce, version: el._pexVersion
    });
    followNames(el, rows);
    $(el).trigger("pexgrid:change");
  }

  // A blank row is left out of an edit unless the server knows it (a row it
  // sent, or one sent to it): an emptied name is then refused rather than
  // taken for a deletion, which only the delete button makes.
  function droppable(el, r) {
    return isBlank(el._pex, r) &&
      !(el._pex.hasIds && el._pexKnown && el._pexKnown[r[".id"]] === true);
  }

  function idSet(rows) {
    var ids = {};
    rows.forEach(function (r) { ids[r[".id"]] = true; });
    return ids;
  }

  // A name as the server reads it: without the spaces, tabs and line breaks
  // around it that R's trimws() removes.
  function trimName(v) {
    return text(v).replace(/^[ \t\r\n]+|[ \t\r\n]+$/g, "");
  }

  function sameItems(a, b) {
    return a.length === b.length && a.every(function (x, k) { return x === b[k]; });
  }

  // The names in the column that a linked select lists, by row id.
  function namesById(g, rows) {
    var key = linkedKey(g);
    var names = {};
    if (key !== null) rows.forEach(function (r) { names[r[".id"]] = trimName(r[key]); });
    return names;
  }

  function linkedKey(g) {
    var col = g.columns.filter(function (c) { return c.namesOf !== null; })[0];
    return g.hasIds && col ? col.namesOf : null;
  }

  // A select linked to the names of the grid's own rows (the node each node
  // of a tree branches from, D119) follows them after an edit is sent, as the
  // server does: a renamed name is renamed in it, its options are its first
  // option and then the names sent, and a new row takes the first name. An
  // empty name is no name (the server refuses it). Its cells are refreshed in
  // place, so that the focus and a click under way stay where they are.
  function followNames(el, rows) {
    var g = el._pex;
    var key = linkedKey(g);
    if (key === null) return;
    var was = el._pexNames || {};
    var now = namesById(g, rows);
    var renamed = {};
    var changed = false;
    rows.forEach(function (r) {
      var old = was[r[".id"]];
      var name = now[r[".id"]];
      if (old !== undefined && old !== "" && name !== "" && old !== name) {
        renamed[old] = name;
        changed = true;
      }
    });
    var names = rows.map(function (r) { return now[r[".id"]]; })
      .filter(function (name) { return name !== ""; });
    g.columns.forEach(function (c) {
      if (c.namesOf === null) return;
      g.rows.forEach(function (r) {
        if (Object.prototype.hasOwnProperty.call(renamed, r[c.key])) r[c.key] = renamed[r[c.key]];
      });
      var options = [c.options[0]].concat(names);
      if (sameItems(options, c.options)) return;
      if (c.labels.length === c.options.length) c.labels = [c.labels[0]].concat(names);
      c.options = options;
      c.initial = names.length > 0 ? names[0] : options[0];
      changed = true;
    });
    el._pexNames = now;
    if (changed) refreshSelects(el);
  }

  // Gives the selects their options again, in place.
  function refreshSelects(el) {
    var g = el._pex;
    g.columns.forEach(function (c, j) {
      if (c.type !== "select") return;
      g.rows.forEach(function (row, i) {
        var node = el.querySelector('[data-row="' + i + '"][data-col="' + j + '"]');
        if (node) fillSelect(node, c, row[c.key]);
      });
    });
  }

  // Text trimmed as R's trimws() trims it (spaces, tabs and line ends), so a
  // number cell is read here as R reads it: JavaScript's trim() also drops
  // no-break spaces, which R refuses (D133).
  function trimR(t) {
    return t.replace(/^[ \t\r\n]+|[ \t\r\n]+$/g, "");
  }

  // Long numbers are shown with 7 significant digits (and all their integer
  // digits) until the cell is edited; the exact text is kept and sent back.
  function shortNumber(t) {
    var s = trimR(t);
    if (s.length <= 9 || !NUMBER.test(asDot(s))) return t;
    var x = Number(asDot(s));
    if (!isFinite(x) || x === 0) return t;
    var digits = Math.floor(Math.log10(Math.abs(x))) + 1;
    var short = String(Number(x.toPrecision(Math.min(15, Math.max(7, digits)))));
    if (DECIMAL === ",") short = short.replace(".", ",");
    return short.length < s.length ? short : t;
  }

  // A cell is marked as R reads it, finite ("1e999" is too large to be a
  // number).
  function markNumber(node, raw) {
    var t = trimR(raw);
    var bad = t !== "" && !(NUMBER.test(asDot(t)) && isFinite(Number(asDot(t))));
    node.classList.toggle("pex-invalid", bad);
    // Screen readers say that the cell is invalid, and read its title.
    if (bad) node.setAttribute("aria-invalid", "true"); else node.removeAttribute("aria-invalid");
    node.title = bad ? (DECIMAL === "," ? NUMBER_HELP_COMMA : NUMBER_HELP) :
      node.value !== raw ? "Exact value: " + raw : "";
  }

  function focusCell(el, i, j) {
    var node = el.querySelector('[data-row="' + i + '"][data-col="' + j + '"]');
    if (!node) return;
    node.focus();
    if (node.tagName === "INPUT" && node.type === "text") node.select();
  }

  function pasteValue(col, value) {
    if (col.type === "number") return trimR(value);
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
    // Left and right move to the cell beside from the start or the end of a
    // cell's text (or always from a check box), as in a spreadsheet; a list
    // keeps them, as some browsers change its choice with them.
    var node = ev.target;
    var text = node.tagName === "INPUT" && node.type === "text";
    var atStart = text && node.selectionStart === 0 && node.selectionEnd === 0;
    var atEnd = text && node.selectionStart === node.value.length &&
      node.selectionEnd === node.value.length;
    if (!ev.altKey && !ev.ctrlKey && !ev.metaKey && !ev.shiftKey && col.type !== "select" &&
        ((ev.key === "ArrowLeft" && (atStart || col.type === "check")) ||
         (ev.key === "ArrowRight" && (atEnd || col.type === "check")))) {
      var k = j + (ev.key === "ArrowLeft" ? -1 : 1);
      if (k >= 0 && k < el._pex.columns.length) {
        ev.preventDefault();
        focusCell(el, i, k);
      }
      return;
    }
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
    var blank = droppable(el, row);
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

  // The options of a select, with their labels. A value that is not one of
  // them, such as a deleted name, is shown as it is.
  function fillSelect(node, col, value) {
    var options = [];
    if (col.options.indexOf(value) < 0) {
      var own = document.createElement("option");
      own.value = value;
      own.textContent = value;
      options.push(own);
    }
    col.options.forEach(function (o, k) {
      var opt = document.createElement("option");
      opt.value = o;
      opt.textContent = label(col, k);
      options.push(opt);
    });
    node.replaceChildren.apply(node, options);
    node.value = value;
  }

  function makeCell(el, col, value, i, j) {
    // The drawing this cell belongs to: when the grid is drawn again, the
    // browser still reports the text of a cell that had the focus as the
    // cell goes, but the grid then holds other rows.
    var drawn = el._pexDraw;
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
      fillSelect(node, col, value);
    } else {
      node = document.createElement("input");
      node.type = "text";
      node.className = "form-control form-control-sm pex-" + col.type;
      node.autocomplete = "off";
      node.spellcheck = col.type === "text";
      node.value = value;
      // Leaving a cell whose text restoreFocus() put back fires no change
      // event unless more is typed, so the text is reported here; before the
      // handlers of a number cell, which show its stored value again.
      node.addEventListener("blur", function () {
        if (!node._pexRestored || el._pexDraw !== drawn) return;
        node._pexRestored = false;
        if (node.value !== el._pex.rows[i][col.key]) {
          el._pex.rows[i][col.key] = node.value;
          commit(el);
        }
      });
      if (col.type === "number") {
        node.inputMode = "decimal";
        node.value = shortNumber(value);
        markNumber(node, value);
        node.addEventListener("focus", function () {
          if (el._pexDraw !== drawn) return;
          var raw = el._pex.rows[i][col.key];
          if (node.value === raw) return;
          node.value = raw;
          // Replacing the text moved the cursor to the end; select it all, as
          // the browser does when tabbing into a cell, so typing replaces it.
          node.select();
        });
        node.addEventListener("blur", function () {
          if (el._pexDraw !== drawn) return;
          var raw = el._pex.rows[i][col.key];
          node.value = shortNumber(raw);
          markNumber(node, raw);
        });
        node.addEventListener("input", function () { markNumber(node, node.value); });
      }
      if (col.type === "formula") formulaHelp(el, node);
    }
    // Lists and check boxes take a pasted block too, so a block copied from a
    // spreadsheet can start at any column.
    node.addEventListener("paste", function (ev) { onPaste(el, ev, i, j); });
    node.dataset.row = i;
    node.dataset.col = j;
    node.setAttribute("aria-label", col.label + ", row " + (i + 1));
    node.addEventListener("change", function () {
      if (el._pexDraw !== drawn) return;
      el._pex.rows[i][col.key] = col.type === "check" ? node.checked : node.value;
      if (col.key === "dist") {
        var tr = node.closest("tr");
        if (tr) tr.dataset.dist = node.value;
      }
      commit(el);
    });
    node.addEventListener("keydown", function (ev) { onKey(el, ev, i, j, col); });
    return node;
  }

  // The keys, labels and types of a grid's columns, as one text.
  function columnsKey(columns) {
    return JSON.stringify(columns.map(function (c) { return [c.key, c.label, c.type]; }));
  }

  // The cell that has the focus in a grid, with the text typed in it, its
  // row and the columns, before the grid is drawn again.
  function focusedCell(el) {
    var node = document.activeElement;
    if (!node || !el._pex || !el.contains(node) || node.dataset.row === undefined) return null;
    var i = Number(node.dataset.row);
    return {
      row: i, col: Number(node.dataset.col), before: el._pex.rows[i],
      columns: columnsKey(el._pex.columns),
      typed: node.tagName === "INPUT" && node.type === "text" ? node.value : null
    };
  }

  // Gives the focus back to the cell after the server draws the grid again
  // (after an edit elsewhere, Undo or an edit it refused), with the text
  // typed there when the columns and the whole row, the cell's saved value
  // included, are unchanged, so that typing goes on. Otherwise the cell may
  // now be another row's or column's, and its value is selected instead.
  function restoreFocus(el, f) {
    var g = el._pex;
    var col = g.columns[f.col];
    var node = el.querySelector('[data-row="' + f.row + '"][data-col="' + f.col + '"]');
    if (!node || !col) return;
    var after = g.rows[f.row];
    var same = !!f.before && !!after && f.columns === columnsKey(g.columns) &&
      g.columns.every(function (c) { return text(f.before[c.key]) === text(after[c.key]); });
    node.focus();
    if (f.typed === null) return;
    if (same && f.typed !== text(after[col.key])) {
      node.value = f.typed;
      node._pexRestored = true;
    } else {
      node.select();
    }
  }

  function draw(el) {
    var g = el._pex;
    el._pexDraw = (el._pexDraw || 0) + 1;
    var table = document.createElement("table");
    table.className = "pex-grid-table";
    // The table's name for screen readers: the section it edits, such as
    // "State values".
    var name = String((g.context && g.context.section) || "").replace(/_/g, " ");
    if (name) table.setAttribute("aria-label", name.charAt(0).toUpperCase() + name.slice(1));
    var head = table.createTHead().insertRow();
    g.columns.forEach(function (c) {
      var th = document.createElement("th");
      th.scope = "col";
      th.className = "pex-col-" + c.type;
      th.textContent = c.label;
      head.appendChild(th);
    });
    if (g.canAdd) head.appendChild(document.createElement("th"));
    var body = table.createTBody();
    g.rows.forEach(function (row, i) {
      var tr = body.insertRow();
      // A parameter's distribution marks its row as uncertain (item 199).
      if (row.dist !== undefined && row.dist !== null) tr.dataset.dist = String(row.dist);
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
          initial: c.initial === undefined || c.initial === null ? null : text(c.initial),
          namesOf: c.names_of === undefined || c.names_of === null ? null : text(c.names_of)
        };
      });
      if (data.echo !== undefined && data.echo !== null) {
        if (el._pex && data.echo === el._pexSent &&
            JSON.stringify(columns) !== JSON.stringify(el._pex.columns)) {
          el._pex.columns = columns;
          refreshSelects(el);
        }
        return;
      }
      el._pexVersion = data.version;
      DECIMAL = data.options && data.options.decimal === "," ? "," : ".";
      var focus = focusedCell(el);
      var cols = data.rows || {};
      var hasIds = cols[".id"] !== undefined;
      el._pex = {
        columns: columns,
        rows: toRows(cols, data.n || 0, columns, hasIds),
        context: data.context,
        canAdd: !!(data.options && data.options.add),
        hasIds: hasIds
      };
      el._pexNames = namesById(el._pex, el._pex.rows);
      el._pexKnown = hasIds ? idSet(el._pex.rows) : null;
      draw(el);
      if (focus) restoreFocus(el, focus);
    }
  });
  Shiny.inputBindings.register(binding, "pexeasy.grid");
})();
