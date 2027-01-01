# PExEasy model report: one self-contained HTML page ---------------------------

#' Write a report of a PExEasy model
#'
#' Writes one web page that documents the model in full (settings, health
#' states, strategies, parameters and every formula), its checks and its
#' results, with the one-way, threshold, two-way, scenario and probabilistic
#' sensitivity analyses and the subgroup analysis it is given and, for a
#' patient-level simulation, its repeated runs ([pex_replicate()]). The page
#' has no scripts and loads nothing from the internet: plots are embedded
#' images and state diagrams are SVG. Open it in a web browser to read it, or
#' print it from the browser as a PDF. With `format = "docx"` it is a Word
#' document instead, to edit: the same headings, text and tables, with the
#' plots and diagrams as images. With `short = TRUE` it is a short
#' summary for decision makers: the key points of the model, the base-case
#' results and the analyses it is given, without the model's inputs,
#' formulas, checks and detailed results.
#'
#' @param model A `pex_model` without errors.
#' @param file Path of the file to write, or `NULL` to only return the
#'   document.
#' @param dsa,scenarios,psa Optional results of [pex_run_dsa()],
#'   [pex_run_scenarios()] and [pex_run_psa()] for this model, added to the
#'   report. Results that were run on another version of the model are
#'   refused; the observed survival, which changes no result, may differ.
#' @param wtp Thresholds for the acceptability curves and the EVPI of the
#'   PSA; by default 101 values from 0 to five times the model's threshold
#'   (or to 100,000 when the threshold is 0).
#' @param threshold,twoway Optional results of [pex_threshold()] and
#'   [pex_twoway()] for this model, each one result or a list of them (as for
#'   `dsa`, results of another version of the model are refused).
#' @param oneway Optional results of [pex_oneway()] for this model, one
#'   result or a list of them.
#' @param verify Optional results of [pex_verify()] for this model, shown
#'   after the checklist (not in the short summary).
#' @param population Number of people the decision affects, for the value of
#'   information of the PSA (see [pex_population()]); the default 1 gives
#'   values per person.
#' @param replicate Optional result of [pex_replicate()] for this simulation
#'   (refused, as for `dsa`, when run on another version of the model): its
#'   Monte Carlo error is added after the results, with the table of
#'   `summary()` and the plot of [pex_plot_replicate()] for the ICER of each
#'   strategy against the comparator (for the cost with one strategy).
#' @param subgroups Optional result of [pex_run_subgroups()] for this model
#'   (refused, as for `dsa`, when run on another version of the model): the
#'   subgroups, their shares and changes, and the comparison of each strategy
#'   with the comparator in every subgroup and in the population.
#' @param calibration Optional result of [pex_calibrate()] for this model,
#'   whose base case may or may not use the calibrated values (refused when
#'   the model differs otherwise in what changes results, or in its
#'   calibration targets or parameters to calibrate): the method, the fit,
#'   the calibrated values and the shares at the targets. The comparison
#'   of the base case with the model's calibration targets is in the results
#'   whenever the model has targets.
#' @param evsi Optional result of [pex_evsi()] estimated from `psa`, or a
#'   list of them: the value of each study, for `population`, after the
#'   EVPPI. A result is refused when it was estimated from another PSA (its
#'   EVPI at its threshold differs from that of `psa`) or for a population
#'   of 0. With one strategy, the values of information are left out.
#' @param enbs Optional result of [pex_enbs()], or a list of them, each from
#'   an EVSI estimated from `psa` and for `population`: the net benefit of
#'   each size of each study, after the EVSI. A result is refused when its
#'   EVSI was estimated from another PSA, as for `evsi`, or when it is for
#'   another population or for a population of 1 (a value per person, which
#'   cannot be weighed against the cost of a study).
#' @param evppi_se `TRUE` to estimate the EVPPIs of the PSA with their
#'   standard errors (see [pex_evppi()]), shown in the table and as lines
#'   across the bars; slower. Their draws follow the PSA's seed; without one,
#'   they continue the session's random numbers, and the standard errors
#'   differ from one report to the next. A study's standard errors come with
#'   its result in `evsi` or `enbs`.
#' @param short `TRUE` for the short summary (D48): the key points, the
#'   summary of the base case (with the number of the model's warnings) and
#'   the analyses given, as in the full report.
#' @param format `"html"` for a web page or `"docx"` for a Word document. By
#'   default `"docx"` when `file` ends in `.docx`, and `"html"` otherwise.
#' @param psa_scenarios,psa_subgroups Optional results of
#'   [pex_run_psa_scenarios()] and [pex_run_psa_subgroups()] for this model:
#'   each run's means, net benefits and probabilities of being the most
#'   cost-effective at the threshold, and their acceptability curves.
#' @param dcea Optional result of [pex_dcea()] for this model: who gains and
#'   who loses, by group, and the equity-efficiency impact plane.
#' @param price_curve,headroom,implementation Optional results of
#'   [pex_price_curve()], [pex_headroom()] and [pex_implementation()] for
#'   this model: the prices of a strategy and its probability of being
#'   cost-effective at each, its value-based price and headroom, and the
#'   value of implementation.
#' @param evppi_curve Optional result of [pex_evppi_curve()] estimated from
#'   `psa` (D246): the EVPPI of each parameter or group at each threshold of a
#'   range, drawn after the EVPPI at the model's threshold.
#'
#' The full report ends with the CHEERS 2022 checklist of [pex_cheers()].
#'
#' @return The HTML text, invisibly; for a Word document, its bytes (a raw
#'   vector), invisibly.
#' @seealso [pex_write_json()] and [pex_to_r_script()] to share the model
#'   itself.
#' @export
#'
#' @examples
#' m <- pex_example("hiv")
#' path <- tempfile(fileext = ".html")
#' pex_report(m, path, dsa = pex_run_dsa(m))
#' # utils::browseURL(path)
#' pex_report(m, tempfile(fileext = ".docx"), short = TRUE)
pex_report <- function(model, file = NULL, dsa = NULL, scenarios = NULL, psa = NULL,
                       wtp = NULL, threshold = NULL, twoway = NULL, population = 1,
                       replicate = NULL, subgroups = NULL, calibration = NULL,
                       evsi = NULL, enbs = NULL, evppi_se = FALSE, short = FALSE,
                       oneway = NULL, format = NULL, verify = NULL, psa_scenarios = NULL,
                       psa_subgroups = NULL, dcea = NULL, price_curve = NULL,
                       headroom = NULL, implementation = NULL, evppi_curve = NULL) {
  model <- .pex_read_model(model, "pex_report")
  format <- .pex_doc_format(format, file, c("html", "docx"), "html", "pex_report")
  .pex_need("jsonlite", "pex_report")
  .pex_check_population(population, "pex_report")
  if (!isTRUE(evppi_se) && !isFALSE(evppi_se)) {
    stop("pex_report(): 'evppi_se' must be TRUE or FALSE.", call. = FALSE)
  }
  if (!isTRUE(short) && !isFALSE(short)) {
    stop("pex_report(): 'short' must be TRUE or FALSE.", call. = FALSE)
  }
  analyses <- .pex_check_analyses(model, "pex_report", dsa, scenarios, psa, threshold, twoway,
                                  replicate, subgroups, evsi, enbs, population, oneway = oneway,
                                  evppi_curve = evppi_curve)
  .pex_check_calibration_result(calibration, model, "pex_report")
  verify_html <- if (!is.null(verify)) .pex_report_verify(verify, model, "pex_report")
  .pex_check_psa_runs(psa_scenarios, psa_subgroups, model, "pex_report")
  .pex_check_dcea_result(dcea, model, "pex_report")
  .pex_check_price_results(price_curve, headroom, implementation, model, "pex_report")
  res <- pex_run(model)
  wtp <- .pex_wtp_grid(model, wtp, "pex_report")
  others <- setdiff(model$strategies$name, .pex_comparator(model))
  checks <- res$checks
  head <- c(
    paste0("<h1>", .pex_xml(model$name), "</h1>"),
    if (nzchar(model$description)) {
      paste0("<p>", gsub("\r?\n", "<br>", .pex_xml(model$description)), "</p>")
    },
    paste0("<p class=\"meta\">", if (short) "Short summary written on " else "Written on ",
           format(Sys.time(), "%Y-%m-%d at %H:%M"), " with PExEasy ", .pex_version(), ".",
           if (short) " The full report documents the model, its checks and every formula.",
           "</p>"))
  analyses_html <- c(
    if (!is.null(calibration)) .pex_report_calibration(calibration, model),
    if (!is.null(replicate)) .pex_report_replicate(replicate),
    if (!is.null(dsa)) .pex_report_dsa(dsa, others),
    if (length(analyses$threshold) > 0L) .pex_report_threshold(analyses$threshold),
    if (length(analyses$oneway) > 0L) .pex_report_oneway(analyses$oneway),
    if (length(analyses$twoway) > 0L) .pex_report_twoway(analyses$twoway),
    if (!is.null(scenarios)) .pex_report_scenarios(scenarios, others, model),
    if (!is.null(psa)) {
      .pex_report_psa(psa, model, others, wtp, population, analyses$evsi, analyses$enbs,
                      evppi_se, analyses$evppi_curve)
    },
    if (!is.null(subgroups)) .pex_report_subgroups(subgroups, others),
    if (!is.null(psa_scenarios)) .pex_report_psa_runs(psa_scenarios, "scenario", wtp),
    if (!is.null(psa_subgroups)) .pex_report_psa_runs(psa_subgroups, "subgroup", wtp),
    if (!is.null(dcea)) .pex_report_dcea(dcea),
    .pex_report_prices(price_curve, headroom, implementation))
  if (short) {
    n <- nrow(checks)
    body <- c(
      head, .pex_doc_html_body(.pex_methods_key_points(model, analyses)),
      .pex_report_summary(res),
      if (n > 0L) {
        paste0("<p class=\"meta\">The model has ", n, " warning", if (n != 1L) "s",
               ", listed in the full report.</p>")
      },
      analyses_html)
    return(.pex_report_write(body, model$name, "summary", format, file))
  }
  checklist <- pex_checklist(model, checks)
  body <- c(
    head,
    .pex_report_summary(res),
    .pex_report_model(model),
    "<h2>Checks</h2>",
    if (nrow(checks) == 0L) {
      "<p>The model has no errors or warnings.</p>"
    } else {
      c(paste0("<p>", .pex_warnings_note, "</p>"),
        .pex_html_table(data.frame(Section = checks$section, Item = checks$item,
                                   Warning = checks$message),
                        caption = "Warnings (they do not stop the model from running)"))
    },
    "<h2>Checklist</h2>",
    paste("<p>What the model needs before its results are used: tasks to do change the",
          "results or their use; tasks to check may be intended.</p>"),
    .pex_html_table(data.frame(
      Status = unname(c("to do" = "To do", check = "Check", done = "Done")[checklist$status]),
      Task = checklist$item, Found = checklist$message, `In the app` = checklist$step,
      check.names = FALSE)),
    .pex_report_notes(model),
    verify_html,
    .pex_report_results(res),
    analyses_html,
    .pex_report_cheers(model))
  .pex_report_write(body, model$name, "report", format, file)
}

