# Interactive value dossiers (item 256, D402) ----------------------------------

#' Write an interactive value dossier of a PExEasy model
#'
#' Writes one web page that presents a technology's value to payers (item
#' 256): the modeller's text on the disease and its burden, the technology,
#' the clinical evidence and the references, around the parts the model
#' fills (the economic model, its results and their uncertainty, the budget
#' impact), with buttons that switch the results between values of chosen
#' inputs. The page has no scripts, and says why at its top: it opens in any
#' web browser, offline, even where scripts are blocked, and can be sent by
#' email as it is, as nothing in it can run code or load anything from the
#' internet. Its results are written from the model each time the dossier is
#' written; the results for the inputs' other values are computed then, in
#' advance, and for anything else readers can follow `link` to re-run the
#' model.
#'
#' The model's `dossier` rows ([pex_model()]) choose the parts, in order:
#' `"summary"` (key messages, with the base case's result), `"disease"`
#' (the disease and its burden), `"technology"` (with the strategies
#' compared), `"evidence"` (clinical evidence), `"model"` (the economic
#' model: its key points and inputs), `"results"` (the base case and the
#' results switched by the inputs), `"uncertainty"` (the analyses given),
#' `"budget"` (the budget impact, for a model with a budget table),
#' `"references"`, and `"custom"`, a part with a heading of one's own. A
#' row's `name` replaces the part's heading, and its `text`, written as
#' below, comes before what the model fills. A row of part `"input"` names a
#' parameter (in `name`) and its values (in `text`, separated by spaces or
#' commas, such as `2000 2278 2600`): the results part then has a row of
#' buttons for each input (at most three, and 200 combinations), the base
#' case's value chosen at first, for Markov, partitioned survival and
#' decision tree models. Without rows, the dossier has the parts the model
#' fills. Rows that cannot be used are left out with a warning, as the
#' model's checks report them.
#'
#' The text is plain text: a blank line between paragraphs, `- ` at the
#' start of each item of a list, `### ` at the start of a subheading, rows
#' between `|` for a table (the first row its header), web addresses that
#' start with `https://` or `http://` as links, and `**bold**` and
#' `*italic*`. Nothing else in it is read as markup.
#'
#' Confidential parameters' values show as "Confidential", as in
#' [pex_report()], and cannot be inputs; results computed with them can still
#' reveal them, so write a public dossier from a model with public values
#' ([pex_redact()]).
#'
#' @param model A `pex_model` without errors.
#' @param file Path of the file to write, or `NULL` to only return the page.
#' @param dsa,scenarios,psa Optional results of [pex_run_dsa()],
#'   [pex_run_scenarios()] and [pex_run_psa()] for this model, shown in the
#'   part on uncertainty. Results that were run on another version of the
#'   model are refused.
#' @param wtp Thresholds for the acceptability curve of the PSA, as in
#'   [pex_report()]; the net monetary benefits of the inputs' results are at
#'   the model's threshold.
#' @param link Optional address where readers can re-run the model, such as
#'   the link to its Present page that the web version gives (Save and
#'   export). Such a link holds the model.
#' @param title The dossier's title; by default the model's name.
#'
#' @return The HTML text, invisibly.
#' @seealso [pex_report()], [pex_precompute()], [pex_model()]
#' @export
#'
#' @examples
#' m <- pex_example("hiv")
#' m$dossier <- data.frame(
#'   part = c("summary", "disease", "results", "input", "references"),
#'   name = c("", "", "", "rr_comb", ""),
#'   text = c("Combination therapy gives **more QALYs** below the threshold.",
#'            "HIV infection goes through stages:\n\n- A\n- B\n- C and AIDS",
#'            "", "0.4 0.509 0.6",
#'            "Chancellor JV et al. (1997). PharmacoEconomics 12(1), 54-66."))
#' page <- pex_dossier(m)
#' \dontrun{
#' pex_dossier(m, "dossier.html")
#' }
pex_dossier <- function(model, file = NULL, dsa = NULL, scenarios = NULL, psa = NULL,
                        wtp = NULL, link = NULL, title = NULL) {
  fn <- "pex_dossier"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  model <- .pex_read_model(model, fn)
  .pex_need("jsonlite", fn)
  if (!is.null(file) && !(is.character(file) && length(file) == 1L && !is.na(file))) {
    refuse("'file' must be the path of the file to write.")
  }
  if (!is.null(link) && !(is.character(link) && length(link) == 1L && !is.na(link) &&
                          grepl("^https?://[^[:space:]]+$", link))) {
    refuse("'link' must be one web address that starts with https:// or http://.")
  }
  if (!is.null(title) && !(is.character(title) && length(title) == 1L && !is.na(title) &&
                           nzchar(trimws(title)))) {
    refuse("'title' must be one line of text.")
  }
  analyses <- .pex_check_analyses(model, fn, dsa, scenarios, psa, NULL, NULL)
  res <- pex_run(model)
  wtp <- .pex_wtp_grid(model, wtp, fn)
  plan <- .pex_dossier_plan(model)
  if (length(plan$problems) > 0L) {
    warning(fn, "(): left out of the dossier: ",
            paste0("row ", names(plan$problems), " (", plan$problems, ")", collapse = "; "),
            ".", call. = FALSE)
  }
  others <- setdiff(model$strategies$name, .pex_comparator(model))
  written <- format(Sys.time(), "%Y-%m-%d")
  switch_html <- if (length(plan$inputs) > 0L) .pex_dossier_switch(model, plan$inputs)
  parts <- plan$parts
  bodies <- lapply(seq_len(nrow(parts)), function(k) {
    auto <- switch(parts$part[k],
                   summary = paste0("<p>", .pex_xml(summary(res)$interpretation), "</p>"),
                   technology = .pex_dossier_strategies(model),
                   model = c(.pex_doc_html_body(.pex_methods_key_points(model, analyses)),
                             .pex_html_table(.pex_parameter_table(model),
                                             caption = "The model's inputs")),
                   results = c(.pex_dossier_base_case(res), switch_html$html),
                   uncertainty = .pex_dossier_uncertainty(model, analyses, others, wtp),
                   budget = .pex_dossier_demote(.pex_report_budget(res), "Budget impact"),
                   NULL)
    c(.pex_dossier_text(parts$text[k]), auto)
  })
  keep <- lengths(bodies) > 0L
  parts <- parts[keep, , drop = FALSE]
  bodies <- bodies[keep]
  ids <- paste0("part-", seq_len(nrow(parts)))
  about <- paste0(
    "<p><strong>About this page.</strong> This dossier is one web page without scripts: ",
    "it opens in any web browser, offline, even where scripts are blocked, and can be sent ",
    "by email or kept on a shared drive as it is, as nothing in it can run code or load ",
    "anything from the internet. Its results were written from the model on ", written,
    if (length(plan$inputs) > 0L) {
      paste0("; the results for other values of ", .pex_xml(.pex_and(names(plan$inputs))),
             " were computed then, to choose with the buttons in the results")
    },
    ".",
    if (!is.null(link)) {
      paste0(" To change other inputs and run the model again, open <a href=\"",
             .pex_xml(link), "\">the model in PExEasy</a> (the link holds the model).")
    },
    "</p>")
  body <- c(
    paste0("<h1>", .pex_xml(title %||% model$name), "</h1>"),
    paste0("<p class=\"meta\">Value dossier written on ", written, " with PExEasy ",
           .pex_version(), " from the model ", .pex_xml(model$name), ".</p>"),
    paste0("<aside class=\"about\">", about, "</aside>"),
    if (nrow(parts) > 1L) {
      c("<nav class=\"contents\"><h2>Contents</h2><ol>",
        paste0("<li><a href=\"#", ids, "\">", .pex_xml(parts$heading), "</a></li>"),
        "</ol></nav>")
    },
    unlist(lapply(seq_len(nrow(parts)), function(k) {
      c(paste0("<details open id=\"", ids[k], "\"><summary><h2>", .pex_xml(parts$heading[k]),
               "</h2></summary>"), bodies[[k]], "</details>")
    })))
  html <- .pex_report_page(title %||% model$name, "value dossier", body,
                           css = c(.pex_dossier_css, switch_html$css))
  if (!is.null(file)) writeLines(enc2utf8(html), file, useBytes = TRUE)
  invisible(html)
}

