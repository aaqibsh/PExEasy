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
                        headroom = NULL, implementation = NULL) {
  model <- .pex_read_model(model, "pex_methods")
  .pex_check_population(population, "pex_methods")
  if (!isTRUE(evppi_se) && !isFALSE(evppi_se)) {
    stop("pex_methods(): 'evppi_se' must be TRUE or FALSE.", call. = FALSE)
  }
  format <- .pex_doc_format(format, file, c("markdown", "html", "docx"), "markdown",
                            "pex_methods")
  analyses <- .pex_check_analyses(model, "pex_methods", dsa, scenarios, psa, threshold, twoway,
                                  replicate, subgroups, evsi, enbs, population, oneway = oneway)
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

# How each sensitivity analysis was run, from its own settings.
.pex_methods_analyses <- function(model, analyses, wtp, population, evppi_se = FALSE) {
  out <- list(.pex_doc_h(2, "Sensitivity analyses"))
  # Repeated runs of the base case and subgroups have sections of their own.
  if (all(lengths(analyses[!names(analyses) %in% c("replicate", "subgroups")]) == 0L)) {
    return(c(out, list(.pex_doc_p("No sensitivity analysis was run."))))
  }
  s <- model$settings
  money <- function(x) .pex_money(x, s$currency)
  num <- function(v) .pex_num_label(v, 6)
  code <- .pex_doc_code
  comparator <- .pex_comparator(model)
  several <- nrow(model$strategies) > 1L
  # Each run of a simulation's threshold and two-way analyses had the same
  # patients (D169).
  des <- model$type == "des"
  same <- if (des) {
    paste0("the same ", if (s$patients == 1) "patient" else
             paste(formatC(s$patients, format = "d", big.mark = ","), "patients"),
           " and random numbers")
  }
  out <- c(out, list(.pex_doc_p("The analyses below were run on this version of the model; ",
                                "their results are in the report of the model.")))
  if (!is.null(analyses$dsa)) {
    n <- length(unique(analyses$dsa$runs$parameter))
    out <- c(out, list(
      .pex_doc_h(3, "One-way sensitivity analysis"),
      .pex_doc_p(if (n == 1L) "The only parameter" else paste("Each of the", n, "parameters"),
                 " with a low and a high value (DSA low and DSA high under Inputs) was set to ",
                 "its low and then to its high value, every other input at its base-case ",
                 "value. ",
                 if (several) {
                   paste0("The outcome was the incremental net monetary benefit of each strategy ",
                          "against ", comparator, " at ", money(s$wtp), " per QALY, shown as a ",
                          "tornado diagram.")
                 } else {
                   "With one strategy, there was nothing to compare."
                 })))
  }
  if (length(analyses$threshold) > 0L) {
    out <- c(out, list(.pex_doc_h(3, "Threshold analysis")),
             lapply(analyses$threshold, function(th) {
               .pex_doc_p("For ", code(th$parameter), ", the value at which the incremental net ",
                          "monetary benefit of ", th$intervention, " against ", th$comparator,
                          " at ", money(th$wtp), " per QALY was 0 was searched for from ",
                          num(th$range[1L]), " to ", num(th$range[2L]), ": the ",
                          if (des) "simulation" else "model", " was run at ", nrow(th$curve),
                          " evenly spaced values, every other input at its base-case value",
                          if (des) paste(" and every run with", same), ", and each change of ",
                          "sign between neighbouring values was located by root finding (",
                          code("uniroot()"), " in R)", if (des) " to a millionth of the range",
                          ".")
             }))
  }
  if (length(analyses$oneway) > 0L) {
    out <- c(out, list(.pex_doc_h(3, "Optimal strategy over each parameter's range")),
             lapply(analyses$oneway, function(ow) {
               pars <- ow$parameters
               n <- sum(ow$curve$parameter == pars$parameter[1L] &
                          ow$curve$strategy == ow$curve$strategy[1L])
               ranges <- lapply(seq_len(nrow(pars)), function(i) {
                 list(if (i > 1L) if (i == nrow(pars)) " and " else ", ", code(pars$parameter[i]),
                      " (from ", num(pars$low[i]), " to ", num(pars$high[i]), ")")
               })
               .pex_doc_p(if (nrow(pars) == 1L) "The parameter " else "The parameters ", ranges,
                          if (nrow(pars) == 1L) " was" else " were each", " set to ", n,
                          " evenly spaced values across its range, one at a time and every ",
                          "other input at its base-case value",
                          if (des) paste(" and each value a run of the simulation with", same),
                          ". At each value, the optimal strategy was the one with the highest ",
                          "net monetary benefit at ", money(ow$wtp), " per QALY (ties went to ",
                          "the strategy listed first); where it differed between neighbouring ",
                          "values, the value at which the two strategies' net benefits were ",
                          "equal was located by root finding (", code("uniroot()"), " in R)",
                          if (des) " to a millionth of the range", ".")
             }))
  }
  if (length(analyses$twoway) > 0L) {
    out <- c(out, list(.pex_doc_h(3, "Two-way sensitivity analysis")),
             lapply(analyses$twoway, function(tw) {
               n <- length(tw$x_values)
               # A two-way PSA (D203): the same samples at every combination.
               psa <- isTRUE(tw$n_sim > 0L)
               how <- c(switch(tw$sampling %||% "random", latin = "a Latin hypercube",
                               sobol = "randomly shifted Sobol points"),
                        if (!is.null(tw$seed)) paste("random seed", tw$seed))
               .pex_doc_p(code(tw$x), " (from ", num(tw$x_values[1L]), " to ",
                          num(tw$x_values[n]), ") and ", code(tw$y), " (from ",
                          num(tw$y_values[1L]), " to ", num(tw$y_values[n]), ") were varied ",
                          "together over a grid of ", n, " \u00d7 ", n, " evenly spaced values, ",
                          if (psa) {
                            paste0("the other parameters drawn from their distributions in ",
                                   formatC(tw$n_sim, format = "d", big.mark = ","),
                                   " samples, the same at every combination",
                                   if (length(how) > 0L) {
                                     paste0(" (", paste(how, collapse = "; "), ")")
                                   })
                          } else {
                            "every other input at its base-case value"
                          },
                          if (des) paste(" and each combination a run of the simulation with",
                                         same),
                          ". At each combination, the optimal strategy was the one with the ",
                          "highest ", if (psa) "expected ", "net monetary benefit at ",
                          money(tw$wtp), " per QALY (ties went to the strategy listed first)",
                          if (psa) {
                            paste0(", and the probability that a strategy was cost-effective ",
                                   "was the share of the samples in which its net monetary ",
                                   "benefit was the highest. A Dirichlet group holding a varied ",
                                   "parameter gave what the parameter left to its other ",
                                   "parameters, in proportion to their draws; parameters ",
                                   "correlated with the varied ones kept their draws")
                          }, ".")
             }))
  }
  if (!is.null(analyses$scenarios)) {
    sm <- analyses$scenarios$model
    rows <- sm$scenarios[sm$scenarios$scenario %in% analyses$scenarios$runs$scenario, ,
                         drop = FALSE]
    n <- length(unique(rows$scenario))
    out <- c(out, list(
      .pex_doc_h(3, "Scenario analysis"),
      .pex_doc_p(if (n == 1L) "The scenario was" else paste("Each of the", n, "scenarios was"),
                 " the base case with the changes below, run as a model of its own",
                 if (several) {
                   paste0("; its results were compared with ", comparator, " at ", money(s$wtp),
                          " per QALY")
                 }, "."),
      .pex_doc_table(data.frame(Scenario = rows$scenario, Change = rows$input,
                                Value = rows$value),
                     caption = "Scenarios", code = 3L)))
    ch <- .pex_scenario_changes(sm)[sm$scenarios$scenario %in% rows$scenario, , drop = FALSE]
    rounded <- which(!is.na(ch$note))
    if (any(.pex_uses_own_name(ch))) {
      out <- c(out, list(.pex_doc_p("In a scenario's formula for a calculation, the ",
                                    "calculation's own name stood for its base-case formula.")))
    }
    if (length(rounded) > 0L) {
      out <- c(out, list(.pex_doc_p(paste0(
        "In ", ch$scenario[rounded], ", the time horizon of ", ch$text[rounded],
        " years was rounded to ", ch$n_cycles[rounded], " cycles (",
        .pex_report_num(ch$n_cycles[rounded] * sm$settings$cycle_length), " years).",
        collapse = " "))))
    }
  }
  # What a probability of a Dirichlet group set by an analysis leaves of the
  # group goes to the others (D183).
  set_values <- !is.null(analyses$dsa) || length(analyses$threshold) > 0L ||
    length(analyses$twoway) > 0L || length(analyses$oneway) > 0L ||
    !is.null(analyses$scenarios)
  if (set_values && length(.pex_dirichlet_groups(model)) > 0L) {
    out <- c(out, list(.pex_doc_p(
      "Where an analysis or scenario set some of the probabilities drawn together in a group ",
      "(Probabilities drawn together, under Inputs), the others of the group took what they ",
      "left of the group's total, shared in proportion to their base-case values, so that the ",
      "group still added up to it.")))
  }
  if (!is.null(analyses$psa)) {
    out <- c(out, .pex_methods_psa(model, analyses$psa, wtp, population, analyses$evsi,
                                   analyses$enbs, evppi_se))
  }
  if (model$type == "des") {
    n <- format(s$patients, big.mark = ",")
    out <- c(out, list(.pex_doc_p(
      if (!is.null(analyses$dsa) || !is.null(analyses$scenarios)) {
        paste0("Each one-way or scenario run simulated the same ", n, " patients with the same ",
               "random numbers as the base case, so that the differences between runs came from ",
               "the inputs rather than from chance. ")
      },
      if (!is.null(analyses$psa)) {
        paste0("Each sample of the probabilistic analysis simulated ", n, " patients of its own, ",
               "so its results include the Monte Carlo error of a sample of ", n, " patients.")
      })))
  }
  out
}

# Whether each change of a scenario or subgroup gives a calculation a formula
# that uses the calculation's own name, which stands for its base-case formula.
.pex_uses_own_name <- function(ch) {
  vapply(seq_len(nrow(ch)), function(k) {
    ch$kind[k] == "calculation" &&
      tryCatch(ch$input[k] %in% all.names(str2lang(ch$text[k])), error = \(e) FALSE)
  }, logical(1))
}

# The key point of a subgroup analysis; NULL without one.
.pex_methods_subgroup_point <- function(sg) {
  if (is.null(sg)) return(NULL)
  n <- nrow(sg$model$subgroups)
  paste0("Subgroups: ", n, " subgroup", if (n != 1L) "s", ", each run as a model of its own; ",
         "the population's results were their means weighted by their shares.")
}

# The subgroups (D87): each run as a model of its own, and the population as
# their means weighted by their shares (Zaric 2003).
# How the PSA of every scenario (D185) and of every subgroup (D187) was run.
.pex_methods_psa_runs <- function(psa_scenarios, psa_subgroups) {
  if (is.null(psa_scenarios) && is.null(psa_subgroups)) return(NULL)
  samples <- function(x) formatC(x$runs[[1L]]$n_sim, format = "d", big.mark = ",")
  c(list(.pex_doc_h(2, "Probabilistic analysis of every scenario and subgroup")),
    if (!is.null(psa_scenarios)) {
      n <- length(psa_scenarios$runs) - 1L
      list(.pex_doc_p(
        "The probabilistic analysis of the base case and of each of the ", n, " scenario",
        if (n != 1L) "s", " drew ", samples(psa_scenarios), " samples each, with the same ",
        "seed: the parameters a scenario does not change took the same values in every ",
        "sample of every analysis, so that the analyses differ by the scenarios, not by the ",
        "samples. Each analysis gives the probability that each strategy is the most ",
        "cost-effective at each threshold."))
    },
    if (!is.null(psa_subgroups)) {
      n <- nrow(psa_subgroups$model$subgroups)
      list(.pex_doc_p(
        "The probabilistic analysis of the base case, of each of the ", n, " subgroup",
        if (n != 1L) "s", " and of the population they make up drew ",
        samples(psa_subgroups), " samples each: the parameters the subgroups do not change ",
        "took the same values in every analysis, and the population's costs and effects in ",
        "each sample were the subgroups', weighted by their shares, which were taken as ",
        "known."))
    })
}

# How the distributional cost-effectiveness analysis (D229) shared the health
# gained by the patients and lost elsewhere among the groups.
.pex_methods_dcea <- function(d) {
  if (is.null(d)) return(NULL)
  s <- d$settings
  groups <- unique(d$groups$group)
  list(
    .pex_doc_h(2, "Distributional cost-effectiveness analysis"),
    .pex_doc_p(
      "The health gained and lost was shared among ", length(groups), " groups (",
      .pex_and(groups), "), from the worst off to the best off in lifetime health, as in ",
      "aggregate distributional cost-effectiveness analysis (Love-Koh et al. 2019). For ",
      .pex_num_label(s$patients, 6), " patients treated, each strategy's incremental QALYs ",
      "per patient went to the groups by their shares of the patients, and its incremental ",
      "cost, divided by ", .pex_money(s$threshold, s$currency), ", the cost of a QALY lost ",
      "elsewhere in the health system, was taken from the groups by their shares of that ",
      "health opportunity cost; each group's net health benefit is the difference."),
    .pex_doc_p(
      "Inequality in lifetime health before and after the decision was measured by the gap ",
      "between the last and the first group, the slope index of inequality, the Atkinson ",
      "index with inequality aversion ", format(s$aversion), " and the Kolm index with ",
      "aversion ", format(s$kolm), "; the change in each index's equally distributed ",
      "equivalent health, times the population, is the net health benefit weighted for ",
      "equity (Robson et al. 2017 for the aversions of the general public in England)."))
}

# The black-box checks of pex_verify() (D224) and what they found.
.pex_methods_verify <- function(x) {
  if (is.null(x)) return(NULL)
  found <- table(factor(x$status, c("pass", "check", "fail", "not run")))
  list(
    .pex_doc_h(2, "Verification"),
    .pex_doc_p(
      "The model was checked as reviewers check models by hand (black-box checks): run ",
      "again with every utility set to 1, every cost set to 0 and no discounting, and its ",
      "base case checked for likely mistakes. Of the ", nrow(x), " checks, ",
      found[["pass"]], " passed, ", found[["check"]], " found something to check, ",
      found[["fail"]], " failed and ", found[["not run"]], " were not run."),
    .pex_doc_table(data.frame(Check = x$check, Status = unname(.pex_verify_status[x$status]),
                              Found = x$message),
                   "lll", caption = "Verification checks"))
}

.pex_methods_subgroups <- function(sg) {
  if (is.null(sg)) return(NULL)
  model <- sg$model
  s <- model$settings
  sgs <- model$subgroups
  sv <- model$subgroup_values
  n <- nrow(sgs)
  math <- .pex_doc_math
  sub_s <- math("s", "<i>s</i>")
  equal <- all(.pex_blank_weight(sgs$weight))
  share <- sg$runs$weight[match(sgs$name, sg$runs$subgroup)]
  several <- nrow(model$strategies) > 1L
  c(list(
    .pex_doc_h(2, "Subgroups"),
    .pex_doc_p("The base case and each of the ", n, " subgroup", if (n != 1L) "s",
               " below were run as models of their own, each subgroup with the changes listed",
               if (several) {
                 paste0("; each strategy was compared with ", .pex_comparator(model), " at ",
                        .pex_money(s$wtp, s$currency), " per QALY")
               },
               ". The ", if (model$type != "decision_tree") "discounted ",
               "costs, QALYs and life years per person of the population were ",
               "the subgroups' means weighted by their shares",
               if (equal) " (equal shares, as no weights were given)", ":"),
    .pex_doc_eq(paste0("\\bar{y} = \\sum_{s=1}^{S} w_s\\, y_s, \\qquad ",
                       "w_s = \\frac{v_s}{\\sum_{r=1}^{S} v_r}"),
                paste0("<i>y&#772;</i> = &sum;<sub><i>s</i>=1</sub><sup><i>S</i></sup> ",
                       "<i>w</i><sub><i>s</i></sub> <i>y</i><sub><i>s</i></sub>, &emsp; ",
                       "<i>w</i><sub><i>s</i></sub> = <i>v</i><sub><i>s</i></sub> / ",
                       "&sum;<sub><i>r</i>=1</sub><sup><i>S</i></sup> ",
                       "<i>v</i><sub><i>r</i></sub>"))),
    .pex_doc_where(
      list(math("y_s", "<i>y</i><sub><i>s</i></sub>"), " = the cost, QALYs or life years per ",
           "person of subgroup ", sub_s),
      list(math("w_s", "<i>w</i><sub><i>s</i></sub>"), " = the share of subgroup ", sub_s,
           " in the population (the table below)"),
      list(math("v_s", "<i>v</i><sub><i>s</i></sub>"), " = the weight of subgroup ", sub_s,
           if (equal) " (1 for every subgroup)"),
      list(math("S", "<i>S</i>"), " = the number of subgroups (", n, ")")),
    list(
      .pex_doc_p(if (several) {
                   paste0("The population's incremental costs and QALYs, and its ICER, were ",
                          "computed from these means, not as means of the subgroups' ICERs. ")
                 },
                 "When the outcomes are not linear in the characteristics that differ between ",
                 "the subgroups, the population's results can differ from those of a single ",
                 "run at the population's average characteristics (Zaric, 2003)."),
      .pex_doc_table(data.frame(Subgroup = sgs$name, Description = sgs$description,
                                Share = .pex_share(share)), caption = "Subgroups"),
      .pex_doc_table(data.frame(Subgroup = sv$subgroup, Change = sv$input, Value = sv$value),
                     caption = "Changes in each subgroup", code = 3L)),
    if (any(.pex_uses_own_name(.pex_subgroup_changes(model)$values))) {
      list(.pex_doc_p("In a subgroup's formula for a calculation, the calculation's own name ",
                      "stood for its base-case formula."))
    },
    if (any(sv$input == "time_horizon") && model$type %in% c("markov", "psm")) {
      list(.pex_doc_p("A subgroup that changes time_horizon was run over a time horizon of ",
                      "its own, in whole cycles, and its costs, QALYs and life years per ",
                      "person are those of that horizon."))
    },
    if (model$type == "des") {
      list(.pex_doc_p("Each subgroup simulated ", format(s$patients, big.mark = ","),
                      " patients with the seed of the base case, so that the subgroups shared ",
                      "its random numbers."))
    })
}

# The repeated runs of a simulation that measured its Monte Carlo error.
.pex_methods_replicate <- function(replicate) {
  if (is.null(replicate)) return(NULL)
  model <- replicate$model
  s <- model$settings
  math <- .pex_doc_math
  r <- math("r", "<i>r</i>")
  several <- nrow(model$strategies) > 1L
  c(list(
    .pex_doc_h(2, "Monte Carlo error"),
    .pex_doc_p("The base case was run ", format(replicate$n), " times for each of ",
               .pex_and(format(replicate$patients, big.mark = ",", trim = TRUE)),
               " patients, every parameter at its base-case value. Each run simulated patients ",
               "of its own: from the simulation seed (", format(s$simulation_seed), "), each ",
               "patient drew its random numbers from a stream of its own (the streams of the ",
               "L'Ecuyer-CMRG generator, from R's parallel package), each run's patients taking ",
               "the streams after those of the run before, so the first run had the patients ",
               "of the base case. The spread of a ",
               "result between the runs is its Monte Carlo error: the imprecision that the ",
               "stochastic (first-order) uncertainty between patients (Briggs et al., 2012) ",
               "leaves in a mean over a finite number of simulated patients, which more ",
               "patients reduce."),
    .pex_doc_p("For each number of patients, the mean, the standard deviation and the ",
               "coefficient of variation over the runs were reported for each strategy's ",
               "discounted cost, QALYs and life years per patient",
               if (several) {
                 paste0(" and, against ", .pex_comparator(model), ", for its incremental cost ",
                        "and QALYs, its ICER and its incremental net monetary benefit at ",
                        .pex_money(s$wtp, s$currency), " per QALY")
               },
               ". The coefficient of variation of a result was:"),
    .pex_doc_eq(paste0("\\mathrm{CV} = 100 \\times \\frac{s}{\\lvert \\bar{x} \\rvert}, ",
                       "\\qquad \\bar{x} = \\frac{1}{n} \\sum_{r=1}^{n} x_r, \\qquad ",
                       "s = \\sqrt{\\frac{1}{n - 1} \\sum_{r=1}^{n} ",
                       "\\left(x_r - \\bar{x}\\right)^2}"),
                paste0("CV = 100 &times; <i>s</i> / |<i>x&#772;</i>|, &emsp; <i>x&#772;</i> = ",
                       "(1/<i>n</i>) &sum;<sub><i>r</i>=1</sub><sup><i>n</i></sup> <i>x</i>",
                       "<sub><i>r</i></sub>, &emsp; <i>s</i> = &radic;[(1/(<i>n</i> &minus; 1)) ",
                       "&sum;<sub><i>r</i>=1</sub><sup><i>n</i></sup> (<i>x</i><sub><i>r</i>",
                       "</sub> &minus; <i>x&#772;</i>)<sup>2</sup>]"))),
    .pex_doc_where(list(math("n", "<i>n</i>"), " = ", format(replicate$n), ", the number of runs"),
                   list(math("x_r", "<i>x</i><sub><i>r</i></sub>"), " = the result of run ", r)),
    list(.pex_doc_p("A coefficient of variation that stays large with the largest number of ",
                    "patients shows a result that needs more patients. The ICER, a ratio of ",
                    "two differences, varies the most.")))
}

# `evsi` lists the values of studies estimated from the PSA (pex_evsi()), and
# `enbs` their net benefits (pex_enbs()); `evppi_se` is TRUE when the EVPPIs
# have standard errors.
.pex_methods_psa <- function(model, psa, wtp, population, evsi = NULL, enbs = NULL,
                             evppi_se = FALSE) {
  s <- model$settings
  money <- function(x) .pex_money(x, s$currency)
  math <- .pex_doc_math
  code <- .pex_doc_code
  eq <- .pex_doc_eq
  where <- .pex_doc_where
  comparator <- .pex_comparator(model)
  several <- nrow(model$strategies) > 1L
  p <- psa$model$parameters
  k <- sum(p$dist != "fixed")
  named <- any(!p$dist %in% c("fixed", "samples"))
  sizes <- .pex_samples_sizes(psa$model)
  n_sim <- format(psa$n_sim, big.mark = ",")
  i <- math("i", "<i>i</i>")
  j <- math("j", "<i>j</i>")
  mu <- math("\\mu", "&mu;")
  sigma <- math("\\sigma", "&sigma;")
  nmb_i <- "\\mathrm{NMB}^{(i)}_j(\\lambda)"
  dists <- list(
    normal = list("Normal: mean ", mu, " and standard deviation ", sigma, "."),
    lognormal = list("Lognormal: the logarithm of the parameter is normal with mean ",
                     math("\\log \\mu", "log &mu;"), " and standard deviation ", sigma,
                     " (the SE on the log scale), so ", mu, " is the median."),
    beta = list("Beta: shape parameters ",
                math("\\alpha = \\mu \\left(\\mu (1 - \\mu) / \\sigma^2 - 1\\right)",
                     "&alpha; = &mu;(&mu;(1 &minus; &mu;)/&sigma;<sup>2</sup> &minus; 1)"),
                " and ", math("\\beta = \\alpha (1 - \\mu) / \\mu", "&beta; = &alpha;(1 &minus; &mu;)/&mu;"),
                ", by the method of moments."),
    gamma = list("Gamma: shape ", math("a = \\mu^2 / \\sigma^2", "<i>a</i> = &mu;<sup>2</sup>/&sigma;<sup>2</sup>"),
                 " and scale ", math("b = \\sigma^2 / \\mu", "<i>b</i> = &sigma;<sup>2</sup>/&mu;"),
                 ", by the method of moments."),
    uniform = list("Uniform: from the minimum to the maximum (Uncertainty under Inputs)."),
    triangular = list("Triangular: from the minimum to the maximum, with its mode at ", mu, "."),
    truncnormal = list("Truncated normal: a normal distribution with mean ", mu,
                       " and standard deviation ", sigma, " cut at the minimum and the ",
                       "maximum (Uncertainty under Inputs; a bound left out is none), drawn ",
                       "through its quantile function, so its mean is ", mu, " only if the ",
                       "bounds are symmetric about it."),
    truncgamma = list("Truncated gamma: a gamma distribution with mean ", mu, " and standard ",
                      "error ", sigma, " (shape and scale by the method of moments) cut at the ",
                      "minimum and the maximum, drawn through its quantile function."),
    shiftedgamma = list("Shifted gamma: the minimum plus a gamma distribution with mean ", mu,
                        " less the minimum and standard error ", sigma, " (item 230)."),
    shiftedlognormal = list("Shifted lognormal: the minimum plus a lognormal distribution ",
                            "with median ", mu, " less the minimum and standard deviation ",
                            sigma, " on the log scale (item 230)."),
    trunclognormal = list("Truncated lognormal: a lognormal distribution with median ", mu,
                          " and standard deviation ", sigma, " on the log scale cut at the ",
                          "minimum and the maximum, drawn through its quantile function."),
    pert = list("Beta-PERT: from the minimum ", math("a", "<i>a</i>"), " to the maximum ",
                math("b", "<i>b</i>"), ", with its mode at ", mu, ": ",
                math("a", "<i>a</i>"), " plus ", math("b - a", "<i>b</i> &minus; <i>a</i>"),
                " times a beta variable of shapes ",
                math("1 + 4(\\mu - a)/(b - a)",
                     "1 + 4(&mu; &minus; <i>a</i>)/(<i>b</i> &minus; <i>a</i>)"),
                " and ",
                math("1 + 4(b - \\mu)/(b - a)",
                     "1 + 4(<i>b</i> &minus; &mu;)/(<i>b</i> &minus; <i>a</i>)"),
                ", whose mean is ", math("(a + 4\\mu + b)/6", "(<i>a</i> + 4&mu; + <i>b</i>)/6"),
                "."),
    dirichlet = list("Dirichlet (Probabilities drawn together, under Inputs): the ",
                     "probabilities of a group were drawn together, with parameters ",
                     math("\\alpha_p = n \\mu_p / \\textstyle\\sum_q \\mu_q",
                          paste0("&alpha;<sub><i>p</i></sub> = <i>n</i> &mu;<sub><i>p</i></sub>",
                                 " / &sum;<sub><i>q</i></sub> &mu;<sub><i>q</i></sub>")),
                     " for the values ", mu, " of the group and ", math("n", "<i>n</i>"),
                     " the total of its counts: each took the quantile function of a gamma ",
                     "distribution of shape ", math("\\alpha_p", "&alpha;<sub><i>p</i></sub>"),
                     ", and the draws of a sample were divided by their sum, so that each ",
                     "sample of the group added up to 1 and each probability had mean ", mu,
                     " and a beta distribution."))
  used <- names(dists)[names(dists) %in% p$dist]
  out <- c(
    list(.pex_doc_h(3, "Probabilistic sensitivity analysis")),
    .pex_methods_psa_scenario(psa),
    list(.pex_doc_p("The probabilistic sensitivity analysis drew ", n_sim, " samples of ",
                    if (k == 1L) "the one parameter" else paste("the", k, "parameters"),
                    " with a distribution (Distribution and Uncertainty under Inputs), ",
                    if (is.null(psa$seed)) "without a seed" else
                      list("with seed ", format(psa$seed, scientific = FALSE), " (",
                           code("set.seed()"), " in R)"),
                    ", and ran the model once with each sample.",
                    if (identical(psa$sampling, "sobol")) {
                      paste0(" The uniform numbers behind the samples were Sobol points ",
                             "with the direction numbers of Joe and Kuo (2008), each ",
                             "parameter's shifted by a random 31-bit number (a random ",
                             "digital shift), so that the samples spread evenly over every ",
                             "parameter and pair of parameters and their means were ",
                             "unbiased.")
                    },
                    if (identical(psa$sampling, "latin")) {
                      paste0(" The samples formed a Latin hypercube (McKay, Beckman and ",
                             "Conover, 1979): for each parameter, the interval from 0 to 1 ",
                             "was split into ", n_sim, " equal parts, each sample took a ",
                             "uniform random number in one of them, and the parts were in a ",
                             "random order of their own for each parameter, so that each ",
                             "distribution was covered evenly.")
                    },
                    if (identical(psa$sampling, "antithetic")) {
                      paste0(" The samples came in antithetic pairs: each uniform random ",
                             "number was followed by one minus it, for every parameter at ",
                             "once, so that the errors of each pair largely cancel in the ",
                             "means.")
                    },
                    if (named) {
                      list(" Each value ", if (length(sizes) > 0L) {
                        "of a parameter with a named distribution "
                      }, "was drawn by inverse transform sampling, from a uniform random number:")
                    })),
    if (named) {
      c(list(eq(paste0("x^{(i)}_p = F_p^{-1}\\left(u^{(i)}_p\\right), \\qquad ",
                       "u^{(i)}_p \\sim \\mathrm{U}(0, 1)"),
                paste0("<i>x</i><sup>(<i>i</i>)</sup><sub><i>p</i></sub> = <i>F</i><sub><i>p</i>",
                       "</sub><sup>&minus;1</sup>(<i>u</i><sup>(<i>i</i>)</sup><sub><i>p</i>",
                       "</sub>), &emsp; <i>u</i><sup>(<i>i</i>)</sup><sub><i>p</i></sub> ~ ",
                       "U(0, 1)"))),
        where(list(math("x^{(i)}_p", "<i>x</i><sup>(<i>i</i>)</sup><sub><i>p</i></sub>"),
                   " = the value of parameter ", math("p", "<i>p</i>"), " in sample ", i),
              list(math("F_p^{-1}", "<i>F</i><sub><i>p</i></sub><sup>&minus;1</sup>"),
                   " = the quantile function of its distribution")))
    },
    if (length(used) > 0L) {
      list(.pex_doc_p("With ", mu, " the value of a parameter and ", sigma, " its SE, the ",
                      "distributions were:"),
           do.call(.pex_doc_ul, dists[used]))
    },
    if (length(sizes) > 0L) {
      N <- psa$n_sim
      num <- \(x) formatC(x, format = "d", big.mark = ",")
      list(.pex_doc_p("The parameters of a set of samples (Samples for the PSA, under Inputs) ",
                      "took the values of one of its samples together, so they kept the ",
                      "correlations of the samples. The samples of each set were taken as the ",
                      code("custom()"), " distribution of the hesim package takes them:"),
           do.call(.pex_doc_ul, lapply(names(sizes), function(set) {
             n <- sizes[[set]]
             paste0(set, " (", num(n), " samples, ",
                    if (n < N) {
                      paste0("fewer than the PSA's ", num(N), "): samples drawn at random with ",
                             "replacement, so some were used more than once.")
                    } else if (n > N) {
                      paste0("more than the PSA's ", num(N), "): ", num(N), " of its samples ",
                             "drawn at random without replacement.")
                    } else {
                      paste0("as many as the PSA): each sample of the PSA took the sample of ",
                             "the set with the same number.")
                    })
           })))
    })
  cs <- psa$model$constraints
  if (!is.null(cs) && nrow(cs) > 0L) {
    out <- c(out, list(.pex_doc_p(
      "Every sample kept ", if (nrow(cs) == 1L) "the order " else "the orders ",
      paste(paste(cs$lower, "\u2264", cs$upper), collapse = ", "),
      ": a sample that broke one was drawn again, all its drawn parameters with new ",
      "independent uniform numbers, until it kept them, so that the samples came from the ",
      "parameters' joint distribution restricted to the orders (rejection sampling).")))
  }
  cr <- psa$model$correlations
  if (nrow(cr) > 0L) {
    out <- c(out,
             list(.pex_doc_p("The ", if (nrow(cr) == 1L) "correlation" else
               paste(nrow(cr), "correlations"), " between parameters (under Inputs) ",
               if (nrow(cr) == 1L) "was" else "were", " imposed with a Gaussian copula, as in ",
               "the heemod package: the uniform numbers of the correlated parameters were ",
               "turned into standard normal scores, multiplied by the Cholesky factor of their ",
               "correlation matrix and turned back into uniform numbers before the quantile ",
               "functions:"),
               eq("\\tilde u^{(i)} = \\Phi\\left(\\Phi^{-1}\\left(u^{(i)}\\right) U\\right), \\qquad U^\\top U = R",
                  paste0("<i>u&#771;</i><sup>(<i>i</i>)</sup> = &Phi;(&Phi;<sup>&minus;1</sup>(",
                         "<i>u</i><sup>(<i>i</i>)</sup>) <i>U</i>), &emsp; <i>U</i><sup>T</sup>",
                         "<i>U</i> = <i>R</i>"))),
             where(list(math("u^{(i)}", "<i>u</i><sup>(<i>i</i>)</sup>"), " = the uniform numbers ",
                        "of the correlated parameters in sample ", i, ", a row vector, and ",
                        math("\\Phi", "&Phi;"), " the standard normal distribution function"),
                   list(math("R", "<i>R</i>"), " = their correlation matrix, and ",
                        math("U", "<i>U</i>"), " its upper triangular Cholesky factor")),
             list(if (any(cr$kind == "rank")) {
               .pex_doc_p("The correlations between normal scores held exactly for normal ",
                          "parameters, between the logarithms of lognormal ones and between ",
                          "the normal scores of the others. Each rank correlation ",
                          math("\\rho", "<i>&rho;</i>"), " was first turned into the ",
                          "correlation of normal scores that gives it, ",
                          math("2 \\sin(\\pi \\rho / 6)",
                               "2 sin(&pi;<i>&rho;</i>/6)"),
                          ", so those pairs had exactly the given rank (Spearman) ",
                          "correlations, whatever their distributions.")
             } else {
               .pex_doc_p("Normal parameters then had exactly the given correlations, ",
                          "lognormal ones between their logarithms, and the others between ",
                          "their normal scores.")
             }))
  }
  if (!several) {
    return(c(out, list(.pex_doc_p("Intervals were the 2.5th and 97.5th percentiles of the ",
                                  "samples. With one strategy, there was nothing to compare."))))
  }
  targets <- .pex_evppi_targets(model, psa$n_sim)
  groups <- setdiff(names(targets$targets), "")
  # pex_evppi() regresses a group on its parameters whose samples vary: five
  # or more by a Gaussian process (D93), two to four by a tensor product of
  # splines, and one or none as a single parameter.
  sizes <- vapply(targets$targets[groups], \(g) length(.pex_evppi_varying(psa$params, g)), 0L)
  tensor <- any(sizes >= 2L & sizes <= 4L)
  gp <- any(sizes > 4L)
  left_out <- targets$left_out
  nmb <- math(nmb_i, paste0("NMB<sup>(<i>i</i>)</sup><sub><i>j</i></sub>(&lambda;)"))
  sum_i <- "\\frac{1}{n} \\sum_{i=1}^{n}"
  sum_i_html <- "(1/<i>n</i>) &sum;<sub><i>i</i>=1</sub><sup><i>n</i></sup>"
  c(out,
    list(.pex_doc_p("Intervals were the 2.5th and 97.5th percentiles of the samples. ",
                    "Cost-effectiveness planes showed the incremental costs and QALYs of each ",
                    "strategy against ", comparator, " in each sample."),
         .pex_doc_p("Acceptability curves gave the share of the samples in which each strategy ",
                    "had the highest net monetary benefit (ties went to the strategy listed ",
                    "first), at ", length(wtp), " thresholds ", math("\\lambda", "&lambda;"),
                    " from ", money(min(wtp)), " to ", money(max(wtp)), " per QALY:"),
         eq(paste0(nmb_i, " = \\lambda\\, Q^{(i)}_j - C^{(i)}_j"),
            paste0("NMB<sup>(<i>i</i>)</sup><sub><i>j</i></sub>(&lambda;) = &lambda; <i>Q</i><sup>",
                   "(<i>i</i>)</sup><sub><i>j</i></sub> &minus; <i>C</i><sup>(<i>i</i>)</sup><sub>",
                   "<i>j</i></sub>")),
         eq(paste0("P_j(\\lambda) = ", sum_i, " \\mathbf{1}\\left[j = \\arg\\max_k ",
                   "\\mathrm{NMB}^{(i)}_k(\\lambda)\\right]"),
            paste0("<i>P</i><sub><i>j</i></sub>(&lambda;) = ", sum_i_html, " <b>1</b>[<i>j</i> ",
                   "= arg max<sub><i>k</i></sub> NMB<sup>(<i>i</i>)</sup><sub><i>k</i></sub>",
                   "(&lambda;)]"))),
    where(list(nmb, " = the net monetary benefit of strategy ", j, " in sample ", i, ", from ",
               "its QALYs ", math("Q^{(i)}_j", "<i>Q</i><sup>(<i>i</i>)</sup><sub><i>j</i></sub>"),
               " and costs ", math("C^{(i)}_j", "<i>C</i><sup>(<i>i</i>)</sup><sub><i>j</i></sub>")),
          list(math("\\arg\\max_k", "arg max<sub><i>k</i></sub>"), " = the strategy with the ",
               "highest net monetary benefit in the sample, the first listed if several tie, ",
               "and ", math("\\mathbf{1}[\\cdot]", "<b>1</b>[&middot;]"), " = 1 when its ",
               "condition holds and 0 otherwise"),
          list(math("n", "<i>n</i>"), " = ", n_sim, ", the number of samples")),
    list(.pex_doc_p("The expected loss of each strategy (Alarid-Escudero et al., 2019) was the ",
                    "net monetary benefit given up, on average over the samples, by choosing it ",
                    "rather than the best strategy of each sample. The strategy with the lowest ",
                    "expected loss is optimal, and its loss is the expected value of perfect ",
                    "information (EVPI):"),
         eq(paste0("\\mathrm{EL}_j(\\lambda) = ", sum_i, " \\left(\\max_k ",
                   "\\mathrm{NMB}^{(i)}_k(\\lambda) - ", nmb_i, "\\right)"),
            paste0("EL<sub><i>j</i></sub>(&lambda;) = ", sum_i_html, " (max<sub><i>k</i></sub> ",
                   "NMB<sup>(<i>i</i>)</sup><sub><i>k</i></sub>(&lambda;) &minus; NMB<sup>(<i>i",
                   "</i>)</sup><sub><i>j</i></sub>(&lambda;))")),
         eq(paste0("\\mathrm{EVPI}(\\lambda) = ", sum_i, " \\max_j ", nmb_i, " - \\max_j ",
                   sum_i, " ", nmb_i),
            paste0("EVPI(&lambda;) = ", sum_i_html, " max<sub><i>j</i></sub> NMB<sup>(<i>i</i>)",
                   "</sup><sub><i>j</i></sub>(&lambda;) &minus; max<sub><i>j</i></sub> ",
                   sum_i_html, " NMB<sup>(<i>i</i>)</sup><sub><i>j</i></sub>(&lambda;)")),
         .pex_doc_p("The expected value of partial perfect information (EVPPI) at ",
                    money(s$wtp), " per QALY was estimated for each parameter with a ",
                    "distribution",
                    if (length(groups) > 0L) {
                      paste0(" and for the group", if (length(groups) > 1L) "s",
                             " of parameters ", .pex_and(groups))
                    },
                    ", from the samples by regression (Strong, Oakley and Brennan, 2014): the ",
                    "incremental net monetary benefit of each strategy against ", comparator,
                    " was regressed on the parameter",
                    if (length(groups) > 0L) " (or on the parameters of the group)",
                    ", and the fitted values estimate its expected value given the parameter:"),
         eq(paste0("\\mathrm{EVPPI}_\\phi = ", sum_i, " \\max_j \\hat g_j\\left(\\phi^{(i)}\\right)",
                   " - \\max_j ", sum_i, " \\hat g_j\\left(\\phi^{(i)}\\right)"),
            paste0("EVPPI<sub>&phi;</sub> = ", sum_i_html, " max<sub><i>j</i></sub> <i>g&#770;</i>",
                   "<sub><i>j</i></sub>(&phi;<sup>(<i>i</i>)</sup>) &minus; max<sub><i>j</i></sub> ",
                   sum_i_html, " <i>g&#770;</i><sub><i>j</i></sub>(&phi;<sup>(<i>i</i>)</sup>)"))),
    where(list(math("\\phi^{(i)}", "&phi;<sup>(<i>i</i>)</sup>"), " = the value of the ",
               "parameter", if (length(groups) > 0L) ", or of the parameters of the group,",
               " in sample ", i),
          list(math("\\hat g_j", "<i>g&#770;</i><sub><i>j</i></sub>"), " = the fitted ",
               "incremental net monetary benefit of strategy ", j, ", with ",
               math("\\hat g_0 = 0", "<i>g&#770;</i><sub>0</sub> = 0"), " for the comparator")),
    list(.pex_doc_p("The regression was a penalised cubic regression spline with 10 knots, or ",
                    "a straight line, whichever had the lower generalised cross-validation ",
                    "score with a factor of 1.4 on the degrees of freedom (as ",
                    code("mgcv::gam()"), " with ", code("bs = \"cr\""), " and ",
                    code("gamma = 1.4"), ")",
                    if (tensor) {
                      paste0("; a group", if (gp) " of two to four parameters",
                             " was regressed on the tensor product of its parameters' ",
                             "splines, with 5 knots each (4 with four parameters)")
                    },
                    if (gp) {
                      list(if (tensor) ", and " else "; ",
                           "a group of five or more by Gaussian process regression with a ",
                           "linear mean, squared exponential correlations and a nugget, ",
                           "each parameter rescaled to 0 to 1 (as ", code("voi::evppi()"),
                           " does with ", code("method = \"gp\""), ")",
                           if (psa$n_sim > 5000) ", from the first 5,000 samples")
                    },
                    ". A single parameter with fewer than 10 distinct values in the samples ",
                    "had one knot per value, and one with fewer than 4 was fitted by the mean ",
                    "at each value. A parameter whose knots were more than a million times ",
                    "further apart in one place than in another (spread over many orders of ",
                    "magnitude) had its spline built on the ranks of its values. The estimates ",
                    "vary with the samples."),
         if (nrow(left_out) > 0L) {
           .pex_doc_p(paste0("The group ", left_out$group, " (", left_out$parameters,
                             " parameters) was left out: it needs at least ",
                             format(left_out$samples, big.mark = ","), " samples, and the ",
                             "analysis had ", n_sim, ".", collapse = " "))
         }),
    .pex_methods_evsi(c(evsi, enbs), comparator, money),
    .pex_methods_se(psa, c(evsi, enbs), evppi_se, gp),
    list(.pex_doc_p(if (population == 1) "The values of information were per person." else
           paste0("The values of information were for a population of ",
                  .pex_fmt(population, 0), " people: the values per person times the ",
                  "population (Rothery et al., 2020)."))),
    .pex_methods_enbs(enbs, population, s$currency),
    list(.pex_doc_p("Convergence was shown by the mean incremental net monetary benefit of ",
                    "each strategy against ", comparator, " at ", money(s$wtp), " per QALY as ",
                    "samples were added, with its 95% Monte Carlo interval (the mean plus or ",
                    "minus 1.96 standard errors).")))
}

# The studies of results of pex_evsi() and pex_enbs() (D106, D107), each once
# (a study given twice, as a value and as a net benefit, has the same sizes,
# design, parameters, standard deviation, threshold and seed), and whether
# each has standard errors (in either result, D108).
.pex_methods_studies <- function(evsi) {
  same <- lapply(evsi, \(e) c(list(e$n), attributes(e)[c("design", "parameters", "sd", "wtp",
                                                          "seed")]))
  first <- vapply(same, \(x) Position(\(y) identical(x, y), same), integer(1))
  given <- vapply(evsi, \(e) !is.null(e[["se"]]), logical(1))
  keep <- which(first == seq_along(evsi))
  list(studies = evsi[keep], se = vapply(keep, \(k) any(given[first == k]), logical(1)))
}

# The value of each study estimated from the PSA by pex_evsi() (D106): the
# regression, how the statistic of each design used was simulated, the random
# numbers and a table of the studies, which says which have standard errors
# when only some have them. `evsi` may also hold results of pex_enbs()
# (D107), whose studies are described in the same way; a study given twice is
# described once. NULL without studies.
.pex_methods_evsi <- function(evsi, comparator, money) {
  if (length(evsi) == 0L) return(NULL)
  found <- .pex_methods_studies(evsi)
  evsi <- found$studies
  math <- .pex_doc_math
  code <- .pex_doc_code
  i <- math("i", "<i>i</i>")
  j <- math("j", "<i>j</i>")
  m <- math("m", "<i>m</i>")
  u <- math("u^{(i)}", "<i>u</i><sup>(<i>i</i>)</sup>")
  designs <- vapply(evsi, attr, "", "design")
  counts <- any(designs %in% c("binary", "trial_binary"))
  means <- any(designs %in% c("normal_known", "trial_normal"))
  events <- any(designs == "poisson")
  gammas <- any(designs == "gamma_known")
  times <- any(designs %in% c("survival", "trial_survival"))
  trial <- any(designs %in% c("trial_binary", "trial_normal"))
  seeds <- lapply(evsi, attr, "seed")
  sum_i <- "\\frac{1}{n} \\sum_{i=1}^{n}"
  sum_i_html <- "(1/<i>n</i>) &sum;<sub><i>i</i>=1</sub><sup><i>n</i></sup>"
  g_t <- "\\hat g_j\\left(T^{(i)}\\right)"
  g_t_html <- "<i>g&#770;</i><sub><i>j</i></sub>(<i>T</i><sup>(<i>i</i>)</sup>)"
  studies <- data.frame(
    Study = unname(.pex_evsi_labels[designs]),
    Parameters = vapply(evsi, \(e) paste(attr(e, "parameters"), collapse = ", "), ""),
    # Without thousands separators, which would read as separators of sizes.
    People = vapply(evsi, function(e) {
      paste0(paste(format(e$n, scientific = FALSE, trim = TRUE), collapse = ", "),
             if (.pex_study_groups(e) == 2) " per group",
             if (attr(e, "design") %in% .pex_evsi_followup_designs) {
               paste0(", each followed for ", .pex_num_label(attr(e, "followup"), 6),
                      if (attr(e, "followup") == 1) " year" else " years")
             },
             if (attr(e, "design") == "trial_survival") {
               paste0(", comparator's event rate ", .pex_num_label(attr(e, "rate"), 6),
                      " per year")
             })
    }, ""),
    `Standard deviation` = vapply(evsi, function(e) {
      if (is.null(attr(e, "sd"))) "-" else .pex_num_label(attr(e, "sd"), 6)
    }, ""),
    Threshold = vapply(evsi, \(e) money(attr(e, "wtp")), ""),
    Seed = vapply(seeds, \(x) if (is.null(x)) "none" else format(x, scientific = FALSE), ""),
    check.names = FALSE)
  some_se <- length(unique(found$se)) > 1L
  if (some_se) studies[["Standard errors"]] <- ifelse(found$se, "yes", "no")
  k <- nrow(studies)
  c(list(.pex_doc_p("The expected value of sample information (EVSI) of ",
                    if (k == 1L) "the study" else paste("the", k, "studies"), " below was ",
                    "estimated from the samples by regression (Strong, Oakley, Brennan and ",
                    "Breeze, 2015): for each sample, the study's data were simulated from the ",
                    "sample's values of the parameters it informs and summed up in a statistic ",
                    "that holds all their information, and the incremental net monetary benefit ",
                    "of each strategy against ", comparator, " was regressed on the statistic as ",
                    "for the EVPPI",
                    if (trial) {
                      paste(" (on the statistics of the two groups of a trial as on a group of",
                            "two parameters)")
                    },
                    ":"),
         .pex_doc_eq(paste0("\\mathrm{EVSI} = ", sum_i, " \\max_j ", g_t, " - \\max_j ", sum_i,
                            " ", g_t),
                     paste0("EVSI = ", sum_i_html, " max<sub><i>j</i></sub> ", g_t_html,
                            " &minus; max<sub><i>j</i></sub> ", sum_i_html, " ", g_t_html))),
    .pex_doc_where(
      list(math("T^{(i)}", "<i>T</i><sup>(<i>i</i>)</sup>"), " = the study's statistic in ",
           "sample ", i, ", drawn by inverse transform sampling from a uniform random number ",
           u, " (one for each group of a trial): ",
           if (counts) {
             list("for a count, the number of people with an event among ", m, ", ",
                  math("F^{-1}_{m,\\,p^{(i)}}\\left(u^{(i)}\\right)",
                       paste0("<i>F</i><sup>&minus;1</sup><sub><i>m</i>, <i>p</i><sup>(<i>i</i>)",
                              "</sup></sub>(<i>u</i><sup>(<i>i</i>)</sup>)")),
                  ", the quantile function of the binomial distribution with ", m, " people and ",
                  "the probability's value ", math("p^{(i)}", "<i>p</i><sup>(<i>i</i>)</sup>"),
                  " in sample ", i)
           },
           if (counts && (means || events || gammas)) "; ",
           if (means) {
             list("for a measurement, the mean of ", m, " measurements with standard deviation ",
                  math("\\sigma", "&sigma;"), ", ",
                  math(paste("\\theta^{(i)} + \\frac{\\sigma}{\\sqrt{m}}\\,",
                             "\\Phi^{-1}\\left(u^{(i)}\\right)"),
                       paste0("&theta;<sup>(<i>i</i>)</sup> + (&sigma;/&radic;<i>m</i>) ",
                              "&Phi;<sup>&minus;1</sup>(<i>u</i><sup>(<i>i</i>)</sup>)")),
                  ", with ", math("\\theta^{(i)}", "&theta;<sup>(<i>i</i>)</sup>"), " the ",
                  "parameter's value in sample ", i, " and ", math("\\Phi", "&Phi;"), " the ",
                  "standard normal distribution function")
           },
           if (means && (events || gammas)) "; ",
           if (events) {
             list("for events, the number among ", m, " people followed for ",
                  math("f", "<i>f</i>"), " years each, ",
                  math("F^{-1}_{m f \\lambda^{(i)}}\\left(u^{(i)}\\right)",
                       paste0("<i>F</i><sup>&minus;1</sup><sub><i>m f</i> &lambda;<sup>(<i>i",
                              "</i>)</sup></sub>(<i>u</i><sup>(<i>i</i>)</sup>)")),
                  ", the quantile function of the Poisson distribution with mean ",
                  math("m f \\lambda^{(i)}", "<i>m f</i> &lambda;<sup>(<i>i</i>)</sup>"),
                  ", with ", math("\\lambda^{(i)}", "&lambda;<sup>(<i>i</i>)</sup>"),
                  " the rate's value per year in sample ", i)
           },
           if (events && gammas) "; ",
           if (gammas) {
             list("for a positive measurement such as a cost, the mean of ", m,
                  " gamma-distributed measurements with mean ",
                  math("\\theta^{(i)}", "&theta;<sup>(<i>i</i>)</sup>"),
                  " and standard deviation ", math("\\sigma", "&sigma;"),
                  ", drawn from the gamma distribution with shape ",
                  math("m \\left(\\theta^{(i)}\\right)^2 / \\sigma^2",
                       "<i>m</i> (&theta;<sup>(<i>i</i>)</sup>)<sup>2</sup> / &sigma;<sup>2</sup>"),
                  " and rate ",
                  math("m \\, \\theta^{(i)} / \\sigma^2",
                       "<i>m</i> &theta;<sup>(<i>i</i>)</sup> / &sigma;<sup>2</sup>"),
                  " by its quantile function")
           },
           if ((counts || means || events || gammas) && times) "; ",
           if (times) {
             list("for a time to an event, the estimated logarithm of the rate ",
                  math("\\lambda^{(i)}", "&lambda;<sup>(<i>i</i>)</sup>"),
                  " (or, in a trial of two groups, of the hazard ratio) among ", m,
                  " people followed for ", math("f", "<i>f</i>"), " years, ",
                  math("\\log \\lambda^{(i)} + \\Phi^{-1}\\left(u^{(i)}\\right) / \\sqrt{d}",
                       paste0("log &lambda;<sup>(<i>i</i>)</sup> + &Phi;<sup>&minus;1</sup>",
                              "(<i>u</i><sup>(<i>i</i>)</sup>) / &radic;<i>d</i>")),
                  ", with ", math("d = m \\left(1 - e^{-\\lambda^{(i)} f}\\right)",
                                  paste0("<i>d</i> = <i>m</i> (1 &minus; <i>e</i><sup>&minus;",
                                         "&lambda;<sup>(<i>i</i>)</sup> <i>f</i></sup>)")),
                  " the events expected (in a trial, the variance ",
                  math("1/d_0 + 1/d_1", "1/<i>d</i><sub>0</sub> + 1/<i>d</i><sub>1</sub>"),
                  " of the two groups' expected events in place of ",
                  math("1/d", "1/<i>d</i>"), "), the large-sample distribution of the ",
                  "exponential model's estimate")
           }),
      list(math("\\hat g_j", "<i>g&#770;</i><sub><i>j</i></sub>"), " = the fitted incremental ",
           "net monetary benefit of strategy ", j, " given the statistic, with ",
           math("\\hat g_0 = 0", "<i>g&#770;</i><sub>0</sub> = 0"), " for the comparator"),
      list(m, " = the number of people in the study (in each group of a trial)")),
    list(.pex_doc_p("The uniform numbers were the same for every number of people, so that the ",
                    "sizes were compared on the same data, and followed those of the PSA: after ",
                    code("set.seed()"), " with the study's seed (in the table), as many were ",
                    "skipped as the PSA had samples times parameters, so that the study's data ",
                    "were independent of the parameters' values.",
                    if (any(vapply(seeds, is.null, logical(1)))) {
                      " A study without a seed continued the session's random numbers instead."
                    }),
         if (any(designs == "trial_binary")) {
           .pex_doc_p("When the count of one group of a trial took fewer than five distinct ",
                      "values in the samples, the net benefit was regressed on the other count ",
                      "separately for each of its values.")
         },
         .pex_doc_table(studies, if (some_se) "llllrll" else "llllrl",
                        caption = "Studies of the expected value of sample information",
                        code = 2L)))
}

# How the standard errors of the EVPPIs (when `evppi_se` is TRUE) and of the
# EVSI of the studies in `evsi` that have them were estimated (D108), as in
# .pex_methods_evsi() for the studies. NULL when none has them.
.pex_methods_se <- function(psa, evsi, evppi_se, gp = FALSE) {
  found <- .pex_methods_studies(evsi)
  k <- sum(found$se)
  if (!evppi_se && k == 0L) return(NULL)
  studies <- if (k > 0L) {
    paste("the EVSI of", if (length(found$se) == 1L) "the study" else if (all(found$se))
      "each study" else "the studies so marked in the table")
  }
  # The seeds of the estimates with standard errors: the PSA's for the
  # EVPPIs, a study's for its EVSI.
  seeds <- c(if (evppi_se) list(psa$seed), lapply(found$studies[found$se], attr, "seed"))
  unseeded <- vapply(seeds, is.null, logical(1))
  code <- .pex_doc_code
  list(.pex_doc_p(
    "The standard error of ", paste(c(if (evppi_se) "each EVPPI", studies), collapse = " and of "),
    " was estimated as in Strong, Oakley and Brennan (2014), as ", code("voi::evppi()"), " and ",
    code("voi::evsi()"), " do with ", code("se = TRUE"), ": 1,000 sets of each regression's ",
    "coefficients were drawn from their approximate posterior distribution, normal with the ",
    "fitted coefficients as mean and their covariance given the fit's penalties and residual ",
    "variance, and the standard error was the standard deviation of the values of information ",
    "that the sets' fitted values gave.",
    if (evppi_se && gp) {
      " A group of five or more parameters, a Gaussian process, had no standard error."
    },
    if (!all(unseeded)) {
      list(" The draws of each estimate started from the same random numbers, those after ",
           "the PSA's samples", if (k > 0L) " (and after a study's data, for its EVSI)",
           " following ", code("set.seed()"), " with the PSA's seed",
           if (k > 0L) " (the study's, for its EVSI)", ", so that they could be reproduced.")
    },
    if (any(unseeded)) " Without a seed, the draws continued the session's random numbers.",
    " The standard errors show how precisely the samples determine the regressions, not the ",
    "estimates' bias."))
}

# The net benefit of each study from pex_enbs() (D107), for the `population`
# of the values of information: the equation, how the best size was chosen
# and a table of the studies' costs. NULL without one.
.pex_methods_enbs <- function(enbs, population, currency) {
  if (length(enbs) == 0L) return(NULL)
  math <- .pex_doc_math
  trial <- any(vapply(enbs, \(e) isTRUE(.pex_study_groups(e) == 2), logical(1)))
  study <- c(.pex_evsi_labels, given = "Estimated elsewhere")
  cost <- \(e, a) .pex_cost_text(attr(e, a), currency)
  costs <- data.frame(
    Study = unname(study[vapply(enbs, attr, "", "design")]),
    Parameters = vapply(enbs, \(e) paste(attr(e, "parameters"), collapse = ", "), ""),
    `Cost to set up` = vapply(enbs, cost, "", "setup_cost"),
    `Cost per person` = vapply(enbs, cost, "", "cost_per_person"),
    check.names = FALSE)
  # Studies whose ENBS was smoothed over the sizes (D213), and how.
  smoothed <- vapply(enbs, \(e) !is.null(attr(e, "smooth")), logical(1))
  smooth_text <- list(paste0("by a penalised cubic regression spline of the ENBS on the ",
                             "logarithm of the size, with at most six knots at evenly spaced ",
                             "sizes and its penalty chosen by generalised cross-validation, ",
                             "as "),
                      .pex_doc_code("voi::enbs(smooth = TRUE)"),
                      " smooths it (with a thin plate spline of the size there)")
  # The costs' 95% intervals (D109), "-" for a known cost.
  uncertain <- any(vapply(enbs, \(e) !is.null(e[["enbs_sd"]]), logical(1)))
  known_se <- any(vapply(enbs, \(e) !is.null(e[["se"]]) && is.null(e[["enbs_sd"]]), logical(1)))
  if (uncertain) {
    interval <- function(e, a) {
      range <- attr(e, paste0(a, "_range"))
      if (is.null(range)) return("-")
      paste(.pex_cost_text(range[1L], currency), "to", .pex_cost_text(range[2L], currency))
    }
    costs[["95% interval of the setup cost"]] <- vapply(enbs, interval, "", "setup_cost")
    costs[["95% interval of the cost per person"]] <- vapply(enbs, interval, "",
                                                              "cost_per_person")
  }
  c(list(.pex_doc_p("The expected net benefit of sampling (ENBS) of each number of people in ",
                    if (length(enbs) == 1L) "the study" else "each study", " was its EVSI for ",
                    "the population less its cost (Ades, Lu and Claxton, 2004):"),
         .pex_doc_eq(paste0("\\mathrm{ENBS}(m) = N \\, \\mathrm{EVSI}(m) - (C + c",
                            if (trial) " \\, k", " \\, m)"),
                     paste0("ENBS(<i>m</i>) = <i>N</i> EVSI(<i>m</i>) &minus; (<i>C</i> + ",
                            "<i>c</i>", if (trial) " <i>k</i>", " <i>m</i>)"))),
    .pex_doc_where(
      list(math("N", "<i>N</i>"), " = the population of the values of information, ",
           .pex_fmt(population, 0), " people"),
      list(math("\\mathrm{EVSI}(m)", "EVSI(<i>m</i>)"), " = the EVSI per person of a study ",
           "of ", math("m", "<i>m</i>"), " people", if (trial) " (in each group of a trial)"),
      list(math("C", "<i>C</i>"), " = the cost of setting up the study"),
      list(math("c", "<i>c</i>"), " = the cost of each person in the study"),
      if (trial) {
        list(math("k", "<i>k</i>"), " = the number of groups: 2 for a trial and 1 otherwise")
      }),
    list(.pex_doc_p(if (all(smoothed)) {
                      list(paste0("The ENBS", if (length(enbs) > 1L) " of each study",
                                  " was smoothed over the sizes, "),
                           smooth_text,
                           paste0(". The best size was the whole number of people, from the ",
                                  "smallest size estimated to the largest, with the highest ",
                                  "smoothed ENBS, and the sizes whose smoothed ENBS was within ",
                                  "5% of the highest were reported as nearly as good, as the ",
                                  "estimates vary with the samples. "))
                    } else {
                      list(paste0("The best size was the size estimated with the highest ENBS ",
                                  "(the smallest of tied sizes), and the sizes whose ENBS was ",
                                  "within 5% of the highest were reported as nearly as good, ",
                                  "as the estimates vary with the samples. "),
                           if (any(smoothed)) {
                             list("For the studies whose ENBS was smoothed over the sizes, ",
                                  smooth_text,
                                  paste0(", the best size was the whole number of people with ",
                                         "the highest smoothed ENBS, and the sizes near it ",
                                         "were read off the same curve. "))
                           })
                    },
                    "A study was worth its cost only when its ENBS was above 0.",
                    if (!uncertain) " The costs were taken as known.",
                    if (known_se && !uncertain) {
                      " The standard error of an ENBS was that of its population EVSI."
                    } else if (known_se) {
                      paste(" Where the costs were known, the standard error of an ENBS was",
                            "that of its population EVSI.")
                    })),
    if (uncertain) .pex_methods_enbs_sd(trial),
    list(.pex_doc_table(costs, paste0("llrr", if (uncertain) "rr"),
                        caption = "Costs of the studies", code = 2L)))
}

# How the standard deviations of uncertain costs and of the ENBS, and the
# probability that a study was worth its cost, were worked out (D109), with
# `trial` TRUE when a study is a trial of two groups.
.pex_methods_enbs_sd <- function(trial) {
  math <- .pex_doc_math
  c(list(.pex_doc_p("A cost given as a 95% interval was taken as normal, with a standard ",
                    "deviation of the interval's width over 3.92. The costs and, where it had ",
                    "a standard error, the population EVSI were taken as independent, and the ",
                    "probability that a study was worth its cost was that of an ENBS above 0 ",
                    "under a normal distribution, as ", .pex_doc_code("voi::enbs()"),
                    " works it out (Jackson and Heath, 2024):"),
         .pex_doc_eq(paste0("P(m) = \\Phi\\left(\\frac{\\mathrm{ENBS}(m)}{\\sigma(m)}\\right), ",
                            "\\qquad \\sigma(m) = \\sqrt{N^2 \\, \\mathrm{SE}(m)^2 + ",
                            "\\sigma_C^2 + (\\sigma_c", if (trial) " \\, k", " \\, m)^2}"),
                     paste0("<i>P</i>(<i>m</i>) = &Phi;(ENBS(<i>m</i>) / &sigma;(<i>m</i>)), ",
                            "&emsp; &sigma;(<i>m</i>) = &radic;[<i>N</i><sup>2</sup> ",
                            "SE(<i>m</i>)<sup>2</sup> + &sigma;<sub><i>C</i></sub><sup>2</sup> + ",
                            "(&sigma;<sub><i>c</i></sub>", if (trial) " <i>k</i>",
                            " <i>m</i>)<sup>2</sup>]"))),
    .pex_doc_where(
      list(math("P(m)", "<i>P</i>(<i>m</i>)"), " = the probability that a study of ",
           math("m", "<i>m</i>"), " people", if (trial) " (in each group of a trial)",
           " was worth its cost"),
      list(math("\\Phi", "&Phi;"), " = the standard normal distribution function"),
      list(math("\\mathrm{SE}(m)", "SE(<i>m</i>)"), " = the standard error of ",
           math("\\mathrm{EVSI}(m)", "EVSI(<i>m</i>)"), ", 0 where it was not estimated"),
      list(math("\\sigma_C", "&sigma;<sub><i>C</i></sub>"),
           " = the standard deviation of the setup cost, 0 when it was known"),
      list(math("\\sigma_c", "&sigma;<sub><i>c</i></sub>"),
           " = the standard deviation of the cost per person, 0 when it was known")))
}

# The scenario of a PSA (D92): its changes and, for its changes of uniform
# parameters and of parameters drawn from sets of samples (D127), that the
# samples did not use them. NULL for the base case.
.pex_methods_psa_scenario <- function(psa) {
  if (is.null(psa$scenario)) return(NULL)
  code <- .pex_doc_code
  num <- \(v) .pex_num_label(v, 6)
  sc <- psa$model$scenarios
  rows <- sc[sc$scenario == psa$scenario, , drop = FALSE]
  ch <- .pex_scenario_changes(psa$model)
  uniform <- .pex_uniform_changes(psa$model, ch[ch$scenario == psa$scenario, , drop = FALSE])
  drawn <- .pex_samples_changes(psa$model, ch[ch$scenario == psa$scenario, , drop = FALSE])
  c(list(.pex_doc_p("The probabilistic sensitivity analysis was of a scenario, ", psa$scenario,
                    ": the base case with the changes below. A parameter whose value the ",
                    "scenario changed kept its distribution and standard error, centred on ",
                    "its value in the scenario (its mean; its median for lognormal and its ",
                    "mode for triangular and PERT distributions)."),
         .pex_doc_table(data.frame(Change = rows$input, Value = rows$value),
                        caption = "Changes of the scenario", code = 2L)),
    if (nrow(uniform) > 0L) {
      list(.pex_doc_p(lapply(seq_len(nrow(uniform)), function(i) {
        list(if (i > 1L) " ", "The scenario's value of ", code(uniform$parameter[i]), " (",
             num(uniform$value[i]), ") was not used: its uniform distribution was drawn from ",
             num(uniform$min[i]), " to ", num(uniform$max[i]), " whatever its value.")
      })))
    },
    if (nrow(drawn) > 0L) {
      list(.pex_doc_p(lapply(seq_len(nrow(drawn)), function(i) {
        list(if (i > 1L) " ", "The scenario's value of ", code(drawn$parameter[i]), " (",
             num(drawn$value[i]), ") was not used: it was drawn from the samples of the set ",
             drawn$set[i], " whatever its value.")
      })))
    })
}

# The severity of the condition (D223), when the analysis settings give the
# general population's expected QALYs: the QALY shortfall, NICE's weights and
# the weighted ICER, with the base case's values.
.pex_methods_severity <- function(res) {
  model <- res$model
  g <- model$analysis_settings$general_qalys
  if (!isTRUE(is.finite(g))) return(NULL)
  math <- .pex_doc_math
  out <- list(.pex_doc_h(2, "Severity of the condition"))
  sev <- tryCatch(pex_severity(res), error = function(e) conditionMessage(e))
  if (is.character(sev)) {
    return(c(out, list(.pex_doc_p(sub("^pex_severity\\(\\): ", "", sev),
                                  " The severity of the condition was not computed."))))
  }
  q_gen <- math("Q_{\\mathrm{gen}}", "<i>Q</i><sub>gen</sub>")
  q_cur <- math("Q_{\\mathrm{cur}}", "<i>Q</i><sub>cur</sub>")
  c(out, list(
    .pex_doc_p("The severity of the condition was measured by the QALY shortfall (NICE, 2022): ",
               "how many of the expected QALYs of the general population of the same age and ",
               "sex over the rest of their lives the people lose under current care (",
               sev$comparator, "):"),
    .pex_doc_eq(paste0("\\mathrm{AS} = Q_{\\mathrm{gen}} - Q_{\\mathrm{cur}}, \\qquad ",
                       "\\mathrm{PS} = \\frac{\\mathrm{AS}}{Q_{\\mathrm{gen}}}"),
                paste0("AS = <i>Q</i><sub>gen</sub> &minus; <i>Q</i><sub>cur</sub>, &emsp; ",
                       "PS = AS / <i>Q</i><sub>gen</sub>")),
    .pex_doc_where(
      list(q_gen, " = the expected QALYs of the general population, ", .pex_fmt(g, 3),
           " (discounted as the model's QALYs)"),
      list(q_cur, " = the QALYs per person of current care in the base case, ",
           .pex_fmt(sev$comparator_qalys, 3)),
      list(math("\\mathrm{AS}, \\mathrm{PS}", "AS, PS"), " = the absolute and the ",
           "proportional QALY shortfall, here ", .pex_fmt(sev$absolute, 3), " and ",
           .pex_fmt(sev$proportional, 3))),
    .pex_doc_p("The QALYs gained against current care were weighted ",
               .pex_severity_rule(sev$weights), " (the higher weight when the two shortfalls ",
               "differed); the weight was ", format(sev$weight), ". The weighted ICER of a ",
               "strategy was its incremental cost over its weighted incremental QALYs:"),
    .pex_doc_eq("\\mathrm{ICER}_w = \\frac{\\Delta C}{w\\, \\Delta Q}",
                "ICER<sub><i>w</i></sub> = &Delta;<i>C</i> / (<i>w</i> &Delta;<i>Q</i>)")))
}

.pex_methods_budget <- function(model, psa = NULL, scenarios = NULL) {
  b <- .pex_budget(model)
  if (nrow(b) == 0L) return(NULL)
  des <- model$type == "des"
  out <- list(.pex_doc_h(2, "Budget impact"))
  problem <- .pex_budget_problem(model, b)
  if (!is.null(problem)) {
    return(c(out, list(.pex_doc_p(problem, ", so the budget impact was not computed."))))
  }
  prevalent <- .pex_budget_has_prevalent(model)
  math <- .pex_doc_math
  y <- math("y", "<i>y</i>")
  j <- math("j", "<i>j</i>")
  raw <- model$budget
  bi <- list(math("B_y", "<i>B</i><sub><i>y</i></sub>"), " = the cost in year ", y, " with one ",
             "mix, and ", math("\\mathrm{BI}_y", "BI<sub><i>y</i></sub>"), " = the budget ",
             "impact of year ", y)
  equation <- if (model$type == "decision_tree") {
    c(list(.pex_doc_p("The budget impact (Sullivan et al., 2014) was the cost of each year of ",
                      "the people who started each strategy in that year, with the current mix ",
                      "of treatments and with the new mix. A decision tree has no time, so the ",
                      "costs of a strategy were counted in the year people start it:"),
           .pex_doc_eq(paste0("B_y = \\sum_{j} n_{y,j}\\, \\kappa_j, \\qquad \\mathrm{BI}_y = ",
                              "B^{\\mathrm{new}}_y - B^{\\mathrm{current}}_y"),
                       paste0("<i>B</i><sub><i>y</i></sub> = &sum;<sub><i>j</i></sub> <i>n</i>",
                              "<sub><i>y</i>,<i>j</i></sub> &kappa;<sub><i>j</i></sub>, &emsp; ",
                              "BI<sub><i>y</i></sub> = <i>B</i><sup>new</sup><sub><i>y</i></sub> ",
                              "&minus; <i>B</i><sup>current</sup><sub><i>y</i></sub>"))),
      .pex_doc_where(
        list(math("n_{y,j}", "<i>n</i><sub><i>y</i>,<i>j</i></sub>"), " = the people starting ",
             "strategy ", j, " in year ", y, " with one mix (the table below)"),
        list(math("\\kappa_j", "&kappa;<sub><i>j</i></sub>"), " = the cost per person of ",
             "strategy ", j, ", its expected cost under Calculations"),
        bi))
  } else {
    a <- math("a", "<i>a</i>")
    # A simulation's costs per patient come from its years (D168).
    kappa <- if (des) {
      list(math("\\kappa_{j,a}", "&kappa;<sub><i>j</i>,<i>a</i></sub>"), " = the ",
           "undiscounted cost per patient of strategy ", j, " in year ", a, " after starting ",
           "it: the simulated patients' mean cost in that year of the simulation, 0 after its ",
           "last event")
    } else {
      list(math("\\kappa_{j,a}", "&kappa;<sub><i>j</i>,<i>a</i></sub>"), " = the ",
           "undiscounted cost per person of strategy ", j, " in year ", a, " after starting it: ",
           "the costs of its cycles in that year, with the within-cycle correction and one-off ",
           "costs, a cycle across the end of a year shared between the two years in proportion ",
           "to its time in each")
    }
    c(list(.pex_doc_p("The budget impact (Sullivan et al., 2014) was the cost of each year, ",
                      "undiscounted, of the people who started each strategy in that year and ",
                      "in the years before, with the current mix of treatments and with the new ",
                      "mix. The people who started in a year followed the ",
                      if (des) "simulation" else "model", " from its start:"),
           .pex_doc_eq(paste0("B_y = \\sum_{j} \\sum_{x=1}^{y} n_{x,j}\\, \\kappa_{j,\\,y-x+1}, ",
                              "\\qquad \\mathrm{BI}_y = B^{\\mathrm{new}}_y - ",
                              "B^{\\mathrm{current}}_y"),
                       paste0("<i>B</i><sub><i>y</i></sub> = &sum;<sub><i>j</i></sub> &sum;<sub>",
                              "<i>x</i>=1</sub><sup><i>y</i></sup> <i>n</i><sub><i>x</i>,<i>j</i>",
                              "</sub> &kappa;<sub><i>j</i>,<i>y</i>&minus;<i>x</i>+1</sub>, ",
                              "&emsp; BI<sub><i>y</i></sub> = <i>B</i><sup>new</sup><sub><i>y",
                              "</i></sub> ",
                              "&minus; <i>B</i><sup>current</sup><sub><i>y</i></sub>"))),
      .pex_doc_where(
        list(math("n_{x,j}", "<i>n</i><sub><i>x</i>,<i>j</i></sub>"), " = the people starting ",
             "strategy ", j, " in year ", math("x", "<i>x</i>"), " with one mix (the table ",
             "below)"),
        kappa, bi))
  }
  outcomes <- switch(
    model$type,
    decision_tree = paste("The life years and QALYs of each year were counted in the same way,",
                          "those of a strategy in the year people start it."),
    des = paste("The life years and QALYs of each year, undiscounted, were counted in the same",
                "way, from the simulated patients' mean life years and QALYs in each year of the",
                "simulation."),
    paste("The life years and QALYs of each year, undiscounted, were counted in the same way,",
          "from the life years and QALYs per person in each year after starting, and the people",
          "in each state at the end of each year from each strategy's trace at that time after",
          "starting, linear between cycles."))
  c(out, equation, list(.pex_doc_p(outcomes)),
    list(.pex_doc_table(data.frame(Year = .pex_report_num(raw$year), Strategy = raw$strategy,
                                   `People, current mix` = .pex_report_num(raw$current),
                                   `People, new mix` = .pex_report_num(raw$new),
                                   check.names = FALSE),
                        "rlrr", caption = "People starting each strategy each year")),
    # The people already in a state at the start (D222).
    if (prevalent) {
      list(.pex_doc_p("People already in a state at the start of the budget followed the ",
                      "model from that state, from its first cycle, as if they started the ",
                      "strategy then but without the values counted at the start: their costs, ",
                      "life years, QALYs and states in each year were added to those of the ",
                      "same year of the budget, with each mix."),
           .pex_doc_table(.pex_budget_prevalent_rows_table(model$budget_prevalent), "llrr",
                          caption = "People already in each state at the start"))
    },
    # The price changes and the scenarios of the budget table (D214).
    if (nrow(model$price_changes) > 0L) {
      list(.pex_doc_p("The costs of a cost category in a strategy changed with the year of ",
                      "the budget, whichever year people started in: from the year given ",
                      "below, they were multiplied by the multiplier, until a later year's ",
                      "change of the same category and strategy. The costs of the ",
                      "cost-effectiveness analysis did not change."),
           .pex_doc_table(.pex_price_changes_table(model$price_changes), "llrr",
                          caption = "Price changes"))
    },
    if (nrow(model$budget_scenarios) > 0L) {
      bs <- model$budget_scenarios
      bs <- bs[order(match(bs$scenario, unique(bs$scenario)), bs$year, bs$strategy), ,
               drop = FALSE]
      list(.pex_doc_p("Scenarios of the budget table changed the people starting each ",
                      "strategy, with the same costs per person: each scenario replaced the ",
                      "rows of the budget table of the same year and strategy, and kept its ",
                      "other rows."),
           .pex_doc_table(data.frame(Scenario = bs$scenario, Year = .pex_report_num(bs$year),
                                     Strategy = bs$strategy,
                                     `People, current mix` = .pex_report_num(bs$current),
                                     `People, new mix` = .pex_report_num(bs$new),
                                     check.names = FALSE),
                          "lrlrr", caption = "Scenarios of the budget table"))
    },
    # A simulation's PSA and scenario analysis keep no yearly costs (D168).
    if (des && !(is.null(psa) && is.null(scenarios))) {
      given <- c(if (!is.null(psa)) "the probabilistic sensitivity analysis",
                 if (!is.null(scenarios)) "the scenarios")
      list(.pex_doc_p("The budget impact of ", paste(given, collapse = " and of "), " was not ",
                      "computed: a simulation keeps the yearly costs of its base case only."))
    },
    if (prevalent && !(is.null(psa) && is.null(scenarios))) {
      given <- c(if (!is.null(psa)) "the probabilistic sensitivity analysis",
                 if (!is.null(scenarios)) "the scenarios")
      list(.pex_doc_p("The budget impact of ", paste(given, collapse = " and of "), " was not ",
                      "computed: the people already in a state at the start are counted in ",
                      "the base case only."))
    },
    # The PSA ran this version of the model (.pex_check_analyses()), so it
    # gives the budget impact when it kept enough years (D94).
    if (!des && !prevalent && !is.null(psa) &&
        is.null(.pex_psa_kept_problem(psa, max(b$year)))) {
      of_scenario <- if (is.null(psa$scenario)) "" else paste0(" of the scenario ", psa$scenario)
      list(.pex_doc_p("The budget impact was also computed for each sample of the ",
                      "probabilistic sensitivity analysis", of_scenario, ", with that ",
                      "sample's costs: the results give its mean over the samples, its 2.5th ",
                      "and 97.5th percentiles, and the share of samples in which it was above ",
                      "0 (the new mix cost more)."))
    },
    # The scenarios too ran this version of the model; the runs whose time
    # horizon is shorter than the budget have no budget impact (D95).
    if (!des && !is.null(scenarios)) {
      bia <- .pex_analysis_budget(scenarios, model)
      if (inherits(bia, "pex_budget_scenarios")) {
        short <- bia$totals$scenario[!is.na(bia$totals$note)]
        horizons <- if (length(short) == 1L) "horizon is" else "horizons are"
        if (length(short) == nrow(bia$totals) - 1L) {
          list(.pex_doc_p("The budget impact was not computed for the scenario",
                          if (length(short) > 1L) "s", " of the scenario analysis, ",
                          .pex_and(short), ", whose time ", horizons,
                          " shorter than the budget."))
        } else {
          list(.pex_doc_p("The budget impact was also computed for each scenario of the ",
                          "scenario analysis, with the costs of the scenario's model and the ",
                          "same people starting each strategy.",
                          if (length(short) > 0L) {
                            paste0(" It was not computed for ", .pex_and(short), ", whose time ",
                                   horizons, " shorter than the budget.")
                          }))
        }
      }
    })
}

# The CHEERS 2022 checklist at the end of the methods (D189).
.pex_methods_cheers <- function(model, analyses) {
  rows <- .pex_cheers_rows(model, analyses)
  label <- c(model = "Model", partly = "Partly", results = "Results", authors = "Authors")
  list(.pex_doc_h(2, "CHEERS 2022 checklist"),
       .pex_doc_p("What the model gives for each item of the CHEERS 2022 checklist ",
                  "(Husereau et al., 2022): \"Model\" where the model gives the item, ",
                  "\"Partly\" where the authors add to it, \"Results\" where the results ",
                  "of the analyses give it and \"Authors\" where the authors give it."),
       .pex_doc_table(data.frame(Item = rows$item, Topic = rows$topic,
                                 Source = unname(label[rows$source]), Note = rows$note,
                                 check.names = FALSE),
                      align = "rlll"))
}

.pex_methods_results <- function(res) {
  sm <- summary(res)
  c(list(.pex_doc_h(2, "Base-case results"),
         .pex_doc_p(paste(sm$interpretation, collapse = " "))),
    lapply(.pex_summary_tables(sm), function(t) .pex_doc_table(t$df, t$align, t$caption)))
}

.pex_methods_references <- function(model, analyses, population, calibration = NULL,
                                    dcea = NULL, prices = list()) {
  url <- .pex_doc_url
  b <- .pex_budget(model)
  # uk-spelling: off (published titles keep their spelling)
  refs <- list(
    ades = list(paste("Ades AE, Lu G, Claxton K. Expected value of sample information",
                      "calculations in medical decision modeling. Med Decis Making.",
                      "2004;24(2):207-227. "),
                url("https://doi.org/10.1177/0272989X04263162")),
    alarid_nonid = list(paste("Alarid-Escudero F, MacLehose RF, Peralta Y, Kuntz KM, Enns EA.",
                              "Nonidentifiability in model calibration and implications for",
                              "medical decision making. Med Decis Making. 2018;38(7):810-821. "),
                        url("https://doi.org/10.1177/0272989X18792283")),
    alarid = list(paste("Alarid-Escudero F, Enns EA, Kuntz KM, Michaud TL, Jalal H. \"Time",
                        "traveling is just too dangerous\" but some methods are worth",
                        "revisiting: the advantages of expected loss curves over",
                        "cost-effectiveness acceptability curves and frontier. Value Health.",
                        "2019;22(5):611-618. "),
                  url("https://doi.org/10.1016/j.jval.2019.02.008")),
    briggs = list(paste("Briggs AH, Weinstein MC, Fenwick EAL, Karnon J, Sculpher MJ, Paltiel",
                        "AD. Model parameter estimation and uncertainty: a report of the",
                        "ISPOR-SMDM Modeling Good Research Practices Task Force-6. Value",
                        "Health. 2012;15(6):835-842. "),
                  url("https://doi.org/10.1016/j.jval.2012.04.014")),
    elbasha = list(paste("Elbasha EH, Chhatwal J. Theoretical foundations and practical",
                         "applications of within-cycle correction methods. Med Decis Making.",
                         "2016;36(1):115-131. "),
                   url("https://doi.org/10.1177/0272989X15585121")),
    husereau = list(paste("Husereau D, Drummond M, Augustovski F, et al. Consolidated Health",
                          "Economic Evaluation Reporting Standards 2022 (CHEERS 2022) statement:",
                          "updated reporting guidance for health economic evaluations. Value",
                          "Health. 2022;25(1):3-9. "),
                    url("https://doi.org/10.1016/j.jval.2021.11.1351")),
    jackson = list(paste("Jackson C, Heath A. voi: Expected Value of Information. R package",
                         "version 1.0.3; 2024. "),
                   url("https://CRAN.R-project.org/package=voi")),
    raftery = list(paste("Raftery AE, Bao L. Estimating and projecting trends in HIV/AIDS",
                         "generalized epidemics using incremental mixture importance sampling.",
                         "Biometrics. 2010;66(4):1162-1173. "),
                   url("https://doi.org/10.1111/j.1541-0420.2010.01399.x")),
    haario = list(paste("Haario H, Saksman E, Tamminen J. An adaptive Metropolis algorithm.",
                        "Bernoulli. 2001;7(2):223-242. "),
                  url("https://doi.org/10.2307/3318737")),
    menzies = list(paste("Menzies NA, Soeteman DI, Pandya A, Kim JJ. Bayesian methods for",
                         "calibrating health policy models: a tutorial. Pharmacoeconomics.",
                         "2017;35(6):613-624. "),
                   url("https://doi.org/10.1007/s40273-017-0494-4")),
    cosh = list(paste("Cosh E, Girling A, Lilford R, McAteer H, Young T. Investing in new",
                      "medical technologies: a decision framework. J Commer Biotechnol.",
                      "2007;13:263-271.")),
    fenwick = list(paste("Fenwick E, Claxton K, Sculpher M. The value of implementation and",
                         "the value of information: combined and uneven development. Med Decis",
                         "Making. 2008;28(1):21-32. "),
                   url("https://doi.org/10.1177/0272989X07308751")),
    love_koh = list(paste("Love-Koh J, Cookson R, Gutacker N, Patton T, Griffin S. Aggregate",
                          "distributional cost-effectiveness analysis of health technologies.",
                          "Value Health. 2019;22(5):518-526. "),
                    url("https://doi.org/10.1016/j.jval.2019.03.006")),
    nice = list(paste("National Institute for Health and Care Excellence. NICE health",
                      "technology evaluations: the manual (PMG36). London: NICE; 2022. "),
                url("https://www.nice.org.uk/process/pmg36")),
    robson = list(paste("Robson M, Asaria M, Cookson R, Tsuchiya A, Ali S. Eliciting the",
                        "level of health inequality aversion in England. Health Econ.",
                        "2017;26(10):1328-1334. "),
                  url("https://doi.org/10.1002/hec.3430")),
    rothery = list(paste("Rothery C, Strong M, Koffijberg HE, et al. Value of information",
                         "analytical methods: report 2 of the ISPOR Value of Information",
                         "Analysis Emerging Good Practices Task Force. Value Health.",
                         "2020;23(3):277-286. "),
                   url("https://doi.org/10.1016/j.jval.2020.01.004")),
    joe_kuo = list(paste("Joe S, Kuo FY. Constructing Sobol sequences with better",
                         "two-dimensional projections. SIAM J Sci Comput. 2008;30(5):2635-2654. "),
                   url("https://doi.org/10.1137/070709359")),
    strong = list(paste("Strong M, Oakley JE, Brennan A. Estimating multiparameter partial",
                        "expected value of perfect information from a probabilistic sensitivity",
                        "analysis sample: a nonparametric regression approach. Med Decis",
                        "Making. 2014;34(3):311-326. "),
                  url("https://doi.org/10.1177/0272989X13505910")),
    strong_evsi = list(paste("Strong M, Oakley JE, Brennan A, Breeze P. Estimating the",
                             "expected value of sample information using the probabilistic",
                             "sensitivity analysis sample: a fast, nonparametric",
                             "regression-based method. Med Decis Making. 2015;35(5):570-583. "),
                       url("https://doi.org/10.1177/0272989X15575286")),
    sanchez = list(paste("Sanchez Alvarez J, Lemyre G, Aponte Ribero V. WARDEN: Workflows for",
                         "Health Technology Assessments in R using Discrete EveNts. R package",
                         "version 2.0.6; 2026. "),
                   url("https://CRAN.R-project.org/package=WARDEN")),
    sullivan = list(paste("Sullivan SD, Mauskopf JA, Augustovski F, et al. Budget impact",
                          "analysis - principles of good practice: report of the ISPOR 2012",
                          "Budget Impact Analysis Good Practice II Task Force. Value Health.",
                          "2014;17(1):5-14. "),
                    url("https://doi.org/10.1016/j.jval.2013.08.2291")),
    vanni = list(paste("Vanni T, Karnon J, Madan J, et al. Calibrating models in economic",
                       "evaluation: a seven-step approach. Pharmacoeconomics. 2011;29(1):35-49. "),
                 url("https://doi.org/10.2165/11584600-000000000-00000")),
    zaric = list(paste("Zaric GS. The impact of ignoring population heterogeneity when Markov",
                       "models are used in cost-effectiveness analysis. Med Decis Making.",
                       "2003;23(5):379-396. "),
                 url("https://doi.org/10.1177/0272989X03256883")))
  # uk-spelling: on
  # The values of information need two or more strategies.
  voi <- !is.null(analyses$psa) && nrow(model$strategies) > 1L
  des <- model$type == "des"
  used <- c(ades = voi && length(analyses$enbs) > 0L, alarid = voi,
            alarid_nonid = !is.null(calibration) && nrow(calibration$searches) > 1L,
            briggs = !is.null(analyses$replicate),
            cosh = length(attr(prices$headroom, "best")) > 0L,
            elbasha = !model$type %in% c("des", "decision_tree") &&
              model$settings$correction %in% c("trapezoid", "simpson"),
            husereau = TRUE,
            fenwick = !is.null(prices$implementation),
            jackson = voi && any(vapply(analyses$enbs, \(e) !is.null(e[["enbs_sd"]]),
                                        logical(1))),
            love_koh = !is.null(dcea),
            menzies = !is.null(calibration) && isTRUE(calibration$method %in% .pex_bayes_methods),
            raftery = !is.null(calibration) && identical(calibration$method, "IMIS"),
            joe_kuo = identical(analyses$psa$sampling, "sobol"),
            haario = !is.null(calibration) && identical(calibration$method, "MCMC"),
            nice = isTRUE(is.finite(model$analysis_settings$general_qalys)),
            robson = !is.null(dcea),
            rothery = voi && population != 1, sanchez = des, strong = voi,
            strong_evsi = voi && length(c(analyses$evsi, analyses$enbs)) > 0L,
            sullivan = nrow(b) > 0L && is.null(.pex_budget_problem(model, b)),
            vanni = !is.null(calibration), zaric = !is.null(analyses$subgroups))
  list(.pex_doc_h(2, "Software and references"),
       .pex_doc_p("The model was built and run with PExEasy ", .pex_version(),
                  " (the PExEasy package) in ", R.version.string, "."),
       do.call(.pex_doc_ul, refs[names(used)[used]]))
}