# The PSAs of every scenario (D185) and of every subgroup (D187) given to
# pex_report() or pex_methods() (`fn`), each checked to be of this version of
# the model.
.pex_check_psa_runs <- function(psa_scenarios, psa_subgroups, model, fn) {
  given <- list(psa_scenarios = psa_scenarios, psa_subgroups = psa_subgroups)
  for (arg in names(given)) {
    x <- given[[arg]]
    if (is.null(x)) next
    maker <- sub("psa_", "pex_run_psa_", arg, fixed = TRUE)
    if (!inherits(x, paste0("pex_", arg))) {
      stop(fn, "(): '", arg, "' must be the result of ", maker, "().", call. = FALSE)
    }
    if (!.pex_same_results(x$model, model)) {
      stop(fn, "(): '", arg, "' was run on another version of the model; run it again.",
           call. = FALSE)
    }
  }
  invisible(NULL)
}

# A distributional analysis (D229) given to pex_report(), pex_methods() or
# pex_write_xlsx() (`fn`): its strategies must be the model's.
.pex_check_dcea_result <- function(dcea, model, fn) {
  if (is.null(dcea)) return(invisible(NULL))
  if (!inherits(dcea, "pex_dcea")) {
    stop(fn, "(): 'dcea' must be the result of pex_dcea().", call. = FALSE)
  }
  if (!all(dcea$settings$strategies %in% model$strategies$name)) {
    stop(fn, "(): 'dcea' was run on another model; run pex_dcea() on this one.",
         call. = FALSE)
  }
  invisible(NULL)
}

# The PSAs of every scenario (`key` "scenario") or of every subgroup and their
# population ("subgroup"): each run's means, net benefits and probabilities of
# being the most cost-effective at the threshold, the warnings of the runs'
# models and samples, and their acceptability curves over `wtp` side by side.
.pex_report_psa_runs <- function(x, key, wtp) {
  sm <- summary(x)
  t <- sm$table
  inmb <- .pex_fmt_cost(t$inmb_mean)
  inmb[is.na(t$inmb_mean)] <- "Comparator"
  tb <- data.frame(ifelse(duplicated(t[[key]]), "", t[[key]]), t$strategy,
                   .pex_fmt_cost(t$cost_mean), .pex_fmt_small(t$qaly_mean), inmb,
                   .pex_fmt(t$prob_cost_effective, 3))
  names(tb) <- c(if (key == "scenario") "Scenario" else "Subgroup", "Strategy", "Cost, mean",
                 "QALYs, mean", "Net benefit against the comparator",
                 "Probability most cost-effective")
  n <- formatC(sm$n_sim, format = "d", big.mark = ",")
  text <- if (key == "scenario") {
    paste0("The probabilistic analysis of the base case and of each scenario, with ", n,
           " samples each: the parameters a scenario does not change take the same values in ",
           "every sample of every analysis, so the analyses differ by the scenarios, not by ",
           "the samples.")
  } else {
    paste0("The probabilistic analysis of the base case, of each subgroup and of the ",
           "population they make up, with ", n, " samples each: the parameters the subgroups ",
           "do not change take the same values in every analysis, and the population's ",
           "results in each sample are the subgroups', weighted by their shares.")
  }
  chk <- sm$checks
  c(paste0("<h2>PSA of every ", key, "</h2>"),
    paste0("<p>", .pex_xml(text), "</p>"),
    .pex_html_table(tb, "llrrrr",
                    caption = paste0("At ", .pex_money(sm$wtp, sm$currency), " per QALY")),
    if (nrow(chk) > 0L) {
      c(paste0("<p>Warnings of the ", key, "s' models and samples:</p>"), "<ul>",
        paste0("<li>", .pex_xml(paste0(chk[[key]], ": ", chk$message)), "</li>"), "</ul>")
    },
    .pex_html_plot(function() pex_plot_ceac(pex_ceac(x, wtp), currency = sm$currency),
                   paste("Acceptability curves of the base case and of every", key),
                   height = 5.5))
}

# A distributional cost-effectiveness analysis (D229): its settings, each
# strategy's net health and equity, each group's gains and losses, and the
# equity-efficiency impact plane.
.pex_report_dcea <- function(d) {
  s <- d$settings
  sm <- d$summary
  num <- \(v) .pex_report_num(signif(v, 4))
  out <- c("<h2>Distributional cost-effectiveness analysis</h2>",
           paste0("<p>", .pex_xml(paste0(
             "Who gains and who loses: the health the patients gain and the health lost ",
             "elsewhere in the health system, by group, for ", .pex_num_label(s$patients, 6),
             " patients treated, with a QALY lost elsewhere for every ",
             .pex_money(s$threshold, s$currency), " spent. Net health benefits are weighted ",
             "for equity with inequality aversions of ", format(s$aversion), " (Atkinson) and ",
             format(s$kolm), " (Kolm); the slope index of inequality falls when the ",
             "decision narrows the gap in lifetime health.")), "</p>"),
           .pex_html_table(data.frame(
             Strategy = sm$strategy, `Compared with` = sm$comparator,
             `QALYs gained` = num(sm$qalys_gained), `QALYs lost elsewhere` = num(sm$qalys_lost),
             `Net health benefit` = num(sm$net_health),
             `Weighted (Atkinson)` = num(sm$welfare_atkinson),
             `Weighted (Kolm)` = num(sm$welfare_kolm),
             `Fall in the slope index` = num(sm$sii_reduction), Quadrant = sm$quadrant,
             check.names = FALSE), "llrrrrrrl", caption = "Net health and equity"))
  for (k in seq_len(nrow(sm))) {
    g <- d$groups[d$groups$strategy == sm$strategy[k], , drop = FALSE]
    out <- c(out, .pex_html_table(data.frame(
      Group = g$group, `QALYs gained` = num(g$qalys_gained), `QALYs lost` = num(g$qalys_lost),
      `Net health benefit` = num(g$net_health), `Per 100,000 people` = num(g$per_100k),
      check.names = FALSE), "lrrrr",
      caption = paste(sm$strategy[k], "versus", sm$comparator[k], "by group")))
  }
  c(out, .pex_html_plot(function() pex_plot_dcea(d), "Equity-efficiency impact plane"))
}

# The CHEERS 2022 checklist (D189) at the end of the full report.
.pex_report_cheers <- function(model) {
  x <- pex_cheers(model)
  c("<h2>CHEERS 2022 checklist</h2>",
    paste("<p>The items of the CHEERS 2022 reporting checklist (Husereau et al. 2022) and",
          "what the model gives for each: <i>model</i> where the model gives the item,",
          "<i>partly</i> where it gives part of it, <i>results</i> where the results of the",
          "analyses do, and <i>authors</i> where the authors give it.</p>"),
    .pex_html_table(data.frame(Item = x$item, Section = x$section, Topic = x$topic,
                               From = x$source, Note = x$note),
                    "rllll", caption = "CHEERS 2022 checklist"))
}