# The parts of a dossier and their headings; "custom" takes its heading from
# the row, and "input" rows feed the results part.
.pex_dossier_headings <- c(
  summary = "Key messages", disease = "The disease and its burden",
  technology = "The technology", evidence = "Clinical evidence",
  model = "The economic model", results = "Results", uncertainty = "Uncertainty",
  budget = "Budget impact", references = "References", custom = "", input = "")

# The most inputs, values of an input and combinations of the dossier's
# buttons.
.pex_dossier_limits <- c(inputs = 3L, values = 10L, combinations = 200L)

# The dossier's plan from the model's `dossier` rows: `parts` (part,
# heading, text, in order), `inputs` (each input's values, named by
# parameter) and `problems` (named by the row number), the rows left out.
# Without rows, the parts the model fills.
.pex_dossier_plan <- function(model) {
  d <- .pex_norm_dossier(model$dossier)
  if (nrow(d) == 0L) {
    d <- data.frame(part = c("summary", "technology", "model", "results", "uncertainty",
                             "budget"), name = "", text = "")
  }
  problems <- character(0)
  inputs <- list()
  use <- logical(nrow(d))
  p <- model$parameters
  for (k in seq_len(nrow(d))) {
    part <- d$part[k]
    why <- if (!part %in% names(.pex_dossier_headings)) {
      paste0("the part must be one of ", .pex_and(names(.pex_dossier_headings)), ", not ",
             .pex_q(part))
    } else if (part == "custom" && !nzchar(trimws(d$name[k]))) {
      "a part of one's own needs its heading in Heading"
    } else if (part == "input") {
      .pex_dossier_input_problem(model, d$name[k], d$text[k], inputs)
    }
    if (is.null(why)) {
      use[k] <- TRUE
      if (part == "input") inputs[[d$name[k]]] <- .pex_dossier_values(d$text[k])
    } else {
      problems[[as.character(k)]] <- why
    }
  }
  if (length(inputs) > 0L && !any(use & d$part == "results")) {
    first <- which(use & d$part == "input")[1L]
    problems[[as.character(first)]] <- paste("the inputs' buttons show in the results part,",
                                             "which the dossier lacks: add a row of part results")
    inputs <- list()
  }
  problems <- problems[order(as.integer(names(problems)))]
  parts <- d[use & d$part != "input", , drop = FALSE]
  heading <- ifelse(nzchar(trimws(parts$name)), trimws(parts$name),
                    unname(.pex_dossier_headings[parts$part]))
  list(parts = data.frame(part = parts$part, heading = heading, text = parts$text),
       inputs = inputs, problems = problems)
}

