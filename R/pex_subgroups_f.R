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
#'   base-case formula). In a model with cycles, a column `time_horizon`
#'   gives each subgroup its own time horizon in years, such as a lifetime
#'   horizon that follows its age.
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
#'                                      sex = c(0, 0, 0, 1, 1, 1),
#'                                      time_horizon = 110 - c(50, 60, 70)),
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
#' 2003). A subgroup with a time horizon of its own counts its costs, QALYs
#' and life years over that horizon. A simulation runs each subgroup with
#' the model's seed.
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
  model <- .pex_read_model(model, "pex_run_subgroups", analysis = TRUE)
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
    notes <- rows$note[!is.na(rows$note)]
    warned[[j]] <- data.frame(subgroup = rep(subgroups[j], nrow(w) + length(notes)),
                              section = c(w$section, rep("Settings", length(notes))),
                              item = c(w$item, rep("time_horizon", length(notes))),
                              message = c(w$message, notes), stringsAsFactors = FALSE)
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

#' Run the PSA of every subgroup and of their population
#'
#' Runs the probabilistic sensitivity analysis (PSA) of the base case, of each
#' subgroup of a model and of the population the subgroups make up, with the
#' same number of samples and seed. A subgroup's PSA is that of its model, as
#' [pex_run_subgroups()] runs it; a parameter whose value the subgroup changes
#' keeps its distribution, centered on the new value, as in the PSA of a
#' scenario ([pex_run_psa()]). The parameters the subgroups do not change
#' take the same values in every sample of every analysis, and the
#' population's costs, QALYs and life years in a sample are the subgroups' in
#' that sample, weighted by their shares.
#'
#' @inheritParams pex_run_psa
#' @param progress Optional function called as `progress(done, total)` after
#'   each chunk, with the samples run in all the analyses.
#'
#' @return An object of class `pex_psa_subgroups`: a list with the `model`,
#'   the subgroups' `weights` (their shares of the population) and `runs`,
#'   the `pex_psa` objects of the base case (`"Base case"`), of each subgroup
#'   and of the population (`"Population"`), named after them. A subgroup
#'   that changes nothing has the base case's PSA. The population's samples
#'   of the parameters are the base case's: those the subgroups do not change
#'   are every subgroup's, and the others come from the same random numbers in
#'   every subgroup. Every subgroup is checked and run once before the first
#'   sample is drawn. [summary()], [pex_ceac()] and [pex_plot_ceac()] work as
#'   for [pex_run_psa_scenarios()], with a column `subgroup`.
#' @seealso [pex_run_subgroups()] for the subgroups' results without
#'   uncertainty.
#' @export
#'
#' @examples
#' m <- pex_set_subgroups(pex_example("thr"),
#'                        data.frame(age_init = c(50, 70), sex = c(0, 1)),
#'                        names = c("Women 50", "Men 70"), weights = c(2, 1))
#' all <- pex_run_psa_subgroups(m, n_sim = 100, seed = 1)
#' all
#' pex_plot_ceac(pex_ceac(all, wtp = seq(0, 10000, 500)))
pex_run_psa_subgroups <- function(model, n_sim = 1000L, seed = 12345L, chunk_size = 5000L,
                                  progress = NULL, cores = 1L,
                                  sampling = c("random", "latin", "sobol", "antithetic")) {
  fn <- "pex_run_psa_subgroups"
  model <- .pex_read_model(model, fn, analysis = TRUE)
  sampling <- .pex_match_arg(sampling, "sampling", fn)
  .pex_check_n(n_sim, "n_sim", max = 1e6)
  chunk_size <- .pex_check_n(chunk_size, "chunk_size")
  cores <- .pex_check_cores(cores, fn, simulation = model$type == "des")
  if (nrow(model$subgroups) == 0L) {
    stop(fn, "(): the model has no subgroups. Add them to its subgroups table, or with ",
         "pex_set_subgroups().", call. = FALSE)
  }
  ch <- .pex_subgroup_changes(model)
  .pex_stop_on_problems(c(ch$problems$problem[!is.na(ch$problems$problem)],
                          ch$values$problem[!is.na(ch$values$problem)]),
                        "Some subgroups cannot be run")
  x <- unclass(model)
  x$subgroups <- NULL
  x$subgroup_values <- NULL
  bare <- .pex_as_model(x)
  base <- .pex_check_and_run(bare)
  .pex_stop_on_errors(base$checks)
  subgroups <- model$subgroups$name
  changes <- split(ch$values, factor(ch$values$subgroup, levels = subgroups))
  changed <- vapply(changes, nrow, integer(1)) > 0L
  runs <- c(list(.pex_psa_model(bare, base$checks, NULL, NULL)),
            Map(function(s, rows) {
              .pex_psa_model(bare, base$checks, s, rows, kind = "subgroup")
            }, subgroups[changed], changes[changed]))
  psas <- lapply(seq_along(runs), function(i) {
    tick <- if (is.function(progress)) {
      function(done, n) progress((i - 1L) * n + done, length(runs) * n)
    }
    psa <- .pex_psa_samples(bare, runs[[i]], n_sim, seed, chunk_size, tick, cores, sampling)
    psa$scenario <- NULL
    psa
  })
  out <- c(psas[1L], psas[ifelse(changed, 1L + cumsum(changed), 1L)])
  names(out) <- c(.pex_base_label, subgroups)
  # The population: in each sample, the subgroups' results weighted by their
  # shares, with the base case's samples of the parameters. Its yearly costs
  # need every subgroup's: one whose time horizon ends before the budget's
  # last year keeps none (D220).
  pop <- out[[1L]]
  yearly <- all(vapply(out, \(psa) !is.null(psa$costs_by_year), logical(1)))
  counted <- all(vapply(out, \(psa) !is.null(psa$natural_outcomes), logical(1)))
  for (f in c("cost", "qaly", "ly", "cost_undisc", "qaly_undisc", "ly_undisc",
              if (yearly) "costs_by_year", if (counted) "natural_outcomes")) {
    pop[[f]] <- Reduce(`+`, Map(\(psa, w) psa[[f]] * w, out[-1L], ch$weights))
  }
  if (!yearly) pop["costs_by_year"] <- list(NULL)
  if (!counted) pop["natural_outcomes"] <- list(NULL)
  pop$checks <- pop$checks[0L, , drop = FALSE]
  out[[.pex_population_label]] <- pop
  structure(list(model = model, weights = stats::setNames(ch$weights, subgroups), runs = out),
            class = "pex_psa_subgroups")
}

