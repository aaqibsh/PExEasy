# Charts, text and results of one's own (items 201, 202, 203) -------------------------

#' The tables of results a chart can draw
#'
#' The results of a model as tables of variables (item 201), for
#' [pex_chart()] and the app's chart builder: `"cycles"`, each strategy's
#' values per cycle (time, costs, QALYs, life years, discounted and not);
#' `"trace"`, each strategy's share of the cohort in each state per cycle;
#' `"summary"`, each strategy's totals; and `"psa"`, each sample of a PSA,
#' its parameters and each strategy's cost and QALYs.
#'
#' @param results The results of [pex_run()], or for `"psa"` the result of
#'   [pex_run_psa()].
#' @param source The table: `"cycles"`, `"trace"`, `"summary"` or `"psa"`.
#'
#' @return A data frame, with a column `strategy` but for `"psa"`.
#' @seealso [pex_chart()]
#' @export
#'
#' @examples
#' r <- pex_run(pex_example("hiv"))
#' head(pex_chart_data(r, "cycles"))
pex_chart_data <- function(results, source = c("cycles", "trace", "summary", "psa")) {
  fn <- "pex_chart_data"
  source <- match.arg(source)
  if (source == "psa") {
    if (!inherits(results, "pex_psa")) {
      stop(fn, "(): for \"psa\", 'results' must be the result of pex_run_psa().", call. = FALSE)
    }
    out <- data.frame(sample = seq_len(nrow(results$cost)), results$params, check.names = FALSE)
    for (s in colnames(results$cost)) {
      out[[paste0("cost_", s)]] <- results$cost[, s]
      out[[paste0("qaly_", s)]] <- results$qaly[, s]
    }
    return(out)
  }
  if (!inherits(results, "pex_results")) {
    stop(fn, "(): 'results' must be the result of pex_run().", call. = FALSE)
  }
  long <- function(x, f) {
    if (!is.list(x) || length(x) == 0L) {
      stop(fn, "(): these results have no ", .pex_q(source), " table.", call. = FALSE)
    }
    out <- do.call(rbind, lapply(names(x), \(s) data.frame(strategy = s, f(x[[s]]),
                                                         check.names = FALSE)))
    rownames(out) <- NULL
    out
  }
  switch(source,
         cycles = long(results$cycles, identity),
         trace = long(results$trace, \(tr) data.frame(cycle = seq_len(nrow(tr)) - 1L, tr,
                                                     check.names = FALSE)),
         summary = results$summary)
}