# The numbers of an input's text: separated by spaces, commas or semicolons.
.pex_dossier_values <- function(text) {
  words <- strsplit(trimws(text), "[,;[:space:]]+")[[1L]]
  suppressWarnings(as.numeric(words[nzchar(words)]))
}

# Why the input `name` with the values `text` cannot be added to `inputs`,
# or NULL.
.pex_dossier_input_problem <- function(model, name, text, inputs) {
  p <- model$parameters
  values <- .pex_dossier_values(text)
  lim <- .pex_dossier_limits
  if (!model$type %in% c("markov", "psm", "decision_tree")) {
    "inputs switch the results of Markov, partitioned survival and decision tree models only"
  } else if (!name %in% p$name) {
    paste0(.pex_q(name), " is not a parameter of the model")
  } else if (isTRUE(p$confidential[p$name == name])) {
    paste0(.pex_q(name), " is confidential, so its values cannot be shown")
  } else if (name %in% names(inputs)) {
    paste0(.pex_q(name), " is an input already")
  } else if (length(values) < 2L || length(values) > lim[["values"]] || anyNA(values) ||
             any(!is.finite(values)) || anyDuplicated(values) > 0L) {
    paste0("give ", .pex_q(name), " 2 to ", lim[["values"]], " different numbers, separated ",
           "by spaces or commas")
  } else if (length(inputs) >= lim[["inputs"]]) {
    paste0("at most ", lim[["inputs"]], " inputs switch the results")
  } else if (prod(lengths(inputs), length(values)) > lim[["combinations"]]) {
    paste0("the inputs would make more than ", lim[["combinations"]], " combinations")
  }
}

