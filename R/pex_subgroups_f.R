# PExEasy subgroups: each run as its own model and pooled by weights (D87).

#' Set the subgroups of a model from a table
#'
#' Writes the `subgroups` and `subgroup_values` sections of a model (see
#' [pex_model()]) from a table with a row per subgroup and a column per input
#' it changes, such as the characteristics of a trial's patients or of the
#' groups of a population. It replaces the subgroups the model had.
#'
#' @param model A `pex_model`.
#' @param data A data frame with a row per subgroup. Each column is named
#'   after a parameter or a calculation of the model and holds its value in
#'   each subgroup: a number for a parameter; a number or a formula, as text,
#'   for a calculation (in which the calculation's own name stands for its
#'   base-case formula).
#' @param names Names of the subgroups, one per row of `data`; by default
#'   `"1"`, `"2"`, ...
#' @param weights Weights of the subgroups, one per row of `data`: their
#'   shares of the population, any numbers of at least 0, scaled to add up to
#'   1. By default the subgroups count equally.
#' @param descriptions Descriptions of the subgroups, one per row of `data`.
#'
#' @return The model with the subgroups. Subgroups that could not be run stop
#'   it with the reasons.
#' @seealso [pex_run_subgroups()]
#' @export
#'
#' @examples
#' m <- pex_example("thr")
#' m <- pex_set_subgroups(m, data.frame(age_init = c(50, 60, 70, 50, 60, 70),
#'                                      sex = c(0, 0, 0, 1, 1, 1)),
#'                        names = paste(rep(c("Women", "Men"), each = 3),
#'                                      c(50, 60, 70)),
#'                        weights = c(10, 25, 20, 8, 20, 17))
#' m$subgroups
pex_set_subgroups <- function(model, data, names = NULL, weights = NULL,
                              descriptions = NULL) {
  model <- .pex_read_model(model, "pex_set_subgroups")
  if (!is.data.frame(data) || nrow(data) == 0L || ncol(data) == 0L) {
    stop("pex_set_subgroups(): 'data' must be a data frame with a row per subgroup and a ",
         "column per input the subgroups change.", call. = FALSE)
  }
  n <- nrow(data)
  one_per_row <- function(x, what) {
    if (length(x) != n || anyNA(x)) {
      stop("pex_set_subgroups(): '", what, "' must give one value per row of 'data' (", n,
           "), without missing values.", call. = FALSE)
    }
    x
  }
  names <- if (is.null(names)) as.character(seq_len(n)) else
    one_per_row(as.character(names), "names")
  if (!all(nzchar(names))) {
    stop("pex_set_subgroups(): 'names' must not be blank (row ", which(!nzchar(names))[1L],
         ").", call. = FALSE)
  }
  if (is.null(weights)) {
    weights <- rep(NA_real_, n)
  } else if (!is.numeric(weights) || length(weights) != n) {
    stop("pex_set_subgroups(): 'weights' must give one number per row of 'data' (", n, ").",
         call. = FALSE)
  }
  descriptions <- if (is.null(descriptions)) rep("", n) else
    one_per_row(as.character(descriptions), "descriptions")
  # Each column as text: numbers that read back exactly, formulas as they
  # are; a missing value is blank, which the checks report.
  text <- vapply(data, function(v) {
    if (is.factor(v)) v <- as.character(v)
    if (!(is.numeric(v) || is.character(v) || is.logical(v))) {
      stop("pex_set_subgroups(): the columns of 'data' must hold numbers or formulas as text.",
           call. = FALSE)
    }
    out <- if (is.numeric(v)) .pex_num_text(v) else as.character(v)
    out[is.na(v)] <- ""
    out
  }, character(n))
  x <- unclass(model)
  x$subgroups <- data.frame(name = names, description = descriptions, weight = weights,
                            stringsAsFactors = FALSE)
  x$subgroup_values <- data.frame(subgroup = rep(names, each = ncol(data)),
                                  input = rep(base::names(data), times = n),
                                  value = as.vector(t(matrix(text, nrow = n))),
                                  stringsAsFactors = FALSE)
  out <- .pex_as_model(x)
  ch <- .pex_subgroup_changes(out)
  .pex_stop_on_problems(c(ch$problems$problem[!is.na(ch$problems$problem)],
                          ch$values$problem[!is.na(ch$values$problem)]),
                        "pex_set_subgroups(): the subgroups cannot be used")
  out
}