#' A chart of one's choice
#'
#' Draws any variable of a table against another (item 201): lines, points
#' or bars, one series per group (such as each strategy), in PExEasy's colors
#' and with its title and axis ranges (see [pex_plot_frame()]).
#'
#' @param data A data frame, such as one from [pex_chart_data()].
#' @param x,y The names of its columns to draw across and up; for bars, `x`
#'   names the bars.
#' @param group The name of a column whose values are the series, or `NULL`.
#' @param type `"line"`, `"points"` or `"bars"`.
#' @param main A title.
#'
#' @return `NULL`, invisibly; the chart is drawn on the current device.
#' @seealso [pex_chart_data()]
#' @export
#'
#' @examples
#' d <- pex_chart_data(pex_run(pex_example("hiv")), "cycles")
#' pex_chart(d, "time", "cost_disc", group = "strategy")
pex_chart <- function(data, x, y, group = NULL, type = c("line", "points", "bars"),
                      main = NULL) {
  fn <- "pex_chart"
  type <- match.arg(type)
  if (!is.data.frame(data) || nrow(data) == 0L) {
    stop(fn, "(): 'data' must be a data frame with rows.", call. = FALSE)
  }
  for (col in c(x, y, group)) {
    if (!(is.character(col) && length(col) == 1L && col %in% names(data))) {
      stop(fn, "(): 'data' has no column ", .pex_q(col), ".", call. = FALSE)
    }
  }
  yv <- data[[y]]
  if (!is.numeric(yv) || all(!is.finite(yv))) {
    stop(fn, "(): column ", .pex_q(y), " must hold numbers.", call. = FALSE)
  }
  groups <- if (is.null(group)) "" else unique(as.character(data[[group]]))
  of <- if (is.null(group)) rep("", nrow(data)) else as.character(data[[group]])
  cols <- .pex_palette()[(seq_along(groups) - 1L) %% length(.pex_palette()) + 1L]
  main <- main %||% paste(y, if (type == "bars") "by" else "against", x)
  if (type == "bars") {
    labels <- unique(as.character(data[[x]]))
    m <- matrix(NA_real_, length(groups), length(labels))
    for (g in seq_along(groups)) {
      k <- of == groups[g]
      m[g, ] <- yv[k][match(labels, as.character(data[[x]][k]))]
    }
    width <- 0.8 / length(groups)
    .pex_frame(c(0.5, length(labels) + 0.5), range(c(0, m), na.rm = TRUE), main, x, y,
               xat = seq_along(labels), xlabels = labels)
    centers <- numeric(0)
    texts <- character(0)
    for (g in seq_along(groups)) {
      left <- seq_along(labels) - 0.4 + (g - 1) * width
      graphics::rect(left, 0, left + width * 0.92, m[g, ], col = cols[g], border = NA)
      centers <- c(centers, left + width * 0.46)
      texts <- c(texts, paste0(labels, if (nzchar(groups[g])) paste0(", ", groups[g]), ": ",
                               format(signif(m[g, ], 5), big.mark = ",")))
    }
    .pex_readout_items(\(i) texts[i], x = centers)
  } else {
    xv <- data[[x]]
    if (!is.numeric(xv)) {
      stop(fn, "(): column ", .pex_q(x), " must hold numbers for lines and points.",
           call. = FALSE)
    }
    .pex_frame(range(xv[is.finite(xv)]), range(yv[is.finite(yv)]), main, x, y)
    series <- list()
    for (g in seq_along(groups)) {
      k <- which(of == groups[g])
      k <- k[order(xv[k])]
      if (type == "line") {
        graphics::lines(xv[k], yv[k], col = cols[g], lwd = 2)
      } else {
        graphics::points(xv[k], yv[k], col = cols[g], pch = 16, cex = 0.8)
      }
      series[[g]] <- list(name = if (nzchar(groups[g])) groups[g] else y, x = xv[k], y = yv[k],
                          exact = type == "points")
    }
    .pex_readout_panel(series, \(v) paste0(x, " ", format(signif(v, 4))), "number")
  }
  if (length(groups) > 1L) {
    graphics::legend("topright", legend = groups, col = cols, lwd = 2, bty = "n", cex = 0.85)
  }
  invisible(NULL)
}

# The values a template's placeholder names, as text, or NULL when it names
# none: cost, qaly, ly, icer and inmb of a strategy (`what:strategy`), a
# parameter's base value (`param:name`), and the model's name, threshold,
# currency and horizon.
.pex_template_value <- function(key, res) {
  m <- res$model
  sm <- res$summary
  money <- function(v) .pex_money(v, m$settings$currency)
  parts <- strsplit(key, ":", fixed = TRUE)[[1L]]
  what <- trimws(parts[1L])
  arg <- if (length(parts) > 1L) trimws(paste(parts[-1L], collapse = ":")) else ""
  wtp <- m$settings$wtp
  comp <- .pex_comparator(m)
  row <- match(arg, sm$strategy)
  switch(what,
         model = m$name %||% "",
         wtp = money(wtp),
         currency = m$settings$currency %||% "",
         horizon = format(signif(m$settings$n_cycles * m$settings$cycle_length, 4)),
         cost = if (!is.na(row)) money(sm$cost[row]),
         qaly = if (!is.na(row)) format(round(sm$qaly[row], 3), nsmall = 3),
         ly = if (!is.na(row)) format(round(sm$ly[row], 3), nsmall = 3),
         icer = if (!is.na(row)) {
           k <- match(comp, sm$strategy)
           dq <- sm$qaly[row] - sm$qaly[k]
           if (row == k || !is.finite(dq) || dq == 0) "not defined" else
             money((sm$cost[row] - sm$cost[k]) / dq)
         },
         inmb = if (!is.na(row)) {
           k <- match(comp, sm$strategy)
           money(wtp * (sm$qaly[row] - sm$qaly[k]) - (sm$cost[row] - sm$cost[k]))
         },
         param = {
           p <- m$parameters
           if (arg %in% p$name) format(signif(p$value[p$name == arg], 6), big.mark = ",")
         },
         NULL)
}