# The model's warnings about its dossier's rows, which change no result: a
# row that cannot be used is left out of the dossier.
.pex_check_dossier <- function(log, model) {
  if (is.null(model$dossier) || nrow(model$dossier) == 0L) return(invisible(NULL))
  problems <- .pex_dossier_plan(model)$problems
  for (k in names(problems)) {
    log$add("warning", "Dossier", paste("row", k), paste0("Dossier, row ", k), ": ",
            problems[[k]], ".")
  }
  invisible(NULL)
}

# The modeller's text as HTML: everything escaped first; a blank line
# between paragraphs; "- " (or "* ") items of a list; "### " a subheading;
# rows between "|" a table; links, bold and italic within lines.
.pex_dossier_text <- function(text) {
  if (is.na(text) || !nzchar(trimws(text))) return(NULL)
  lines <- strsplit(gsub("\r\n?", "\n", text), "\n", fixed = TRUE)[[1L]]
  kind <- rep("text", length(lines))
  kind[grepl("^[[:space:]]*\\|.*\\|[[:space:]]*$", lines)] <- "row"
  kind[grepl("^[[:space:]]*#{2,4} ", lines)] <- "head"
  kind[grepl("^[[:space:]]*[-*] ", lines)] <- "item"
  kind[!nzchar(trimws(lines))] <- "blank"
  out <- character(0)
  i <- 1L
  while (i <= length(lines)) {
    j <- i
    if (kind[i] != "head") {
      while (j < length(lines) && kind[j + 1L] == kind[i]) j <- j + 1L
    }
    block <- lines[i:j]
    out <- c(out, switch(
      kind[i],
      blank = NULL,
      head = paste0("<h3>", .pex_dossier_inline(sub("^[[:space:]]*#{2,4} ", "", block)), "</h3>"),
      item = c("<ul>", paste0("<li>", .pex_dossier_inline(sub("^[[:space:]]*[-*] ", "", block)),
                              "</li>"), "</ul>"),
      row = .pex_dossier_table(block),
      text = paste0("<p>", .pex_dossier_inline(paste(trimws(block), collapse = " ")), "</p>")))
    i <- j + 1L
  }
  out
}

