# PExEasy methods file: the methods of a model in fixed sentences and equations --

#' Write the methods of a PExEasy model
#'
#' Writes the methods of a model, and of the analyses run on it, in the words
#' and equations of a methods section: the type of model and its structure,
#' the time horizon, the within-cycle correction and the discounting, how the
#' costs, QALYs and life years of each cycle were counted, the inputs and every
#' formula, how each sensitivity analysis and the subgroup analysis were run,
#' the base-case results and the references of the methods used.
#'
#' Every sentence and equation follows from the model and the analyses by fixed
#' rules, so the same model and analyses always give the same text, but for the
#' date: nothing is written freely. What a model does not record is for the
#' authors to add: the decision problem, the perspective, the population and
#' setting, the price year of the costs and the reasons for the choices made
#' (the CHEERS 2022 checklist lists what to report). The results of the
#' sensitivity analyses are in the report of the model ([pex_report()]), which
#' takes the same analyses.
#'
#' Markdown has the equations in LaTeX between dollar signs, for Quarto, R
#' Markdown, GitHub or pandoc (which turns the file into a Word document, with
#' Word equations, or into LaTeX). The web page has them in HTML: it opens in a
#' browser and pastes into a word processor.
#'
#' @param model A `pex_model` without errors.
#' @param file Path of the file to write, or `NULL` to only return the text.
#' @param dsa,scenarios,psa Optional results of [pex_run_dsa()],
#'   [pex_run_scenarios()] and [pex_run_psa()] for this model, whose methods are
#'   described. Results that were run on another version of the model are
#'   refused, as by [pex_report()].
#' @param wtp Thresholds of the acceptability and expected loss curves and the
#'   EVPI of the PSA, as for [pex_report()]: by default 101 values from 0 to
#'   five times the model's threshold.
#' @param threshold,twoway Optional results of [pex_threshold()] and
#'   [pex_twoway()] for this model, each one result or a list of them.
#' @param oneway Optional results of [pex_oneway()] for this model, one
#'   result or a list of them.
#' @param population Number of people the decision affects, for the value of
#'   information of the PSA (see [pex_population()]); the default 1 gives
#'   values per person.
#' @param format `"markdown"`, `"html"` or `"docx"` (a Word document, whose
#'   equations are text rather than Word equations). By default `"html"` when
#'   `file` ends in `.html` or `.htm`, `"docx"` when it ends in `.docx`, and
#'   `"markdown"` otherwise.
#' @param replicate Optional result of [pex_replicate()] for this simulation,
#'   whose repeated runs are described in a section on Monte Carlo error
#'   (refused, as for `dsa`, when run on another version of the model).
#' @param subgroups Optional result of [pex_run_subgroups()] for this model
#'   (refused, as for `dsa`, when run on another version of the model): how
#'   the subgroups and the population were computed, in a section of its own,
#'   as a subgroup analysis describes heterogeneity rather than uncertainty.
#' @param calibration Optional result of [pex_calibrate()] for this model,
#'   whose base case may or may not use the calibrated values (refused, as by
#'   [pex_report()], when the model differs otherwise): the targets, the
#'   measure of fit, the search and its result, and whether the base case uses
#'   the calibrated values, in a section before the sensitivity analyses.
#' @param evsi Optional result of [pex_evsi()] estimated from `psa`, or a
#'   list of them (refused, as by [pex_report()], when estimated from another
#'   PSA): how the value of each study was estimated, with a table of the
#'   studies, in the section on the PSA.
#' @param enbs Optional result of [pex_enbs()], or a list of them (refused,
#'   as by [pex_report()], when its EVSI was estimated from another PSA or
#'   when it is for another population or per person): how the net benefit of
#'   each study was worked out, with a table of the studies' costs, after the
#'   EVSI; the study of each is described with those of `evsi`.
#' @param evppi_se `TRUE` when the EVPPIs of the PSA were estimated with their
#'   standard errors, as by [pex_report()] with `evppi_se = TRUE`: how they
#'   were estimated is described with those of the studies in `evsi` and
#'   `enbs` that have them.
#' @param verify Optional result of [pex_verify()] for this model: the
#'   black-box checks made and what they found.
#' @param psa_scenarios,psa_subgroups Optional results of
#'   [pex_run_psa_scenarios()] and [pex_run_psa_subgroups()] for this model:
#'   how the PSA of every scenario, or of every subgroup and their
#'   population, was run.
#' @param dcea Optional result of [pex_dcea()] for this model: how the health
#'   gained and lost was shared among the groups, and the measures of
#'   inequality.
#' @param price_curve,headroom,implementation Optional results of
#'   [pex_price_curve()], [pex_headroom()] and [pex_implementation()] for
#'   this model: how the prices, the headroom and the value of implementation
#'   were worked out.
#' @param evppi_curve Optional result of [pex_evppi_curve()] estimated from
#'   `psa` (D246): the thresholds at which the EVPPI was estimated again.
#'
#' @return The text, invisibly when it is written to a file; for a Word
#'   document, its bytes (a raw vector), invisibly.
#' @references Husereau D, Drummond M, Augustovski F, et al. Consolidated
#'   Health Economic Evaluation Reporting Standards 2022 (CHEERS 2022)
#'   statement: updated reporting guidance for health economic evaluations.
#'   Value Health. 2022;25(1):3-9. \doi{10.1016/j.jval.2021.11.1351}
#' @seealso [pex_report()] for the results of the analyses, and
#'   [pex_to_r_script()] to share the model itself.
#' @export
#'
#' @examples
#' m <- pex_example("hiv")
#' md <- pex_methods(m)
#' writeLines(strsplit(md, "\n")[[1]][1:20])
#' path <- tempfile(fileext = ".html")
#' pex_methods(m, path, dsa = pex_run_dsa(m))
#' # utils::browseURL(path)
pex_methods <- function(model, file = NULL, dsa = NULL, scenarios = NULL, psa = NULL,
                        wtp = NULL, threshold = NULL, twoway = NULL, population = 1,
                        format = NULL, replicate = NULL, subgroups = NULL,
                        calibration = NULL, evsi = NULL, enbs = NULL, evppi_se = FALSE,
                        oneway = NULL, verify = NULL, psa_scenarios = NULL,
                        psa_subgroups = NULL, dcea = NULL, price_curve = NULL,
                        headroom = NULL, implementation = NULL, evppi_curve = NULL) {
  model <- .pex_read_model(model, "pex_methods")
  .pex_check_population(population, "pex_methods")
  if (!isTRUE(evppi_se) && !isFALSE(evppi_se)) {
    stop("pex_methods(): 'evppi_se' must be TRUE or FALSE.", call. = FALSE)
  }
  format <- .pex_doc_format(format, file, c("markdown", "html", "docx"), "markdown",
                            "pex_methods")
  analyses <- .pex_check_analyses(model, "pex_methods", dsa, scenarios, psa, threshold, twoway,
                                  replicate, subgroups, evsi, enbs, population, oneway = oneway,
                                  evppi_curve = evppi_curve)
  .pex_check_calibration_result(calibration, model, "pex_methods")
  if (!is.null(verify)) .pex_report_verify(verify, model, "pex_methods")
  .pex_check_psa_runs(psa_scenarios, psa_subgroups, model, "pex_methods")
  .pex_check_dcea_result(dcea, model, "pex_methods")
  .pex_check_price_results(price_curve, headroom, implementation, model, "pex_methods")
  res <- pex_run(model)
  wtp <- .pex_wtp_grid(model, wtp, "pex_methods")
  blocks <- c(.pex_methods_head(model),
              .pex_methods_key_points(model, analyses),
              .pex_methods_structure(model),
              .pex_methods_calculations(model),
              .pex_methods_inputs(model),
              .pex_methods_formulas(model),
              .pex_methods_calibration(calibration, model),
              .pex_methods_analyses(model, analyses, wtp, population, evppi_se),
              .pex_methods_replicate(analyses$replicate),
              .pex_methods_subgroups(analyses$subgroups),
              .pex_methods_psa_runs(psa_scenarios, psa_subgroups),
              .pex_methods_dcea(dcea),
              .pex_methods_prices(price_curve, headroom, implementation),
              .pex_methods_verify(verify),
              .pex_methods_budget(model, analyses$psa, analyses$scenarios),
              .pex_methods_severity(res),
              .pex_methods_results(res),
              .pex_methods_cheers(model, analyses),
              .pex_methods_references(model, analyses, population, calibration, dcea,
                                      prices = list(headroom = headroom,
                                                    implementation = implementation)))
  # Sections leave out what does not apply as NULL.
  blocks <- Filter(Negate(is.null), blocks)
  if (format == "docx") {
    out <- .pex_docx(.pex_doc_html_body(blocks), paste0("Methods: ", model$name))
    if (!is.null(file)) writeBin(out, file)
    return(invisible(out))
  }
  text <- if (format == "html") {
    .pex_doc_html(blocks, paste0("Methods: ", model$name))
  } else {
    .pex_doc_md(blocks)
  }
  if (is.null(file)) return(text)
  writeLines(enc2utf8(text), file, useBytes = TRUE)
  invisible(text)
}

#' The CHEERS 2022 checklist filled in from a model
#'
#' Lists the 28 items of the CHEERS 2022 reporting checklist for health
#' economic evaluations (Husereau et al., 2022), each with what the model
#' gives for it: the comparators, time horizon, discount rates, outcomes,
#' structure, inputs and sensitivity analyses come from the model, and
#' [pex_report()] and [pex_methods()] report them. What a model does not
#' record, such as the perspective, the population, the price year of the
#' costs, the reasons for the choices made or the funding, is left for the
#' authors. [pex_methods()] ends with this checklist.
#'
#' @param model A `pex_model`.
#'
#' @return A data frame of class `pex_cheers`, one row per item: `item` (its
#'   number), `section`, `topic`, `source` and `note`. `source` is `"model"`
#'   where the model gives the item, `"partly"` where it gives part of it,
#'   `"results"` where the results of the analyses do, and `"authors"` where
#'   the authors give it; `note` says what the model gives and what to add.
#' @references Husereau D, Drummond M, Augustovski F, et al. Consolidated
#'   Health Economic Evaluation Reporting Standards 2022 (CHEERS 2022)
#'   statement: updated reporting guidance for health economic evaluations.
#'   Value Health. 2022;25(1):3-9. \doi{10.1016/j.jval.2021.11.1351}
#' @seealso [pex_methods()], [pex_report()]
#' @export
#'
#' @examples
#' pex_cheers(pex_example("thr"))
pex_cheers <- function(model) {
  model <- .pex_read_model(model, "pex_cheers")
  structure(.pex_cheers_rows(model), class = c("pex_cheers", "data.frame"))
}

#' @export
print.pex_cheers <- function(x, ...) {
  cat("CHEERS 2022 checklist (Husereau et al., 2022): what the model gives\n")
  for (k in seq_len(nrow(x))) {
    cat(strwrap(paste0(x$item[k], ". ", x$topic[k], " [", x$source[k], "]: ", x$note[k]),
                width = 0.95 * getOption("width"), exdent = 4), sep = "\n")
  }
  invisible(x)
}