#' Text of one's own filled with the results
#'
#' Fills a template with the results of a model (item 202), for a report, a
#' summary or a submission in one's own words: each placeholder in braces is
#' replaced by its value. `{cost:Strategy}`, `{qaly:Strategy}`,
#' `{ly:Strategy}`, `{icer:Strategy}` and `{inmb:Strategy}` (against the
#' comparator, at the threshold) give a strategy's results; `{param:name}` a
#' parameter's base value; `{model}`, `{wtp}`, `{currency}` and `{horizon}`
#' (years) the model's. A placeholder that names nothing is left as written
#' and listed in the attribute `unknown`.
#'
#' @param template The text, one string or lines of it.
#' @param results The results of [pex_run()], or a model, run first.
#'
#' @return The filled text, as one string, with the attribute `unknown`.
#' @seealso [pex_report()]
#' @export
#'
#' @examples
#' text <- paste("Combination costs {cost:Combination} and gives",
#'               "{qaly:Combination} QALYs: an ICER of",
#'               "{icer:Combination}.")
#' pex_fill_template(text, pex_example("hiv"))
pex_fill_template <- function(template, results) {
  fn <- "pex_fill_template"
  if (!is.character(template) || length(template) == 0L || anyNA(template)) {
    stop(fn, "(): 'template' must be text.", call. = FALSE)
  }
  res <- if (inherits(results, "pex_results")) results else pex_run(.pex_read_model(results, fn))
  text <- paste(template, collapse = "\n")
  m <- gregexpr("\\{[^{}]+\\}", text)[[1L]]
  unknown <- character(0)
  if (m[1L] > 0) {
    keys <- regmatches(text, list(m))[[1L]]
    vals <- vapply(keys, function(k) {
      v <- .pex_template_value(substr(k, 2L, nchar(k) - 1L), res)
      if (is.null(v)) {
        unknown <<- c(unknown, k)
        k
      } else as.character(v)
    }, "")
    regmatches(text, list(m)) <- list(vals)
  }
  structure(text, unknown = unique(unknown))
}

#' Results precomputed for others to browse
#'
#' Runs a model at every combination of chosen values of some parameters
#' (item 203) and keeps each combination's results, for people without
#' PExEasy: a table to filter, as a CSV file, or a web page with a section per
#' value of the first parameter, which opens without any program or script.
#'
#' @param model A Markov, partitioned survival or decision tree model.
#' @param values The values of each parameter, a list named by parameter;
#'   at most 10,000 combinations.
#' @param wtp The threshold of the net monetary benefit; by default the
#'   model's.
#' @param file A file to write: ending in `.csv` or `.html`; `NULL` for none.
#'
#' @return A data frame with a column per parameter, each strategy's cost,
#'   QALYs and net monetary benefit, and the `optimal` strategy, invisibly
#'   when a file is written.
#' @seealso [pex_multiway()]
#' @export
#'
#' @examples
#' pex_precompute(pex_example("hiv"),
#'                list(c_zido = c(2000, 2278, 2600), rr_comb = c(0.45, 0.509, 0.6)))
pex_precompute <- function(model, values, wtp = NULL, file = NULL) {
  fn <- "pex_precompute"
  model <- .pex_read_model(model, fn)
  .pex_assert_cohort(model, fn, "it runs the model at many combinations at once")
  if (!is.list(values) || length(values) == 0L || is.null(names(values)) ||
      !all(vapply(values, \(v) is.numeric(v) && length(v) > 0L && all(is.finite(v)), TRUE))) {
    stop(fn, "(): 'values' must be a list of numbers named by parameter.", call. = FALSE)
  }
  unknown <- setdiff(names(values), model$parameters$name)
  if (length(unknown) > 0L) {
    stop(fn, "(): ", .pex_q(unknown[1L]), " is not a parameter of the model.", call. = FALSE)
  }
  grid <- expand.grid(values, KEEP.OUT.ATTRS = FALSE)
  if (nrow(grid) > 10000L) {
    stop(fn, "(): ", nrow(grid), " combinations; at most 10,000.", call. = FALSE)
  }
  .pex_stop_on_errors(.pex_check_and_run(model)$checks)
  wtp <- wtp %||% model$settings$wtp
  base <- .pex_base_values(model)
  pm <- matrix(base, nrow(grid), length(base), byrow = TRUE, dimnames = list(NULL, names(base)))
  for (p in names(values)) pm[, p] <- grid[[p]]
  out <- .pex_engine(.pex_prepare(model), pm, run_labels = function(i) {
    paste0("precomputed run with ", paste0(names(values), " = ", signif(pm[i, names(values)], 6),
                                          collapse = ", "))
  })
  strategies <- model$strategies$name
  res <- grid
  nmb <- wtp * out$qaly - out$cost
  for (k in seq_along(strategies)) {
    res[[paste0("cost_", strategies[k])]] <- out$cost[, k]
    res[[paste0("qaly_", strategies[k])]] <- out$qaly[, k]
    res[[paste0("nmb_", strategies[k])]] <- nmb[, k]
  }
  res$optimal <- strategies[.pex_nmb_best(nmb)]
  if (is.null(file)) return(res)
  if (!(is.character(file) && length(file) == 1L && grepl("\\.(csv|html?)$", file))) {
    stop(fn, "(): 'file' must end in .csv or .html.", call. = FALSE)
  }
  if (grepl("\\.csv$", file)) {
    utils::write.csv(res, file, row.names = FALSE)
  } else {
    writeLines(enc2utf8(.pex_precomputed_html(model, res, names(values), wtp)), file,
               useBytes = TRUE)
  }
  invisible(res)
}