# A line of the modeller's text as HTML: escaped; web addresses that start
# with https:// or http:// made links (a full stop, comma, asterisk or
# bracket after one stays out of it, but a bracket it opens is its own);
# **bold** and *italic* outside the addresses.
.pex_dossier_inline <- function(x) {
  ok <- "(?:(?!&lt;|&gt;|&quot;|&#39;)[^[:space:]()])"
  last <- "(?:(?!&lt;|&gt;|&quot;|&#39;)[^[:space:].,;:!?()*\\]])"
  group <- paste0("\\(", ok, "*\\)")
  url <- paste0("https?://(?:", ok, "|", group, ")*(?:", last, "|", group, ")")
  vapply(.pex_xml(x), function(s) {
    at <- gregexpr(url, s, perl = TRUE)[[1L]]
    links <- if (at[1L] > 0L) regmatches(s, list(at))[[1L]] else character(0)
    pieces <- if (length(links) > 0L) regmatches(s, list(at), invert = TRUE)[[1L]] else s
    pieces <- gsub("(^|[^*[:alnum:]])\\*\\*([^*]+?)\\*\\*(?![[:alnum:]*])", "\\1<strong>\\2</strong>",
                   pieces, perl = TRUE)
    pieces <- gsub("(^|[^*[:alnum:]])\\*([^*[:space:]][^*]*?)\\*(?![[:alnum:]*])", "\\1<em>\\2</em>",
                   pieces, perl = TRUE)
    tails <- c(if (length(links) > 0L) paste0("<a href=\"", links, "\">", links, "</a>"), "")
    paste0(pieces, tails, collapse = "")
  }, character(1), USE.NAMES = FALSE)
}

# Rows of the modeller's text between "|" as a table, the first its header;
# a row of dashes (|---|---|) is left out.
.pex_dossier_table <- function(rows) {
  cells <- lapply(sub("\\|[[:space:]]*$", "", sub("^[[:space:]]*\\|", "", rows)),
                  \(r) trimws(strsplit(r, "|", fixed = TRUE)[[1L]]))
  cells <- cells[!vapply(cells, \(r) all(grepl("^:?-{3,}:?$", r)), logical(1))]
  width <- max(lengths(cells))
  cells <- lapply(cells, \(r) c(r, rep("", width - length(r))))
  row <- function(r, tag) {
    paste0("<tr>", paste0("<", tag, ">", .pex_dossier_inline(r), "</", tag, ">", collapse = ""),
           "</tr>")
  }
  c("<div class=\"table\"><table>", paste0("<thead>", row(cells[[1L]], "th"), "</thead>"),
    if (length(cells) > 1L) c("<tbody>", vapply(cells[-1L], row, "", tag = "td"), "</tbody>"),
    "</table></div>")
}

# The strategies the model compares, with their descriptions.
.pex_dossier_strategies <- function(model) {
  s <- model$strategies
  s <- s[!(s$excluded %in% TRUE), , drop = FALSE]
  tb <- data.frame(Strategy = s$name)
  if (any(nzchar(s$description))) tb$Description <- s$description
  .pex_html_table(tb, caption = "The strategies compared")
}

# The base case's results: the tables of the report's summary and, with two
# or more strategies, the efficiency frontier.
.pex_dossier_base_case <- function(res) {
  sm <- summary(res)
  c(unlist(lapply(.pex_summary_tables(sm),
                  \(t) .pex_html_table(t$df, t$align, caption = t$caption))),
    if (nrow(sm$results) > 1L) {
      .pex_html_plot(function() pex_plot_frontier(res),
                     "Costs and QALYs of each strategy, with the efficiency frontier")
    })
}

# The analyses of uncertainty given, as the report shows them, their
# headings one level down; nothing without analyses.
.pex_dossier_uncertainty <- function(model, analyses, others, wtp) {
  out <- c(
    if (!is.null(analyses$dsa)) .pex_report_dsa(analyses$dsa, others),
    if (!is.null(analyses$scenarios)) .pex_report_scenarios(analyses$scenarios, others, model),
    if (!is.null(analyses$psa)) .pex_report_psa(analyses$psa, model, others, wtp, 1))
  if (length(out) == 0L) return(NULL)
  for (n in 5:2) out <- gsub(paste0("<(/?)h", n, ">"), paste0("<\\1h", n + 1L, ">"), out)
  out
}

# A part the report writes under its own heading `heading`, without it.
.pex_dossier_demote <- function(html, heading) {
  if (length(html) == 0L) return(NULL)
  html[html != paste0("<h3>", heading, "</h3>")]
}