# The rows of pex_cheers(): what the model gives for each item of CHEERS 2022.
# `analyses` (those of pex_methods()) name the sensitivity analyses run.
.pex_cheers_rows <- function(model, analyses = list()) {
  s <- model$settings
  type <- model$type
  tree <- type == "decision_tree"
  des <- type == "des"
  strategies <- model$strategies$name
  p <- model$parameters
  n_sourced <- sum(nzchar(trimws(p$source)))
  sc <- model$scenarios
  costs <- if (des) model$outcomes$variable[model$outcomes$kind == "cost"] else
    model$cost_categories$name
  rate <- .pex_methods_rate
  states <- paste0(nrow(model$states), " health states (", .pex_and(model$states$name), ")")
  structure <- switch(type,
                      markov = paste("A Markov cohort model with", states),
                      psm = paste("A partitioned survival model with", states),
                      decision_tree = paste0("A decision tree with ", nrow(model$nodes),
                                             " nodes"),
                      des = paste0("A patient-level discrete event simulation of ",
                                   format(s$patients, big.mark = ","), " patients"))
  horizon <- if (tree) {
    "None: a decision tree has no time."
  } else if (des) {
    "Each patient is followed until the model's events end; give why this is long enough."
  } else {
    paste0(.pex_methods_cycles(s), "; give why this is long enough.")
  }
  discount <- if (tree) {
    "None: nothing in a decision tree is discounted."
  } else {
    paste0(if (s$discount_costs == s$discount_effects) {
      paste("Costs and effects at", rate(s$discount_costs))
    } else {
      paste0("Costs at ", rate(s$discount_costs), ", effects at ", rate(s$discount_effects))
    }, " a year", .pex_after_text(s), ", ", .pex_discount_text(s, past = TRUE),
    "; give the reason for these rates.")
  }
  cap <- function(x) paste0(toupper(substr(x, 1L, 1L)), substring(x, 2L))
  analytics <- c(
    if (type %in% c("markov", "psm")) {
      c(trapezoid = "half-cycle correction by the trapezoidal rule",
        simpson = "within-cycle correction by Simpson's 1/3 rule",
        start = "people counted at the start of each cycle",
        end = "people counted at the end of each cycle",
        exact = "the exact time in each state, integrated from the rates")[[s$correction]]
    },
    if (.pex_rates_model(model)) "transitions as yearly rates (the matrix exponential)",
    if (!is.null(.pex_floor_text(model))) "risk of death at least the general population's",
    if (!is.null(.pex_norms_text(model))) "utilities that fall with age",
    if (type == "psm") "survival curves extrapolated by their formulas",
    if (nrow(model$calibration_targets) > 0L) {
      paste("calibrated to", nrow(model$calibration_targets), "targets")
    },
    if (nrow(model$observed) > 0L) "results compared with observed values",
    "give how the data were analysed and how the model was validated")
  random <- sum(p$dist != "fixed")
  ranged <- sum(is.finite(p$dsa_low) | is.finite(p$dsa_high))
  uncertainty <- c(
    paste0(random, " of ", nrow(p), " parameters have distributions for the probabilistic ",
           "analysis", if (nrow(model$correlations) > 0L) {
             paste0(", with ", nrow(model$correlations), " correlations")
           }),
    paste(ranged, "have ranges for the one-way analysis"),
    if (nrow(sc) > 0L) paste0("scenarios: ", .pex_and(unique(sc$scenario))))
  inputs <- unique(sc$input)
  wanted <- c("discount rates", if (!des) "time horizon")
  varied <- c(if (any(.pex_discount_names %in% c(inputs, if (!des && !tree) p$name))) {
                "discount rates"
              },
              if (!des && "time_horizon" %in% inputs) "time horizon")
  ran <- c(dsa = "one-way", threshold = "threshold", oneway = "optimal-strategy",
           twoway = "two-way", scenarios = "scenario", psa = "probabilistic")
  ran <- ran[lengths(analyses[names(ran)]) > 0L]
  items <- list(
    list("Title", "Title", "authors",
         paste0("Name the study an economic evaluation of ", .pex_and(strategies), ".")),
    list("Abstract", "Abstract", "authors", "Summarise the context, methods and results."),
    list("Introduction", "Background and objectives", "authors",
         if (nzchar(model$description)) {
           paste0("The model's description: ", model$description)
         } else {
           "Give the decision problem and the study question."
         }),
    list("Methods", "Health economic analysis plan", "authors",
         "Say whether a plan was written, and where it is."),
    list("Methods", "Study population", "authors",
         "Give the population's characteristics, such as age and sex."),
    list("Methods", "Setting and location", "authors",
         paste0("Give the setting and country (the currency is ", s$currency, ").")),
    list("Methods", "Comparators", "partly",
         paste0(.pex_and(strategies), ", against ", .pex_comparator(model),
                "; give why they were chosen.")),
    list("Methods", "Perspective", "authors",
         paste0("Give the perspective and why",
                if (length(costs)) paste0(" (the costs counted: ", .pex_and(costs), ")"), ".")),
    list("Methods", "Time horizon", if (tree) "model" else "partly", horizon),
    list("Methods", "Discount rate", if (tree) "model" else "partly", discount),
    list("Methods", "Selection of outcomes", "model",
         if (des) {
           paste0("The outcomes ", .pex_and(model$outcomes$variable), ".")
         } else {
           "Costs, QALYs and life years."
         }),
    list("Methods", "Measurement of outcomes", "partly",
         "The effects and utilities are the model's inputs; give their sources."),
    list("Methods", "Valuation of outcomes", "authors",
         "Give how the utilities were valued, such as EQ-5D with a country's value set."),
    list("Methods", "Measurement and valuation of resources and costs", "partly",
         paste0(if (length(costs)) {
           paste0(if (des) "Cost outcomes: " else "Cost categories: ", .pex_and(costs), "; ")
         } else {
           ""
         }, "give the resource use and the sources of the unit costs.")),
    list("Methods", "Currency, price date, and conversion", "partly",
         paste0("Currency: ", s$currency, "; give the price year and any conversion.")),
    list("Methods", "Rationale and description of model", "partly",
         paste0(structure, ", built in PExEasy ", .pex_version(), "; its model file holds ",
                "the whole model and can be shared. Give why this structure was used.")),
    list("Methods", "Analytics and assumptions", "partly",
         paste0(cap(paste(analytics, collapse = "; ")), ".")),
    list("Methods", "Characterising heterogeneity",
         if (nrow(model$subgroups) > 0L) "model" else "authors",
         if (nrow(model$subgroups) > 0L) {
           paste0("Subgroups: ", .pex_and(model$subgroups$subgroup), ".")
         } else {
           "The model has no subgroups."
         }),
    list("Methods", "Characterising distributional effects", "authors",
         "Give how effects are distributed across people, if studied."),
    list("Methods", "Characterising uncertainty", "model",
         paste0(cap(paste(uncertainty, collapse = "; ")), ".")),
    list("Methods", "Approach to engagement with patients and others affected by the study",
         "authors", "Give how patients, the public or others took part, if they did."),
    list("Results", "Study parameters", "model",
         paste0(nrow(p), " parameters with their values, ranges, distributions",
                if (n_sourced == nrow(p) && n_sourced > 0L) " and sources",
                ", in the inputs of the report and the methods",
                if (n_sourced > 0L && n_sourced < nrow(p)) {
                  paste0("; ", n_sourced, " of them ", if (n_sourced == 1L) "has" else "have",
                         " a source, and the others need one")
                } else if (n_sourced == 0L && nrow(p) > 0L) {
                  "; give each parameter's source in its Source column"
                }, ".")),
    list("Results", "Summary of main results", "results",
         paste("The report gives each strategy's mean costs, QALYs and life years,",
               "with the incremental results.")),
    list("Results", "Effect of uncertainty", "results",
         paste0(if (length(ran)) {
           paste0("The ", .pex_and(ran), " analyses were run. ")
         } else {
           "The report gives the sensitivity analyses run. "
         },
         if (tree) {
           "A decision tree has no time horizon or discounting to vary."
         } else if (setequal(varied, wanted)) {
           paste0("The scenarios vary the ", .pex_and(wanted), ".")
         } else {
           paste0(if (length(varied)) paste0("The scenarios vary the ", varied, "; add ") else
             "Add ", "scenarios of the ", .pex_and(setdiff(wanted, varied)), ".")
         })),
    list("Results", "Effect of engagement with patients and others affected by the study",
         "authors", "Give what their taking part changed, if they did."),
    list("Discussion",
         "Study findings, limitations, generalisability, and current knowledge", "authors",
         "Give the findings, limitations and their meaning for patients and policy."),
    list("Other relevant information", "Source of funding", "authors",
         "Give the funding and the funder's role."),
    list("Other relevant information", "Conflicts of interest", "authors",
         "Give the authors' conflicts of interest."))
  data.frame(item = seq_along(items),
             section = vapply(items, `[[`, "", 1L),
             topic = vapply(items, `[[`, "", 2L),
             source = vapply(items, `[[`, "", 3L),
             note = vapply(items, `[[`, "", 4L))
}

# Documents -------------------------------------------------------------------------

# A methods file is a list of blocks (headings, paragraphs, notes, lists,
# equations and tables), written as Markdown by .pex_doc_md() or as a web page
# by .pex_doc_html(). The text of a block is a list of pieces: plain strings,
# formulas (.pex_doc_code()), symbols with their TeX and their HTML
# (.pex_doc_math()) and web addresses (.pex_doc_url()). Only plain strings and
# formulas hold the model's text; symbols and addresses are fixed.
.pex_doc_code <- function(x) structure(x, class = "pex_code")
.pex_doc_math <- function(tex, html) structure(tex, html = html, class = "pex_math")
.pex_doc_url <- function(x) structure(x, class = "pex_url")

# The pieces given, with lists of pieces spliced in, however deep, and NULLs
# left out.
.pex_doc_text <- function(...) {
  pieces <- list()
  for (p in list(...)) {
    if (is.list(p)) {
      pieces <- c(pieces, do.call(.pex_doc_text, p))
    } else if (!is.null(p)) {
      pieces <- c(pieces, list(p))
    }
  }
  pieces
}

.pex_doc_h <- function(level, ...) list(type = paste0("h", level), text = .pex_doc_text(...))
.pex_doc_p <- function(...) list(type = "p", text = .pex_doc_text(...))
.pex_doc_note <- function(...) list(type = "note", text = .pex_doc_text(...))
.pex_doc_eq <- function(tex, html) list(type = "eq", tex = tex, html = html)

# A list with one item per argument; NULL arguments are left out.
.pex_doc_ul <- function(...) {
  items <- Filter(Negate(is.null), list(...))
  list(type = "ul", items = lapply(items, .pex_doc_text))
}

.pex_doc_table <- function(df, align = strrep("l", ncol(df)), caption = NULL,
                           code = integer(0)) {
  list(type = "table", df = df, align = align, caption = caption, code = code)
}

# The symbols of an equation and what they stand for: one item each.
.pex_doc_where <- function(...) list(.pex_doc_p("where:"), .pex_doc_ul(...))

# Plain text as Markdown for pandoc and GitHub: every character that could
# start markup is escaped with a backslash, and a line may not start a block (a
# list, a heading underline, a definition or code). `first` is FALSE for text
# that continues a line. A line break is kept as a hard break; in a table cell
# or a heading (`one_line`) it becomes a space.
.pex_md_text <- function(x, first = TRUE, one_line = FALSE) {
  x <- gsub("\r\n?", "\n", x)
  x <- gsub("([][\\\\`*_{}<>|$~^&#@])", "\\\\\\1", x, perl = TRUE)
  if (one_line) return(gsub("[ \t]*\n[ \t]*", " ", x))
  start <- if (first) "(^|\n)" else "(\n)"
  x <- gsub(paste0(start, "[ \t]+"), "\\1", x, perl = TRUE)
  x <- gsub(paste0(start, "([-+=:])"), "\\1\\\\\\2", x, perl = TRUE)
  x <- gsub(paste0(start, "([0-9]+)([.)])"), "\\1\\2\\\\\\3", x, perl = TRUE)
  gsub("\n", "\\\n", x, fixed = TRUE)
}

# A formula as a Markdown code span: fenced with one backtick more than the
# longest run of backticks in it, and padded with a space when it starts or ends
# with a backtick or a space (a renderer takes one space off each end).
.pex_md_code <- function(x) {
  x <- gsub("[ \t]*\r?\n[ \t]*", " ", x)
  runs <- attr(gregexpr("`+", x)[[1L]], "match.length")
  fence <- strrep("`", max(0L, runs) + 1L)
  pad <- if (grepl("^[` ]|[` ]$", x)) " " else ""
  paste0(fence, pad, x, pad, fence)
}

.pex_md_inline <- function(text, one_line = FALSE) {
  out <- character(length(text))
  for (i in seq_along(text)) {
    p <- text[[i]]
    out[i] <- if (inherits(p, "pex_code")) {
      .pex_md_code(p)
    } else if (inherits(p, "pex_math")) {
      paste0("$", p, "$")
    } else if (inherits(p, "pex_url")) {
      paste0("<", p, ">")
    } else {
      .pex_md_text(p, first = i == 1L, one_line = one_line)
    }
  }
  paste(out, collapse = "")
}

# A pipe table, with its caption before it as pandoc reads one. A `|` in a
# cell is escaped. No code span holding `|` shows right in both GitHub, which
# needs it escaped, and pandoc, which then shows the backslash, so a formula
# with `|` is written as escaped text in <code> (dev/archive/progress-2026.md 5.1, item 10).
.pex_md_table <- function(b) {
  df <- b$df
  if (nrow(df) == 0L) return(.pex_md_text(paste0(b$caption %||% "Table", ": none.")))
  cells <- lapply(seq_along(df), function(j) {
    x <- as.character(df[[j]])
    x[is.na(x)] <- ""
    if (!j %in% b$code) return(.pex_md_text(x, one_line = TRUE))
    vapply(x, function(v) {
      if (!nzchar(v)) return("")
      if (!grepl("|", v, fixed = TRUE)) return(.pex_md_code(v))
      paste0("<code>", .pex_md_text(v, one_line = TRUE), "</code>")
    }, character(1), USE.NAMES = FALSE)
  })
  align <- strsplit(b$align, "", fixed = TRUE)[[1L]]
  paste(c(if (!is.null(b$caption)) c(paste("Table:", .pex_md_text(b$caption, one_line = TRUE)), ""),
          paste0("| ", paste(.pex_md_text(names(df), one_line = TRUE), collapse = " | "), " |"),
          paste0("|", paste(ifelse(align == "r", "---:", "---"), collapse = "|"), "|"),
          paste0("| ", do.call(paste, c(cells, sep = " | ")), " |")),
        collapse = "\n")
}

.pex_doc_md <- function(blocks) {
  out <- vapply(blocks, function(b) {
    switch(b$type,
           h1 = paste("#", .pex_md_inline(b$text, one_line = TRUE)),
           h2 = paste("##", .pex_md_inline(b$text, one_line = TRUE)),
           h3 = paste("###", .pex_md_inline(b$text, one_line = TRUE)),
           p = , note = .pex_md_inline(b$text),
           ul = paste0("- ", vapply(b$items, .pex_md_inline, character(1)), collapse = "\n"),
           eq = paste0("$$", b$tex, "$$"),
           table = .pex_md_table(b))
  }, character(1))
  paste(out, collapse = "\n\n")
}

.pex_html_inline <- function(text) {
  paste(vapply(text, function(p) {
    if (inherits(p, "pex_code")) {
      paste0("<code>", .pex_xml(p), "</code>")
    } else if (inherits(p, "pex_math")) {
      .pex_html_stack(attr(p, "html"))
    } else if (inherits(p, "pex_url")) {
      paste0("<a href=\"", .pex_xml(p), "\">", .pex_xml(p), "</a>")
    } else {
      gsub("\r?\n", "<br>", .pex_xml(p))
    }
  }, character(1)), collapse = "")
}

# A symbol with both a subscript and a superscript has them one above the
# other, as in print: each pair is put in one order, then wrapped.
.pex_html_stack <- function(x) {
  x <- gsub("<sub>((?:(?!</sub>).)*)</sub><sup>((?:(?!</sup>).)*)</sup>",
            "<sup>\\2</sup><sub>\\1</sub>", x, perl = TRUE)
  gsub("<sup>((?:(?!</sup>).)*)</sup><sub>((?:(?!</sub>).)*)</sub>",
       "<span class=\"ss\"><sup>\\1</sup><sub>\\2</sub></span>", x, perl = TRUE)
}