# The report or its short summary (`kind`) from its body, as a web page or a
# Word document (`format`), written to `file` unless NULL; returned invisibly.
.pex_report_write <- function(body, name, kind, format, file) {
  if (format == "docx") {
    out <- .pex_docx(body, name)
    if (!is.null(file)) writeBin(out, file)
    return(invisible(out))
  }
  html <- .pex_report_page(name, kind, body)
  if (!is.null(file)) writeLines(enc2utf8(html), file, useBytes = TRUE)
  invisible(html)
}

# The page of a report, of its short summary or of a value dossier (`kind`),
# around its body, with the CSS `css` added.
.pex_report_page <- function(name, kind, body, css = NULL) {
  paste(c(
    "<!DOCTYPE html>", "<html lang=\"en\">", "<head>", "<meta charset=\"utf-8\">",
    # Nothing in the page may run code or load anything, whatever the model holds.
    paste0("<meta http-equiv=\"Content-Security-Policy\" content=\"default-src 'none'; ",
           "img-src data:; style-src 'unsafe-inline'\">"),
    "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">",
    paste0("<title>", .pex_xml(name), " | PExEasy ", kind, "</title>"),
    "<style>", .pex_report_css, if (kind == "summary") .pex_methods_css, css, "</style>",
    "</head>",
    "<body>", "<main>", body, "</main>", "</body>", "</html>"), collapse = "\n")
}

# The analyses given to pex_report() or pex_methods() (`fn`, named in the
# messages), each checked to be the result of its function for this version of
# the model. A threshold, two-way or optimal-strategy analysis may be one
# result or a list of them; they come back as lists, as do the values of studies (`evsi`), checked
# to be of the PSA, and their net benefits (`enbs`), checked to be of the PSA
# and for the `population` of the values of information; an EVPPI curve is
# checked to be of the PSA.
.pex_check_analyses <- function(model, fn, dsa, scenarios, psa, threshold, twoway,
                                replicate = NULL, subgroups = NULL, evsi = NULL, enbs = NULL,
                                population = 1, oneway = NULL, evppi_curve = NULL) {
  single <- list(dsa = dsa, scenarios = scenarios, psa = psa, replicate = replicate,
                 subgroups = subgroups)
  for (arg in names(single)) {
    x <- single[[arg]]
    if (is.null(x)) next
    if (!inherits(x, paste0("pex_", arg))) {
      maker <- if (arg == "replicate") "pex_replicate" else paste0("pex_run_", arg)
      stop(fn, "(): '", arg, "' must be the result of ", maker, "().", call. = FALSE)
    }
    if (arg == "psa" && .pex_psa_from_samples(x)) {
      stop(fn, "(): 'psa' was made from samples by pex_psa(); give the PSA of this model, ",
           "from pex_run_psa().", call. = FALSE)
    }
    if (!.pex_same_results(x$model, model)) {
      stop(fn, "(): '", arg, "' was run on another version of the model; run it again.",
           call. = FALSE)
    }
  }
  lists <- list(threshold = threshold, twoway = twoway, oneway = oneway)
  for (arg in names(lists)) {
    x <- lists[[arg]]
    cls <- paste0("pex_", arg)
    if (inherits(x, cls)) x <- list(x)
    if (is.null(x)) next
    if (!is.list(x) || !all(vapply(x, inherits, logical(1), what = cls))) {
      stop(fn, "(): '", arg, "' must be the result of ", cls, "() or a list of them.",
           call. = FALSE)
    }
    if (!all(vapply(x, function(r) .pex_same_results(r$model, model), logical(1)))) {
      stop(fn, "(): '", arg, "' was run on another version of the model; run it again.",
           call. = FALSE)
    }
    lists[[arg]] <- x
  }
  c(single, lists, list(evsi = .pex_check_evsi(evsi, psa, fn),
                        enbs = .pex_check_enbs(enbs, psa, population, fn),
                        evppi_curve = .pex_check_evppi_curve(evppi_curve, psa, fn)))
}

# An EVPPI curve given to pex_report() or pex_methods() (`fn`), D246: a result
# of pex_evppi_curve() estimated from `psa`, checked by its EVPI at each
# threshold (as an EVSI is), for a population above 0.
.pex_check_evppi_curve <- function(curve, psa, fn) {
  if (is.null(curve)) return(NULL)
  evpi <- attr(curve, "evpi")
  if (!inherits(curve, "pex_evppi_curve") || !is.data.frame(evpi) ||
      !all(c("wtp", "evpi") %in% names(evpi))) {
    stop(fn, "(): 'evppi_curve' must be the result of pex_evppi_curve().", call. = FALSE)
  }
  if (is.null(psa)) {
    stop(fn, "(): 'evppi_curve' needs the PSA it was estimated from, given as 'psa'.",
         call. = FALSE)
  }
  population <- attr(curve, "population")
  if (!isTRUE(population > 0)) {
    stop(fn, "(): 'evppi_curve' was estimated for a population of 0, which keeps no values ",
         "per person; estimate it again with population = 1.", call. = FALSE)
  }
  own <- pex_evpi(psa, evpi$wtp)$evpi
  if (!all(abs(evpi$evpi / population - own) <= 1e-9 * pmax(1, abs(own)))) {
    stop(fn, "(): 'evppi_curve' was estimated from another PSA; estimate it again from this ",
         "one.", call. = FALSE)
  }
  curve
}

# Whether `x` is a result of pex_evsi(): sizes of at least 1 with finite
# values (and standard errors of 0 or more, or NA), its design with as many
# parameters as it informs (two for a trial) and, for a measurement, its
# standard deviation.
.pex_is_evsi <- function(x) {
  one <- \(a) is.numeric(a) && length(a) == 1L && is.finite(a)
  design <- attr(x, "design")
  if (!is.data.frame(x) || !all(c("n", "evsi") %in% names(x)) || nrow(x) == 0L ||
      !is.numeric(x$n) || !is.numeric(x$evsi) || !all(is.finite(x$n) & x$n >= 1) ||
      !all(is.finite(x$evsi)) || !.pex_se_ok(x[["se"]]) ||
      !isTRUE(design %in% c(names(.pex_evsi_groups), "own"))) {
    return(FALSE)
  }
  k <- if (design == "own") max(1L, length(attr(x, "parameters"))) else
    .pex_evsi_groups[[design]]
  is.character(attr(x, "parameters")) && length(attr(x, "parameters")) == k &&
    .pex_evsi_design_ok(x) &&
    one(attr(x, "wtp")) && one(attr(x, "evpi")) && one(attr(x, "evppi")) &&
    one(attr(x, "population")) && attr(x, "population") >= 0
}

# The values of studies given to pex_report() or pex_methods() (`fn`): one
# result of pex_evsi() or a list of them, each estimated from `psa`, returned
# as a list (NULL when none is given). A result does not hold its PSA, but it
# holds the EVPI at its threshold, a function of all the PSA's costs and
# QALYs: another PSA has another EVPI, unless both are 0, when no study can
# change the decision.
.pex_check_evsi <- function(evsi, psa, fn) {
  if (is.null(evsi)) return(NULL)
  if (.pex_is_evsi(evsi)) evsi <- list(evsi)
  if (!is.list(evsi) || is.data.frame(evsi) || !all(vapply(evsi, .pex_is_evsi, logical(1)))) {
    stop(fn, "(): 'evsi' must be the result of pex_evsi() or a list of them.", call. = FALSE)
  }
  if (length(evsi) == 0L) return(evsi)
  if (is.null(psa)) {
    stop(fn, "(): 'evsi' needs the PSA it was estimated from, given as 'psa'.", call. = FALSE)
  }
  for (e in evsi) {
    population <- attr(e, "population")
    if (population == 0) {
      stop(fn, "(): 'evsi' was estimated for a population of 0, which keeps no values per ",
           "person; estimate it again with population = 1.", call. = FALSE)
    }
    evpi <- pex_evpi(psa, attr(e, "wtp"))$evpi
    if (!all(attr(e, "parameters") %in% colnames(psa$params)) ||
        abs(attr(e, "evpi") / population - evpi) > 1e-9 * max(1, abs(evpi))) {
      stop(fn, "(): 'evsi' was estimated from another PSA; estimate it again from this one.",
           call. = FALSE)
    }
  }
  evsi
}