# A page of precomputed results (item 203): a section per value of the first
# parameter, each a table of the other combinations, with no scripts.
.pex_precomputed_html <- function(model, res, params, wtp) {
  money <- function(v) .pex_money(v, model$settings$currency)
  cells <- function(d) {
    vapply(seq_len(nrow(d)), function(i) {
      paste0("<tr>", paste0("<td>", .pex_xml(vapply(d[i, ], function(v) {
        if (is.numeric(v)) format(signif(v, 6), big.mark = ",") else as.character(v)
      }, "")), "</td>", collapse = ""), "</tr>")
    }, "")
  }
  head <- paste0("<tr>", paste0("<th>", .pex_xml(names(res)[-1L]), "</th>", collapse = ""),
                 "</tr>")
  first <- params[1L]
  sections <- vapply(unique(res[[first]]), function(v) {
    d <- res[res[[first]] == v, -1L, drop = FALSE]
    paste0("<details><summary>", .pex_xml(first), " = ", .pex_xml(format(v)), " (",
           nrow(d), " combinations)</summary><table>", head,
           paste(cells(d), collapse = ""), "</table></details>")
  }, "")
  css <- paste("body{font-family:system-ui,sans-serif;margin:2rem;color:#222}",
               "table{border-collapse:collapse;margin:0.5rem 0 1rem}",
               "td,th{border:1px solid #ccc;padding:0.2rem 0.5rem;text-align:right}",
               "th{background:#eef3fa}summary{cursor:pointer;font-weight:600;margin:0.4rem 0}")
  paste(c("<!DOCTYPE html>", "<html lang=\"en\">", "<head>", "<meta charset=\"utf-8\">",
          paste0("<meta http-equiv=\"Content-Security-Policy\" content=\"default-src 'none'; ",
                 "style-src 'unsafe-inline'\">"),
          paste0("<title>", .pex_xml(model$name %||% "Model"), " | precomputed results</title>"),
          paste0("<style>", css, "</style>"), "</head>", "<body>",
          paste0("<h1>", .pex_xml(model$name %||% "Model"), ": precomputed results</h1>"),
          paste0("<p>Each combination of ", .pex_xml(paste(params, collapse = ", ")),
                 " with every other input at its base-case value. Net monetary benefit at ",
                 .pex_xml(money(wtp)), " per QALY; the optimal strategy has the most. Made ",
                 "with PExEasy on ", format(Sys.Date()), ".</p>"),
          sections, "</body>", "</html>"), collapse = "\n")
}