.pex_methods_css <- "
.eq { margin: 0.9em 0; text-align: center; font-family: 'Cambria Math', 'STIX Two Math', 'Times New Roman', serif; font-size: 1.1em; }
.ss { display: inline-flex; flex-direction: column; align-items: flex-start; vertical-align: middle; }
.ss > sup, .ss > sub { font-size: 0.72em; line-height: 1.15; vertical-align: baseline; }
code { font-family: ui-monospace, SFMono-Regular, Menlo, Consolas, monospace; font-size: 0.92em; }
li { margin: 0.2em 0; }"

# The HTML of the blocks, also for the short summary of pex_report() (D48).
.pex_doc_html_body <- function(blocks) {
  unlist(lapply(blocks, function(b) {
    switch(b$type,
           h1 = , h2 = , h3 = paste0("<", b$type, ">", .pex_html_inline(b$text), "</", b$type, ">"),
           p = paste0("<p>", .pex_html_inline(b$text), "</p>"),
           note = paste0("<p class=\"meta\">", .pex_html_inline(b$text), "</p>"),
           ul = c("<ul>", paste0("<li>", vapply(b$items, .pex_html_inline, character(1)),
                                 "</li>"), "</ul>"),
           eq = paste0("<p class=\"eq\">", .pex_html_stack(b$html), "</p>"),
           table = .pex_html_table(b$df, b$align, b$caption, b$code))
  }))
}

# The web page: no scripts, nothing loaded, the style of the report.
.pex_doc_html <- function(blocks, title) {
  body <- .pex_doc_html_body(blocks)
  paste(c("<!DOCTYPE html>", "<html lang=\"en\">", "<head>", "<meta charset=\"utf-8\">",
          paste0("<meta http-equiv=\"Content-Security-Policy\" content=\"default-src 'none'; ",
                 "style-src 'unsafe-inline'\">"),
          "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">",
          paste0("<title>", .pex_xml(title), " | PExEasy</title>"),
          "<style>", .pex_report_css, .pex_methods_css, "</style>", "</head>", "<body>",
          "<main>", body, "</main>", "</body>", "</html>"),
        collapse = "\n")
}

# "a", "a and b", "a, b and c".
.pex_and <- function(x) {
  n <- length(x)
  if (n <= 1L) return(paste(x, collapse = ""))
  paste(paste(x[-n], collapse = ", "), "and", x[n])
}

# Sections ----------------------------------------------------------------------------

.pex_methods_head <- function(model) {
  c(list(.pex_doc_h(1, "Methods: ", model$name),
         .pex_doc_note("Written on ", format(Sys.Date(), "%Y-%m-%d"), " with PExEasy ",
                       .pex_version(), "."),
         .pex_doc_p("This text follows from the model and the analyses run on it by fixed ",
                    "rules, so the same model and analyses give the same text. What a model ",
                    "does not record is for the authors to add: the decision problem, the ",
                    "perspective, the population and setting, the price year of the costs ",
                    "and the reasons for the choices made, as the CHEERS 2022 checklist asks ",
                    "(Husereau et al., 2022).")),
    if (nzchar(model$description)) {
      list(.pex_doc_h(2, "Model description"), .pex_doc_p("As entered in the model:"),
           .pex_doc_p(model$description))
    })
}

# "20 cycles of 1 year, a time horizon of 20 years".
.pex_methods_cycles <- function(s) {
  years <- signif(.pex_horizon_years(s), 6)
  paste0(format(s$n_cycles, big.mark = ","), " cycle", if (s$n_cycles != 1) "s", " of ",
         .pex_cycle_text(s), ", a time horizon of ", format(years), " year",
         if (years != 1) "s")
}

.pex_methods_rate <- function(r) paste0(format(signif(100 * r, 6)), "%")

# The changes of the discount rates after some years (D249, D261), as text to
# follow the rates; "" without one.
.pex_after_text <- function(s) {
  lc <- .pex_later_rates(s, "costs")
  if (is.null(lc)) return("")
  le <- .pex_later_rates(s, "effects")
  rate <- .pex_methods_rate
  steps <- vapply(seq_along(lc$after), function(k) {
    rc <- lc$rate[k]
    re <- le$rate[k]
    paste0("after ", .pex_num_label(lc$after[k], 6), " years to ",
           if (rc == re) paste(rate(rc), "for both") else
             paste0(rate(rc), " for costs and ", rate(re), " for effects"))
  }, character(1))
  paste0(", changing ", paste(steps, collapse = " and "))
}

# The probabilistic analysis in the key points, with its scenario (D92).
.pex_methods_psa_label <- function(psa) {
  paste0("probabilistic", if (!is.null(psa$scenario)) {
    paste0(" (of the scenario ", psa$scenario, ")")
  })
}

.pex_methods_key_points <- function(model, analyses) {
  if (model$type == "des") return(.pex_methods_des_key_points(model, analyses))
  s <- model$settings
  st <- model$states
  strategies <- model$strategies$name
  comparator <- .pex_comparator(model)
  cats <- model$cost_categories$name
  rc <- s$discount_costs
  re <- s$discount_effects
  rate <- .pex_methods_rate
  timing <- .pex_discount_text(s, past = TRUE)
  names_ran <- c(dsa = "one-way", threshold = "threshold", oneway = "optimal-strategy",
                 twoway = "two-way", scenarios = "scenario",
                 psa = .pex_methods_psa_label(analyses$psa))
  ran <- names_ran[lengths(analyses[names(names_ran)]) > 0L]
  tree <- model$type == "decision_tree"
  nodes <- model$nodes
  n_end <- sum(!nodes$name %in% nodes$parent)
  list(
    .pex_doc_h(2, "Key points"),
    .pex_doc_ul(
      paste0(if (tree) {
               paste0("A decision tree with ", nrow(nodes), " node", if (nrow(nodes) != 1L) "s",
                      " (", n_end, " end node", if (n_end != 1L) "s", ")")
             } else {
               paste0(if (model$type == "psm") "A partitioned survival model" else
                        "A Markov cohort model", " with ", nrow(st), " health state",
                      if (nrow(st) != 1L) "s", " (", .pex_and(st$name), ")")
             },
             if (length(strategies) == 1L) {
               paste0(" followed 1 strategy: ", strategies, ".")
             } else {
               paste0(" compared ", length(strategies), " strategies: ",
                      .pex_and(ifelse(strategies == comparator,
                                      paste(strategies, "(the comparator)"), strategies)), ".")
             }),
      if (tree) {
        paste0("Everyone in a strategy started at the root (",
               nodes$name[!nzchar(nodes$parent)][1L], ") and took one branch at each chance ",
               "node until an end node. A decision tree has no time: it has no cycles, and its ",
               "costs, QALYs and life years were counted without discounting.")
      } else {
        paste0("The model ran ", .pex_methods_cycles(s), ".")
      },
      if (.pex_rates_model(model)) {
        paste("The transitions were given as yearly rates. The probabilities of each cycle",
              "were the matrix exponential of the rates times the cycle length, so that",
              "people could move more than once in a cycle.")
      },
      .pex_floor_sentence(model),
      .pex_norms_sentence(model),
      if (!tree) c(trapezoid = paste("People were counted in each cycle with the trapezoidal rule",
                          "(half-cycle correction): the average of the cohort at the start and",
                          "at the end of the cycle."),
        simpson = paste0("People were counted in each cycle by Simpson's 1/3 rule: the cohort ",
                         "at the start and at the end of the cycle weighted 1/3 and 2/3 in odd ",
                         "cycles and 2/3 and 1/3 in even ones",
                         if (s$n_cycles > 1L && s$n_cycles %% 2L == 1L) {
                           paste(" (the last three cycles by Simpson's 3/8 rule: 3/8 and 5/8,",
                                 "1/2 and 1/2, 5/8 and 3/8)")
                         }, "."),
        start = paste("No within-cycle correction was applied: people were counted in the",
                      "state they were in at the start of each cycle."),
        end = paste("No within-cycle correction was applied: people were counted in the",
                    "state they were in at the end of each cycle."),
        exact = paste("Each person's time in each state during a cycle was integrated exactly",
                      "from the yearly rates (the integral of the matrix exponential), so the",
                      "results are those of continuous time."))[[s$correction]],
      if (tree) {
        NULL
      } else if (rc == 0 && re == 0 && !nzchar(.pex_after_text(s))) {
        "Costs, QALYs and life years were not discounted."
      } else if (rc == re) {
        paste0("Costs, QALYs and life years were discounted at ", rate(rc), " per year",
               .pex_after_text(s), ", ", timing, ".")
      } else {
        paste0("Costs were discounted at ", rate(rc), " per year and QALYs and life years at ",
               rate(re), " per year", .pex_after_text(s), ", ", timing, ".")
      },
      if (!tree && length(dp <- intersect(.pex_discount_names, model$parameters$name)) > 0L) {
        paste0("The sensitivity analyses varied the discount rate",
               if (length(dp) > 1L) "s", " as the parameter", if (length(dp) > 1L) "s", " ",
               .pex_and(.pex_q(dp)), ".")
      },
      paste0("Outcomes: ",
             if (length(cats) == 0L) {
               "no costs (the model has no cost categories)"
             } else {
               paste0("costs in ", s$currency, " (", if (length(cats) == 1L) "cost category: " else
                 "cost categories: ", .pex_and(cats), ")")
             },
             ", QALYs and life years",
             .pex_methods_natural(model),
             if (length(strategies) > 1L) {
               paste0("; the willingness to pay was ", .pex_money(s$wtp, s$currency), " per QALY")
             }, "."),
      paste0("Sensitivity analyses: ", if (length(ran) == 0L) "none" else .pex_and(ran), "."),
      .pex_methods_subgroup_point(analyses$subgroups),
      .pex_methods_budget_point(model)))
}

# The key point of the budget impact, when it was computed.
.pex_methods_budget_point <- function(model) {
  b <- .pex_budget(model)
  if (nrow(b) == 0L || !is.null(.pex_budget_problem(model, b))) return(NULL)
  years <- max(b$year)
  paste0("Budget impact: the costs of the people starting each strategy",
         if (.pex_budget_has_prevalent(model)) " and of those already in a state at the start",
         " over ", years, " year", if (years != 1) "s", ".")
}

.pex_methods_structure <- function(model) {
  if (model$type == "des") return(.pex_methods_des_structure(model))
  if (model$type == "decision_tree") return(.pex_methods_tree_structure(model))
  st <- model$states
  N <- model$settings$n_cycles
  dead <- st$name[st$dead]
  tunnel <- .pex_tracked_states(model)
  states <- .pex_states_table(model)
  code <- .pex_doc_code
  c(list(.pex_doc_h(2, "Model structure"),
         .pex_doc_table(states, paste(ifelse(names(states) == "Share at start", "r", "l"),
                                      collapse = ""), caption = "Health states"),
         .pex_doc_p(if (length(dead) == 0L) {
           "No state was a dead state, so all the time in the model counted as life years."
         } else {
           paste0(.pex_and(dead), if (length(dead) == 1L) " was the dead state: time in it" else
             " were the dead states: time in them", " counted no life years.")
         })),
    if (model$type == "psm") {
      list(.pex_doc_p("Each alive state had a survival curve (under Survival curves): the share ",
                      "of the cohort in that state or an earlier one, in the order above, at ",
                      "each cycle boundary. The share in an alive state was its curve minus the ",
                      "curve of the state before it, and the dead state had the rest; a curve ",
                      "above a later one was lowered to it, so that no share was negative."))
    },
    lapply(unname(which(tunnel > 1L)), function(X) {
      .pex_doc_p("In ", st$name[X], ", people were followed by the number of cycles spent ",
                 "there, ",
                 if (tunnel[X] >= N) "over the whole time horizon" else
                   paste0("up to ", tunnel[X], " cycles (for people who stayed longer, the ",
                          "time in the state stayed at ", tunnel[X], " cycles)"),
                 ", so that the formulas of its transitions and values could use the time ",
                 "spent in it (", code("cycle_in_state"), " and ", code("time_in_state"), ").")
    }),
    if (any(tunnel > 1L)) {
      list(.pex_doc_p(code("cycle_in_state"), " was 1 in a person's first cycle in the state and ",
                      "rose by 1 with each cycle they stayed, and ", code("time_in_state"), " was ",
                      code("cycle_in_state"), " minus 1, times the cycle length, in years. The ",
                      "cohort at the start was in its first cycle, people who arrived were in ",
                      "their first cycle in the next cycle, and people who left and came back ",
                      "started again from 1."))
    },
    list(.pex_doc_table(data.frame(Strategy = model$strategies$name,
                                   Description = model$strategies$description),
                        caption = "Strategies"),
         .pex_doc_table(.pex_category_table(model), caption = "Cost categories")))
}

# The outcomes counted in their own units (D255), for the outcomes of the
# methods: "" when there are none.
.pex_methods_natural <- function(model) {
  no <- model$natural_outcomes
  if (is.null(no) || nrow(no) == 0L) return("")
  tree <- model$type == "decision_tree"
  each <- paste0(no$name, " (", no$better, " better",
                 ifelse(tree | !no$discount, ", not discounted",
                        ", discounted at the effects' rate"), ")")
  paste0(", and outcomes counted in their own units: ", .pex_and(each),
         ", each with the cost of one avoided or gained along its efficiency frontier")
}