#' Run the subgroups of a model and pool them
#'
#' Runs the base case and each subgroup of a model (see the `subgroups`
#' argument of [pex_model()] and [pex_set_subgroups()]) as a model of its
#' own, so that a subgroup's results are exactly those of [pex_run()] on the
#' model with the subgroup's values. The population's results are the
#' subgroups' costs, QALYs and life years per person, averaged with the
#' subgroups' weights: when the outcomes are not linear in the
#' characteristics that differ between subgroups, such as age, they differ
#' from the results of the base case run at average characteristics (Zaric
#' 2003). A simulation runs each subgroup with the model's seed.
#'
#' @param model A `pex_model` with subgroups.
#'
#' @return An object of class `pex_subgroups`: a list with the `model`,
#'   `runs`, a data frame with `subgroup` (`"Base case"` first, then the
#'   subgroups, then `"Population"`), `weight` (the subgroup's share of the
#'   population; NA for the base case and 1 for the population), `strategy`
#'   and the discounted `cost`, `qaly` and `ly` per person, and `checks`, the
#'   warnings of each subgroup's run that the base case does not have (with
#'   the `subgroup`, `section`, `item` and `message`; warnings about parameter
#'   distributions, DSA ranges and the calibration are left out). Use
#'   [pex_compare_subgroups()] for incremental results.
#' @references Zaric GS (2003). The impact of ignoring population
#'   heterogeneity when Markov models are used in cost-effectiveness
#'   analysis. *Medical Decision Making* 23(5):379-396.
#'   \doi{10.1177/0272989X03256883}
#' @seealso [pex_plot_subgroups()]
#' @export
#'
#' @examples
#' m <- pex_set_subgroups(pex_example("thr"),
#'                        data.frame(age_init = c(50, 70), sex = c(0, 1)),
#'                        names = c("Women 50", "Men 70"), weights = c(2, 1))
#' sg <- pex_run_subgroups(m)
#' sg
#' pex_compare_subgroups(sg)
pex_run_subgroups <- function(model) {
  model <- .pex_read_model(model, "pex_run_subgroups")
  if (nrow(model$subgroups) == 0L) {
    stop("The model has no subgroups. Add them to its subgroups table, or with ",
         "pex_set_subgroups().", call. = FALSE)
  }
  ch <- .pex_subgroup_changes(model)
  .pex_stop_on_problems(c(ch$problems$problem[!is.na(ch$problems$problem)],
                          ch$values$problem[!is.na(ch$values$problem)]),
                        "Some subgroups cannot be run")
  # Every run is of the model without its subgroups, which then need not
  # check them again.
  x <- unclass(model)
  x$subgroups <- NULL
  x$subgroup_values <- NULL
  bare <- .pex_as_model(x)
  base <- .pex_check_and_run(bare)
  .pex_stop_on_errors(base$checks)
  base_warnings <- .pex_warning_key(base$checks$message[base$checks$severity == "warning"])
  # A run's cost, QALYs and life years per person (strategies x outcomes).
  first_run <- function(out) {
    cbind(cost = unname(out$cost[1L, ]), qaly = unname(out$qaly[1L, ]),
          ly = unname(out$ly[1L, ]))
  }
  subgroups <- model$subgroups$name
  changes <- split(ch$values, factor(ch$values$subgroup, levels = subgroups))
  totals <- vector("list", length(subgroups))
  warned <- vector("list", length(subgroups))
  for (j in seq_along(subgroups)) {
    rows <- changes[[j]]
    if (nrow(rows) == 0L) {
      totals[[j]] <- first_run(base$out)
      next
    }
    res <- .pex_check_and_run(.pex_apply_changes(bare, rows))
    .pex_stop_on_problems(res$checks$message[res$checks$severity == "error"],
                          paste0("Subgroup ", .pex_q(subgroups[j]), " cannot be run"))
    w <- res$checks[res$checks$severity == "warning" & res$checks$section != "Parameters" &
                      !res$checks$section %in% .pex_calibration_sections &
                      !.pex_warning_key(res$checks$message) %in% base_warnings, , drop = FALSE]
    warned[[j]] <- data.frame(subgroup = rep(subgroups[j], nrow(w)), section = w$section,
                              item = w$item, message = w$message, stringsAsFactors = FALSE)
    totals[[j]] <- first_run(res$out)
  }
  checks <- do.call(rbind, c(list(data.frame(subgroup = character(), section = character(),
                                             item = character(), message = character(),
                                             stringsAsFactors = FALSE)), warned))
  # The population: the subgroups' results per person, weighted by their
  # shares (strategies x outcomes).
  population <- Reduce(`+`, Map(`*`, totals, ch$weights))
  all_runs <- c(list(first_run(base$out)), totals, list(population))
  strategies <- model$strategies$name
  labels <- c(.pex_base_label, subgroups, .pex_population_label)
  column <- function(what) unlist(lapply(all_runs, \(t) t[, what]))
  runs <- data.frame(subgroup = rep(labels, each = length(strategies)),
                     weight = rep(c(NA, ch$weights, 1), each = length(strategies)),
                     strategy = rep(strategies, length(labels)), cost = column("cost"),
                     qaly = column("qaly"), ly = column("ly"), stringsAsFactors = FALSE)
  structure(list(model = model, runs = runs, checks = checks), class = "pex_subgroups")
}