# The buttons that switch the results between the inputs' values, and each
# combination's results (pex_precompute()), by HTML and CSS alone: a radio
# button and its label for each value, all before the results, and a CSS
# rule for each combination that shows its results when its values are
# chosen. The base case's value of each input is chosen at first (or its
# first value). A list of the `html` and its `css`.
.pex_dossier_switch <- function(model, inputs) {
  pc <- pex_precompute(model, inputs)
  wtp <- model$settings$wtp
  cur <- model$settings$currency
  p <- model$parameters
  strategies <- model$strategies$name[!(model$strategies$excluded %in% TRUE)]
  strategies <- strategies[paste0("cost_", strategies) %in% names(pc)]
  index <- lapply(names(inputs), \(nm) match(pc[[nm]], inputs[[nm]]))
  buttons <- unlist(lapply(seq_along(inputs), function(j) {
    nm <- names(inputs)[j]
    values <- inputs[[nm]]
    base <- p$value[p$name == nm]
    first <- match(TRUE, abs(values - base) <= 1e-9 * max(1, abs(base)))
    if (is.na(first)) first <- 1L
    label <- p$description[p$name == nm]
    label <- if (nzchar(label)) paste0(label, " (", nm, ")") else nm
    c(paste0("<span class=\"switch-name\">", .pex_xml(label), ":</span>"),
      paste0("<input type=\"radio\" name=\"sw", j, "\" id=\"sw", j, "v", seq_along(values),
             "\"", ifelse(seq_along(values) == first, " checked", ""), "><label for=\"sw", j,
             "v", seq_along(values), "\">", .pex_xml(.pex_report_num(values)),
             ifelse(seq_along(values) == first, " (base case)", ""), "</label>"),
      "<br>")
  }))
  panels <- vapply(seq_len(nrow(pc)), function(i) {
    key <- paste(vapply(index, `[`, 0L, i), collapse = "-")
    tb <- data.frame(
      Strategy = strategies,
      Cost = .pex_money(unlist(pc[i, paste0("cost_", strategies)]), cur),
      QALYs = format(signif(unlist(pc[i, paste0("qaly_", strategies)]), 6)),
      `Net monetary benefit` = .pex_money(unlist(pc[i, paste0("nmb_", strategies)]), cur),
      check.names = FALSE)
    paste(c(paste0("<div class=\"panel c", key, "\">"), .pex_html_table(tb, "lrrr"),
            paste0("<p>The most net benefit at ", .pex_xml(.pex_money(wtp, cur)),
                   " per QALY: ", .pex_xml(pc$optimal[i]), ".</p>"), "</div>"),
          collapse = "\n")
  }, "")
  rules <- vapply(seq_len(nrow(pc)), function(i) {
    picks <- vapply(seq_along(index), \(j) paste0("#sw", j, "v", index[[j]][i], ":checked"), "")
    paste0(paste(picks, collapse = " ~ "), " ~ .panels > .c",
           paste(vapply(index, `[`, 0L, i), collapse = "-"), " { display: block; }")
  }, "")
  list(html = c("<h3>Results for other values of the inputs</h3>",
                paste0("<p>Choose a value of each input to see the results with every other ",
                       "input at its base-case value. Net monetary benefit at ",
                       .pex_xml(.pex_money(wtp, cur)), " per QALY.</p>"),
                "<div class=\"switch\">", buttons, "<div class=\"panels\">", panels, "</div>",
                "</div>"),
       css = rules)
}

.pex_dossier_css <- "
.about { background: #f3f6fa; border-left: 4px solid #4a6fa5; padding: 0.6em 1em;
  margin: 1em 0 1.5em; }
.contents ol { margin-top: 0.3em; }
details { margin: 1em 0; }
details > summary { cursor: pointer; }
details > summary > h2 { display: inline; }
.switch input[type=radio] { margin: 0 0.25em 0 0.8em; }
.switch input[type=radio]:checked + label { font-weight: 600; text-decoration: underline; }
.switch-name { font-weight: 600; }
.switch .panel { display: none; margin-top: 0.8em; }"