# The curves of a partitioned survival model built cycle by cycle with
# surv_from_tp() (D129): a paragraph and an equation, or NULL if none is.
.pex_methods_built <- function(model) {
  cv <- model$curves
  uses <- vapply(cv$expression, \(x) "surv_from_tp" %in% all.names(.pex_parse(x, "Curve")),
                 TRUE, USE.NAMES = FALSE)
  if (!any(uses)) return(NULL)
  math <- .pex_doc_math
  code <- .pex_doc_code
  t <- math("t", "<i>t</i>")
  u <- math("u", "<i>u</i>")
  one <- sum(uses) == 1L
  c(list(.pex_doc_p(if (one) "The curve of " else "The curves of ",
                    .pex_and(paste0(cv$state[uses], " (strategy ", cv$strategy[uses], ")")),
                    if (one) " was" else " were", " built cycle by cycle with ",
                    code("surv_from_tp(p)"), ": a survival that is 1 at the start and, at the ",
                    "end of cycle ", t, ", the product of the probabilities of staying on the ",
                    "curve in the cycles up to it, each 1 minus ", code("p"), ", the ",
                    "probability of leaving the curve in a cycle. In each cycle ", u, ", ",
                    code("p"), " was evaluated as the transitions of a Markov model are, with ",
                    code("cycle"), " = ", u, " and ", code("time"), " = ",
                    math("(u - 1) h", "(<i>u</i> &minus; 1)<i>h</i>"), "; the rest of the ",
                    "curve's formula was evaluated at the end of the cycle:"),
         .pex_doc_eq("\\Pi_t = \\prod_{u=1}^{t} (1 - p_u), \\qquad \\Pi_0 = 1",
                     paste0("&Pi;<sub><i>t</i></sub> = &prod;<sub><i>u</i>=1</sub><sup><i>t</i>",
                            "</sup> (1 &minus; <i>p</i><sub><i>u</i></sub>), &emsp; ",
                            "&Pi;<sub>0</sub> = 1"))),
    .pex_doc_where(list(math("\\Pi_t", "&Pi;<sub><i>t</i></sub>"), " = the value of ",
                        code("surv_from_tp(p)"), " at the end of cycle ", t),
                   list(math("p_u", "<i>p</i><sub><i>u</i></sub>"), " = the value of ",
                        code("p"), " in cycle ", u, ", which must be between 0 and 1")))
}