# The net benefits of studies given to pex_report() or pex_methods() (`fn`):
# one result of pex_enbs() or a list of them, each for `population` (not 1, a
# value per person) and from an EVSI estimated from `psa` (checked by its
# EVPI, as an EVSI is), returned as a list (NULL when none is given).
.pex_check_enbs <- function(enbs, psa, population, fn) {
  if (is.null(enbs)) return(NULL)
  # Also the EVSI's attributes that the text and the check use.
  whole <- \(x) .pex_is_enbs(x) && .pex_is_evsi(x)
  elsewhere <- \(x) .pex_is_enbs(x) && identical(attr(x, "design"), "given")
  if (elsewhere(enbs) ||
      (is.list(enbs) && !is.data.frame(enbs) && any(vapply(enbs, elsewhere, logical(1))))) {
    stop(fn, "(): 'enbs' comes from an EVSI estimated outside PExEasy, which cannot be checked ",
         "against the PSA; print it or draw it with pex_plot_enbs().", call. = FALSE)
  }
  if (whole(enbs)) enbs <- list(enbs)
  if (!is.list(enbs) || is.data.frame(enbs) || !all(vapply(enbs, whole, logical(1)))) {
    stop(fn, "(): 'enbs' must be the result of pex_enbs() or a list of them.", call. = FALSE)
  }
  if (length(enbs) == 0L) return(enbs)
  if (is.null(psa)) {
    stop(fn, "(): 'enbs' needs the PSA its EVSI was estimated from, given as 'psa'.",
         call. = FALSE)
  }
  for (e in enbs) {
    own <- attr(e, "population")
    if (abs(own - population) > 1e-9 * population) {
      shown <- .pex_report_num(c(own, population))
      if (shown[1L] == shown[2L]) {
        shown <- vapply(c(own, population),
                        \(v) format(v, digits = 15, big.mark = ",", scientific = FALSE), "")
      }
      stop(fn, "(): 'enbs' is for a population of ", shown[1L], ", but 'population' is ",
           shown[2L], "; give both the same.", call. = FALSE)
    }
    if (own == 1) {
      stop(fn, "(): 'enbs' is for a population of 1, a value per person; weigh a study's ",
           "cost against its value for the population the decision affects, given to ",
           "pex_enbs() and as 'population'.", call. = FALSE)
    }
    evpi <- pex_evpi(psa, attr(e, "wtp"))$evpi
    if (!all(attr(e, "parameters") %in% colnames(psa$params)) ||
        abs(attr(e, "evpi") / own - evpi) > 1e-9 * max(1, abs(evpi))) {
      stop(fn, "(): 'enbs' was estimated from another PSA; estimate its EVSI again from ",
           "this one.", call. = FALSE)
    }
  }
  enbs
}

# A calibration given to pex_report() or pex_methods() (`fn`), checked to have
# run on this version of the model, whose base case may use the calibrated
# values or not.
.pex_check_calibration_result <- function(calibration, model, fn) {
  if (is.null(calibration)) return(invisible())
  if (!inherits(calibration, "pex_calibration")) {
    stop(fn, "(): 'calibration' must be the result of pex_calibrate().", call. = FALSE)
  }
  if (!.pex_calibration_matches(calibration, model)) {
    stop(fn, "(): 'calibration' was run on another version of the model; run it again.",
         call. = FALSE)
  }
  invisible()
}

# The thresholds of the PSA's acceptability and expected loss curves and EVPI,
# sorted: by default 101 values from 0 to five times the model's threshold (or
# to 100,000 when it is 0).
.pex_wtp_grid <- function(model, wtp, fn) {
  if (is.null(wtp)) {
    hi <- 5 * model$settings$wtp
    wtp <- seq(0, if (hi > 0) hi else 100000, length.out = 101L)
  }
  if (!is.numeric(wtp) || length(unique(wtp)) < 2L || !all(is.finite(wtp)) ||
      any(wtp < 0)) {
    stop(fn, "(): 'wtp' must be at least two thresholds of 0 or more.", call. = FALSE)
  }
  sort(unique(wtp))
}