#' @rdname pex_run_psa_subgroups
#' @param object A `pex_psa_subgroups` object.
#' @param comparator Comparator strategy; defaults to the model setting.
#' @param wtp Willingness-to-pay threshold; defaults to the model setting.
#' @param ... Not used.
#' @export
summary.pex_psa_subgroups <- function(object, comparator = NULL, wtp = NULL, ...) {
  structure(.pex_psa_runs_summary(object, comparator, wtp, "subgroup"),
            class = "pex_psa_subgroups_summary")
}

#' @export
print.pex_psa_subgroups <- function(x, ...) {
  print(summary(x))
  invisible(x)
}

#' @export
print.pex_psa_subgroups_summary <- function(x, ...) {
  n <- length(unique(x$table$subgroup)) - 2L
  .pex_print_psa_runs(x, "subgroup", paste0("PSA of the base case, ", n,
                                            if (n == 1L) " subgroup" else " subgroups",
                                            " and their population"))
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

#' A cohort with a mix of ages and sexes
#'
#' Writes subgroups for a cohort whose ages (and sexes) differ (D289): one
#' subgroup for each age, or each age and sex, weighted by its share, with the
#' model's age parameter (and sex parameter, 1 for men and 0 for women) set in
#' each. [pex_run_subgroups()] then runs each and pools them by their weights,
#' which a single cohort at the mean age does not do when risks or utilities
#' change with age. With `horizon_to`, each subgroup's time horizon runs to
#' that age.
#'
#' @param model A `pex_model` whose formulas use the age parameter (and the
#'   sex parameter).
#' @param ages The ages, or a data frame with columns `age` and `weight`.
#' @param weights The share of each age; by default equal.
#' @param age The name of the age parameter.
#' @param male_share The share of men; `NULL` to leave sex out.
#' @param sex The name of the sex parameter (1 for men, 0 for women).
#' @param horizon_to An age to which each subgroup's time horizon runs, in a
#'   model with cycles; `NA` keeps the model's horizon.
#'
#' @return The model with the subgroups.
#' @seealso [pex_set_subgroups()], [pex_run_subgroups()]
#' @export
pex_cohort_mix <- function(model, ages, weights = NULL, age = "age_start", male_share = NULL,
                           sex = "male", horizon_to = NA) {
  fn <- "pex_cohort_mix"
  model <- .pex_read_model(model, fn)
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (is.data.frame(ages)) {
    if (!all(c("age", "weight") %in% names(ages))) {
      refuse("a data frame of ages needs columns age and weight.")
    }
    weights <- ages$weight
    ages <- ages$age
  }
  if (!is.numeric(ages) || length(ages) == 0L || any(!is.finite(ages) | ages < 0)) {
    refuse("'ages' must be ages of 0 or more.")
  }
  weights <- weights %||% rep(1, length(ages))
  if (!is.numeric(weights) || length(weights) != length(ages) ||
      any(!is.finite(weights) | weights < 0) || sum(weights) <= 0) {
    refuse("'weights' must be one number of 0 or more for each age, not all 0.")
  }
  pars <- model$parameters$name
  if (!is.character(age) || length(age) != 1L || !age %in% pars) {
    refuse(.pex_q(age), " is not a parameter of the model: name the age parameter.")
  }
  if (!is.null(male_share)) {
    if (!is.numeric(male_share) || length(male_share) != 1L || male_share < 0 ||
        male_share > 1) {
      refuse("'male_share' must be a share from 0 to 1.")
    }
    if (!sex %in% pars) refuse(.pex_q(sex), " is not a parameter of the model.")
  }
  horizon <- is.numeric(horizon_to) && length(horizon_to) == 1L && is.finite(horizon_to)
  if (horizon && any(ages >= horizon_to)) refuse("every age must be below 'horizon_to'.")
  data <- stats::setNames(data.frame(ages), age)
  names_out <- paste("Age", ages)
  w <- weights
  if (!is.null(male_share)) {
    data <- rbind(cbind(data, stats::setNames(data.frame(1), sex)),
                  cbind(data, stats::setNames(data.frame(0), sex)))
    names_out <- c(paste("Men", ages), paste("Women", ages))
    w <- c(weights * male_share, weights * (1 - male_share))
  }
  if (horizon) data$time_horizon <- horizon_to - data[[age]]
  keep <- w > 0
  pex_set_subgroups(model, data[keep, , drop = FALSE], names = names_out[keep],
                    weights = w[keep])
}