# The equations of the model's calculations, chosen by its type and settings.
.pex_methods_calculations <- function(model) {
  if (model$type == "des") return(.pex_methods_des_calculations(model))
  if (model$type == "decision_tree") return(.pex_methods_tree_calculations(model))
  s <- model$settings
  st <- model$states
  psm <- model$type == "psm"
  N <- s$n_cycles
  math <- .pex_doc_math
  code <- .pex_doc_code
  eq <- .pex_doc_eq
  where <- .pex_doc_where
  t <- math("t", "<i>t</i>")
  s_ <- math("s", "<i>s</i>")
  tau <- math("\\tau", "&tau;")
  dead <- st$name[st$dead]
  tracked <- st$name[.pex_tracked_states(model) > 1L]
  h_text <- paste0(.pex_report_num(s$cycle_length), " year", if (s$cycle_length != 1) "s",
                   if (s$cycle_unit != "years") paste0(" (", .pex_cycle_text(s), ")"),
                   if (.pex_varying_cycles(s)) " at first")
  # Cycles that change length (item 137).
  varying_text <- if (.pex_varying_cycles(s)) {
    paste0(" The cycle length changed at ", paste(.pex_report_num(s$cycle_after), collapse = ", "),
           " years to ", paste(.pex_report_num(rep_len(s$cycle_length_after,
                                                       length(s$cycle_after))), collapse = ", "),
           " years; each cycle's values counted for its own length, and the start of cycle ",
           "t was the sum of the lengths before it.")
  }
  horizon <- list(math("T", "<i>T</i>"), " = ", format(N, big.mark = ","), " cycles, the time horizon")

  shares <- if (psm) {
    alive <- st$name[!st$dead]
    c(list(.pex_doc_h(3, "Shares from the survival curves"),
           .pex_doc_p("The shares of the cohort in the health states came from the curves at ",
                      "each cycle boundary, each curve lowered to the later ones where it was ",
                      "above them:"),
           eq(paste0("\\tilde S_J(x) = S_J(x), \\qquad \\tilde S_k(x) = \\min\\left(S_k(x), ",
                     "\\tilde S_{k+1}(x)\\right), \\quad k = J - 1, \\dots, 1"),
              paste0("<i>S&#771;</i><sub><i>J</i></sub>(<i>x</i>) = <i>S</i><sub><i>J</i></sub>",
                     "(<i>x</i>), &emsp; <i>S&#771;</i><sub><i>k</i></sub>(<i>x</i>) = min(",
                     "<i>S</i><sub><i>k</i></sub>(<i>x</i>), <i>S&#771;</i><sub><i>k</i>+1</sub>",
                     "(<i>x</i>)), &ensp; <i>k</i> = <i>J</i> &minus; 1, &hellip;, 1")),
           eq(paste0("m_{t,1} = \\tilde S_1(t h), \\qquad m_{t,k} = \\tilde S_k(t h) - ",
                     "\\tilde S_{k-1}(t h), \\qquad m_{t,D} = 1 - \\tilde S_J(t h)"),
              paste0("<i>m</i><sub><i>t</i>,1</sub> = <i>S&#771;</i><sub>1</sub>(<i>t h</i>), ",
                     "&emsp; <i>m</i><sub><i>t</i>,<i>k</i></sub> = <i>S&#771;</i><sub><i>k</i>",
                     "</sub>(<i>t h</i>) &minus; <i>S&#771;</i><sub><i>k</i>&minus;1</sub>(",
                     "<i>t h</i>), &emsp; <i>m</i><sub><i>t</i>,<i>D</i></sub> = 1 &minus; ",
                     "<i>S&#771;</i><sub><i>J</i></sub>(<i>t h</i>)"))),
      where(list(math("S_k(x)", "<i>S</i><sub><i>k</i></sub>(<i>x</i>)"), " = the curve of the ",
                 math("k", "<i>k</i>"), "-th alive state at ", math("x", "<i>x</i>"),
                 " years: the share of the cohort in that state or an earlier one, from the ",
                 "formulas under Survival curves"),
            list(math("\\tilde S_k", "<i>S&#771;</i><sub><i>k</i></sub>"),
                 " = the curve after it was lowered to the later curves"),
            list(math("J", "<i>J</i>"), " = ", length(alive), ", the number of alive states (",
                 .pex_and(alive), "), and ", math("D", "<i>D</i>"), " = the dead state (",
                 .pex_and(dead), ")"),
            list(math("m_{t,s}", "<i>m</i><sub><i>t</i>,<i>s</i></sub>"),
                 " = the share of the cohort in state ", s_, " at the end of cycle ", t,
                 ", with ", math("t = 0", "<i>t</i> = 0"), " the start"),
            list(math("h", "<i>h</i>"), " = ", h_text, ", the length of a cycle"),
            horizon),
      list(.pex_doc_p("The formulas of the curves can change with the time: ", code("time"),
                      " is ", math("t h", "<i>t h</i>"), " years at the end of cycle ", t,
                      " (", code("cycle"), " is ", t, "). In the formulas of costs, utilities ",
                      "and one-off values, as in a Markov model, ", code("cycle"), " is ", t,
                      " and ", code("time"), " is ",
                      math("(t - 1) h", "(<i>t</i> &minus; 1)<i>h</i>"), ", the years from the ",
                      "start of the model to the start of the cycle.")),
      .pex_methods_built(model))
  } else {
    c(list(.pex_doc_h(3, "Cohort trace"),
           .pex_doc_p("The cohort moved between the health states once in each cycle:"),
           eq("m_t = m_{t-1} P_t, \\quad t = 1, \\dots, T",
              paste0("<i>m</i><sub><i>t</i></sub> = <i>m</i><sub><i>t</i>&minus;1</sub> ",
                     "<i>P</i><sub><i>t</i></sub>, &emsp; <i>t</i> = 1, &hellip;, <i>T</i>"))),
      where(list(math("m_t", "<i>m</i><sub><i>t</i></sub>"), " = the shares of the cohort in ",
                 "the health states at the end of cycle ", t, ", a row vector, with ",
                 math("m_0", "<i>m</i><sub>0</sub>"), " the shares at the start",
                 .pex_methods_start(model)),
            list(math("P_t", "<i>P</i><sub><i>t</i></sub>"), " = the probabilities of moving ",
                 "from each state (rows) to each state (columns) in cycle ", t, ", from the ",
                 "formulas under Transitions"),
            horizon),
      list(.pex_doc_p("The formulas can change with the cycle: ", code("cycle"), " is ", t,
                      " and ", code("time"), " is ",
                      math("(t - 1) h", "(<i>t</i> &minus; 1)<i>h</i>"), ", the years from ",
                      "the start of the model to the start of the cycle, where ",
                      math("h", "<i>h</i>"), " = ", h_text, " is the length of a cycle.",
                      varying_text)),
      if (length(tracked) > 0L) {
        list(.pex_doc_p("In ", .pex_and(tracked), ", which ",
                        if (length(tracked) == 1L) "tracks" else "track", " the time spent ",
                        "there, the cohort was split by the cycle of the stay, ", tau, " (",
                        code("cycle_in_state"), "), and the probabilities of moving out of the ",
                        "state could change with ", tau, ": each part moved with its own ",
                        "probabilities, those who stayed went on to ",
                        math("\\tau + 1", "&tau; + 1"), " (or stayed at the limit under Model ",
                        "structure) and those who arrived started at ",
                        math("\\tau = 1", "&tau; = 1"), "; ", math("m_t", "<i>m</i><sub><i>t</i></sub>"),
                        " holds the total of each state."))
      })
  }

  m_bar <- math("\\bar m_t", "<i>m&#772;</i><sub><i>t</i></sub>")
  counted <- c(
    list(.pex_doc_h(3, "People counted in a cycle")),
    switch(s$correction,
           exact = list(
             .pex_doc_p("The people counted in each cycle were the cohort's exact time in ",
                        "each state during it, from the yearly rates Q (item 207): with ",
                        "h the cycle length, the people at its start times the integral of ",
                        "the matrix exponential over the cycle, divided by h:"),
             eq("\\bar m_t = m_{t-1}\\, \\tfrac{1}{h}\\int_0^h e^{Q s}\\, ds",
                paste0("<i>m&#772;</i><sub><i>t</i></sub> = <i>m</i><sub><i>t</i>&minus;1",
                       "</sub> (1/<i>h</i>) &int;<sub>0</sub><sup><i>h</i></sup> ",
                       "e<sup><i>Qs</i></sup> d<i>s</i>"))),
           trapezoid = list(
             .pex_doc_p("The people counted in each cycle were the average of the cohort at ",
                        "its start and at its end: the trapezoidal rule, a half-cycle ",
                        "correction (Elbasha and Chhatwal, 2016):"),
             eq("\\bar m_t = \\tfrac{1}{2}\\left(m_{t-1} + m_t\\right)",
                paste0("<i>m&#772;</i><sub><i>t</i></sub> = &frac12;(<i>m</i><sub><i>t</i>",
                       "&minus;1</sub> + <i>m</i><sub><i>t</i></sub>)"))),
           simpson = list(
             .pex_doc_p("The people counted in each cycle weighted the cohort at its start and ",
                        "at its end by Simpson's 1/3 rule (Elbasha and Chhatwal, 2016), the ",
                        "weight of each cycle boundary shared evenly by the two cycles it ",
                        "separates:"),
             eq("\\bar m_t = w_t\\, m_{t-1} + \\left(1 - w_t\\right) m_t",
                paste0("<i>m&#772;</i><sub><i>t</i></sub> = <i>w</i><sub><i>t</i></sub> ",
                       "<i>m</i><sub><i>t</i>&minus;1</sub> + (1 &minus; <i>w</i><sub><i>t</i>",
                       "</sub>) <i>m</i><sub><i>t</i></sub>")),
             .pex_doc_p("with ", math("w_t", "<i>w</i><sub><i>t</i></sub>"), " = 1/3 in odd ",
                        "cycles and 2/3 in even ones, so that two cycles weight their three ",
                        "boundaries 1/3, 4/3 and 1/3",
                        if (s$n_cycles == 1L) {
                          "; with a single cycle, the trapezoidal rule's 1/2"
                        } else if (s$n_cycles %% 2L == 1L) {
                          paste0("; the number of cycles being odd, the last three followed ",
                                 "Simpson's 3/8 rule, with weights 3/8, 1/2 and 5/8")
                        }, ".")),
           start = list(
             .pex_doc_p("No within-cycle correction was applied: the people counted in each ",
                        "cycle were those at its start:"),
             eq("\\bar m_t = m_{t-1}",
                "<i>m&#772;</i><sub><i>t</i></sub> = <i>m</i><sub><i>t</i>&minus;1</sub>")),
           end = list(
             .pex_doc_p("No within-cycle correction was applied: the people counted in each ",
                        "cycle were those at its end:"),
             eq("\\bar m_t = m_t", "<i>m&#772;</i><sub><i>t</i></sub> = <i>m</i><sub><i>t</i></sub>"))),
    where(list(m_bar, " = the shares of the cohort counted in cycle ", t, ", with ",
               math("\\bar m_{t,s}", "<i>m&#772;</i><sub><i>t</i>,<i>s</i></sub>"),
               " that of state ", s_)))

  entry <- any(nzchar(model$entry_values$expression))
  cats <- model$cost_categories$name
  per_year <- .pex_cost_units(model) == "year"
  a_ts <- math("a_{t,s}", "<i>a</i><sub><i>t</i>,<i>s</i></sub>")
  values <- c(
    list(.pex_doc_h(3, "Costs, QALYs and life years of a cycle"),
         .pex_doc_p("The costs, QALYs and life years of the cohort in each cycle were:"),
         eq(paste0("c_t = \\sum_{s} \\bar m_{t,s}\\, c_{t,s}",
                   if (entry) " + \\sum_{s} a_{t,s}\\, e^{C}_{t,s}"),
            paste0("<i>c</i><sub><i>t</i></sub> = &sum;<sub><i>s</i></sub> <i>m&#772;</i><sub>",
                   "<i>t</i>,<i>s</i></sub> <i>c</i><sub><i>t</i>,<i>s</i></sub>",
                   if (entry) paste0(" + &sum;<sub><i>s</i></sub> <i>a</i><sub><i>t</i>,<i>s",
                                     "</i></sub> <i>e</i><sup>C</sup><sub><i>t</i>,<i>s</i></sub>"))),
         eq(paste0("q_t = h \\sum_{s} \\bar m_{t,s}\\, u_{t,s}",
                   if (entry) " + \\sum_{s} a_{t,s}\\, e^{Q}_{t,s}"),
            paste0("<i>q</i><sub><i>t</i></sub> = <i>h</i> &sum;<sub><i>s</i></sub> <i>m&#772;",
                   "</i><sub><i>t</i>,<i>s</i></sub> <i>u</i><sub><i>t</i>,<i>s</i></sub>",
                   if (entry) paste0(" + &sum;<sub><i>s</i></sub> <i>a</i><sub><i>t</i>,<i>s",
                                     "</i></sub> <i>e</i><sup>Q</sup><sub><i>t</i>,<i>s</i></sub>"))),
         eq("l_t = h \\sum_{s \\notin D} \\bar m_{t,s}",
            paste0("<i>l</i><sub><i>t</i></sub> = <i>h</i> &sum;<sub><i>s</i> &notin; <i>D</i>",
                   "</sub> <i>m&#772;</i><sub><i>t</i>,<i>s</i></sub>"))),
    where(c(list(math("c_{t,s}", "<i>c</i><sub><i>t</i>,<i>s</i></sub>"), " = the cost of one ",
                 "cycle in state ", s_, " in cycle ", t,
                 if (length(cats) == 0L) ", 0 as the model has no cost categories" else
                   paste0(", the sum of its cost categories (", .pex_and(cats), ")"),
                 ", from the formulas under Costs and utilities"),
            # Costs per year count for the length of the cycle (D178).
            if (any(per_year)) {
              list(", those of the costs per year (", .pex_and(cats[per_year]),
                   ") multiplied by ", math("h", "<i>h</i>"))
            }),
          list(math("u_{t,s}", "<i>u</i><sub><i>t</i>,<i>s</i></sub>"), " = the utility of ",
               "state ", s_, " in cycle ", t, ", a value per year"),
          if (!psm) {
            list(math("D", "<i>D</i>"), " = ",
                 if (length(dead) == 0L) "the dead states, none in this model" else
                   paste0("the dead state", if (length(dead) > 1L) "s", " (", .pex_and(dead), ")"),
                 ", whose time counts no life years")
          },
          if (entry && psm) {
            list(a_ts, " = the share of the cohort entering state ", s_, " in cycle ", t,
                 ": in a partitioned survival model only the dead state takes one-off values, ",
                 "with ", math("a_{t,D} = m_{t,D} - m_{t-1,D}",
                               paste0("<i>a</i><sub><i>t</i>,<i>D</i></sub> = <i>m</i><sub><i>t",
                                      "</i>,<i>D</i></sub> &minus; <i>m</i><sub><i>t</i>&minus;1,",
                                      "<i>D</i></sub>")),
                 ", the new deaths")
          } else if (entry) {
            list(a_ts, " = the share of the cohort entering state ", s_, " in cycle ", t,
                 " from another state, ",
                 math("a_{t,s} = \\sum_{s' \\neq s} m_{t-1,s'}\\, p_{t,s's}",
                      paste0("<i>a</i><sub><i>t</i>,<i>s</i></sub> = &sum;<sub><i>s</i>&prime; ",
                             "&ne; <i>s</i></sub> <i>m</i><sub><i>t</i>&minus;1,<i>s</i>&prime;",
                             "</sub> <i>p</i><sub><i>t</i>,<i>s</i>&prime;<i>s</i></sub>")),
                 ", where ", math("p_{t,s's}", "<i>p</i><sub><i>t</i>,<i>s</i>&prime;<i>s</i></sub>"),
                 " is the probability of moving from state ", math("s'", "<i>s</i>&prime;"),
                 " to state ", s_, " in cycle ", t,
                 if (length(tracked) > 0L) {
                   list(" (from a state that tracks the time spent there, the sum runs over ",
                        "its parts by ", tau, ", each with its own probabilities)")
                 })
          },
          if (entry) {
            list(math("e^{C}_{t,s}", "<i>e</i><sup>C</sup><sub><i>t</i>,<i>s</i></sub>"), " and ",
                 math("e^{Q}_{t,s}", "<i>e</i><sup>Q</sup><sub><i>t</i>,<i>s</i></sub>"),
                 " = the one-off cost and QALYs of entering state ", s_, " in cycle ", t,
                 ", from the formulas of one-off values, counted once and not per year")
          }),
    if (length(tracked) > 0L) {
      list(.pex_doc_p("In ", .pex_and(tracked), ", which ", if (length(tracked) == 1L) "tracks" else
        "track", " the time spent there, each share and value was kept by the cycle of the ",
        "stay, ", tau, " (", code("cycle_in_state"), "), and each product of a share and a value, such as ",
        math("\\bar m_{t,s}\\, u_{t,s}",
             "<i>m&#772;</i><sub><i>t</i>,<i>s</i></sub> <i>u</i><sub><i>t</i>,<i>s</i></sub>"),
        ", was the sum over them, ",
        math("\\sum_{\\tau} \\bar m_{t,s,\\tau}\\, u_{t,s,\\tau}",
             paste0("&sum;<sub>&tau;</sub> <i>m&#772;</i><sub><i>t</i>,<i>s</i>,&tau;</sub> ",
                    "<i>u</i><sub><i>t</i>,<i>s</i>,&tau;</sub>")), "."))
    })

  rc <- s$discount_costs
  re <- s$discount_effects
  rate <- .pex_methods_rate
  at <- s$discount_timing
  by_year <- .pex_discount_by_year(s)
  # Values counted once at the start (D98).
  at_start <- nrow(model$start_values) > 0L
  c0 <- math("c_0", "<i>c</i><sub>0</sub>")
  q0 <- math("q_0", "<i>q</i><sub>0</sub>")
  totals <- c(
    list(.pex_doc_h(3, "Discounting and totals"),
         .pex_doc_p(if (by_year) {
           paste0("Each cycle was discounted as the ", at, " of the year it started in",
                  if (at == "start") ", so the first year was not discounted:" else ":")
         } else {
           paste0("Each cycle was discounted from its ", at,
                  if (at == "start") ", so the first cycle was not discounted:" else ":")
         }),
         if (by_year) {
           shift <- c(start = "", middle = " + 1/2", end = " + 1")[[at]]
           eq(paste0("d_t = (1 + r)^{-(\\lfloor (t - 1) h \\rfloor", shift, ")}"),
              paste0("<i>d</i><sub><i>t</i></sub> = (1 + <i>r</i>)<sup>&minus;(&lfloor;(<i>t</i> ",
                     "&minus; 1)<i>h</i>&rfloor;", sub("1/2", "&frac12;", shift), ")</sup>"))
         } else if (at == "start") {
           eq("d_t = (1 + r)^{-(t - 1) h}",
              "<i>d</i><sub><i>t</i></sub> = (1 + <i>r</i>)<sup>&minus;(<i>t</i> &minus; 1)<i>h</i></sup>")
         } else if (at == "middle") {
           eq("d_t = (1 + r)^{-(t - 1/2) h}",
              paste0("<i>d</i><sub><i>t</i></sub> = (1 + <i>r</i>)<sup>&minus;(<i>t</i> &minus; ",
                     "&frac12;)<i>h</i></sup>"))
         } else {
           eq("d_t = (1 + r)^{-t h}", "<i>d</i><sub><i>t</i></sub> = (1 + <i>r</i>)<sup>&minus;<i>t h</i></sup>")
         }),
    where(list(math("r", "<i>r</i>"), " = ",
               if (rc == re) paste0(rate(rc), " for costs, QALYs and life years") else
                 paste0(rate(rc), " for costs and ", rate(re), " for QALYs and life years"),
               ", the discount rate per year")),
    # Rates that change after some years (D249), in one or more steps (D261).
    if (nzchar(.pex_after_text(s)) && length(s$discount_after) == 1L) {
      a <- .pex_num_label(s$discount_after, 6)
      list(.pex_doc_p("The rates changed after ", a, " years",
                      sub("^, changing after [^ ]+ years", "", .pex_after_text(s)),
                      ": a cycle discounted at a time ", math("\\tau", "&tau;"), " later than ",
                      a, " years had the factor"),
           eq("d = (1 + r)^{-a}\\,(1 + r')^{-(\\tau - a)}",
              paste0("<i>d</i> = (1 + <i>r</i>)<sup>&minus;<i>a</i></sup> (1 + <i>r</i>&prime;)",
                     "<sup>&minus;(&tau; &minus; <i>a</i>)</sup>")),
           .pex_doc_p("with ", math("a", "<i>a</i>"), " = ", a, " and ",
                      math("r'", "<i>r</i>&prime;"), " the later rate."))
    } else if (nzchar(.pex_after_text(s))) {
      list(.pex_doc_p("The rates changed", sub("^, changing", "", .pex_after_text(s)),
                      ". Each rate held for the years of its period (forward rates): a cycle ",
                      "discounted at a time ", math("\\tau", "&tau;"), " had the factor"),
           eq("d = \\prod_{k} (1 + r_k)^{-y_k}",
              paste0("<i>d</i> = &prod;<sub><i>k</i></sub> (1 + <i>r</i><sub><i>k</i></sub>)",
                     "<sup>&minus;<i>y</i><sub><i>k</i></sub></sup>")),
           .pex_doc_p("with ", math("r_k", "<i>r</i><sub><i>k</i></sub>"), " the rate of ",
                      "period ", math("k", "<i>k</i>"), " and ",
                      math("y_k", "<i>y</i><sub><i>k</i></sub>"), " the years of that period ",
                      "before ", math("\\tau", "&tau;"), "."))
    },
    list(.pex_doc_p("The totals of each strategy were:"),
         eq(paste0("C = ", if (at_start) "c_0 + ", "\\sum_{t=1}^{T} d^{C}_t\\, c_t, \\qquad Q = ",
                   if (at_start) "q_0 + ", "\\sum_{t=1}^{T} d^{E}_t\\, q_t, ",
                   "\\qquad L = \\sum_{t=1}^{T} d^{E}_t\\, l_t"),
            paste0("<i>C</i> = ", if (at_start) "<i>c</i><sub>0</sub> + ",
                   "&sum;<sub><i>t</i>=1</sub><sup><i>T</i></sup> <i>d</i><sup>C</sup>",
                   "<sub><i>t</i></sub> <i>c</i><sub><i>t</i></sub>, &emsp; <i>Q</i> = ",
                   if (at_start) "<i>q</i><sub>0</sub> + ",
                   "&sum;<sub><i>t</i>=1</sub><sup><i>T</i></sup> <i>d</i><sup>E</sup><sub><i>t",
                   "</i></sub> <i>q</i><sub><i>t</i></sub>, &emsp; <i>L</i> = &sum;<sub><i>t</i>",
                   "=1</sub><sup><i>T</i></sup> <i>d</i><sup>E</sup><sub><i>t</i></sub> <i>l</i>",
                   "<sub><i>t</i></sub>"))),
    where(list(math("C", "<i>C</i>"), ", ", math("Q", "<i>Q</i>"), " and ", math("L", "<i>L</i>"),
               " = the discounted costs, QALYs and life years"),
          list(math("d^{C}_t", "<i>d</i><sup>C</sup><sub><i>t</i></sub>"), " and ",
               math("d^{E}_t", "<i>d</i><sup>E</sup><sub><i>t</i></sub>"), " = the discount ",
               "factors with the rate for costs and with the rate for QALYs and life years"),
          if (at_start) {
            list(c0, " and ", q0, " = the costs and QALYs counted once at the start, without ",
                 "discounting, for the people who start in each state: ",
                 math("c_0 = \\sum_{s} m_{0,s}\\, b^{C}_s",
                      paste0("<i>c</i><sub>0</sub> = &sum;<sub><i>s</i></sub> <i>m</i><sub>0,",
                             "<i>s</i></sub> <i>b</i><sup>C</sup><sub><i>s</i></sub>")),
                 " and ",
                 math("q_0 = \\sum_{s} m_{0,s}\\, b^{Q}_s",
                      paste0("<i>q</i><sub>0</sub> = &sum;<sub><i>s</i></sub> <i>m</i><sub>0,",
                             "<i>s</i></sub> <i>b</i><sup>Q</sup><sub><i>s</i></sub>")),
                 ", where ", math("m_{0,s}", "<i>m</i><sub>0,<i>s</i></sub>"), " is the share ",
                 "of the cohort that starts in state ", s_, " and ",
                 math("b^{C}_s", "<i>b</i><sup>C</sup><sub><i>s</i></sub>"), " and ",
                 math("b^{Q}_s", "<i>b</i><sup>Q</sup><sub><i>s</i></sub>"), " are its cost ",
                 "(the sum of its cost categories) and QALYs per person at the start, from the ",
                 "formulas of values at the start. In the results by cycle they count in the ",
                 "first cycle")
          }),
    list(.pex_doc_p("The totals without discounting have ",
                    math("d_t = 1", "<i>d</i><sub><i>t</i></sub> = 1"),
                    if (at_start) list(" and the same ", c0, " and ", q0), ".")))

  c(list(.pex_doc_h(2, "Calculations")), shares, counted, values, totals,
    .pex_methods_comparison(model))
}

# Patient-level simulations (D86) -----------------------------------------------