.pex_report_css <- "
body { margin: 0; color: #1f2328; font: 15px/1.5 system-ui, -apple-system, 'Segoe UI', Roboto, sans-serif; }
main { max-width: 960px; margin: 0 auto; padding: 24px; }
h1 { font-size: 1.8em; margin: 0.4em 0 0.2em; }
h2 { font-size: 1.35em; margin: 1.8em 0 0.6em; padding-bottom: 0.2em; border-bottom: 1px solid #d0d7de; }
h3 { font-size: 1.1em; margin: 1.4em 0 0.4em; }
.meta, .empty, caption { color: #59636e; }
.table { overflow-x: auto; margin: 0.6em 0 1.2em; }
table { border-collapse: collapse; font-size: 0.9em; }
caption { text-align: left; font-weight: 600; padding-bottom: 0.3em; white-space: nowrap; }
th, td { padding: 0.25em 0.7em 0.25em 0; text-align: left; vertical-align: top; border-bottom: 1px solid #e5e7eb; }
th { border-bottom: 1px solid #59636e; }
.num { text-align: right; font-variant-numeric: tabular-nums; }
.code { font-family: ui-monospace, SFMono-Regular, Menlo, Consolas, monospace; font-size: 0.95em; }
img, svg { max-width: 100%; height: auto; }
.diagram { margin: 0.4em 0 1em; }
@media print {
  main { max-width: none; padding: 0; }
  h2, h3 { break-after: avoid; }
  .table, img, .diagram { break-inside: avoid; }
}"

# The cost categories of a model with cycles, with the unit of their costs in
# the states when one is per year (D178), and the words for the units.
.pex_category_table <- function(model) {
  out <- data.frame(`Cost category` = model$cost_categories$name,
                    Description = model$cost_categories$description, check.names = FALSE)
  units <- .pex_cost_units(model)
  if (any(units == "year")) {
    out$`Costs in the states` <- ifelse(units == "year", "Per year", "Per cycle")
  }
  out
}

.pex_cost_unit_text <- function(model) {
  if (!any(.pex_cost_units(model) == "year")) return("are per cycle")
  paste("are per cycle, or per year in the cost categories that say so, counted for the",
        "length of each cycle")
}

# A data frame as an HTML table: every cell is escaped, `align` has one letter
# per column ("r" right-aligns numbers) and `code` lists columns of formulas.
.pex_html_table <- function(df, align = strrep("l", ncol(df)), caption = NULL,
                            code = integer(0)) {
  if (nchar(align) != ncol(df)) stop("'align' needs one letter per column.", call. = FALSE)
  if (nrow(df) == 0L) {
    return(paste0("<p class=\"empty\">", .pex_xml(caption %||% "Table"), ": none.</p>"))
  }
  cls <- ifelse(strsplit(align, "", fixed = TRUE)[[1L]] == "r", " class=\"num\"", "")
  cls[code] <- " class=\"code\""
  cells <- lapply(seq_along(df), function(j) {
    x <- as.character(df[[j]])
    x[is.na(x)] <- ""
    paste0("<td", cls[j], ">", .pex_xml(x), "</td>")
  })
  heads <- ifelse(cls == " class=\"num\"", cls, "")
  c("<div class=\"table\"><table>",
    if (!is.null(caption)) paste0("<caption>", .pex_xml(caption), "</caption>"),
    paste0("<thead><tr>", paste0("<th", heads, ">", .pex_xml(names(df)), "</th>",
                                 collapse = ""), "</tr></thead>"),
    "<tbody>", paste0("<tr>", do.call(paste0, cells), "</tr>"), "</tbody>",
    "</table></div>")
}

# Draws a plot into a PNG file and returns it as an <img> with the data inline.
.pex_html_plot <- function(draw, alt, width = 7.5, height = 4.5) {
  path <- tempfile(fileext = ".png")
  on.exit(unlink(path))
  grDevices::png(path, width = width, height = height, units = "in", res = 144)
  tryCatch(draw(), finally = grDevices::dev.off())
  data <- gsub("\n", "", jsonlite::base64_enc(readBin(path, "raw", file.size(path))),
               fixed = TRUE)
  paste0("<img src=\"data:image/png;base64,", data, "\" alt=\"", .pex_xml(alt),
         "\" width=\"", round(96 * width), "\">")
}

# The reviewers' notes (D325), open ones first; nothing without notes.
.pex_report_notes <- function(model) {
  n <- model$review_notes
  if (nrow(n) == 0L) return(NULL)
  n <- n[order(n$status != "open"), , drop = FALSE]
  c("<h2>Review notes</h2>",
    paste0("<p>", sum(n$status == "open"), " of ", nrow(n), " notes are open.</p>"),
    .pex_html_table(data.frame(
      Status = n$status, Part = unname(.pex_change_sections[n$section]), Row = n$row,
      Note = n$note, Reply = n$reply, Author = n$author, check.names = FALSE)))
}

# Numbers as entered, to 7 significant digits; missing numbers are blank.
.pex_report_num <- function(x) {
  out <- vapply(x, function(v) format(v, digits = 7, big.mark = ",", scientific = FALSE),
                character(1))
  out[is.na(x)] <- ""
  unname(out)
}

.pex_report_summary <- function(res) {
  sm <- summary(res)
  c("<h2>Summary</h2>",
    paste0("<p>", .pex_xml(sm$interpretation), "</p>"),
    unlist(lapply(.pex_summary_tables(sm),
                  function(t) .pex_html_table(t$df, t$align, caption = t$caption))),
    if (nrow(sm$results) > 1L) {
      .pex_html_plot(function() pex_plot_frontier(res),
                     "Costs and QALYs of each strategy, with the efficiency frontier")
    })
}

# The base-case results of `sm`, from summary() of a model's results, as the
# report and the methods file show them: each strategy's results, the comparison
# with the comparator (with two or more strategies) and the full incremental
# analysis, each a list of the table (`df`), its `align`ment and `caption`.
.pex_summary_tables <- function(sm) {
  cur <- sm$currency
  s <- sm$results
  p <- sm$pairwise
  i <- sm$incremental
  se <- sm$mc_se
  pick <- function(measure, col) se[[col]][se$measure == measure]
  c(list(list(df = data.frame(Strategy = s$strategy, Cost = .pex_fmt_cost(s$cost),
                              QALYs = .pex_fmt_small(s$qaly), `Life years` = .pex_fmt_small(s$ly),
                              check.names = FALSE),
              align = "lrrr",
              caption = paste0("Results (", if (!isFALSE(sm$discounted)) "discounted, ",
                               "costs in ", cur, ")"))),
    if (!is.null(se)) {
      list(list(df = data.frame(Strategy = se$strategy[se$measure == "cost"],
                                Cost = .pex_fmt(pick("cost", "se"), 1),
                                QALYs = .pex_fmt_small(pick("qaly", "se"), 4),
                                `Life years` = .pex_fmt_small(pick("ly", "se"), 4),
                                `Inc. cost` = .pex_fmt(pick("cost", "se_difference"), 1),
                                `Inc. QALYs` = .pex_fmt_small(pick("qaly", "se_difference"), 4),
                                check.names = FALSE),
                align = "lrrrrr",
                caption = paste0("Monte Carlo standard errors of the means (increments ",
                                 "against ", sm$comparator, ", with the same patients)")))
    },
    if (nrow(p) > 0L) {
      list(list(df = data.frame(Strategy = p$strategy, `Inc. cost` = .pex_fmt_cost(p$inc_cost),
                                `Inc. QALYs` = .pex_fmt_small(p$inc_effect),
                                ICER = .pex_fmt(p$icer, 0), INMB = .pex_fmt(p$inmb, 0),
                                Quadrant = p$quadrant, check.names = FALSE),
                align = "lrrrrl",
                caption = paste0("Compared with ", sm$comparator, " (threshold ",
                                 .pex_money(sm$wtp, cur), " per QALY)")))
    },
    list(list(df = data.frame(Strategy = i$strategy, Status = i$status,
                              `Compared with` = ifelse(is.na(i$compared_to), "-", i$compared_to),
                              ICER = .pex_fmt(i$icer, 0), Note = i$note, check.names = FALSE),
              align = "lllrl", caption = "Full incremental analysis")))
}

# The length of a cycle in its unit, such as "1 year" or "2 weeks".
.pex_cycle_text <- function(settings) {
  unit <- settings$cycle_unit
  n <- signif(settings$cycle_length * .pex_unit_per_year[[unit]], 6)
  paste(format(n), if (n == 1) sub("s$", "", unit) else unit)
}

# The health states as the report and the methods file show them. The curves of
# a partitioned survival model give its shares at the start, so it has none.
.pex_states_table <- function(model) {
  st <- model$states
  out <- data.frame(State = st$name, Description = st$description,
                    `Share at start` = .pex_report_num(st$initial),
                    Dead = ifelse(st$dead, "yes", "no"), check.names = FALSE)
  if (model$type == "psm") out$`Share at start` <- NULL
  tunnel <- .pex_tracked_states(model)
  if (any(tunnel > 1L)) {
    out$`Time in state` <- ifelse(tunnel > 1L, paste("tracked for", tunnel, "cycles"), "")
  }
  out
}

# The uncertainty of each parameter of `p` (the parameters table) in words;
# `samples` is the model's sets of samples (D127) and `dirichlet` its
# Dirichlet groups (D183).
.pex_uncertainty_text <- function(p, samples, dirichlet) {
  k <- match(p$name, samples$parameter)
  n <- tabulate(match(samples$parameter, p$name), nrow(p))
  sets <- paste(formatC(n, format = "d", big.mark = ","), "samples of set", samples$set[k])
  j <- match(p$name, dirichlet$parameter)
  total <- vapply(dirichlet$group[j], \(g) sum(dirichlet$count[dirichlet$group %in% g]), 0)
  groups <- paste0("count ", .pex_report_num(dirichlet$count[j]), " of ",
                   .pex_report_num(total), " in group ", dirichlet$group[j])
  cut <- ifelse(is.na(p$min), ifelse(is.na(p$max), "", paste(", up to", .pex_report_num(p$max))),
                paste0(", from ", .pex_report_num(p$min),
                       ifelse(is.na(p$max), "", paste(" to", .pex_report_num(p$max)))))
  ifelse(p$dist %in% c("normal", "beta", "gamma"), paste("SE", .pex_report_num(p$se)),
         ifelse(p$dist %in% c("truncnormal", "truncgamma"),
                paste0("SE ", .pex_report_num(p$se), cut),
         ifelse(p$dist == "trunclognormal",
                paste0("SE ", .pex_report_num(p$se), " (log scale)", cut),
         ifelse(p$dist == "shiftedgamma",
                paste0("SE ", .pex_report_num(p$se), ", from ", .pex_report_num(p$min)),
         ifelse(p$dist == "shiftedlognormal",
                paste0("SE ", .pex_report_num(p$se), " (log scale), from ",
                       .pex_report_num(p$min)),
         ifelse(p$dist == "lognormal", paste("SE", .pex_report_num(p$se), "(log scale)"),
                ifelse(p$dist %in% c("uniform", "triangular", "pert"),
                       paste(.pex_report_num(p$min), "to", .pex_report_num(p$max)),
                       ifelse(p$dist == "samples" & !is.na(k), sets,
                              ifelse(p$dist == "dirichlet" & !is.na(j), groups,
                                     "")))))))))
}

# Each parameter of each set of samples of a model (D127), in the order of
# the table: its set, its number of samples `n`, their mean and their 2.5%
# and 97.5% quantiles (R's default, type 7). A value that is not a finite
# number, which only an edited file can hold and the checks report as an
# error, is left out of the mean and quantiles (NA when no value is left).
.pex_samples_summary <- function(model) {
  sm <- model$samples
  # Sets and parameters as numbers, as a set can have a million rows: a
  # (set, parameter) pair is one key, in the order of its first row.
  set_names <- unique(sm$set)
  par_names <- unique(sm$parameter)
  key <- (match(sm$set, set_names) - 1) * length(par_names) + match(sm$parameter, par_names)
  first <- which(!duplicated(key))
  stats <- vapply(split(sm$value, match(key, key[first])), function(v) {
    f <- v[is.finite(v)]
    if (length(f) == 0L) return(c(length(v), NA, NA, NA))
    c(length(v), mean(f), stats::quantile(f, c(0.025, 0.975), names = FALSE))
  }, numeric(4))
  data.frame(set = sm$set[first], parameter = sm$parameter[first], n = stats[1L, ],
             mean = stats[2L, ], lower = stats[3L, ], upper = stats[4L, ],
             stringsAsFactors = FALSE, row.names = NULL)
}

# The formulas of one section and strategy, laid out as in the app.
.pex_formula_table <- function(model, section, strategy) {
  g <- .pex_grid_get_matrix(model, section, strategy)
  stats::setNames(g$rows, vapply(g$columns, `[[`, "", "label"))
}

# How each cycle is discounted (D09), for the report's settings or, in the
# past tense, for the methods.
# A cohort model's discount rate for "costs" or "effects" as text: "3.5% per
# year", or with rates that change after some years (D249, D261) "3% per
# year, 2.5% after 30 years, 2.25% after 75 years".
.pex_rate_text <- function(s, what) {
  r <- s[[paste0("discount_", what)]]
  text <- paste0(format(signif(100 * r, 6)), "% per year")
  later <- .pex_later_rates(s, what)
  if (is.null(later)) return(text)
  rates <- vapply(signif(100 * later$rate, 6), format, character(1))
  paste(c(text, paste0(rates, "% after ", .pex_num_label(later$after, 6), " years")),
        collapse = ", ")
}

# The years after which a cohort model's discount rate for "costs" or
# "effects" changes and the rate after each change (D249, D261), a missing
# rate the one before; NULL without changes.
.pex_later_rates <- function(s, what) {
  after <- s$discount_after %||% NA_real_
  if (all(is.na(after))) return(NULL)
  rate <- c(s[[paste0("discount_", what)]],
            rep_len(s[[paste0("discount_", what, "_after")]] %||% NA_real_, length(after)))
  for (k in seq_along(rate)[-1L]) if (is.na(rate[k])) rate[k] <- rate[k - 1L]
  list(after = after, rate = rate[-1L])
}

.pex_discount_text <- function(s, past = FALSE) {
  at <- s$discount_timing
  first <- function(what) {
    if (at == "start") paste0(" (the first ", what, if (past) " was" else " is", " not discounted)")
  }
  if (.pex_discount_by_year(s)) {
    paste0(if (past) "each cycle as the " else "By whole years: each cycle as the ", at,
           " of the year it ", if (past) "started" else "starts", " in", first("year"))
  } else {
    paste0(if (past) "each cycle from its " else "From its ", at, first("cycle"))
  }
}

# Settings, structure, inputs and every formula of the model.
.pex_report_model <- function(model) {
  if (model$type == "des") return(.pex_report_des_model(model))
  if (model$type == "decision_tree") return(.pex_report_tree_model(model))
  s <- model$settings
  pct <- function(r) paste0(format(signif(100 * r, 6)), "% per year")
  psm <- model$type == "psm"
  floor <- .pex_floor_text(model)
  norms <- .pex_norms_text(model)
  settings <- data.frame(
    Setting = c("Model type", "Cycle length", "Time horizon", "Within-cycle correction",
                if (.pex_rates_model(model)) "Transitions",
                if (!is.null(floor)) "Lowest risk of death",
                if (!is.null(norms)) "Utilities by age",
                "Discount rate for costs", "Discount rate for QALYs and life years",
                "Discounting of each cycle", "Willingness to pay per QALY", "Comparator"),
    Value = c(if (psm) "Partitioned survival" else "Markov",
              .pex_cycle_text(s),
              paste0(s$n_cycles, " cycles (", format(signif(.pex_horizon_years(s), 6)),
                     " years)"),
              c(trapezoid = "Trapezoidal (half-cycle)", simpson = "Simpson's 1/3 rule",
                start = "None: people are counted at the start of each cycle",
                end = "None: people are counted at the end of each cycle",
                exact = "Exact time in each state, from the rates")[[s$correction]],
              if (.pex_rates_model(model)) {
                "Yearly rates, made each cycle's probabilities by the matrix exponential"
              },
              floor, norms,
              .pex_rate_text(s, "costs"), .pex_rate_text(s, "effects"),
              .pex_discount_text(s),
              .pex_money(s$wtp, s$currency), .pex_comparator(model)))
  formulas <- function(section, k, caption) {
    df <- .pex_formula_table(model, section, k)
    .pex_html_table(df, caption = caption, code = seq_along(df)[-1L])
  }
  strategies <- model$strategies$name
  states <- .pex_states_table(model)
  c("<h2>Settings</h2>",
    .pex_html_table(settings),
    "<h2>Model structure</h2>",
    .pex_html_table(states, paste(ifelse(names(states) == "Share at start", "r", "l"),
                                  collapse = ""), caption = "Health states"),
    .pex_html_table(data.frame(Strategy = strategies,
                               Description = model$strategies$description),
                    caption = "Strategies"),
    .pex_html_table(.pex_category_table(model), caption = "Cost categories"),
    if (psm) {
      c("<h3>State diagram</h3>",
        paste0("<div class=\"diagram\">", pex_diagram_svg(model), "</div>"))
    } else {
      unlist(lapply(strategies, function(k) {
        c(paste0("<h3>State diagram: ", .pex_xml(k), "</h3>"),
          paste0("<div class=\"diagram\">", pex_diagram_svg(model, strategy = k), "</div>"))
      }))
    },
    .pex_report_inputs(model),
    if (psm) {
      c("<h2>Survival curves</h2>",
        paste0("<p>Each curve gives the share of the cohort in its state or an earlier ",
               "one at each cycle boundary; time is in years from the start. The share ",
               "in a state is its curve minus the curve of the state before it, and ",
               "the dead state has the rest.</p>"),
        unlist(lapply(strategies, function(k) formulas("curves", k, k))))
    } else {
      own <- intersect(strategies, model$initial_shares$strategy)
      c("<h2>Transitions</h2>",
        paste0("<p>Each row gives the probability of moving from a state to each state ",
               "in one cycle. C is one minus the other probabilities of the row; an ",
               "empty cell is 0.</p>"),
        if (length(own) > 0L) {
          paste0("<p>Strategies with starting shares of their own start with them: an empty ",
                 "cell is 0 and C is one minus the other shares.",
                 if (length(own) < length(strategies)) {
                   " The other strategies start with the shares of the health states."
                 }, "</p>")
        },
        unlist(lapply(strategies, function(k) {
          c(formulas("transitions", k, k),
            if (k %in% own) formulas("initial_shares", k, paste0(k, ": starting shares")))
        })))
    },
    "<h2>Costs and utilities</h2>",
    paste0("<p>Utilities are values per year, counted for the length of each cycle; costs ",
           .pex_cost_unit_text(model), ". One-off values are counted for people entering ",
           "a state.",
           if (nrow(model$start_values) > 0L) {
             paste0(" Values at the start are counted once for the people who start in each ",
                    "state, before the first cycle, without discounting.")
           }, "</p>"),
    unlist(lapply(strategies, function(k) {
      ev <- model$entry_values
      c(formulas("state_values", k, k),
        if (any(nzchar(ev$expression[ev$strategy == k]))) {
          formulas("entry_values", k, paste0(k, ": one-off values on entering a state"))
        },
        if (k %in% model$start_values$strategy) {
          formulas("start_values", k, paste0(k, ": values at the start"))
        })
    })))
}

# The table of parameters of the report and the methods, with a column of
# sources when any parameter has one (D234).
.pex_parameter_table <- function(model) {
  p <- model$parameters
  # A value typed in another unit shows it (D262).
  unit <- p$unit %||% rep("", nrow(p))
  value <- paste0(.pex_report_num(p$value), ifelse(nzchar(unit), paste0(" ", unit), ""))
  tb <- data.frame(Name = p$name, Description = p$description,
                   Value = value, Distribution = p$dist,
                   Uncertainty = .pex_uncertainty_text(p, model$samples, model$dirichlet),
                   `DSA low` = .pex_report_num(p$dsa_low),
                   `DSA high` = .pex_report_num(p$dsa_high), check.names = FALSE)
  # Confidential values are not shown (D277).
  hide <- p$confidential %in% TRUE
  if (any(hide)) tb[hide, c("Value", "Uncertainty", "DSA low", "DSA high")] <- "Confidential"
  if (any(nzchar(p$source))) tb$Source <- p$source
  tb
}

# The parameters, correlations, groups of parameters, calculations and lookup
# tables; the budget table, but for a simulation; and, for a cohort model, the
# observed survival and the calibration.
.pex_report_inputs <- function(model) {
  calcs <- model$calculations
  tables <- model$tables
  cohort <- !model$type %in% c("des", "decision_tree")
  tb <- .pex_parameter_table(model)
  c("<h2>Inputs</h2>",
    .pex_html_table(tb, substr("llrllrrl", 1L, ncol(tb)), caption = "Parameters"),
    if (nrow(model$correlations) > 0L) {
      cr <- model$correlations
      tb <- data.frame(Parameter = cr$parameter_1, `Correlated with` = cr$parameter_2,
                       Correlation = .pex_report_num(cr$correlation), check.names = FALSE)
      if (any(cr$kind == "rank")) tb$Kind <- cr$kind
      .pex_html_table(tb, substr("llrl", 1L, ncol(tb)),
                      caption = "Correlations between parameters (probabilistic analysis)")
    },
    if (nrow(model$samples) > 0L) {
      st <- .pex_samples_summary(model)
      .pex_html_table(data.frame(Set = st$set, Parameter = st$parameter,
                                 Samples = .pex_report_num(st$n), Mean = .pex_report_num(st$mean),
                                 `2.5%` = .pex_report_num(st$lower),
                                 `97.5%` = .pex_report_num(st$upper), check.names = FALSE),
                      "llrrrr", caption = "Samples for the PSA")
    },
    if (nrow(model$parameter_groups) > 0L) {
      pg <- model$parameter_groups
      .pex_html_table(data.frame(Group = pg$group, Parameter = pg$parameter),
                      caption = paste("Groups of parameters for the EVPPI (they change no",
                                      "result)"))
    },
    .pex_html_table(data.frame(Name = calcs$name, Description = calcs$description,
                               Formula = calcs$expression),
                    caption = "Calculations", code = 3L),
    if (nrow(tables) == 0L) {
      .pex_html_table(tables, caption = "Lookup tables")
    } else {
      unlist(lapply(unique(tables$name), function(nm) {
        t <- tables[tables$name == nm, , drop = FALSE]
        .pex_html_table(data.frame(`Key (x)` = .pex_report_num(t$x),
                                   `Value (y)` = .pex_report_num(t$y), check.names = FALSE),
                        "rr", caption = paste("Lookup table", nm))
      }))
    },
    if (nrow(model$observed) > 0L && model$type != "decision_tree") {
      ob <- model$observed
      .pex_html_table(data.frame(Strategy = ob$strategy, Curve = ob$curve,
                                 `Time (years)` = .pex_report_num(ob$time),
                                 Survival = .pex_report_num(ob$survival), check.names = FALSE),
                      "llrr", caption = paste("Observed survival, to compare with the model",
                                              "(it changes no result)"))
    },
    if (nrow(model$budget) > 0L) {
      b <- model$budget
      .pex_html_table(data.frame(Year = .pex_report_num(b$year), Strategy = b$strategy,
                                 `People, current mix` = .pex_report_num(b$current),
                                 `People, new mix` = .pex_report_num(b$new),
                                 check.names = FALSE),
                      "rlrr", caption = paste("People starting each strategy each year, for the",
                                              "budget impact (it changes no result)"))
    },
    if (nrow(model$calibration_targets) > 0L && cohort) {
      ct <- model$calibration_targets
      counts <- any(!is.na(ct$n %||% NA))
      tbl <- data.frame(Strategy = ct$strategy, State = ct$state,
                        `Time (years)` = .pex_report_num(ct$time),
                        `Share (0 to 1)` = .pex_report_num(ct$share),
                        Weight = .pex_report_num(ct$weight), check.names = FALSE)
      if (counts) tbl[["People observed"]] <- .pex_report_num(ct$n)
      .pex_html_table(tbl, if (counts) "llrrrr" else "llrrr",
                      caption = "Calibration targets (they change no result)")
    },
    if (nrow(model$calibration_parameters) > 0L && cohort) {
      cp <- model$calibration_parameters
      .pex_html_table(data.frame(Parameter = cp$parameter,
                                 `Lower bound` = .pex_report_num(cp$lower),
                                 `Upper bound` = .pex_report_num(cp$upper),
                                 `Starting values` = cp$start, check.names = FALSE),
                      "lrrl", caption = "Parameters to calibrate (they change no result)")
    })
}

# The settings and sections of a simulation as the report and the methods file
# show them (the model has no errors).
.pex_des_settings_table <- function(model) {
  s <- model$settings
  pct <- function(r) paste0(format(signif(100 * r, 6)), "% per year, continuously")
  data.frame(
    Setting = c("Model type", "Patients", "Simulation seed", "Values over time",
                "Discount rate for costs", "Discount rate for QALYs and life years",
                "Willingness to pay per QALY", "Comparator"),
    Value = c(paste("Patient-level simulation (discrete event simulation), run by PExEasy's",
                    "simulation engine (adapted from WARDEN)"),
              paste(format(s$patients, big.mark = ","),
                    "in each strategy (the same patients in every strategy)"),
              format(s$simulation_seed),
              c(forward = paste("Accumulated forward: a value counts from an event to the",
                                "patient's next event"),
                backward = paste("Accumulated backward: a value counts back to the previous",
                                 "event at which a reaction set it"))[[s$accumulate]],
              pct(s$discount_costs), pct(s$discount_effects), .pex_money(s$wtp, s$currency),
              .pex_comparator(model))) |>
    rbind(if (length(s$arrival) == 1L && !is.na(s$arrival)) {
      data.frame(Setting = "Arrival of the patients",
                 Value = paste0("Each patient arrives ", s$arrival, " years after the start ",
                                "(an open population); results are discounted from the start ",
                                "and given by its years, survival by the time since arrival"))
    }) |>
    rbind(if (nrow(model$resources) > 0L || s$constrained) {
      data.frame(Setting = "Resources", Value = if (nrow(model$resources) == 0L) {
        "None; the events of all the patients of a strategy are processed in time order (constrained)"
      } else if (s$constrained) {
        "Shared by the patients of each strategy (constrained)"
      } else {
        "Not shared: the patients are simulated one after another (not constrained)"
      })
    }) |>
    rbind(if (isTRUE(!is.na(s$state_item))) {
      data.frame(Setting = "Health states",
                 Value = paste0("The values of the item ", s$state_item,
                                " (results by health state)"))
    })
}

.pex_des_tables <- function(model) {
  it <- model$items
  rx <- model$reactions
  oc <- model$outcomes
  level <- c(run = "Each run", patient = "Each patient",
             patient_strategy = "Each patient, in each strategy")
  action <- c(set = "Set", schedule = "Schedule", change_time = "Change the time of",
              remove = "Remove", end = "End the patient's simulation",
              set_random_n = "Set the last number drawn from",
              release = "Release a unit of")
  kind <- c(cost = "Cost", qaly = "Utility (QALYs)", other = "Other")
  accrual <- c(ongoing = "Per year, over time", instant = "Once, at an event",
               cycle = "Once per cycle")
  list(
    events = data.frame(Event = model$events$name, Description = model$events$description),
    items = data.frame(Item = it$name, Description = it$description,
                       Level = unname(level[it$level]), Formula = it$expression,
                       `Kept for each patient` = ifelse(it$output, "yes", "no"),
                       check.names = FALSE),
    reactions = data.frame(Event = ifelse(nzchar(rx$event), rx$event, "At the start"),
                           Strategy = ifelse(nzchar(rx$strategy), rx$strategy, "All"),
                           Action = unname(action[rx$action]), Target = rx$target,
                           Formula = rx$expression, Condition = rx$condition),
    outcomes = data.frame(Item = oc$variable, Kind = unname(kind[oc$kind]),
                          Counted = unname(accrual[oc$accrual]), Description = oc$description),
    resources = data.frame(Resource = model$resources$name,
                           Kind = unname(c(units = "Units", shared = "Shared value")[
                             model$resources$kind]),
                           Formula = model$resources$expression,
                           `Units over time` = model$resources$schedule %||%
                             character(nrow(model$resources)),
                           Description = model$resources$description, check.names = FALSE))
}

# The paragraph on resources, shared by the report and the methods file.
.pex_des_resources_note <- function(model) {
  paste(
    "Each strategy had its own copy of these resources, made at the start of each run from",
    "the formula: the number of units of a resource, or the starting value of a shared value.",
    if (isTRUE(model$settings$constrained)) {
      paste("The patients of a strategy shared them: the events of all the patients of a",
            "strategy were processed in time order (the constrained simulation engine), a",
            "patient who asked for a unit when none was free joined the resource's queue, first",
            "come, first served, and a release gave the unit to the next patient in the queue, who",
            "then had the event the release names.")
    } else {
      paste("The model was not constrained: the patients were simulated one after another, so",
            "each patient found free every unit the patients before had given back, and a",
            "shared value kept its starting value.")
    })
}

# How to read the event diagram, in the app and the report.
.pex_event_diagram_note <- paste(
  "In the event diagram, arrows go from the start of each patient's simulation, or from",
  "an event, to the events its reactions schedule, change the time of or remove, and to",
  "End when a reaction ends the patient's simulation. A dashed arrow stands for reactions",
  "that each have a condition. An arrow labelled next in the queue goes to the event a",
  "release of a resource gives the next patient waiting for it.")

# The paragraph on reactions, shared by the report and the methods file.
.pex_des_reactions_note <- paste(
  "At the start of each patient's simulation in each strategy, and at each event, the rows",
  "were applied in order; a row with a condition applied only when it was TRUE, and a row",
  "for one strategy only in that strategy. In formulas, time is the time of the event in",
  "years since the start, previous_time that of the patient's previous event, and",
  "get_event(\"name\") the time an event is scheduled for. An event not scheduled at the",
  "start has no time until a reaction schedules it.")

.pex_report_des_model <- function(model) {
  tb <- .pex_des_tables(model)
  c("<h2>Settings</h2>",
    .pex_html_table(.pex_des_settings_table(model)),
    "<h2>Model structure</h2>",
    paste0("<p>Each patient's simulation moves from one event to the next. When two events ",
           "are due at the same time, the one listed first happens first.</p>"),
    .pex_html_table(tb$events, caption = "Events", code = 1L),
    .pex_html_table(data.frame(Strategy = model$strategies$name,
                               Description = model$strategies$description),
                    caption = "Strategies"),
    .pex_report_inputs(model),
    "<h2>Items</h2>",
    paste0("<p>What is known about a patient, computed in this order: once per run, once ",
           "per patient (the same in every strategy) or once per patient in each strategy.",
           "</p>"),
    .pex_html_table(tb$items, caption = "Items", code = c(1L, 4L)),
    .pex_report_patient_data(model),
    if (nrow(model$resources) > 0L) {
      c("<h2>Resources</h2>", paste0("<p>", .pex_xml(.pex_des_resources_note(model)), "</p>"),
        .pex_html_table(tb$resources, caption = "Resources", code = c(1L, 3L)))
    },
    "<h2>Reactions</h2>",
    paste0("<p>", .pex_xml(.pex_des_reactions_note), "</p>"),
    .pex_html_table(tb$reactions, caption = "Reactions", code = 4:6),
    paste0("<p>", .pex_xml(.pex_event_diagram_note), "</p>"),
    # One diagram serves every strategy unless a reaction is for one of them.
    if (any(nzchar(model$reactions$strategy))) {
      unlist(lapply(model$strategies$name, function(k) {
        c(paste0("<h3>Event diagram: ", .pex_xml(k), "</h3>"),
          paste0("<div class=\"diagram\">", pex_diagram_svg(model, strategy = k), "</div>"))
      }))
    } else {
      c("<h3>Event diagram</h3>",
        paste0("<div class=\"diagram\">", pex_diagram_svg(model), "</div>"))
    },
    "<h2>Outcomes</h2>",
    paste0("<p>Values counted over time are per year and are discounted continuously; ",
           "values counted at an event are discounted from the time of the event.</p>"),
    .pex_html_table(tb$outcomes, caption = "Outcomes", code = 1L))
}

# The patient data, summarised for each variable rather than row by row.
.pex_report_patient_data <- function(model) {
  pd <- model$patient_data
  if (nrow(pd) == 0L) return(NULL)
  vars <- unique(pd$variable)
  values <- lapply(vars, \(v) pd$value[pd$variable == v])
  stat <- function(f) vapply(values, f, numeric(1))
  s <- model$settings
  drawn <- if (s$patient_rows != "in_order") {
    paste0("<p>The simulated patients are drawn from the ",
           format(length(unique(pd$patient)), big.mark = ","), " patients of the patient data ",
           if (s$patient_rows == "with_replacement") "with" else "without", " replacement, ",
           if (is.na(s$patient_weight)) "with equal weights" else
             paste0("weighted by ", .pex_xml(s$patient_weight)),
           ", at the start of each run with the simulation engine's replicate_profiles(): ",
           "one-way analyses and scenarios draw the base case's patients, and each PSA sample ",
           "and repeated run draws its own.</p>")
  }
  c(paste0("<p>Formulas read each simulated patient's values with ",
           "patient_value(\"variable\").</p>"),
    drawn,
    .pex_html_table(data.frame(Variable = vars, Patients = lengths(values),
                               Mean = .pex_fmt(stat(mean), 2),
                               Smallest = .pex_fmt(stat(min), 2),
                               Largest = .pex_fmt(stat(max), 2)),
                    align = "lrrrr", caption = "Patient data"))
}

.pex_report_des_results <- function(res) {
  s <- res$summary
  oc <- res$outcomes
  ev <- res$events
  n <- format(res$model$settings$patients, big.mark = ",")
  # Each outcome that is not a cost is a set of its own (D120).
  digits <- ifelse(oc$kind == "cost", 0, 3)
  set <- ifelse(oc$kind == "cost", NA, oc$variable)
  fmt <- \(x) .pex_fmt_rows(x, digits, set)
  c("<h2>Results</h2>",
    paste0("<p>Means per patient over the ", n, " simulated patients of each strategy.</p>"),
    .pex_html_table(data.frame(Strategy = s$strategy, Cost = .pex_fmt_cost(s$cost_undisc),
                               QALYs = .pex_fmt_small(s$qaly_undisc),
                               `Life years` = .pex_fmt_small(s$ly_undisc), check.names = FALSE),
                    "lrrr", caption = "Results without discounting"),
    .pex_html_table(data.frame(Strategy = oc$strategy, Item = oc$variable,
                               Kind = c(cost = "Cost", qaly = "QALYs", other = "Other")[oc$kind],
                               Value = fmt(oc$value),
                               `Value without discounting` = fmt(oc$value_undisc),
                               check.names = FALSE),
                    "lllrr", caption = "Outcomes", code = 2L),
    .pex_report_perspectives(res),
    .pex_html_table(data.frame(Strategy = ev$strategy, Event = ev$event,
                               `Per patient` = .pex_fmt(ev$per_patient, 3), check.names = FALSE),
                    "llr", caption = "Events per patient", code = 2L),
    if (!is.null(res$resources)) {
      c(.pex_html_table(.pex_res_table(res$resources), paste0("ll", strrep("r", 9L)),
                        caption = "Shared resources", code = 2L),
        paste0("<p>", .pex_res_note, "</p>"))
    },
    if (!is.null(res$by_state)) .pex_report_by_state(res),
    if (!is.null(res$state_trace)) {
      c("<h3>Patients in each health state</h3>",
        .pex_html_plot(function() pex_plot_trace(res),
                       "Share of the patients in each health state over time",
                       height = if (nrow(s) <= 3L) 4.5 else 7.5))
    },
    .pex_report_survival(res),
    if (nrow(s) > 1L) .pex_report_horizon(res),
    .pex_report_severity(res),
    .pex_report_budget(res))
}

# Decision trees (D119) --------------------------------------------------------------

.pex_report_tree_model <- function(model) {
  s <- model$settings
  nodes <- model$nodes
  strategies <- model$strategies$name
  settings <- data.frame(Setting = c("Model type", "Willingness to pay per QALY", "Comparator"),
                         Value = c("Decision tree", .pex_money(s$wtp, s$currency),
                                   .pex_comparator(model)))
  c("<h2>Settings</h2>",
    .pex_html_table(settings),
    "<h2>Tree</h2>",
    paste0("<p>", .pex_xml(.pex_tree_note(model)), "</p>"),
    .pex_html_table(data.frame(Node = nodes$name, Parent = nodes$parent,
                               Description = nodes$description), caption = "Nodes"),
    .pex_html_table(data.frame(Strategy = strategies,
                               Description = model$strategies$description),
                    caption = "Strategies"),
    .pex_html_table(data.frame(`Cost category` = model$cost_categories$name,
                               Description = model$cost_categories$description,
                               check.names = FALSE),
                    caption = "Cost categories"),
    unlist(lapply(strategies, function(k) {
      c(paste0("<h3>Tree diagram: ", .pex_xml(k), "</h3>"),
        paste0("<div class=\"diagram\">", pex_diagram_svg(model, strategy = k), "</div>"))
    })),
    .pex_report_inputs(model),
    "<h2>Probabilities and values</h2>",
    paste0("<p>", .pex_xml(.pex_tree_values_note), "</p>"),
    unlist(lapply(strategies, function(k) {
      df <- .pex_formula_table(model, "node_values", k)
      .pex_html_table(df, caption = paste0(k, ": probabilities and values"),
                      code = seq_along(df)[-1L])
    })))
}

# How people go through a tree, in the report.
.pex_tree_note <- function(model) {
  nodes <- model$nodes
  paste0("Everyone in a strategy starts at the root, ", nodes$name[!nzchar(nodes$parent)][1L],
         ". At each chance node (a node with branches), each person takes one of its ",
         "branches, with the probabilities of the strategy, until an end node (a node ",
         "without branches). The costs, QALYs and life years of a node count for everyone ",
         "who reaches it. A decision tree has no time, so nothing is discounted.")
}

# How to read the tables of a tree's formulas, in the report.
.pex_tree_values_note <- paste(
  "The probability of a node is that of the branch into it from its parent; C or # is one",
  "minus the other branches of the parent, and an empty probability is 0. Costs, QALYs and",
  "life years are per person who reaches the node; an empty value is 0.")

# How to read a tree's paths, in the report and the app.
.pex_paths_note <- paste(
  "Each path from the root to an end node, with the probability of taking it and the costs,",
  "QALYs and life years of the people who take it (the sums of the values of its nodes). A",
  "strategy's results are the sums over its paths of the probability times the values.")

# A strategy's paths as the report and the app show them; a strategy that is
# not one of the results' gives the first strategy's.
.pex_paths_table <- function(res, strategy) {
  p <- res$paths
  if (!isTRUE(strategy %in% p$strategy)) strategy <- p$strategy[1L]
  q <- p[p$strategy == strategy, , drop = FALSE]
  data.frame(Path = q$path, Probability = .pex_fmt(q$probability, 4), Cost = .pex_fmt(q$cost, 2),
             QALYs = .pex_fmt_small(q$qaly, 4), `Life years` = .pex_fmt_small(q$ly, 4),
             check.names = FALSE)
}

.pex_report_tree_results <- function(res) {
  cc <- res$costs_by_category
  c("<h2>Results</h2>",
    .pex_html_table(data.frame(Strategy = cc$strategy, `Cost category` = cc$category,
                               Cost = .pex_fmt_cost(cc$cost), check.names = FALSE),
                    "llr", caption = "Costs by category"),
    .pex_report_outcomes(res),
    "<h3>Paths</h3>",
    paste0("<p>", .pex_paths_note, "</p>"),
    unlist(lapply(intersect(res$model$strategies$name, res$paths$strategy), function(k) {
      .pex_html_table(.pex_paths_table(res, k), "lrrrr", caption = paste("Paths of", k))
    })),
    # Each node's expected values (D270).
    {
      rb <- tryCatch(pex_tree_rollback(res$model), error = function(e) NULL)
      if (!is.null(rb)) {
        c("<h3>Expected values at each node</h3>",
          unlist(lapply(unique(rb$strategy), function(k) {
            r <- rb[rb$strategy == k, , drop = FALSE]
            .pex_html_table(data.frame(Node = r$node, Probability = .pex_fmt(r$probability, 4),
                                       Reach = .pex_fmt(r$reach, 4), Cost = .pex_fmt(r$cost, 2),
                                       QALYs = .pex_fmt_small(r$qaly, 4), check.names = FALSE),
                            "lrrrr", caption = paste("Rolled back:", k))
          })))
      }
    },
    .pex_report_severity(res),
    .pex_report_budget(res))
}