#' Compare strategies in every subgroup and in the population
#'
#' Compares strategies with a comparator in the base case, in every subgroup
#' and in the population of a [pex_run_subgroups()] result, as
#' [pex_compare()] does. The population's ICER is that of its mean costs and
#' QALYs, not an average of the subgroups' ICERs.
#'
#' @param x A `pex_subgroups` object from [pex_run_subgroups()].
#' @param intervention Strategies to compare with the comparator; by default
#'   all the others.
#' @param comparator Comparator strategy; defaults to the model setting.
#' @param wtp Willingness-to-pay threshold; defaults to the model setting.
#'
#' @return A data frame with one row per strategy and subgroup, in the order
#'   of the runs: `subgroup`, `weight`, `strategy`, `comparator`, `inc_cost`,
#'   `inc_qaly`, `icer`, `inmb`, `quadrant` and `cost_effective`.
#' @seealso [pex_plot_subgroups()]
#' @export
#'
#' @examples
#' m <- pex_set_subgroups(pex_example("thr"),
#'                        data.frame(age_init = c(50, 70), sex = c(0, 1)),
#'                        names = c("Women 50", "Men 70"), weights = c(2, 1))
#' pex_compare_subgroups(pex_run_subgroups(m), wtp = 20000)
pex_compare_subgroups <- function(x, intervention = NULL, comparator = NULL, wtp = NULL) {
  if (!inherits(x, "pex_subgroups")) {
    stop("'x' must be a pex_subgroups object from pex_run_subgroups().", call. = FALSE)
  }
  model <- x$model
  strategies <- model$strategies$name
  comparator <- .pex_comparator(model, comparator)
  .pex_assert_strategy(comparator, strategies, "pex_compare_subgroups", "comparator")
  intervention <- intervention %||% setdiff(strategies, comparator)
  for (iv in intervention) {
    .pex_assert_strategy(iv, strategies, "pex_compare_subgroups", "intervention")
  }
  if (comparator %in% intervention) {
    stop("pex_compare_subgroups(): the intervention must differ from the comparator (",
         .pex_q(comparator), ").", call. = FALSE)
  }
  wtp <- wtp %||% model$settings$wtp
  r <- x$runs
  labels <- unique(r$subgroup)
  out <- do.call(rbind, lapply(labels, function(s) {
    d <- r[r$subgroup == s, , drop = FALSE]
    p <- pex_compare(d$cost, d$qaly, d$strategy, comparator, wtp)
    p <- p[match(intervention, p$strategy), , drop = FALSE]
    data.frame(subgroup = rep(s, nrow(p)), weight = rep(d$weight[1L], nrow(p)), p,
               stringsAsFactors = FALSE)
  }))
  names(out)[names(out) == "inc_effect"] <- "inc_qaly"
  out <- out[order(match(out$strategy, intervention), match(out$subgroup, labels)),
             c("subgroup", "weight", "strategy", "comparator", "inc_cost", "inc_qaly", "icer",
               "inmb", "quadrant", "cost_effective"), drop = FALSE]
  rownames(out) <- NULL
  out
}