.pex_methods_des_key_points <- function(model, analyses) {
  s <- model$settings
  strategies <- model$strategies$name
  comparator <- .pex_comparator(model)
  oc <- model$outcomes
  rc <- s$discount_costs
  re <- s$discount_effects
  rate <- .pex_methods_rate
  names_ran <- c(dsa = "one-way", threshold = "threshold", oneway = "optimal-strategy",
                 twoway = "two-way", scenarios = "scenario",
                 psa = .pex_methods_psa_label(analyses$psa))
  ran <- names_ran[lengths(analyses[names(names_ran)]) > 0L]
  costs <- oc$variable[oc$kind == "cost"]
  qalys <- oc$variable[oc$kind == "qaly"]
  list(
    .pex_doc_h(2, "Key points"),
    .pex_doc_ul(
      paste0("A patient-level simulation (a discrete event simulation) of ",
             format(s$patients, big.mark = ","), " patient", if (s$patients != 1) "s",
             if (length(strategies) == 1L) {
               paste0(" followed 1 strategy: ", strategies, ".")
             } else {
               paste0(" compared ", length(strategies), " strategies: ",
                      .pex_and(ifelse(strategies == comparator,
                                      paste(strategies, "(the comparator)"), strategies)), ".")
             }),
      paste0("Each patient drew its random numbers from a stream of its own (seed ",
             s$simulation_seed, ") and went through every strategy with the same random ",
             "numbers, moving from one event to the next (",
             .pex_and(model$events$name), "): there were no cycles, and each patient's ",
             "simulation ended at the event that ended it."),
      if (length(s$arrival) == 1L && !is.na(s$arrival)) {
        paste0("The patients arrived over time, each at ", s$arrival, " years after the ",
               "start of the analysis (an open population): each patient's events happened ",
               "that much later, so results were discounted from the start of the analysis ",
               "and counted by its years, while survival and the shares of patients in ",
               "each state were counted from each patient's arrival.")
      },
      if (isTRUE(s$constrained)) {
        paste0("The events of all the patients of a strategy were processed in time order ",
               "(the constrained simulation engine)",
               if (nrow(model$resources) > 0L) {
                 paste0(", so that the patients shared its resources (",
                        .pex_and(model$resources$name), ")")
               }, ".")
      },
      if (isTRUE(s$event_streams)) {
        paste0("Each event had random numbers of its own for each patient, the same in every ",
               "strategy, so that a change in the order of a patient's events changed no other ",
               "event's numbers (common random numbers).")
      },
      if (rc == 0 && re == 0) {
        "Costs, QALYs and life years were not discounted."
      } else if (rc == re) {
        paste0("Costs, QALYs and life years were discounted continuously at ", rate(rc),
               " per year.")
      } else {
        paste0("Costs were discounted continuously at ", rate(rc), " per year and QALYs and ",
               "life years at ", rate(re), " per year.")
      },
      paste0("Outcomes: ",
             if (length(costs) == 0L) "no costs (no outcome is of kind cost)" else
               paste0("costs in ", s$currency, " (", .pex_and(costs), ")"),
             ", QALYs ", if (length(qalys) == 0L) "(none: no outcome is of kind QALY)" else
               paste0("(", .pex_and(qalys), ")"),
             " and life years",
             if (length(strategies) > 1L) {
               paste0("; the willingness to pay was ", .pex_money(s$wtp, s$currency), " per QALY")
             }, "."),
      paste0("Sensitivity analyses: ", if (length(ran) == 0L) "none" else .pex_and(ran), "."),
      .pex_methods_subgroup_point(analyses$subgroups),
      if (!is.null(analyses$replicate)) {
        r <- analyses$replicate
        paste0("Monte Carlo error: the base case was run ", r$n, " times for each of ",
               .pex_and(format(r$patients, big.mark = ",", trim = TRUE)), " patients.")
      },
      .pex_methods_budget_point(model),
      paste("The simulation was run in PExEasy, whose simulation engine is adapted from",
            "WARDEN (Sanchez Alvarez et al., 2026).")))
}

.pex_methods_des_structure <- function(model) {
  tb <- .pex_des_tables(model)
  list(.pex_doc_h(2, "Model structure"),
       .pex_doc_p("Each patient's simulation moved from one event to the next. When two events ",
                  "were due at the same time, the one listed first happened first."),
       .pex_doc_table(tb$events, caption = "Events", code = 1L),
       .pex_doc_table(data.frame(Strategy = model$strategies$name,
                                 Description = model$strategies$description),
                      caption = "Strategies"))
}

.pex_methods_des_formulas <- function(model) {
  tb <- .pex_des_tables(model)
  code <- .pex_doc_code
  c(list(.pex_doc_h(2, "Items"),
         .pex_doc_p("What was known about a patient was computed in this order: once per run, once ",
                    "per patient (the same in every strategy) or once per patient in each ",
                    "strategy. Besides parameters and calculations, formulas could use ",
                    code("patients"), " (the number of patients), ", code("run"), " (the sample ",
                    "of the probabilistic analysis, 1 otherwise), ", code("patient"), " (the ",
                    "patient's number) and ", code("strategy"), " (the strategy's name)."),
         .pex_doc_table(tb$items, caption = "Items", code = c(1L, 4L)),
         if (nrow(model$patient_data) > 0L) {
           pd <- model$patient_data
           vars <- unique(pd$variable)
           names_list <- unlist(lapply(seq_along(vars), function(j) {
             list(if (j > 1L) ", ", code(vars[j]))
           }), recursive = FALSE)
           s <- model$settings
           rows <- if (s$patient_rows == "in_order") {
             list("the simulated patient number i had the values of patient i.")
           } else {
             list("the simulated patients were drawn from them ",
                  if (s$patient_rows == "with_replacement") "with" else "without",
                  " replacement, ",
                  if (is.na(s$patient_weight)) "with equal weights" else
                    list("weighted by ", code(s$patient_weight)),
                  ", at the start of each run with the simulation engine's ",
                  code("replicate_profiles()"),
                  ": one-way analyses and scenarios drew the base case's patients, and each ",
                  "sample of the probabilistic analysis and each repeated run drew its own.")
           }
           do.call(.pex_doc_p, c(
             list("The ", format(sum(pd$variable == vars[1L]), big.mark = ","),
                  " patients of the patient data had values of "),
             names_list,
             list(", which formulas read as ", code("patient_value(\"name\")"), ": "),
             rows))
         }),
    if (nrow(model$resources) > 0L) {
      list(.pex_doc_h(2, "Resources"), .pex_doc_p(.pex_des_resources_note(model)),
           .pex_doc_table(tb$resources, caption = "Resources", code = c(1L, 3L)))
    },
    list(.pex_doc_h(2, "Reactions"),
         .pex_doc_p("At the start of each patient's simulation in each strategy, and at each ",
                    "event, the rows below were applied in order; a row with a condition applied ",
                    "only when it was ", code("TRUE"), ", and a row for one strategy only in that ",
                    "strategy. In formulas, ", code("time"), " was the time of the event in years ",
                    "since the start, ", code("previous_time"), " that of the patient's previous ",
                    "event, and ", code("get_event(\"name\")"), " the time an event was scheduled ",
                    "for. An event not scheduled at the start had no time until a reaction ",
                    "scheduled it."),
         .pex_doc_table(tb$reactions, caption = "Reactions", code = 4:6),
         .pex_doc_h(2, "Outcomes"),
         .pex_doc_table(tb$outcomes, caption = "Outcomes", code = 1L)))
}

.pex_methods_des_calculations <- function(model) {
  s <- model$settings
  math <- .pex_doc_math
  eq <- .pex_doc_eq
  where <- .pex_doc_where
  rc <- s$discount_costs
  re <- s$discount_effects
  rate <- .pex_methods_rate
  t <- math("t", "<i>t</i>")
  t1 <- math("t_1", "<i>t</i><sub>1</sub>")
  t2 <- math("t_2", "<i>t</i><sub>2</sub>")
  v <- math("v", "<i>v</i>")
  r <- math("r", "<i>r</i>")
  N <- math("N", "<i>N</i>")
  i <- math("i", "<i>i</i>")
  k <- math("k", "<i>k</i>")
  c(list(.pex_doc_h(2, "Calculations"),
         .pex_doc_h(3, "Values of a patient"),
         .pex_doc_p("An outcome counted over time was a value per year. Between two times ", t1,
                    " and ", t2, ", in years since the start, it counted:"),
         eq(paste0("v \\int_{t_1}^{t_2} e^{-\\rho t}\\, dt = \\frac{v}{\\rho}\\left(e^{-\\rho t_1}",
                   " - e^{-\\rho t_2}\\right), \\qquad \\rho = \\ln(1 + r)"),
            paste0("<i>v</i> &int;<sub><i>t</i><sub>1</sub></sub><sup><i>t</i><sub>2</sub></sup> ",
                   "<i>e</i><sup>&minus;&rho;<i>t</i></sup> d<i>t</i> = (<i>v</i> / &rho;)(",
                   "<i>e</i><sup>&minus;&rho;<i>t</i><sub>1</sub></sup> &minus; <i>e</i><sup>",
                   "&minus;&rho;<i>t</i><sub>2</sub></sup>), &emsp; &rho; = ln(1 + <i>r</i>)")),
         .pex_doc_p("and an outcome counted at an event at time ", t, " counted:"),
         eq("v\\,(1 + r)^{-t}", "<i>v</i> (1 + <i>r</i>)<sup>&minus;<i>t</i></sup>"),
         if (any(model$outcomes$accrual == "cycle")) {
           .pex_doc_p("An outcome counted per cycle of ", math("L", "<i>L</i>"), " years ",
                      "counted ", v, " once for each of its cycles that started between ", t1,
                      " and ", t2, ", up to its number of cycles, the ", math("j", "<i>j</i>"),
                      "-th of them (from 0) discounted by ",
                      math("(1 + r)^{-(t_1 + jL)}", paste0(
                        "(1 + <i>r</i>)<sup>&minus;(<i>t</i><sub>1</sub> + <i>jL</i>)</sup>")),
                      ", as the simulation engine counts them.")
         }),
    where(list(v, " = the value of the outcome's item"),
          list(r, " = ", if (rc == re) paste0(rate(rc), " for every outcome") else
            paste0(rate(rc), " for costs and ", rate(re), " for QALYs, life years and other ",
                   "outcomes"), ", the discount rate per year; with ",
            math("r = 0", "<i>r</i> = 0"), " the value counted over time is ",
            math("v\\,(t_2 - t_1)", "<i>v</i> (<i>t</i><sub>2</sub> &minus; <i>t</i><sub>1</sub>)"))),
    list(.pex_doc_p(if (s$accumulate == "forward") {
           paste("Values accumulated forward: the value an item had after the reactions to an",
                 "event counted until the patient's next event, and nothing counted before the",
                 "first event.")
         } else {
           paste("Values accumulated backward: the value an item had at an event where a",
                 "reaction set it, and at the patient's last event, counted back to the",
                 "previous such event or to time 0.")
         }),
         .pex_doc_p("A patient's cost was the sum of the outcomes of kind cost, their QALYs the sum ",
                    "of the outcomes of kind QALY, and their life years the time over which values ",
                    "counted, up to their last event."),
         if (isTRUE(!is.na(s$state_item))) {
           .pex_doc_p("The results by health state split each patient's life years, QALYs and ",
                      "costs by the value of the item ", .pex_doc_code(s$state_item), ", their ",
                      "health state: a time between two events counted for the state the ",
                      "patient was in during it, and a value counted at an event for the state ",
                      "after the event. The share of the patients in each health state over ",
                      "time counted a patient whose simulation had ended in the state of their ",
                      "last event if no patient spent time in it (such as a state set at ",
                      "death), and otherwise as dead, as the survival curve counted them.")
         },
         .pex_doc_h(3, "Means over the patients"),
         .pex_doc_p("The result of each strategy was the mean over its patients:"),
         eq(paste0("C_k = \\frac{1}{N} \\sum_{i=1}^{N} C_{ik}, \\qquad Q_k = \\frac{1}{N} ",
                   "\\sum_{i=1}^{N} Q_{ik}, \\qquad L_k = \\frac{1}{N} \\sum_{i=1}^{N} L_{ik}"),
            paste0("<i>C</i><sub><i>k</i></sub> = (1/<i>N</i>) &sum;<sub><i>i</i>=1</sub><sup>",
                   "<i>N</i></sup> <i>C</i><sub><i>ik</i></sub>, &emsp; <i>Q</i><sub><i>k</i>",
                   "</sub> = (1/<i>N</i>) &sum;<sub><i>i</i>=1</sub><sup><i>N</i></sup> <i>Q</i>",
                   "<sub><i>ik</i></sub>, &emsp; <i>L</i><sub><i>k</i></sub> = (1/<i>N</i>) ",
                   "&sum;<sub><i>i</i>=1</sub><sup><i>N</i></sup> <i>L</i><sub><i>ik</i></sub>"))),
    where(list(N, " = ", format(s$patients, big.mark = ","), ", the number of patients"),
          list(math("C_{ik}", "<i>C</i><sub><i>ik</i></sub>"), ", ",
               math("Q_{ik}", "<i>Q</i><sub><i>ik</i></sub>"), " and ",
               math("L_{ik}", "<i>L</i><sub><i>ik</i></sub>"), " = the discounted cost, QALYs ",
               "and life years of patient ", i, " in strategy ", k)),
    list(.pex_doc_p("The Monte Carlo standard error of a mean, the error from simulating a sample ",
                    "of patients, was the standard deviation of the patients' values divided by ",
                    "the square root of ", N, "; that of a difference from the comparator used ",
                    "each patient's difference, as each patient went through every strategy:"),
         eq(paste0("\\mathrm{SE}(C_k) = \\frac{\\mathrm{sd}_i(C_{ik})}{\\sqrt{N}}, \\qquad ",
                   "\\mathrm{SE}(C_k - C_0) = \\frac{\\mathrm{sd}_i(C_{ik} - C_{i0})}{\\sqrt{N}}"),
            paste0("SE(<i>C</i><sub><i>k</i></sub>) = sd<sub><i>i</i></sub>(<i>C</i><sub><i>ik",
                   "</i></sub>) / &radic;<i>N</i>, &emsp; SE(<i>C</i><sub><i>k</i></sub> &minus; ",
                   "<i>C</i><sub>0</sub>) = sd<sub><i>i</i></sub>(<i>C</i><sub><i>ik</i></sub> ",
                   "&minus; <i>C</i><sub><i>i</i>0</sub>) / &radic;<i>N</i>")),
         .pex_doc_p("and likewise for QALYs and life years.")),
    .pex_methods_comparison(model))
}

# Decision trees (D119) --------------------------------------------------------------

.pex_methods_tree_structure <- function(model) {
  nodes <- model$nodes
  list(.pex_doc_h(2, "Tree"),
       .pex_doc_p("Everyone in a strategy started at the root, ",
                  nodes$name[!nzchar(nodes$parent)][1L], ". A node with branches was a chance ",
                  "node: each person who reached it took one of its branches, with the ",
                  "probabilities of the strategy under Probabilities and values. A node without ",
                  "branches was an end node, where a path through the tree ended."),
       .pex_doc_table(data.frame(Node = nodes$name, Parent = nodes$parent,
                                 Description = nodes$description), caption = "Nodes"),
       .pex_doc_table(data.frame(Strategy = model$strategies$name,
                                 Description = model$strategies$description),
                      caption = "Strategies"),
       .pex_doc_table(data.frame(`Cost category` = model$cost_categories$name,
                                 Description = model$cost_categories$description,
                                 check.names = FALSE),
                      caption = "Cost categories"))
}

.pex_methods_tree_calculations <- function(model) {
  math <- .pex_doc_math
  code <- .pex_doc_code
  eq <- .pex_doc_eq
  where <- .pex_doc_where
  nodes <- model$nodes
  cats <- model$cost_categories$name
  n <- math("n", "<i>n</i>")
  c(list(.pex_doc_h(2, "Calculations"),
         .pex_doc_h(3, "Probabilities of reaching the nodes"),
         .pex_doc_p("The probability of reaching a node was the product of the probabilities ",
                    "of the branches on its path from the root:"),
         eq("\\pi_r = 1, \\qquad \\pi_n = \\pi_{a(n)}\\, p_n",
            paste0("&pi;<sub><i>r</i></sub> = 1, &emsp; &pi;<sub><i>n</i></sub> = &pi;<sub>",
                   "<i>a</i>(<i>n</i>)</sub> <i>p</i><sub><i>n</i></sub>"))),
    where(list(math("r", "<i>r</i>"), " = the root, ", nodes$name[!nzchar(nodes$parent)][1L]),
          list(math("a(n)", "<i>a</i>(<i>n</i>)"), " = the parent of node ", n),
          list(math("p_n", "<i>p</i><sub><i>n</i></sub>"), " = the probability of the branch ",
               "into node ", n, " from its parent in the strategy, from the formulas under ",
               "Probabilities and values: ", code("C"), " or ", code("#"), " is one minus the ",
               "other branches of the parent, and a node other than the root without a ",
               "probability has 0")),
    list(.pex_doc_p("The probabilities of the branches of each chance node added up to 1, so ",
                    "the probabilities of reaching the end nodes did too."),
         .pex_doc_h(3, "Expected values"),
         .pex_doc_p("The costs, QALYs and life years of a node counted for everyone who ",
                    "reached it, so the expected values per person of each strategy were:"),
         eq(paste0("C = \\sum_{n} \\pi_n\\, c_n, \\qquad Q = \\sum_{n} \\pi_n\\, q_n, ",
                   "\\qquad L = \\sum_{n} \\pi_n\\, l_n"),
            paste0("<i>C</i> = &sum;<sub><i>n</i></sub> &pi;<sub><i>n</i></sub> <i>c</i><sub>",
                   "<i>n</i></sub>, &emsp; <i>Q</i> = &sum;<sub><i>n</i></sub> &pi;<sub><i>n",
                   "</i></sub> <i>q</i><sub><i>n</i></sub>, &emsp; <i>L</i> = &sum;<sub><i>n",
                   "</i></sub> &pi;<sub><i>n</i></sub> <i>l</i><sub><i>n</i></sub>"))),
    where(list("the sums run over every node of the tree, the root included"),
          list(math("c_n", "<i>c</i><sub><i>n</i></sub>"), " = the cost per person who ",
               "reaches node ", n,
               if (length(cats) == 0L) ", 0 as the model has no cost categories" else
                 paste0(", the sum of its cost categories (", .pex_and(cats), ")")),
          list(math("q_n", "<i>q</i><sub><i>n</i></sub>"), " and ",
               math("l_n", "<i>l</i><sub><i>n</i></sub>"), " = the QALYs and life years per ",
               "person who reaches node ", n)),
    list(.pex_doc_p("Equivalently, each path from the root to an end node had the probability ",
                    "of reaching its end node and the sums of the values of its nodes, and the ",
                    "expected values were the sums over the paths of the probability times the ",
                    "values. A decision tree has no time, so the values were counted without ",
                    "discounting.")),
    .pex_methods_comparison(model))
}

.pex_methods_tree_formulas <- function(model) {
  code <- .pex_doc_code
  c(list(.pex_doc_h(2, "Probabilities and values"),
         .pex_doc_p("The probability of a node is that of the branch into it from its parent; ",
                    code("C"), " or ", code("#"), " is one minus the other branches of the ",
                    "parent, and an empty probability is 0. Costs, QALYs and life years are per ",
                    "person who reaches the node; an empty value is 0.")),
    lapply(model$strategies$name, function(k) {
      df <- .pex_formula_table(model, "node_values", k)
      .pex_doc_table(df, caption = paste0(k, ": probabilities and values"),
                     code = seq_along(df)[-1L])
    }))
}

# The equations of the comparison of strategies and the full incremental
# analysis, for two or more strategies.
.pex_methods_comparison <- function(model) {
  s <- model$settings
  math <- .pex_doc_math
  eq <- .pex_doc_eq
  where <- .pex_doc_where
  if (nrow(model$strategies) > 1L) {
    k <- math("k", "<i>k</i>")
    c(list(.pex_doc_h(3, "Comparison of strategies"),
           .pex_doc_p("Each strategy was compared with the comparator:"),
           eq("\\Delta C_j = C_j - C_0, \\qquad \\Delta Q_j = Q_j - Q_0",
              paste0("&Delta;<i>C</i><sub><i>j</i></sub> = <i>C</i><sub><i>j</i></sub> &minus; ",
                     "<i>C</i><sub>0</sub>, &emsp; &Delta;<i>Q</i><sub><i>j</i></sub> = <i>Q</i>",
                     "<sub><i>j</i></sub> &minus; <i>Q</i><sub>0</sub>")),
           eq(paste0("\\mathrm{ICER}_j = \\frac{\\Delta C_j}{\\Delta Q_j}, \\qquad ",
                     "\\mathrm{INMB}_j = \\lambda\\, \\Delta Q_j - \\Delta C_j"),
              paste0("ICER<sub><i>j</i></sub> = &Delta;<i>C</i><sub><i>j</i></sub> / &Delta;",
                     "<i>Q</i><sub><i>j</i></sub>, &emsp; INMB<sub><i>j</i></sub> = &lambda; ",
                     "&Delta;<i>Q</i><sub><i>j</i></sub> &minus; &Delta;<i>C</i><sub><i>j</i></sub>"))),
      where(list(math("j", "<i>j</i>"), " = a strategy, and ", math("0", "0"),
                 " = the comparator, ", .pex_comparator(model)),
            list(math("\\lambda", "&lambda;"), " = ", .pex_money(s$wtp, s$currency),
                 ", the willingness to pay per QALY")),
      list(.pex_doc_p("The ICER was given only when ",
                      math("\\Delta C_j", "&Delta;<i>C</i><sub><i>j</i></sub>"), " and ",
                      math("\\Delta Q_j", "&Delta;<i>Q</i><sub><i>j</i></sub>"), " had the same ",
                      "sign (both negative: a saving per QALY lost); otherwise one of the two ",
                      "strategies cost no more and gave at least as many QALYs. A strategy with ",
                      "a positive INMB was cost-effective compared with the comparator."),
           .pex_doc_h(3, "Full incremental analysis"),
           .pex_doc_p("In the full incremental analysis, the strategies were sorted by cost. A ",
                      "strategy with the same costs and QALYs as one before it was set aside. A ",
                      "strategy was dominated when another cost as much or less and gave at ",
                      "least as many QALYs (and better in one of the two), and extendedly ",
                      "dominated when its ICER was higher than that of the next more effective ",
                      "strategy (removed one at a time). Each remaining strategy, on the ",
                      "efficiency frontier, was compared with the one before it:"),
           eq("\\mathrm{ICER}_{(k)} = \\frac{C_{(k)} - C_{(k-1)}}{Q_{(k)} - Q_{(k-1)}}",
              paste0("ICER<sub>(<i>k</i>)</sub> = (<i>C</i><sub>(<i>k</i>)</sub> &minus; <i>C",
                     "</i><sub>(<i>k</i>&minus;1)</sub>) / (<i>Q</i><sub>(<i>k</i>)</sub> &minus; ",
                     "<i>Q</i><sub>(<i>k</i>&minus;1)</sub>)"))),
      where(list(math("(k)", "(<i>k</i>)"), " = the ", k, "-th strategy on the efficiency ",
                 "frontier, by increasing cost")))
  }
}

.pex_methods_inputs <- function(model) {
  p <- model$parameters
  cr <- model$correlations
  pg <- model$parameter_groups
  calcs <- model$calculations
  tables <- model$tables
  lookup <- unique(tables$name)
  tb <- .pex_parameter_table(model)
  c(list(.pex_doc_h(2, "Inputs"),
         .pex_doc_p("Formulas are written in R notation."),
         .pex_doc_table(tb, substr("llrllrrl", 1L, ncol(tb)), caption = "Parameters", code = 1L)),
    if (nrow(cr) > 0L) {
      tb <- data.frame(Parameter = cr$parameter_1, `Correlated with` = cr$parameter_2,
                       Correlation = .pex_report_num(cr$correlation), check.names = FALSE)
      if (any(cr$kind == "rank")) tb$Kind <- cr$kind
      list(.pex_doc_table(tb, substr("llrl", 1L, ncol(tb)),
                          caption = "Correlations between parameters (probabilistic analysis)",
                          code = 1:2))
    },
    if (nrow(model$samples) > 0L) {
      st <- .pex_samples_summary(model)
      list(.pex_doc_table(data.frame(Set = st$set, Parameter = st$parameter,
                                     Samples = .pex_report_num(st$n),
                                     Mean = .pex_report_num(st$mean),
                                     `2.5%` = .pex_report_num(st$lower),
                                     `97.5%` = .pex_report_num(st$upper), check.names = FALSE),
                          "llrrrr", caption = "Samples for the PSA", code = 2L))
    },
    if (nrow(pg) > 0L) {
      groups <- .pex_parameter_groups(model)$groups
      used <- data.frame(Group = rep(names(groups), lengths(groups)),
                         Parameter = as.character(unlist(groups, use.names = FALSE)))
      dropped <- !all(paste(pg$group, pg$parameter, sep = "\r") %in%
                        paste(used$Group, used$Parameter, sep = "\r"))
      list(.pex_doc_table(used, caption = "Groups of parameters for the EVPPI", code = 2L),
           if (dropped) {
             .pex_doc_p("Rows of the groups that the EVPPI cannot use were left out: a group ",
                        "counts only parameters with a distribution, needs 2 to 4 of them and ",
                        "a name that is not a parameter's (the checks of the model list each ",
                        "row left out).")
           })
    },
    list(.pex_doc_table(data.frame(Name = calcs$name, Description = calcs$description,
                                   Formula = calcs$expression),
                        caption = "Calculations", code = c(1L, 3L)),
         .pex_doc_table(data.frame(Name = lookup,
                                   Rows = vapply(lookup, function(n) sum(tables$name == n),
                                                 integer(1), USE.NAMES = FALSE)),
                        "lr", caption = "Lookup tables", code = 1L)))
}

# Where the shares at the start came from, when a strategy has its own (D97).
.pex_methods_start <- function(model) {
  strategies <- model$strategies$name
  own <- intersect(strategies, model$initial_shares$strategy)
  if (length(own) == 0L) return(NULL)
  if (length(own) == length(strategies)) {
    return(", from the starting shares of each strategy under Transitions")
  }
  paste0(", from the health states under Model structure or, for ", .pex_and(own), ", from ",
         if (length(own) == 1L) "its" else "their", " starting shares under Transitions")
}

# The formulas of each strategy, as in the report.
.pex_methods_formulas <- function(model) {
  if (model$type == "des") return(.pex_methods_des_formulas(model))
  if (model$type == "decision_tree") return(.pex_methods_tree_formulas(model))
  strategies <- model$strategies$name
  ev <- model$entry_values
  table_of <- function(section, k, caption) {
    df <- .pex_formula_table(model, section, k)
    .pex_doc_table(df, caption = caption, code = seq_along(df)[-1L])
  }
  c(if (model$type == "psm") {
      c(list(.pex_doc_h(2, "Survival curves"),
             .pex_doc_p("Each curve gives the share of the cohort in its state or an earlier one ",
                        "at each cycle boundary; time is in years from the start.")),
        lapply(strategies, function(k) table_of("curves", k, k)))
    } else {
      own <- intersect(strategies, model$initial_shares$strategy)
      c(list(.pex_doc_h(2, "Transitions"),
             .pex_doc_p("Each row gives the probabilities of moving from a state to each state ",
                        "in one cycle. ", .pex_doc_code("C"), " or ", .pex_doc_code("#"),
                        " is one minus the other probabilities of its row; an empty cell is 0.")),
        if (length(own) > 0L) {
          list(.pex_doc_p("Strategies with starting shares of their own start with them: an ",
                          "empty cell is 0 and ", .pex_doc_code("C"), " or ",
                          .pex_doc_code("#"), " is one minus the other shares.",
                          if (length(own) < length(strategies)) {
                            " The other strategies start with the shares of the health states."
                          }))
        },
        do.call(c, lapply(strategies, function(k) {
          c(list(table_of("transitions", k, k)),
            if (k %in% own) list(table_of("initial_shares", k, paste0(k, ": starting shares"))))
        })))
    },
    list(.pex_doc_h(2, "Costs and utilities"),
         .pex_doc_p("Utilities are values per year, counted for the length of each cycle; costs ",
                    .pex_cost_unit_text(model), ". One-off values are counted once for the ",
                    "people entering a state.",
                    if (nrow(model$start_values) > 0L) {
                      paste0(" Values at the start are counted once for the people who start ",
                             "in each state, before the first cycle, without discounting.")
                    })),
    do.call(c, lapply(strategies, function(k) {
      c(list(table_of("state_values", k, k)),
        if (any(nzchar(ev$expression[ev$strategy == k]))) {
          list(table_of("entry_values", k, paste0(k, ": one-off values on entering a state")))
        },
        if (k %in% model$start_values$strategy) {
          list(table_of("start_values", k, paste0(k, ": values at the start")))
        })
    })))
}