# A share of the population as a percentage, blank when there is none.
.pex_share <- function(w) {
  ifelse(is.na(w), "", paste0(vapply(signif(100 * w, 3), format, "", scientific = FALSE), "%"))
}

# The comparison of one strategy in each subgroup, as the app and the report
# show it.
.pex_subgroup_table <- function(cmp) {
  data.frame(Subgroup = cmp$subgroup, Share = .pex_share(cmp$weight),
             `Inc. cost` = .pex_fmt_cost(cmp$inc_cost), `Inc. QALYs` = .pex_fmt_small(cmp$inc_qaly),
             ICER = .pex_fmt(cmp$icer, 0), INMB = .pex_fmt(cmp$inmb, 0),
             Quadrant = cmp$quadrant, check.names = FALSE)
}

# The results per person of every run, as the app and the report show them
# for a model with one strategy, which has nothing to compare.
.pex_subgroup_runs_table <- function(runs) {
  data.frame(Subgroup = runs$subgroup, Share = .pex_share(runs$weight),
             Cost = .pex_fmt_cost(runs$cost), QALYs = .pex_fmt_small(runs$qaly),
             `Life years` = .pex_fmt_small(runs$ly), check.names = FALSE)
}

#' @export
print.pex_subgroups <- function(x, ...) {
  s <- x$model$settings
  cmp <- pex_compare_subgroups(x)
  n <- nrow(x$model$subgroups)
  cat("Subgroup analysis: ", n, " subgroup", if (n != 1L) "s", ", ",
      if (all(.pex_blank_weight(x$model$subgroups$weight))) "with equal weights" else
        "weighted by their shares of the population", "\n", sep = "")
  if (nrow(cmp) > 0L) {
    cat("Compared with ", cmp$comparator[1L], " (threshold ", .pex_money(s$wtp, s$currency),
        " per QALY)\n", sep = "")
  }
  for (st in unique(cmp$strategy)) {
    d <- cmp[cmp$strategy == st, , drop = FALSE]
    cat("\n", st, "\n", sep = "")
    print(data.frame(Subgroup = d$subgroup, Share = .pex_share(d$weight),
                     `Inc. cost` = .pex_fmt_cost(d$inc_cost),
                     `Inc. QALYs` = .pex_fmt_small(d$inc_qaly), ICER = .pex_fmt(d$icer, 0),
                     INMB = .pex_fmt(d$inmb, 0), check.names = FALSE),
          row.names = FALSE, right = FALSE)
  }
  n_checks <- nrow(x$checks)
  if (n_checks > 0L) {
    # Many subgroups can share a warning, so only the first ten are printed.
    k <- seq_len(min(n_checks, 10L))
    cat("\nWarnings\n")
    cat(paste0("  - Subgroup ", .pex_q(x$checks$subgroup[k]), ": ", x$checks$message[k]),
        sep = "\n")
    if (n_checks > 10L) cat("  ... and ", n_checks - 10L, " more in the checks element.\n", sep = "")
  }
  invisible(x)
}