# The calibration given to pex_methods(), run on this version of the model.
.pex_methods_calibration <- function(cal, model) {
  if (is.null(cal)) return(NULL)
  if (isTRUE(cal$method %in% .pex_bayes_methods)) return(.pex_methods_sir(cal, model))
  code <- .pex_doc_code
  math <- .pex_doc_math
  i <- math("i", "<i>i</i>")
  p <- cal$parameters
  tg <- cal$targets
  n_par <- nrow(p)
  n_tg <- nrow(tg)
  n_search <- nrow(cal$searches)
  weighted <- any(tg$weight != 1)
  brent <- cal$method == "Brent"
  names_code <- lapply(seq_len(n_par), function(k) {
    list(if (k > 1L) if (k == n_par) " and " else ", ", code(p$name[k]))
  })
  method <- c("Nelder-Mead" = "the Nelder-Mead method", BFGS = "the BFGS method",
              "L-BFGS-B" = "the L-BFGS-B method, which keeps within the bounds",
              Brent = "Brent's method, which searches between the bounds")[[cal$method]]
  control <- cal$control
  settings <- if (length(control) == 0L) {
    "its default settings"
  } else {
    paste("the settings", paste(names(control),
                                vapply(control, \(v) paste(format(v), collapse = " "), ""),
                                sep = " = ", collapse = ", "))
  }
  tables <- .pex_calibration_tables(cal)
  warnings <- cal$warnings
  c(list(
    .pex_doc_h(2, "Calibration"),
    .pex_doc_p(if (n_par == 1L) "The value of the parameter " else
                 paste0("The values of the ", n_par, " parameters "), names_code,
               if (n_par == 1L) " was" else " were", " calibrated to ", n_tg, " target",
               if (n_tg != 1L) "s", ", each the share of one strategy's cohort in one health ",
               "state at a time (Vanni et al., 2011): the values that minimised the ",
               if (weighted) "weighted ", "sum of squared differences between the model's shares ",
               "and the targets, every other input at its base-case value:"),
    .pex_doc_eq(paste0("\\mathrm{SS}(\\theta) = \\sum_{i=1}^{n} ", if (weighted) "w_i\\, ",
                       "\\left(m_i(\\theta) - t_i\\right)^2"),
                paste0("SS(<i>&theta;</i>) = &sum;<sub><i>i</i>=1</sub><sup><i>n</i></sup> ",
                       if (weighted) "<i>w</i><sub><i>i</i></sub> ",
                       "(<i>m</i><sub><i>i</i></sub>(<i>&theta;</i>) &minus; ",
                       "<i>t</i><sub><i>i</i></sub>)<sup>2</sup>"))),
    .pex_doc_where(
      list(math("\\theta", "<i>&theta;</i>"), " = the values of the calibrated parameters"),
      list(math("m_i(\\theta)", "<i>m</i><sub><i>i</i></sub>(<i>&theta;</i>)"),
           " = the model's share of target ", i, " at those values, from the cohort trace, ",
           "joined by a straight line between the cycle boundaries"),
      list(math("t_i", "<i>t</i><sub><i>i</i></sub>"), " = the share of target ", i),
      if (weighted) {
        list(math("w_i", "<i>w</i><sub><i>i</i></sub>"), " = the weight of target ", i)
      },
      list(math("n", "<i>n</i>"), " = the number of targets (", n_tg, ")")),
    # Targets given as counts of people (D250).
    if (any(!is.na(tg$n %||% NA))) {
      list(.pex_doc_p("The targets observed in a known number of people (People in the ",
                      "table) were counts: in the sum, their squared difference was replaced ",
                      "by their binomial deviance, minus twice the binomial log-likelihood less ",
                      "its largest value, times their weight:"),
           .pex_doc_eq(paste0("D_i = 2\\left[x_i \\log\\frac{x_i}{n_i m_i} + (n_i - x_i) ",
                              "\\log\\frac{n_i - x_i}{n_i (1 - m_i)}\\right], \\qquad ",
                              "x_i = n_i t_i"),
                       paste0("<i>D</i><sub><i>i</i></sub> = 2 [<i>x</i><sub><i>i</i></sub> ",
                              "log(<i>x</i><sub><i>i</i></sub> / (<i>n</i><sub><i>i</i></sub> ",
                              "<i>m</i><sub><i>i</i></sub>)) + (<i>n</i><sub><i>i</i></sub> ",
                              "&minus; <i>x</i><sub><i>i</i></sub>) log((<i>n</i><sub><i>i</i>",
                              "</sub> &minus; <i>x</i><sub><i>i</i></sub>) / (<i>n</i><sub><i>i",
                              "</i></sub> (1 &minus; <i>m</i><sub><i>i</i></sub>)))], &emsp; ",
                              "<i>x</i><sub><i>i</i></sub> = <i>n</i><sub><i>i</i></sub> ",
                              "<i>t</i><sub><i>i</i></sub>")),
           .pex_doc_p("with ", math("n_i", "<i>n</i><sub><i>i</i></sub>"), " the people ",
                      "observed; with weights of 1 / SE", math("^2", "<sup>2</sup>"), " on the ",
                      "other targets, the sum is minus twice the log-likelihood of all the ",
                      "targets, up to a constant."))
    },
    list(
      .pex_doc_p("The search used ", method, ", of R's ", code("optim()"), " function, with ",
                 settings, ". ",
                 if (brent) {
                   "It needs every value between the bounds to be feasible. "
                 } else {
                   paste0("Values outside the bounds, values that a parameter's distribution ",
                          "does not allow and values at which the model could not run were ",
                          "infeasible, with an infinite sum. ")
                 },
                 if (n_search > 1L) {
                   paste0("Searches from ", n_search, " starts showed whether the targets ",
                          "identify the parameters: searches that reach different values with ",
                          "about the same sum show that they do not (Alarid-Escudero et al., ",
                          "2018).")
                 } else if (brent) {
                   paste0("The start in the table is where the shares at the start were ",
                          "computed; Brent's method does not use it.")
                 } else {
                   "The search started at the values in the table (Start)."
                 }),
      .pex_doc_table(tables$parameters, .pex_calibration_align(tables$parameters, "parameters"),
                     caption = "Calibrated parameters", code = 1L),
      .pex_doc_table(tables$targets, .pex_calibration_align(tables$targets, "targets"),
                     caption = "The targets and the model's shares at the start and at the calibrated values")),
    if (!is.null(tables$searches)) {
      list(.pex_doc_table(tables$searches, .pex_calibration_align(tables$searches, "searches"),
                          caption = "Each search"))
    },
    list(.pex_doc_p(.pex_calibration_sentence(cal), " ",
                    .pex_calibration_use_sentence(cal, model))),
    if (length(warnings) > 0L) {
      list(.pex_doc_p("The calibration warned:"),
           do.call(.pex_doc_ul, as.list(paste0(toupper(substr(warnings, 1L, 1L)),
                                               substring(warnings, 2L)))))
    },
    list(.pex_doc_p("The calibrated parameters kept their distributions and DSA ranges, so the ",
                    "sensitivity analyses do not include the uncertainty of the calibration ",
                    "itself.")))
}

# The methods' Calibration section for a Bayesian calibration (D205).
.pex_methods_sir <- function(cal, model) {
  code <- .pex_doc_code
  math <- .pex_doc_math
  i <- math("i", "<i>i</i>")
  p <- cal$parameters
  n_par <- nrow(p)
  n_tg <- nrow(cal$targets)
  big <- function(v) format(v, big.mark = ",", scientific = FALSE)
  names_code <- lapply(seq_len(n_par), function(k) {
    list(if (k > 1L) if (k == n_par) " and " else ", ", code(p$name[k]))
  })
  tables <- .pex_calibration_tables(cal)
  warnings <- cal$warnings
  set <- .pex_posterior_in(cal, model)
  c(list(
    .pex_doc_h(2, "Calibration"),
    .pex_doc_p(if (n_par == 1L) "The parameter " else paste0("The ", n_par, " parameters "),
               names_code, if (n_par == 1L) " was" else " were", " calibrated to ", n_tg,
               " target", if (n_tg != 1L) "s", ", each the share of one strategy's cohort in ",
               "one health state at a time (Vanni et al., 2011), by Bayesian calibration ",
               switch(cal$method,
                      SIR = paste0("with sampling-importance-resampling (Menzies et al., ",
                                   "2017). A total of ", big(cal$control$n_sim), " samples ",
                                   "were drawn from the parameters' distributions, the ",
                                   "priors, with the seed ", cal$control$seed, ", every other ",
                                   "input at its base-case value, and each sample was weighed ",
                                   "by the likelihood of the targets"),
                      IMIS = paste0("with incremental mixture importance sampling (Raftery ",
                                    "and Bao, 2010; Menzies et al., 2017): ",
                                    big(cal$control$n_sim), " samples were drawn from the ",
                                    "parameters' distributions, the priors, with the seed ",
                                    cal$control$seed, ", and ", cal$sir$rounds, " rounds added ",
                                    big(cal$control$n_round), " samples each from a normal ",
                                    "distribution around the sample of highest weight, every ",
                                    "other input at its base-case value; each sample was ",
                                    "weighed by its prior density divided by the density of ",
                                    "the mixture it was drawn from, times the likelihood of ",
                                    "the targets"),
                      MCMC = paste0("with an adaptive random-walk Metropolis algorithm ",
                                    "(Haario et al., 2001; Menzies et al., 2017): ",
                                    cal$control$chains, " chains of ", big(cal$mcmc$steps),
                                    " steps from prior samples, with the seed ",
                                    cal$control$seed, ", every other input at its base-case ",
                                    "value; the posterior is the parameters' distributions, ",
                                    "the priors, times the likelihood of the targets")),
               ", each normal around the model's share with a variance of 1 divided by its ",
               "weight:"),
    .pex_doc_eq(paste0("L(\\theta) \\propto \\exp\\left(-\\frac{1}{2} \\sum_{i=1}^{n} w_i\\, ",
                       "\\left(m_i(\\theta) - t_i\\right)^2\\right)"),
                paste0("<i>L</i>(<i>&theta;</i>) &prop; exp(&minus;&frac12; ",
                       "&sum;<sub><i>i</i>=1</sub><sup><i>n</i></sup> ",
                       "<i>w</i><sub><i>i</i></sub> ",
                       "(<i>m</i><sub><i>i</i></sub>(<i>&theta;</i>) &minus; ",
                       "<i>t</i><sub><i>i</i></sub>)<sup>2</sup>)"))),
    .pex_doc_where(
      list(math("\\theta", "<i>&theta;</i>"), " = a sample of the calibrated parameters"),
      list(math("m_i(\\theta)", "<i>m</i><sub><i>i</i></sub>(<i>&theta;</i>)"),
           " = the model's share of target ", i, " at those values, from the cohort trace, ",
           "joined by a straight line between the cycle boundaries"),
      list(math("t_i", "<i>t</i><sub><i>i</i></sub>"), " = the share of target ", i),
      list(math("w_i", "<i>w</i><sub><i>i</i></sub>"), " = the weight of target ", i,
           ", 1 divided by the squared standard error of its share"),
      list(math("n", "<i>n</i>"), " = the number of targets (", n_tg, ")")),
    list(
      .pex_doc_p("Samples outside the bounds, samples that a parameter's distribution does ",
                 "not allow and samples at which the model could not run had a likelihood ",
                 "of 0. The posterior is ", big(cal$control$n_post), " samples ",
                 switch(cal$method,
                        SIR = paste("drawn from the prior samples with replacement, with",
                                    "probabilities in proportion to their likelihoods"),
                        IMIS = paste("drawn from all the samples with replacement, with",
                                     "probabilities in proportion to their weights"),
                        MCMC = paste("taken evenly from the chains' states after the first",
                                     big(cal$mcmc$burn), "steps of each")),
                 "; the calibrated values are its means, and the table ",
                 "gives its 2.5% and 97.5% percentiles. The 2.5% and 97.5% percentiles of the ",
                 "model's share at each target over the posterior samples give its 95% ",
                 "posterior predictive interval."),
      .pex_doc_table(tables$parameters, .pex_calibration_align(tables$parameters, "parameters"),
                     caption = "Calibrated parameters", code = 1L),
      .pex_doc_table(tables$targets, .pex_calibration_align(tables$targets, "targets"),
                     caption = paste("The targets and the model's shares at the start and at",
                                     "the calibrated values")),
      .pex_doc_p(.pex_calibration_sentence(cal), " ",
                 .pex_calibration_use_sentence(cal, model))),
    if (length(warnings) > 0L) {
      list(.pex_doc_p("The calibration warned:"),
           do.call(.pex_doc_ul, as.list(paste0(toupper(substr(warnings, 1L, 1L)),
                                               substring(warnings, 2L)))))
    },
    list(.pex_doc_p(if (is.na(set)) {
      paste("The calibrated parameters kept their distributions and DSA ranges, so the",
            "sensitivity analyses do not include the uncertainty of the calibration itself.")
    } else {
      paste("The PSA drew the calibrated parameters together from the posterior samples, so",
            "it includes the uncertainty of the calibration; their DSA ranges are the",
            "model's.")
    })))
}
