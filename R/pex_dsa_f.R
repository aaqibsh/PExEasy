# Deterministic analyses: DSA, tornado, threshold, one-way, two-way, scenarios ---

# DSA -------------------------------------------------------------------------------

#' Run a deterministic (one-way) sensitivity analysis
#'
#' Sets each parameter that has both `dsa_low` and `dsa_high` to each bound in
#' turn, keeping the others at their base value, and runs the model. All runs
#' are evaluated together.
#'
#' A cohort model's parameters that no formula uses, directly or through
#' calculations, cannot change its results, so they are left out (item 125),
#' as [pex_validate()] reports them. Parameters that move together (`linked`)
#' are set to their bounds together, as if perfectly correlated: a name
#' written with a minus sign, such as `"-u_well"`, takes its high value when
#' the others take their low ones (a perfect negative correlation).
#'
#' @param model A `pex_model`.
#' @param parameters Optional names of the parameters to vary; by default
#'   every parameter with both DSA values.
#' @param linked Optional groups of parameters that move together: a list of
#'   character vectors of two or more names each, such as
#'   `list(c("c_drug_a", "c_drug_b"))`; each group is one row of the tornado,
#'   named by its members joined by `" & "`. A parameter is in one group at
#'   most and needs both DSA values.
#' @param used_only Whether to leave out the parameters no formula uses.
#' @param tables Lookup tables to vary in their low and high versions (item
#'   215): a named list of two factors each that multiply every value of the
#'   table, such as `list(life_table = c(0.8, 1.2))` for a life table 20%
#'   lower and higher. Each becomes a row of the tornado, named `table` and
#'   the table's name.
#'
#' @return An object of class `pex_dsa`: a list with the `model`, the `base`
#'   results (`strategy`, `cost`, `qaly`, `ly`), `runs`, a data frame with
#'   `parameter` (a group's members joined by `" & "`), `description`, `bound`
#'   (`"low"` or `"high"`), `value` (`NA` for a group), `strategy`, `cost`,
#'   `qaly` and `ly`, and `unused`, the parameters with DSA values left out
#'   because no formula uses them; with outcomes counted in their own units,
#'   `outcomes` and `base_outcomes`, their totals as they are counted, a
#'   column per outcome and a row per row of `runs` and `base`. Use
#'   [pex_tornado()].
#' @seealso [pex_dsa_fill_ranges()]
#' @export
#'
#' @examples
#' dsa <- pex_run_dsa(pex_example("sick_sicker"))
#' head(pex_tornado(dsa, intervention = "B"))
pex_run_dsa <- function(model, parameters = NULL, linked = NULL, used_only = TRUE,
                        tables = NULL) {
  fn <- "pex_run_dsa"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  model <- .pex_read_model(model, fn, analysis = TRUE)
  chk <- .pex_check_and_run(model)
  .pex_stop_on_errors(chk$checks)
  p <- model$parameters
  ranged <- is.finite(p$dsa_low) & is.finite(p$dsa_high)
  if (!is.null(parameters)) {
    if (!is.character(parameters) || anyNA(parameters)) refuse("'parameters' must be names.")
    unknown <- setdiff(parameters, p$name)
    if (length(unknown) > 0L) refuse(.pex_q(unknown[1L]), " is not a parameter of the model.")
  }
  # Groups that move together: each name, a minus sign for the other way.
  groups <- list()
  if (!is.null(linked)) {
    if (!is.list(linked)) linked <- list(linked)
    for (g in linked) {
      if (!is.character(g) || length(g) < 2L || anyNA(g)) {
        refuse("each group of 'linked' must name two or more parameters.")
      }
      nm <- sub("^-", "", trimws(g))
      bad <- nm[!nm %in% p$name[ranged]]
      if (length(bad) > 0L) {
        refuse(.pex_q(bad[1L]), " in 'linked' is not a parameter with both DSA values.")
      }
      groups[[length(groups) + 1L]] <- list(name = nm, sign = ifelse(startsWith(trimws(g), "-"),
                                                                     -1, 1))
    }
    all_linked <- unlist(lapply(groups, `[[`, "name"))
    if (anyDuplicated(all_linked)) {
      refuse(.pex_q(all_linked[duplicated(all_linked)][1L]), " is in more than one group of ",
             "'linked'.")
    }
  }
  in_group <- p$name %in% unlist(lapply(groups, `[[`, "name"))
  keep <- ranged & !in_group & (is.null(parameters) | p$name %in% parameters)
  unused <- character(0)
  if (used_only) {
    used <- .pex_used_parameters(model)
    unused <- p$name[keep & !p$name %in% used]
    keep <- keep & p$name %in% used
  }
  var <- which(keep)
  # Tables in their low and high versions (item 215): each table's values
  # times a low and a high factor.
  if (!is.null(tables)) {
    ok <- is.list(tables) && length(tables) > 0L && !is.null(names(tables)) &&
      !anyDuplicated(names(tables)) &&
      all(vapply(tables, \(f) is.numeric(f) && length(f) == 2L && all(is.finite(f)),
                 logical(1)))
    if (!ok) {
      refuse("'tables' must be a named list of two factors each, the low and high versions ",
             "of each table, such as list(life_table = c(0.8, 1.2)).")
    }
    missing_t <- setdiff(names(tables), model$tables$name)
    if (length(missing_t) > 0L) refuse(.pex_q(missing_t[1L]), " is not a table of the model.")
  }
  if (length(var) == 0L && length(groups) == 0L && is.null(tables)) {
    stop("No parameter has both a DSA low and high value. Add them to the ",
         "parameters table or use pex_dsa_fill_ranges().", call. = FALSE)
  }
  base <- .pex_base_values(model)
  n_items <- length(var) + length(groups)
  nr <- 2L * n_items
  pm <- matrix(base, nr, length(base), byrow = TRUE, dimnames = list(NULL, names(base)))
  bound <- rep(c("low", "high"), n_items)
  item_name <- c(p$name[var], vapply(groups, function(g) {
    paste(ifelse(g$sign < 0, paste0("-", g$name), g$name), collapse = " & ")
  }, ""))
  item_desc <- c(p$description[var], rep("Moved together", length(groups)))
  value <- rep(NA_real_, nr)
  for (i in seq_along(var)) {
    rows <- 2L * i - 1:0
    value[rows] <- c(p$dsa_low[var[i]], p$dsa_high[var[i]])
    pm[rows, var[i]] <- value[rows]
  }
  for (j in seq_along(groups)) {
    rows <- 2L * (length(var) + j) - 1:0
    g <- groups[[j]]
    k <- match(g$name, p$name)
    lo <- ifelse(g$sign > 0, p$dsa_low[k], p$dsa_high[k])
    hi <- ifelse(g$sign > 0, p$dsa_high[k], p$dsa_low[k])
    pm[rows[1L], k] <- lo
    pm[rows[2L], k] <- hi
  }
  labels <- paste0("DSA run with ", rep(item_name, each = 2L),
                   ifelse(is.na(value), "", paste0(" = ", format(value, digits = 6))),
                   " (", bound, ")")
  K <- length(model$strategies$name)
  runs <- data.frame(parameter = character(0), description = character(0),
                     bound = character(0), value = numeric(0), strategy = character(0),
                     cost = numeric(0), qaly = numeric(0), ly = numeric(0))
  # Each run's outcomes counted in their own units (L34), row by row as `runs`.
  outcomes <- NULL
  if (nr > 0L) {
    out <- .pex_engine(.pex_prepare(model), pm, run_labels = labels)
    outcomes <- .pex_counted_outcomes(out, model)
    runs <- data.frame(parameter = rep(rep(item_name, each = 2L), each = K),
                       description = rep(rep(item_desc, each = 2L), each = K),
                       bound = rep(bound, each = K), value = rep(value, each = K),
                       strategy = rep(model$strategies$name, nr),
                       cost = as.vector(t(out$cost)), qaly = as.vector(t(out$qaly)),
                       ly = as.vector(t(out$ly)), stringsAsFactors = FALSE)
  }
  for (tn in names(tables)) {
    for (b in 1:2) {
      f <- tables[[tn]][b]
      mt <- model
      sel <- mt$tables$name == tn
      mt$tables$y[sel] <- mt$tables$y[sel] * f
      res <- tryCatch(
        .pex_engine(.pex_prepare(mt), rbind(.pex_base_values(mt)),
                    run_labels = paste0("DSA run with table ", tn, " times ", f)),
        error = function(e) {
          refuse("the ", c("low", "high")[b], " version of the table ", .pex_q(tn), " (times ",
                 format(f), ") cannot be run: ", conditionMessage(e))
        })
      runs <- rbind(runs, data.frame(
        parameter = paste0("table ", tn),
        description = paste0("The table ", tn, " times ", format(tables[[tn]][1L]),
                             " (low) and ", format(tables[[tn]][2L]), " (high)"),
        bound = c("low", "high")[b], value = f, strategy = model$strategies$name,
        cost = unname(res$cost[1L, ]), qaly = unname(res$qaly[1L, ]),
        ly = unname(res$ly[1L, ]), stringsAsFactors = FALSE))
      outcomes <- rbind(outcomes, .pex_counted_outcomes(res, model))
    }
  }
  b <- chk$out
  base_df <- data.frame(strategy = model$strategies$name, cost = unname(b$cost[1L, ]),
                        qaly = unname(b$qaly[1L, ]), ly = unname(b$ly[1L, ]),
                        stringsAsFactors = FALSE)
  structure(list(model = model, base = base_df, runs = runs, unused = unused,
                 outcomes = outcomes, base_outcomes = .pex_counted_outcomes(b, model)),
            class = "pex_dsa")
}

#' Tornado diagram data from a DSA
#'
#' Summarizes a [pex_run_dsa()] result for one intervention against a
#' comparator, sorted by how much each parameter moves the outcome.
#'
#' @param dsa A `pex_dsa` object.
#' @param intervention Strategy of interest.
#' @param comparator Comparator strategy; defaults to the model setting.
#' @param outcome `"inmb"` (incremental net monetary benefit, the default),
#'   `"icer"`, `"inc_cost"` or `"inc_qaly"`; with `natural`,
#'   `"inc_outcome"`, the difference in that outcome, or `"cost_per_outcome"`,
#'   the incremental cost per outcome avoided (when fewer are better) or
#'   gained (L34). ICERs and costs per outcome are `NA` when the difference
#'   in the effect is 0, and can mislead when it changes sign.
#' @param wtp Threshold for the INMB; defaults to the model setting.
#' @param natural The name of an outcome counted in its own units, for the
#'   outcomes `"inc_outcome"` and `"cost_per_outcome"`.
#'
#' @return A data frame with `parameter`, `description`, `low_value`,
#'   `high_value`, `low_result`, `high_result`, `base_result` and `range`,
#'   sorted by decreasing `range`.
#' @export
#'
#' @examples
#' dsa <- pex_run_dsa(pex_example("sick_sicker"))
#' pex_tornado(dsa, intervention = "B", outcome = "inmb", wtp = 100000)
pex_tornado <- function(dsa, intervention, comparator = NULL,
                        outcome = c("inmb", "icer", "inc_cost", "inc_qaly", "inc_outcome",
                                    "cost_per_outcome"),
                        wtp = NULL, natural = NULL) {
  if (!inherits(dsa, "pex_dsa")) {
    stop("'dsa' must be a pex_dsa object from pex_run_dsa().", call. = FALSE)
  }
  outcome <- match.arg(outcome)
  model <- dsa$model
  nat <- .pex_natural_choice(model, outcome, natural, dsa$outcomes, "pex_tornado")
  comparator <- .pex_comparator(model, comparator)
  wtp <- wtp %||% model$settings$wtp
  strategies <- model$strategies$name
  .pex_assert_strategy(intervention, strategies, "pex_tornado", "intervention")
  .pex_assert_strategy(comparator, strategies, "pex_tornado", "comparator")
  if (identical(intervention, comparator)) {
    stop("pex_tornado(): the intervention must differ from the comparator ('",
         comparator, "').", call. = FALSE)
  }
  # The effect is the QALYs, or the outcome counted in its own units with
  # its sign changed when fewer are better.
  metric <- function(ci, qi, cc, qc) {
    dc <- ci - cc
    dq <- qi - qc
    switch(outcome,
           inmb = wtp * dq - dc,
           icer = ifelse(dq == 0, NA_real_, dc / dq),
           inc_cost = dc,
           inc_qaly = dq,
           inc_outcome = dq * nat$sign,
           cost_per_outcome = ifelse(dq == 0, NA_real_, dc / dq))
  }
  b <- dsa$base
  r <- dsa$runs
  if (!is.null(nat)) {
    b$qaly <- nat$sign * dsa$base_outcomes[, nat$name]
    r$qaly <- nat$sign * dsa$outcomes[, nat$name]
  }
  base_result <- metric(b$cost[b$strategy == intervention], b$qaly[b$strategy == intervention],
                        b$cost[b$strategy == comparator], b$qaly[b$strategy == comparator])
  ri <- r[r$strategy == intervention, ]
  rc <- r[r$strategy == comparator, ]
  res <- metric(ri$cost, ri$qaly, rc$cost, rc$qaly)
  params <- unique(ri$parameter)
  low <- ri$bound == "low"
  out <- data.frame(parameter = params,
                    description = ri$description[low][match(params, ri$parameter[low])],
                    low_value = ri$value[low][match(params, ri$parameter[low])],
                    high_value = ri$value[!low][match(params, ri$parameter[!low])],
                    low_result = res[low][match(params, ri$parameter[low])],
                    high_result = res[!low][match(params, ri$parameter[!low])],
                    base_result = base_result, stringsAsFactors = FALSE)
  out$range <- abs(out$high_result - out$low_result)
  out <- out[order(-out$range, na.last = TRUE), , drop = FALSE]
  rownames(out) <- NULL
  attr(out, "outcome") <- outcome
  attr(out, "intervention") <- intervention
  attr(out, "comparator") <- comparator
  if (!is.null(nat)) {
    attr(out, "natural") <- nat$name
    attr(out, "better") <- nat$better
  }
  out
}

# The outcome counted in its own units that a one-way or scenario analysis
# reports (L34): its name, whether fewer or more are better, and the sign
# that makes more of the effect better; NULL for the outcomes of QALYs.
.pex_natural_choice <- function(model, outcome, natural, kept, fn) {
  if (!outcome %in% c("inc_outcome", "cost_per_outcome")) return(NULL)
  no <- .pex_natural_list(model)
  if (is.null(natural) || !is.character(natural) || length(natural) != 1L ||
      !natural %in% no$name) {
    stop(fn, "(): give 'natural', the name of one of the model's outcomes counted in their ",
         "own units", if (nrow(no) > 0L) paste0(" (", paste(.pex_q(no$name), collapse = ", "), ")"),
         ".", call. = FALSE)
  }
  if (is.null(kept)) {
    stop(fn, "(): these results kept no outcomes counted in their own units; run the ",
         "analysis again.", call. = FALSE)
  }
  better <- no$better[match(natural, no$name)]
  list(name = natural, better = better, sign = if (better == "more") 1 else -1)
}

#' Fill missing DSA ranges from the PSA distributions
#'
#' Sets `dsa_low` and `dsa_high` to the lower and upper quantiles of each
#' parameter's distribution (by default the 2.5% and 97.5% quantiles), or
#' of its samples for a parameter drawn from a set of samples (R's default
#' quantiles, [stats::quantile()] type 7), or of its beta distribution in
#' its Dirichlet group (see [pex_sample_parameters()]). Parameters with a
#' `"fixed"` distribution are left unchanged.
#'
#' @param model A `pex_model`.
#' @param level Width of the interval, between 0 and 1.
#' @param overwrite If `TRUE`, replaces existing values; by default only
#'   missing values are filled.
#'
#' @return The model with updated `dsa_low` and `dsa_high`.
#' @export
#'
#' @examples
#' m <- pex_dsa_fill_ranges(pex_example("hiv"))
#' m$parameters[, c("name", "value", "dsa_low", "dsa_high")]
pex_dsa_fill_ranges <- function(model, level = 0.95, overwrite = FALSE) {
  model <- .pex_read_model(model, "pex_dsa_fill_ranges")
  if (!is.numeric(level) || length(level) != 1L || level <= 0 || level >= 1) {
    stop("'level' must be a number between 0 and 1.", call. = FALSE)
  }
  p <- model$parameters
  a <- (1 - level) / 2
  sm <- model$samples
  alpha <- list()
  for (g in .pex_dirichlet_groups(model)) {
    for (j in seq_along(g$col)) alpha[[g$parameter[j]]] <- c(g$alpha[j], sum(g$count))
  }
  for (k in which(p$dist != "fixed")) {
    q <- if (p$dist[k] == "samples") {
      v <- sm$value[sm$parameter == p$name[k] & is.finite(sm$value)]
      stats::quantile(v, c(a, 1 - a), names = FALSE)
    } else if (p$dist[k] == "dirichlet") {
      ab <- alpha[[p$name[k]]]
      if (is.null(ab)) next
      suppressWarnings(stats::qbeta(c(a, 1 - a), ab[1L], ab[2L] - ab[1L]))
    } else {
      suppressWarnings(.pex_quantile(p[k, ], c(a, 1 - a)))
    }
    if (any(!is.finite(q))) next
    if (overwrite || !is.finite(p$dsa_low[k])) p$dsa_low[k] <- q[1L]
    if (overwrite || !is.finite(p$dsa_high[k])) p$dsa_high[k] <- q[2L]
  }
  model$parameters <- p
  model
}

# Threshold analysis ----------------------------------------------------------------

#' Threshold analysis of one parameter
#'
#' Finds the values of one parameter at which a strategy's incremental net
#' monetary benefit (INMB) against the comparator is 0, with every other input
#' at its base-case value: the values at which the decision changes. Where the
#' strategy gains QALYs, an INMB of 0 is an ICER equal to the threshold.
#'
#' The model is run at `n` evenly spaced values of the parameter, and every
#' change of sign of the INMB between two of them is refined with
#' [stats::uniroot()] to 1e-14 of the range. Two thresholds between the same
#' two values (the INMB dipping below 0 and back) are missed; the plot of
#' [pex_plot_threshold()] shows the curve. When the INMB is 0 at every value
#' (the strategies do not differ), there is no threshold.
#'
#' In a patient-level simulation, each value is a run of the simulation with
#' the same patients and random numbers as the base case, so the INMB changes
#' only with the parameter and the base case's INMB is that of [pex_run()].
#' The thresholds are those of the simulated patients: with other patients,
#' they would differ by their Monte Carlo error, which more patients reduce.
#' The search stops at 1e-6 of the range, as each of its steps is a run. A
#' simulation runs about `n` + 17 times (the values, the base case twice and
#' about 15 steps of the search for each threshold), so give a slow
#' simulation a smaller `n`.
#'
#' @param model A `pex_model`.
#' @param parameter Name of the parameter.
#' @param intervention Strategy compared with the comparator.
#' @param comparator Comparator strategy; defaults to the model setting.
#' @param wtp Willingness-to-pay threshold; defaults to the model setting.
#' @param range Lowest and highest value to search; by default the
#'   parameter's DSA low and high values.
#' @param n Number of values at which the model is run, at least 3.
#'
#' @return An object of class `pex_threshold`: a list with the `model`,
#'   `parameter`, `intervention`, `comparator`, `wtp`, `range`, `base` (the
#'   base-case `value` and `inmb`), `curve` (a data frame with `value` and
#'   `inmb` at the `n` values), `thresholds` (the values where the INMB is 0,
#'   sorted) and `regions` (a data frame with `from`, `to` and
#'   `cost_effective`: the parts of the range between thresholds and whether
#'   the INMB is positive in each).
#' @seealso [pex_plot_threshold()], [pex_run_dsa()]
#' @export
#'
#' @examples
#' th <- pex_threshold(pex_example("hiv"), "c_lami", "Combination",
#'                     range = c(0, 10000))
#' th
pex_threshold <- function(model, parameter, intervention, comparator = NULL, wtp = NULL,
                          range = NULL, n = 50L) {
  model <- .pex_read_model(model, "pex_threshold", analysis = TRUE)
  p <- model$parameters
  if (!is.character(parameter) || length(parameter) != 1L || !parameter %in% p$name) {
    stop("pex_threshold(): ", .pex_q(as.character(parameter)[1L]),
         " is not a parameter of the model.", call. = FALSE)
  }
  strategies <- model$strategies$name
  comparator <- .pex_comparator(model, comparator)
  .pex_assert_strategy(intervention, strategies, "pex_threshold", "intervention")
  .pex_assert_strategy(comparator, strategies, "pex_threshold", "comparator")
  if (identical(intervention, comparator)) {
    stop("pex_threshold(): the intervention must differ from the comparator ('",
         comparator, "').", call. = FALSE)
  }
  wtp <- wtp %||% model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp) || wtp < 0) {
    stop("pex_threshold(): 'wtp' must be a number of at least 0.", call. = FALSE)
  }
  j <- match(parameter, p$name)
  if (is.null(range)) {
    range <- c(p$dsa_low[j], p$dsa_high[j])
    if (!all(is.finite(range))) {
      stop("pex_threshold(): give the 'range' to search, or the DSA low and high ",
           "values of ", .pex_q(parameter), ".", call. = FALSE)
    }
  }
  if (!is.numeric(range) || length(range) != 2L || !all(is.finite(range)) ||
      range[1L] >= range[2L]) {
    stop("pex_threshold(): 'range' must be two finite numbers, the lower one first.",
         call. = FALSE)
  }
  n <- .pex_check_n(n, "n")
  if (n < 3L) stop("pex_threshold(): 'n' must be at least 3.", call. = FALSE)
  .pex_stop_on_errors(.pex_check_and_run(model)$checks)
  prep <- .pex_prepare(model)
  base <- .pex_base_values(model)
  ii <- match(intervention, strategies)
  ic <- match(comparator, strategies)
  inmb <- function(values) {
    pm <- matrix(base, length(values), length(base), byrow = TRUE,
                 dimnames = list(NULL, names(base)))
    pm[, j] <- values
    out <- .pex_engine(prep, pm, run_labels = paste0("threshold run with ", parameter,
                                                     " = ", signif(values, 6)))
    wtp * (out$qaly[, ii] - out$qaly[, ic]) - (out$cost[, ii] - out$cost[, ic])
  }
  grid <- seq(range[1L], range[2L], length.out = n)
  f <- inmb(grid)
  if (!all(is.finite(f))) {
    stop("pex_threshold(): the net monetary benefit is not a finite number at ",
         parameter, " = ", signif(grid[!is.finite(f)][1L], 6),
         "; search a narrower range.", call. = FALSE)
  }
  thresholds <- if (all(f == 0)) numeric(0) else grid[f == 0]
  # Each step of a simulation's search is a run of the simulation.
  tol <- diff(range) * if (model$type == "des") 1e-6 else 1e-14
  for (k in which(sign(f[-n]) * sign(f[-1L]) < 0)) {
    thresholds <- c(thresholds,
                    stats::uniroot(inmb, grid[c(k, k + 1L)], f.lower = f[k],
                                   f.upper = f[k + 1L], tol = tol)$root)
  }
  thresholds <- sort(thresholds)
  # Each part of the range between thresholds has one sign; the grid values in
  # it where the INMB is not 0 give it (none: the INMB is 0 throughout).
  edges <- unique(c(range[1L], thresholds, range[2L]))
  from <- edges[-length(edges)]
  to <- edges[-1L]
  cost_effective <- vapply(seq_along(from), function(k) {
    v <- f[grid >= from[k] & grid <= to[k] & f != 0]
    length(v) > 0L && v[1L] > 0
  }, logical(1))
  structure(list(model = model, parameter = parameter, intervention = intervention,
                 comparator = comparator, wtp = wtp, range = range,
                 base = list(value = unname(base[j]), inmb = unname(inmb(base[j]))),
                 curve = data.frame(value = grid, inmb = f), thresholds = thresholds,
                 regions = data.frame(from = from, to = to, cost_effective = cost_effective)),
            class = "pex_threshold")
}

# The result of a threshold analysis in words.
.pex_threshold_sentence <- function(x) {
  num <- function(v) .pex_num_label(v, 6)
  lo <- x$range[1L]
  hi <- x$range[2L]
  at <- paste0(" (at ", .pex_money(x$wtp, x$model$settings$currency), " per QALY) ")
  searched <- paste0(" (searched from ", num(lo), " to ", num(hi), ").")
  if (all(x$curve$inmb == 0)) {
    return(paste0(x$intervention, " has the same net monetary benefit as ", x$comparator,
                  at, "at every value of ", x$parameter, searched))
  }
  # Neighbouring regions on the same side are merged before they are named.
  runs <- rle(x$regions$cost_effective)
  last <- cumsum(runs$lengths)
  first <- last - runs$lengths + 1L
  from <- x$regions$from[first[runs$values]]
  to <- x$regions$to[last[runs$values]]
  where <- if (length(from) == 0L) {
    paste("at any value of", x$parameter)
  } else if (from[1L] == lo && to[1L] == hi) {
    paste("at every value of", x$parameter)
  } else {
    parts <- ifelse(from == lo, paste("below", num(to)),
                    ifelse(to == hi, paste("above", num(from)),
                           paste("between", num(from), "and", num(to))))
    paste("when", x$parameter, "is", paste(parts, collapse = " or "))
  }
  paste0(x$intervention, if (length(from) == 0L) " is not" else " is",
         " cost-effective compared with ", x$comparator, at, where, searched)
}

# For a simulation's threshold or two-way analysis `x`, the note that every
# run had the same patients; NULL for other models.
.pex_same_patients_note <- function(x) {
  if (x$model$type != "des") return(NULL)
  n <- x$model$settings$patients
  paste0("Every run simulated the same ",
         if (n == 1) "patient" else paste(formatC(n, format = "d", big.mark = ","), "patients"),
         ", with the same random numbers: with other patients, ",
         if (inherits(x, "pex_threshold")) {
           "the thresholds would differ by their Monte Carlo error."
         } else {
           "the edges between the strategies would move by their Monte Carlo error."
         })
}

#' @export
print.pex_threshold <- function(x, ...) {
  cat("Threshold analysis of ", x$parameter, " (base case ",
      .pex_num_label(x$base$value, 6), ")\n\n",
      .pex_threshold_sentence(x), "\n", sep = "")
  note <- .pex_same_patients_note(x)
  if (!is.null(note)) cat(note, "\n", sep = "")
  invisible(x)
}

# Two-way sensitivity analysis ------------------------------------------------------

#' Two-way sensitivity analysis
#'
#' Runs the model over a grid of values of two parameters, every other input
#' at its base-case value, and finds the strategy with the highest net
#' monetary benefit at each point: a map of where each strategy is the best
#' choice. With two strategies, its edge is where the intervention's
#' incremental net monetary benefit is 0 (a two-way threshold).
#'
#' The model is run at the `n` x `n` combinations of `n` evenly spaced values
#' of the two parameters, together as vectors (in chunks of 5,000 runs), and
#' at the base case. Ties go to the strategy listed first, as in the PSA.
#'
#' In a patient-level simulation, each combination is a run of the simulation
#' with the same patients and random numbers as the base case, so the map
#' changes only with the parameters; with other patients, the edges between
#' the strategies would move by their Monte Carlo error. A simulation runs
#' `n`^2 + 2 times (the default grid of 31 x 31: 963 runs), so give a slow
#' simulation a smaller `n`.
#'
#' With `n_sim` samples (a two-way PSA), the parameters are drawn as in
#' [pex_run_psa()], once, and the same `n_sim` samples are run at every
#' combination with `x` and `y` set to its values, and at the base values of
#' `x` and `y`: `n_sim` x (`n`^2 + 1) runs. A Dirichlet group that holds `x`
#' or `y` gives what they leave to its other parameters, in proportion to
#' their draws. Parameters correlated with `x` or `y` keep their draws: they
#' are not drawn given its value. The optimal strategy is then the one with
#' the highest expected net benefit, and `prob` the share of samples in which
#' each strategy has the highest net benefit: its probability of being
#' cost-effective. Not offered for patient-level simulations.
#'
#' @param model A `pex_model`.
#' @param x,y Names of the two parameters (on the horizontal and the vertical
#'   axis of [pex_plot_twoway()]).
#' @param wtp Willingness-to-pay threshold; defaults to the model setting.
#' @param x_range,y_range Lowest and highest value of each parameter; by
#'   default its DSA low and high values.
#' @param n Number of values of each parameter, from 3 to 101.
#' @param n_sim Number of samples of the other parameters at each
#'   combination, up to 100,000; 0 (the default) keeps them at their base
#'   values.
#' @param seed,sampling Random seed and sampling of the samples, as in
#'   [pex_run_psa()].
#' @param progress Optional function called after each chunk of runs with the
#'   number of runs done and the total.
#'
#' @return An object of class `pex_twoway`: a list with the `model`, `x`,
#'   `y`, `wtp`, `x_values` and `y_values` (the `n` values of each), `grid` (a
#'   data frame with `x`, `y` and `optimal`, the strategy with the highest net
#'   benefit, for the `n`^2 combinations, `x` varying fastest), `cost` and
#'   `qaly` (matrices of combinations x strategies; with samples, their
#'   means), `base` (a list with the base-case values `x` and `y` and the
#'   `optimal` strategy there), `n_sim`, and with samples `seed`, `sampling`,
#'   `prob` (a matrix of combinations x strategies) and `base$prob`.
#' @seealso [pex_plot_twoway()], [pex_threshold()]
#' @export
#'
#' @examples
#' tw <- pex_twoway(pex_example("hiv"), "c_lami", "rr_comb",
#'                  x_range = c(0, 10000), n = 21)
#' tw
#' # A two-way PSA: 100 samples of the other parameters at each combination
#' tw_psa <- pex_twoway(pex_example("hiv"), "c_lami", "rr_comb",
#'                      x_range = c(0, 10000), n = 11, n_sim = 100)
#' pex_plot_twoway(tw_psa, show = "probability")
pex_twoway <- function(model, x, y, wtp = NULL, x_range = NULL, y_range = NULL,
                       n = 31L, n_sim = 0L, seed = 12345L,
                       sampling = c("random", "latin", "sobol", "antithetic"), progress = NULL) {
  model <- .pex_read_model(model, "pex_twoway", analysis = TRUE)
  if (nrow(model$strategies) < 2L) {
    stop("pex_twoway(): the model needs at least two strategies to compare.", call. = FALSE)
  }
  p <- model$parameters
  for (par in list(x, y)) {
    if (!is.character(par) || length(par) != 1L || !par %in% p$name) {
      stop("pex_twoway(): ", .pex_q(as.character(par)[1L]),
           " is not a parameter of the model.", call. = FALSE)
    }
  }
  if (x == y) {
    stop("pex_twoway(): 'x' and 'y' must be different parameters.", call. = FALSE)
  }
  wtp <- wtp %||% model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp) || wtp < 0) {
    stop("pex_twoway(): 'wtp' must be a number of at least 0.", call. = FALSE)
  }
  jx <- match(x, p$name)
  jy <- match(y, p$name)
  check_range <- function(range, j, arg) {
    if (is.null(range)) {
      range <- c(p$dsa_low[j], p$dsa_high[j])
      if (!all(is.finite(range))) {
        stop("pex_twoway(): give '", arg, "', or the DSA low and high values of ",
             .pex_q(p$name[j]), ".", call. = FALSE)
      }
    }
    if (!is.numeric(range) || length(range) != 2L || !all(is.finite(range)) ||
        range[1L] >= range[2L]) {
      stop("pex_twoway(): '", arg, "' must be two finite numbers, the lower one first.",
           call. = FALSE)
    }
    range
  }
  x_range <- check_range(x_range, jx, "x_range")
  y_range <- check_range(y_range, jy, "y_range")
  n <- .pex_check_n(n, "n", max = 101)
  if (n < 3L) stop("pex_twoway(): 'n' must be at least 3.", call. = FALSE)
  if (!(is.numeric(n_sim) && length(n_sim) == 1L && is.finite(n_sim) && n_sim >= 0 &&
        n_sim == round(n_sim) && n_sim <= 1e5)) {
    stop("pex_twoway(): 'n_sim' must be 0 (no samples) or a whole number of samples up ",
         "to 100,000.", call. = FALSE)
  }
  n_sim <- as.integer(n_sim)
  if (n_sim > 0L && model$type == "des") {
    stop("pex_twoway(): a two-way PSA is not offered for patient-level simulations, where ",
         "each sample at each combination would be a run of the simulation. Use n_sim = 0.",
         call. = FALSE)
  }
  sampling <- .pex_match_arg(sampling, "sampling", "pex_twoway")
  .pex_stop_on_errors(.pex_check_and_run(model)$checks)
  x_values <- seq(x_range[1L], x_range[2L], length.out = n)
  y_values <- seq(y_range[1L], y_range[2L], length.out = n)
  base <- .pex_base_values(model)
  # The n^2 combinations, x varying fastest, then the base case.
  grid <- seq_len(n * n)
  last <- n * n + 1L
  gx <- c(rep(x_values, n), base[[jx]])
  gy <- c(rep(y_values, each = n), base[[jy]])
  label <- function(g) {
    paste0("two-way run with ", x, " = ", signif(gx[g], 6), ", ", y, " = ", signif(gy[g], 6))
  }
  prep <- .pex_prepare(model)
  strategies <- model$strategies$name
  prob <- NULL
  if (n_sim > 0L) {
    psa <- .pex_twoway_psa(model, prep, jx, jy, gx, gy, wtp, n_sim, seed, sampling,
                           progress, label)
    cost <- psa$cost
    qaly <- psa$qaly
    prob <- psa$prob
  } else {
    pm <- matrix(base, last, length(base), byrow = TRUE, dimnames = list(NULL, names(base)))
    pm[, jx] <- gx
    pm[, jy] <- gy
    chunks <- split(seq_len(last), ceiling(seq_len(last) / 5000))
    parts <- lapply(chunks, function(idx) {
      out <- .pex_engine(prep, pm[idx, , drop = FALSE], run_labels = \(i) label(idx[i]))
      if (is.function(progress)) progress(idx[length(idx)], last)
      out
    })
    stack <- function(field) {
      out <- do.call(rbind, lapply(parts, `[[`, field))
      dimnames(out) <- list(NULL, strategies)
      out
    }
    cost <- stack("cost")
    qaly <- stack("qaly")
  }
  optimal <- strategies[.pex_nmb_best(wtp * qaly - cost)]
  structure(list(model = model, x = x, y = y, wtp = wtp, x_values = x_values,
                 y_values = y_values,
                 grid = data.frame(x = gx[grid], y = gy[grid], optimal = optimal[grid]),
                 cost = cost[grid, , drop = FALSE], qaly = qaly[grid, , drop = FALSE],
                 base = c(list(x = gx[last], y = gy[last], optimal = optimal[last]),
                          if (n_sim > 0L) list(prob = prob[last, ])),
                 n_sim = n_sim, seed = if (n_sim > 0L) seed,
                 sampling = if (n_sim > 0L) sampling,
                 prob = if (n_sim > 0L) prob[grid, , drop = FALSE]),
            class = "pex_twoway")
}

# A two-way PSA (D203): the samples of the model's parameters, drawn once,
# run at each combination of `gx` and `gy` (the grid, then the base case)
# with x and y (columns `jx`, `jy`) set to its values. The runs go through
# the combinations x samples in order, 5,000 at a time, never all at once;
# each combination's mean costs and QALYs and the share of its samples in
# which each strategy has the highest net benefit (`prob`) add up chunk by
# chunk. A list of three matrices of combinations x strategies.
.pex_twoway_psa <- function(model, prep, jx, jy, gx, gy, wtp, n_sim, seed, sampling,
                            progress, label) {
  samples <- pex_sample_parameters(model, n_sim, seed, sampling)
  K <- prep$K
  G <- length(gx)
  total <- G * n_sim
  cost <- qaly <- wins <- matrix(0, G, K, dimnames = list(NULL, model$strategies$name))
  set_cols <- c(jx, jy)
  groups <- Filter(function(g) any(g$col %in% set_cols), prep$dirichlet)
  for (start in seq(1, total, by = 5000)) {
    idx <- start:min(start + 4999, total)
    g <- (idx - 1L) %/% n_sim + 1L
    s <- (idx - 1L) %% n_sim + 1L
    run_label <- \(i) paste0(label(g[i]), ", PSA sample ", s[i])
    pm <- samples[s, , drop = FALSE]
    pm[, jx] <- gx[g]
    pm[, jy] <- gy[g]
    # A Dirichlet group with x or y (D183): its other parameters share what
    # x and y leave of the sample's total, in proportion to their draws.
    for (gr in groups) {
      set <- gr$col %in% set_cols
      if (all(set)) next
      left <- rowSums(samples[s, gr$col, drop = FALSE]) -
        rowSums(pm[, gr$col[set], drop = FALSE])
      if (any(left < -1e-9)) {
        stop(run_label(which(left < -1e-9)[1L]), ": the probabilities of Dirichlet group ",
             .pex_q(gr$group), " that it sets add up to more than the group's total, so ",
             "the others of the group cannot make up the rest. Keep them within it.",
             call. = FALSE)
      }
      free <- pm[, gr$col[!set], drop = FALSE]
      sums <- rowSums(free)
      zero <- sums == 0
      if (any(zero)) {
        free[zero, ] <- matrix(gr$value[!set], sum(zero), ncol(free), byrow = TRUE)
        sums[zero] <- sum(gr$value[!set])
      }
      pm[, gr$col[!set]] <- free * (pmax(left, 0) / sums)
    }
    out <- .pex_engine(prep, pm, run_labels = run_label)
    at <- unique(g)
    cost[at, ] <- cost[at, ] + rowsum(out$cost, g, reorder = FALSE)
    qaly[at, ] <- qaly[at, ] + rowsum(out$qaly, g, reorder = FALSE)
    best <- .pex_nmb_best(wtp * out$qaly - out$cost)
    wins[at, ] <- wins[at, ] + rowsum(diag(K)[best, , drop = FALSE], g, reorder = FALSE)
    if (is.function(progress)) progress(idx[length(idx)], total)
  }
  list(cost = cost / n_sim, qaly = qaly / n_sim, prob = wins / n_sim)
}

# The result of a two-way analysis in words.
.pex_twoway_sentence <- function(x) {
  num <- function(v) .pex_num_label(v, 6)
  count <- table(factor(x$grid$optimal, levels = x$model$strategies$name))
  count <- sort(count[count > 0L], decreasing = TRUE)
  pct <- 100 * count / sum(count)
  shares <- paste(names(count), "at", ifelse(pct < 1, "under 1%", paste0(round(pct), "%")))
  if (length(shares) > 1L) {
    shares <- paste(paste(shares[-length(shares)], collapse = ", "), "and",
                    shares[length(shares)])
  }
  over <- paste0("Over the grid (", x$x, " from ", num(x$x_values[1L]), " to ",
                 num(x$x_values[length(x$x_values)]), " and ", x$y, " from ",
                 num(x$y_values[1L]), " to ", num(x$y_values[length(x$y_values)]), ", ",
                 length(x$x_values), " values each), ")
  at <- paste0("At ", .pex_money(x$wtp, x$model$settings$currency), " per QALY, ")
  base <- paste0("(", x$x, " = ", num(x$base$x), ", ", x$y, " = ", num(x$base$y), ")")
  if (!isTRUE(x$n_sim > 0L)) {
    return(paste0(at, x$base$optimal, " is optimal in the base case ", base, ". ", over,
                  if (length(count) == 1L) {
                    paste(names(count), "is optimal at every combination.")
                  } else {
                    paste0("the optimal strategy is ", shares, " of the combinations.")
                  }))
  }
  # A two-way PSA (D203): the expected net benefit decides, and the
  # probability of the base case's optimal strategy over the grid.
  k <- x$base$optimal
  range <- unique(.pex_pct(range(x$prob[, k])))
  paste0(at, "with ", x$x, " and ", x$y, " at their base values ", base, " and the other ",
         "parameters drawn in ", formatC(x$n_sim, format = "d", big.mark = ","),
         " samples, ", k, " has the highest expected net benefit, and the highest net ",
         "benefit in ", .pex_pct(x$base$prob[[k]]), " of the samples. ", over,
         if (length(count) == 1L) {
           paste(names(count), "has the highest expected net benefit at every combination")
         } else {
           paste0("the strategy with the highest expected net benefit is ", shares,
                  " of the combinations")
         },
         ", and the probability that ", k, " is cost-effective ",
         if (length(range) == 1L) paste("is", range, "at every one.") else {
           paste0("ranges from ", range[1L], " to ", range[2L], ".")
         })
}

#' @export
print.pex_twoway <- function(x, ...) {
  cat("Two-way sensitivity analysis of ", x$x, " and ", x$y, "\n\n",
      .pex_twoway_sentence(x), "\n", sep = "")
  note <- .pex_same_patients_note(x)
  if (!is.null(note)) cat(note, "\n", sep = "")
  invisible(x)
}

# The optimal strategy over each parameter's range ---------------------------------

#' The optimal strategy over each parameter's range
#'
#' Runs the model at values across the range of each of one or more
#' parameters, one parameter at a time and every other input at its base-case
#' value, and finds the strategy with the highest net monetary benefit at each
#' value and the values at which it changes. Where [pex_threshold()] follows
#' one strategy against the comparator, this follows every strategy at once.
#'
#' The model is run at `n` evenly spaced values of each parameter, together as
#' vectors (in chunks of 5,000 runs), and at the base case. Ties go to the
#' strategy listed first, as in the PSA. Where the optimal strategy differs
#' between two neighbouring values, the value at which the two strategies' net
#' monetary benefits are equal is found with [stats::uniroot()] to 1e-14 of
#' the range. A strategy that is optimal only between two neighbouring values
#' is missed; a larger `n` finds it.
#'
#' In a patient-level simulation, each value is a run of the simulation with
#' the same patients and random numbers as the base case, so the values where
#' the optimal strategy changes are those of the simulated patients; the
#' search stops at 1e-6 of the range, as each of its steps is a run. A
#' simulation runs `n` times for each parameter, once for the base case and
#' about 15 times for each change, so give a slow simulation a smaller `n`.
#'
#' @param model A `pex_model`.
#' @param parameters Names of the parameters; by default every parameter with
#'   DSA low and high values.
#' @param wtp Willingness-to-pay threshold; defaults to the model setting.
#' @param ranges Lowest and highest value of each parameter: a list of pairs
#'   named by parameter (a parameter left out takes its DSA low and high
#'   values) or, for one parameter, one pair. By default the DSA low and high
#'   values.
#' @param n Number of values of each parameter, at least 3.
#'
#' @return An object of class `pex_oneway`: a list with the `model`, `wtp`,
#'   `parameters` (a data frame with `parameter`, `low`, `high` and the `base`
#'   value), `curve` (a data frame with `parameter`, `value`, `strategy`,
#'   `cost`, `qaly`, `nmb`, the net monetary benefit, and `optimal`, whether
#'   the strategy has the highest net benefit, at the `n` values of each
#'   parameter), `changes` (a data frame with `parameter`, `value`, `from` and
#'   `to`: where the optimal strategy changes), `regions` (a data frame with
#'   `parameter`, `from`, `to` and `optimal`: the parts of each range between
#'   changes and the optimal strategy in each) and `base` (a list with each
#'   strategy's `nmb` in the base case and the `optimal` strategy there).
#' @seealso [pex_plot_oneway()], [pex_threshold()], [pex_run_dsa()]
#' @export
#'
#' @examples
#' ow <- pex_oneway(pex_example("sick_sicker"), n = 21)
#' ow
#' pex_plot_oneway(ow)
#' pex_plot_oneway(ow, "u_trtA")
pex_oneway <- function(model, parameters = NULL, wtp = NULL, ranges = NULL, n = 50L) {
  model <- .pex_read_model(model, "pex_oneway", analysis = TRUE)
  strategies <- model$strategies$name
  K <- length(strategies)
  if (K < 2L) {
    stop("pex_oneway(): the model needs at least two strategies to compare.", call. = FALSE)
  }
  p <- model$parameters
  if (is.null(parameters)) {
    parameters <- p$name[is.finite(p$dsa_low) & is.finite(p$dsa_high)]
    if (length(parameters) == 0L) {
      stop("pex_oneway(): no parameter has DSA low and high values; give 'parameters' and ",
           "their 'ranges'.", call. = FALSE)
    }
  }
  if (!is.character(parameters) || length(parameters) == 0L || anyNA(parameters) ||
      anyDuplicated(parameters) > 0L) {
    stop("pex_oneway(): 'parameters' must be names of parameters, each given once.",
         call. = FALSE)
  }
  unknown <- setdiff(parameters, p$name)
  if (length(unknown) > 0L) {
    stop("pex_oneway(): ", .pex_q(unknown[1L]), " is not a parameter of the model.",
         call. = FALSE)
  }
  wtp <- wtp %||% model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp) || wtp < 0) {
    stop("pex_oneway(): 'wtp' must be a number of at least 0.", call. = FALSE)
  }
  if (is.numeric(ranges) && length(parameters) == 1L) {
    ranges <- stats::setNames(list(ranges), parameters)
  }
  if (!is.null(ranges) && (!is.list(ranges) || is.null(names(ranges)) ||
                           !all(names(ranges) %in% parameters))) {
    stop("pex_oneway(): 'ranges' must be a list of pairs named by the parameters of the ",
         "analysis, or one pair for one parameter.", call. = FALSE)
  }
  j <- match(parameters, p$name)
  lims <- vapply(seq_along(parameters), function(i) {
    r <- ranges[[parameters[i]]]
    if (is.null(r)) {
      r <- c(p$dsa_low[j[i]], p$dsa_high[j[i]])
      if (!all(is.finite(r))) {
        stop("pex_oneway(): give the range of ", .pex_q(parameters[i]), " in 'ranges', or ",
             "its DSA low and high values.", call. = FALSE)
      }
    }
    if (!is.numeric(r) || length(r) != 2L || !all(is.finite(r)) || r[1L] >= r[2L]) {
      stop("pex_oneway(): the range of ", .pex_q(parameters[i]), " must be two finite ",
           "numbers, the lower one first.", call. = FALSE)
    }
    r
  }, numeric(2))
  n <- .pex_check_n(n, "n")
  if (n < 3L) stop("pex_oneway(): 'n' must be at least 3.", call. = FALSE)
  .pex_stop_on_errors(.pex_check_and_run(model)$checks)
  k <- length(parameters)
  values <- lapply(seq_len(k), \(i) seq(lims[1L, i], lims[2L, i], length.out = n))
  base <- .pex_base_values(model)
  # The n values of each parameter in turn, then the base case.
  rows <- k * n
  which_par <- rep(seq_len(k), each = n)
  pm <- matrix(base, rows + 1L, length(base), byrow = TRUE, dimnames = list(NULL, names(base)))
  pm[cbind(seq_len(rows), j[which_par])] <- unlist(values)
  prep <- .pex_prepare(model)
  chunks <- split(seq_len(rows + 1L), ceiling(seq_len(rows + 1L) / 5000))
  parts <- lapply(chunks, function(idx) {
    .pex_engine(prep, pm[idx, , drop = FALSE], run_labels = function(i) {
      r <- idx[i]
      if (r > rows) return("base-case run")
      paste0("one-way run with ", parameters[which_par[r]], " = ",
             signif(pm[r, j[which_par[r]]], 6))
    })
  })
  stack <- function(field) do.call(rbind, lapply(parts, `[[`, field))
  cost <- stack("cost")
  qaly <- stack("qaly")
  nmb <- wtp * qaly - cost
  bad <- which(!is.finite(nmb), arr.ind = TRUE)
  if (nrow(bad) > 0L) {
    r <- bad[1L, 1L]
    stop("pex_oneway(): the net monetary benefit of ", strategies[bad[1L, 2L]],
         " is not a finite number ", if (r > rows) "in the base case" else {
           paste0("at ", parameters[which_par[r]], " = ", signif(pm[r, j[which_par[r]]], 6),
                  "; search a narrower range")
         }, ".", call. = FALSE)
  }
  best <- .pex_nmb_best(nmb)
  # The difference between the net benefits of strategies a and b with
  # parameter pk at value v.
  gap <- function(v, pk, a, b) {
    one <- base
    one[j[pk]] <- v
    out <- .pex_engine(prep, matrix(one, 1L, dimnames = list(NULL, names(base))),
                       run_labels = paste0("one-way run with ", parameters[pk], " = ",
                                           signif(v, 6)))
    wtp * (out$qaly[1L, a] - out$qaly[1L, b]) - (out$cost[1L, a] - out$cost[1L, b])
  }
  # Each step of a simulation's search is a run of the simulation.
  step <- if (model$type == "des") 1e-6 else 1e-14
  changes <- lapply(seq_len(k), function(i) {
    r <- (i - 1L) * n + seq_len(n)
    at <- which(best[r[-n]] != best[r[-1L]])
    vapply(at, function(g) {
      a <- best[r[g]]
      b <- best[r[g + 1L]]
      lo <- nmb[r[g], a] - nmb[r[g], b]
      hi <- nmb[r[g + 1L], a] - nmb[r[g + 1L], b]
      if (lo == 0) return(values[[i]][g])
      if (hi == 0) return(values[[i]][g + 1L])
      stats::uniroot(gap, values[[i]][g + 0:1], pk = i, a = a, b = b, f.lower = lo,
                     f.upper = hi, tol = diff(lims[, i]) * step)$root
    }, numeric(1))
  })
  # Each run of one optimal strategy over the values is a region; one change
  # lies between each two regions.
  regions <- do.call(rbind, lapply(seq_len(k), function(i) {
    runs <- rle(best[(i - 1L) * n + seq_len(n)])
    data.frame(parameter = parameters[i], from = c(lims[1L, i], changes[[i]]),
               to = c(changes[[i]], lims[2L, i]), optimal = strategies[runs$values],
               stringsAsFactors = FALSE)
  }))
  cut <- which(regions$parameter[-nrow(regions)] == regions$parameter[-1L])
  idx <- seq_len(rows)
  structure(list(
    model = model, wtp = wtp,
    parameters = data.frame(parameter = parameters, low = lims[1L, ], high = lims[2L, ],
                            base = unname(base[j]), stringsAsFactors = FALSE),
    curve = data.frame(parameter = rep(parameters, each = n * K),
                       value = rep(unlist(values), each = K),
                       strategy = rep(strategies, rows),
                       cost = as.vector(t(cost[idx, , drop = FALSE])),
                       qaly = as.vector(t(qaly[idx, , drop = FALSE])),
                       nmb = as.vector(t(nmb[idx, , drop = FALSE])),
                       optimal = as.vector(t(outer(best[idx], seq_len(K), `==`))),
                       stringsAsFactors = FALSE),
    changes = data.frame(parameter = regions$parameter[cut], value = regions$to[cut],
                         from = regions$optimal[cut], to = regions$optimal[cut + 1L],
                         stringsAsFactors = FALSE),
    regions = regions,
    base = list(nmb = stats::setNames(nmb[rows + 1L, ], strategies),
                optimal = strategies[best[rows + 1L]])),
    class = "pex_oneway")
}

# The result of a one-way analysis of every strategy in words: the optimal
# strategy in the base case (and, with several parameters, those whose range
# changes it), then a sentence for each parameter.
.pex_oneway_sentences <- function(x) {
  num <- function(v) .pex_num_label(v, 6)
  pars <- x$parameters
  each <- vapply(seq_len(nrow(pars)), function(i) {
    r <- x$regions[x$regions$parameter == pars$parameter[i], , drop = FALSE]
    m <- nrow(r)
    mid <- seq_len(m)[-c(1L, m)]
    parts <- if (m == 1L) {
      paste(r$optimal, "throughout")
    } else {
      c(paste(r$optimal[1L], "up to", num(r$to[1L])),
        if (m > 2L) paste(r$optimal[mid], "from", num(r$from[mid]), "to", num(r$to[mid])),
        paste(r$optimal[m], "from", num(r$from[m])))
    }
    paste0("As ", pars$parameter[i], " goes from ", num(pars$low[i]), " to ",
           num(pars$high[i]), ", the optimal strategy is ", .pex_and(parts), ".")
  }, character(1))
  changed <- unique(x$changes$parameter)
  head <- paste0("At ", .pex_money(x$wtp, x$model$settings$currency), " per QALY, ",
                 x$base$optimal, " is optimal in the base case.",
                 if (nrow(pars) > 1L) {
                   if (length(changed) == 0L) {
                     paste0(" It stays optimal over the ranges of all ", nrow(pars),
                            " parameters.")
                   } else {
                     paste0(" The optimal strategy changes over the range of ",
                            length(changed), " of the ", nrow(pars), " parameters: ",
                            .pex_and(changed), ".")
                   }
                 })
  c(head, each)
}

#' @export
print.pex_oneway <- function(x, ...) {
  cat("Optimal strategy over each parameter's range\n\n",
      paste(.pex_oneway_sentences(x), collapse = "\n"), "\n", sep = "")
  note <- .pex_same_patients_note(x)
  if (!is.null(note)) cat(note, "\n", sep = "")
  invisible(x)
}

# Scenarios -------------------------------------------------------------------------

# The model with the changes in `ch` (rows of .pex_scenario_changes() without
# problems) and without scenarios. In a calculation's scenario formula, the
# calculation's own name stands for its base-case formula; the newlines keep
# a comment at the end of that formula from hiding the closing bracket. The
# parameters of a Dirichlet group that the changes leave as they are share
# what the changed ones leave of the group's total, as in the base case
# (D183); the model's checks refuse a share below 0.
.pex_apply_changes <- function(model, ch) {
  x <- unclass(model)
  for (k in seq_len(nrow(ch))) {
    input <- ch$input[k]
    kind <- ch$kind[k]
    # A parameter that holds a cohort model's discount rate changes the
    # setting, whose value it takes (item 109).
    if (kind == "parameter" && input %in% .pex_discount_names &&
        x$type %in% c("markov", "psm")) {
      kind <- "setting"
    }
    if (kind == "parameter") {
      x$parameters$value[x$parameters$name == input] <- ch$number[k]
    } else if (kind == "calculation") {
      row <- x$calculations$name == input
      base <- paste0("(\n", x$calculations$expression[row][1L], "\n)")
      x$calculations$expression[row] <-
        .pex_rename_symbols(ch$text[k], stats::setNames(base, input))
    } else if (input == "time_horizon") {
      x$settings$n_cycles <- as.integer(ch$n_cycles[k])
    } else if (input %in% .pex_scenario_words) {
      x$settings[[input]] <- ch$text[k]
    } else {
      x$settings[[input]] <- ch$number[k]
      # A scenario's discount rate holds for the whole time horizon: the later
      # rates of the base case's changes are left out (D261).
      if (input %in% c("discount_costs", "discount_effects")) {
        x$settings[[paste0(input, "_after")]] <- NA_real_
      }
    }
  }
  changed <- ch$input[ch$kind == "parameter"]
  for (g in .pex_dirichlet_groups(model)) {
    set <- g$parameter %in% changed
    if (!any(set) || all(set)) next
    left <- sum(g$value) - sum(x$parameters$value[g$col[set]])
    x$parameters$value[g$col[!set]] <- g$value[!set] * left / sum(g$value[!set])
  }
  x$scenarios <- NULL
  .pex_as_model(x)
}

# Warnings that differ only in their numbers (outside quoted names) are the
# same warning: a scenario that shortens the horizon changes how much of the
# cohort is still alive at the end, not the warning that some of it is.
.pex_warning_key <- function(message) {
  vapply(strsplit(message, "'", fixed = TRUE), function(p) {
    outside <- seq_along(p) %% 2L == 1L
    p[outside] <- gsub("[0-9][0-9.e+-]*", "#", p[outside])
    paste(p, collapse = "'")
  }, character(1))
}

#' Apply a scenario to a PExEasy model
#'
#' Returns the model with the changes of one of its scenarios (see the
#' `scenarios` argument of [pex_model()]), for example to run a DSA or a
#' threshold analysis of that scenario. [pex_run_psa()] runs the PSA of a
#' scenario itself, with the warnings of the scenario's model.
#'
#' @param model A `pex_model` with scenarios.
#' @param scenario Name of the scenario.
#'
#' @return The changed `pex_model`, without scenarios. Parameters keep their
#'   distribution and DSA range: a new value moves the distribution (its mean;
#'   its median for lognormal and its mode for triangular and PERT
#'   distributions).
#' @seealso [pex_run_scenarios()], [pex_run_psa()]
#' @export
#'
#' @examples
#' m <- pex_example("hiv")
#' m$scenarios
#' short <- pex_apply_scenario(m, "Time horizon 10 years")
#' short$settings$n_cycles
pex_apply_scenario <- function(model, scenario) {
  model <- .pex_read_model(model, "pex_apply_scenario")
  .pex_apply_changes(model, .pex_scenario_rows(model, scenario, "pex_apply_scenario"))
}

#' Add scenarios of other discount rates
#'
#' Adds to a model one scenario per rate, in which costs and health effects
#' are both discounted at that rate. The default rates, 1.5% and 0%, are the
#' scenarios HTA bodies often ask for: 1.5% for effects that last a long time
#' (NICE), and no discounting, which shows how much discounting changes the
#' results.
#'
#' A scenario is named "Discounting at 1.5%" ("No discounting" at 0%), and it
#' replaces a scenario of the same name, so that adding the scenarios again
#' changes nothing. As in every scenario that changes a discount rate, the
#' rate holds for the whole time horizon: rates of the base case that change
#' after some years are left out (D261). A rate that the model already uses
#' for both costs and effects is left out, as its scenario would be the base
#' case.
#'
#' @param model A `pex_model` other than a decision tree, which has no time.
#' @param rates Annual discount rates, each at least 0 and below 1 (0.015 for
#'   1.5%).
#'
#' @return The model with the scenarios added.
#' @seealso [pex_run_scenarios()], and the `scenarios` argument of
#'   [pex_model()] for other scenarios.
#' @export
#'
#' @examples
#' m <- pex_add_discount_scenarios(pex_example("thr"))
#' m$scenarios
pex_add_discount_scenarios <- function(model, rates = c(0.015, 0)) {
  model <- .pex_read_model(model, "pex_add_discount_scenarios")
  if (model$type == "decision_tree") {
    stop("pex_add_discount_scenarios(): a decision tree has no time, so nothing in it ",
         "is discounted.", call. = FALSE)
  }
  if (!is.numeric(rates) || !length(rates) || anyNA(rates) || any(rates < 0 | rates >= 1)) {
    stop("pex_add_discount_scenarios(): 'rates' must be annual rates of at least 0 and ",
         "below 1, such as 0.015 for 1.5%.", call. = FALSE)
  }
  s <- model$settings
  rates <- unique(rates)
  rates <- rates[!(rates == s$discount_costs & rates == s$discount_effects)]
  if (!length(rates)) return(model)
  percent <- formatC(100 * rates, digits = 6, format = "fg", flag = "-")
  name <- ifelse(rates == 0, "No discounting", paste0("Discounting at ", trimws(percent), "%"))
  x <- unclass(model)
  x$scenarios <- rbind(
    x$scenarios[!x$scenarios$scenario %in% name, , drop = FALSE],
    data.frame(scenario = rep(name, each = 2L),
               input = rep(c("discount_costs", "discount_effects"), length(rates)),
               value = rep(.pex_num_text(rates), each = 2L)))
  .pex_as_model(x)
}

# The changes of one scenario of the model (rows of .pex_scenario_changes()),
# for `fn`, named in the messages: stops when `scenario` is not the name of
# one of the model's scenarios or the scenario has problems.
.pex_scenario_rows <- function(model, scenario, fn) {
  if (!is.character(scenario) || length(scenario) != 1L || is.na(scenario)) {
    stop(fn, "(): 'scenario' must be the name of one of the model's scenarios.",
         call. = FALSE)
  }
  if (!nzchar(scenario) || !scenario %in% model$scenarios$scenario) {
    stop(fn, "(): ", .pex_q(scenario), " is not one of the scenarios of the model.",
         call. = FALSE)
  }
  ch <- .pex_scenario_changes(model)
  ch <- ch[ch$scenario == scenario, , drop = FALSE]
  .pex_stop_on_problems(ch$problem[!is.na(ch$problem)],
                        paste0("Scenario ", .pex_q(scenario), " cannot be applied"))
  ch
}

# The warnings of a scenario's run (`checks`, from .pex_check_and_run()) that
# the base case's do not include (`base_keys`, from .pex_warning_key()), then
# the rounding of its time horizon (`rows`, its changes), as section, item and
# message. Parameter warnings concern the PSA and the DSA: the scenario
# analysis leaves them out (`parameters = FALSE`), and the PSA of a scenario
# keeps those about distributions, leaving out the two about DSA ranges
# (from .pex_check_parameters()) and the one about a value outside the range
# of its samples, which the PSA's own warning replaces (D127). Those about
# the calibration, which runs on the base case alone, are left out.
.pex_scenario_warnings <- function(checks, base_keys, rows, parameters) {
  in_parameters <- checks$section == "Parameters"
  unused <- paste0("DSA needs both a low and a high value|the base value is outside the DSA ",
                   "range|is outside the range of its samples")
  left_out <- if (parameters) in_parameters & grepl(unused, checks$message) else in_parameters
  left_out <- left_out | checks$section %in% .pex_calibration_sections
  w <- checks[checks$severity == "warning" & !left_out &
                !.pex_warning_key(checks$message) %in% base_keys, , drop = FALSE]
  notes <- rows$note[!is.na(rows$note)]
  data.frame(section = c(w$section, rep("Settings", length(notes))),
             item = c(w$item, rep("time_horizon", length(notes))),
             message = c(w$message, notes), stringsAsFactors = FALSE)
}

# The changes of a scenario (`rows`) to parameters with a uniform
# distribution, which a PSA draws from their minimum to their maximum
# whatever their value.
.pex_uniform_changes <- function(model, rows) {
  rows <- rows[rows$kind == "parameter", , drop = FALSE]
  p <- model$parameters[match(rows$input, model$parameters$name), , drop = FALSE]
  uniform <- p$dist == "uniform"
  data.frame(parameter = rows$input[uniform], value = rows$number[uniform],
             min = p$min[uniform], max = p$max[uniform], stringsAsFactors = FALSE)
}

# The changes of a scenario (`rows`) to parameters drawn from a set of samples
# (D127), which a PSA draws from their samples whatever their value, with the
# set of each.
.pex_samples_changes <- function(model, rows) {
  rows <- rows[rows$kind == "parameter", , drop = FALSE]
  p <- model$parameters[match(rows$input, model$parameters$name), , drop = FALSE]
  drawn <- p$dist == "samples"
  sm <- model$samples
  data.frame(parameter = rows$input[drawn], value = rows$number[drawn],
             set = sm$set[match(rows$input[drawn], sm$parameter)], stringsAsFactors = FALSE)
}

#' Run a scenario analysis
#'
#' Runs the base case and the scenarios of a model (see the `scenarios`
#' argument of [pex_model()]). Every scenario is checked and run as a model of
#' its own, so its results are exactly those of [pex_run()] on
#' `pex_apply_scenario(model, scenario)`.
#'
#' @param model A `pex_model` with scenarios.
#' @param scenarios Names of the scenarios to run; all by default.
#'
#' @return An object of class `pex_scenarios`: a list with the `model`,
#'   `runs`, a data frame with `scenario` (the base case is `"Base case"`),
#'   `strategy` and the discounted `cost`, `qaly` and `ly`, `outcomes` (with
#'   outcomes counted in their own units: their totals, a column per outcome
#'   and a row per row of `runs`), and `checks`, the
#'   warnings of each scenario that the base case does not have (with the
#'   `scenario`, `section`, `item` and `message`), and time horizons that were
#'   rounded to whole cycles. A warning the base case has with other numbers
#'   counts as the same warning, and warnings about parameter distributions,
#'   DSA ranges and the calibration are left out: they do not affect these
#'   results. Use [pex_compare_scenarios()] for incremental results. For a
#'   cohort model, `costs_by_cycle` holds each run's undiscounted cost of each
#'   cycle, with the half-cycle correction and one-off costs (the `cost` of
#'   [pex_run()]'s `cycles_by_category`): a list with an array cycles x
#'   strategies x cost categories for each run, named as in `runs`, from
#'   which [pex_budget_impact()] gives the budget impact of each scenario.
#'   `costs_at_start` holds, in the same way, a matrix strategies x cost
#'   categories of the costs each run counts once at the start, which its
#'   first cycle includes. Both are `NULL` for a patient-level simulation.
#' @seealso [pex_apply_scenario()], [pex_plot_scenarios()]
#' @export
#'
#' @examples
#' sc <- pex_run_scenarios(pex_example("hiv"))
#' sc
#' pex_compare_scenarios(sc)
pex_run_scenarios <- function(model, scenarios = NULL) {
  model <- .pex_read_model(model, "pex_run_scenarios", analysis = TRUE)
  ch <- .pex_scenario_changes(model)
  if (nrow(ch) == 0L) {
    stop("The model has no scenarios. Add them to its scenarios table.", call. = FALSE)
  }
  named <- unique(ch$scenario[nzchar(ch$scenario)])
  if (is.null(scenarios)) {
    scenarios <- named
    used <- rep(TRUE, nrow(ch))
  } else {
    if (!is.character(scenarios) || length(scenarios) == 0L || anyNA(scenarios)) {
      stop("pex_run_scenarios(): 'scenarios' must be scenario names.", call. = FALSE)
    }
    unknown <- setdiff(scenarios, named)
    if (length(unknown) > 0L) {
      stop("pex_run_scenarios(): ", paste(.pex_q(unknown), collapse = ", "),
           if (length(unknown) > 1L) " are not scenarios" else " is not a scenario",
           " of the model.", call. = FALSE)
    }
    scenarios <- unique(scenarios)
    used <- ch$scenario %in% scenarios
  }
  .pex_stop_on_problems(ch$problem[used & !is.na(ch$problem)],
                        "Some scenarios cannot be run")
  base <- .pex_check_and_run(model)
  .pex_stop_on_errors(base$checks)
  base_warnings <- .pex_warning_key(base$checks$message[base$checks$severity == "warning"])
  outs <- list(base$out)
  checks <- data.frame(scenario = character(), section = character(),
                       item = character(), message = character(),
                       stringsAsFactors = FALSE)
  for (s in scenarios) {
    rows <- ch[ch$scenario == s, , drop = FALSE]
    res <- .pex_check_and_run(.pex_apply_changes(model, rows))
    .pex_stop_on_problems(res$checks$message[res$checks$severity == "error"],
                          paste0("Scenario ", .pex_q(s), " cannot be run"))
    w <- .pex_scenario_warnings(res$checks, base_warnings, rows, parameters = FALSE)
    checks <- rbind(checks, data.frame(scenario = rep(s, nrow(w)), w,
                                       stringsAsFactors = FALSE))
    outs[[length(outs) + 1L]] <- res$out
  }
  strategies <- model$strategies$name
  labels <- c(.pex_base_label, scenarios)
  total <- function(what) unlist(lapply(outs, \(o) unname(o[[what]][1L, ])))
  runs <- data.frame(scenario = rep(labels, each = length(strategies)),
                     strategy = rep(strategies, length(outs)), cost = total("cost"),
                     qaly = total("qaly"), ly = total("ly"), stringsAsFactors = FALSE)
  # Each run's undiscounted cost of each cycle, strategy and category, for
  # the budget impact of each scenario (D95).
  categories <- model$cost_categories$name
  # A decision tree's undiscounted costs (strategies x categories), all at
  # the start, as one cycle (D119).
  tree_costs <- function(o) {
    m <- t(matrix(o$cat_undisc, length(categories), length(strategies)))
    dimnames(m) <- list(strategies, categories)
    m
  }
  costs_by_cycle <- if (model$type == "decision_tree") {
    stats::setNames(lapply(outs, function(o) {
      array(tree_costs(o), c(1L, length(strategies), length(categories)),
            dimnames = list(NULL, strategies, categories))
    }), labels)
  } else if (model$type != "des") {
    stats::setNames(lapply(outs, function(o) {
      n <- nrow(o$cycles[[strategies[1L]]])
      costs <- array(0, c(n, length(strategies), length(categories)),
                     dimnames = list(NULL, strategies, categories))
      for (k in strategies) costs[, k, ] <- o$cycles_by_category[[k]]
      costs
    }), labels)
  }
  # The costs each run counts once at the start, which its first cycle
  # includes (D98).
  costs_at_start <- if (model$type == "decision_tree") {
    stats::setNames(lapply(outs, tree_costs), labels)
  } else if (model$type != "des") {
    stats::setNames(lapply(outs, function(o) {
      costs <- matrix(0, length(strategies), length(categories),
                      dimnames = list(strategies, categories))
      for (k in strategies) costs[k, ] <- o$start_values[[k]][-1L]
      costs
    }), labels)
  }
  structure(list(model = model, runs = runs, checks = checks, costs_by_cycle = costs_by_cycle,
                 costs_at_start = costs_at_start,
                 outcomes = do.call(rbind, lapply(outs, .pex_counted_outcomes, model = model))),
            class = "pex_scenarios")
}

#' Compare strategies in every scenario
#'
#' Compares strategies with a comparator in the base case and in every
#' scenario of a [pex_run_scenarios()] result, as [pex_compare()] does.
#'
#' @param x A `pex_scenarios` object from [pex_run_scenarios()].
#' @param intervention Strategies to compare with the comparator; by default
#'   all the others.
#' @param comparator Comparator strategy; defaults to the model setting.
#' @param wtp Willingness-to-pay threshold; defaults to the model setting.
#' @param natural Optional name of an outcome counted in its own units, whose
#'   difference and cost per outcome avoided (or gained, when more are
#'   better) are added (L34).
#'
#' @return A data frame with one row per strategy and scenario, the base case
#'   first: `scenario`, `strategy`, `comparator`, `inc_cost`, `inc_qaly`,
#'   `icer`, `inmb`, `inmb_change` (the INMB minus that of the base case),
#'   `quadrant` and `cost_effective`; with `natural`, also `inc_outcome` (the
#'   difference in the outcome) and `cost_per_outcome`.
#' @seealso [pex_plot_scenarios()]
#' @export
#'
#' @examples
#' sc <- pex_run_scenarios(pex_example("hiv"))
#' pex_compare_scenarios(sc, wtp = 10000)
pex_compare_scenarios <- function(x, intervention = NULL, comparator = NULL,
                                  wtp = NULL, natural = NULL) {
  if (!inherits(x, "pex_scenarios")) {
    stop("'x' must be a pex_scenarios object from pex_run_scenarios().", call. = FALSE)
  }
  model <- x$model
  nat <- if (!is.null(natural)) {
    .pex_natural_choice(model, "cost_per_outcome", natural, x$outcomes, "pex_compare_scenarios")
  }
  strategies <- model$strategies$name
  comparator <- .pex_comparator(model, comparator)
  .pex_assert_strategy(comparator, strategies, "pex_compare_scenarios", "comparator")
  intervention <- intervention %||% setdiff(strategies, comparator)
  for (iv in intervention) {
    .pex_assert_strategy(iv, strategies, "pex_compare_scenarios", "intervention")
  }
  if (comparator %in% intervention) {
    stop("pex_compare_scenarios(): the intervention must differ from the comparator (",
         .pex_q(comparator), ").", call. = FALSE)
  }
  wtp <- wtp %||% model$settings$wtp
  r <- x$runs
  labels <- unique(r$scenario)
  out <- do.call(rbind, lapply(labels, function(s) {
    d <- r[r$scenario == s, , drop = FALSE]
    p <- pex_compare(d$cost, d$qaly, d$strategy, comparator, wtp)
    p <- p[match(intervention, p$strategy), , drop = FALSE]
    data.frame(scenario = rep(s, nrow(p)), p, stringsAsFactors = FALSE)
  }))
  base <- out[out$scenario == .pex_base_label, , drop = FALSE]
  out$inmb_change <- out$inmb - base$inmb[match(out$strategy, base$strategy)]
  names(out)[names(out) == "inc_effect"] <- "inc_qaly"
  keep <- c("scenario", "strategy", "comparator", "inc_cost", "inc_qaly", "icer", "inmb",
            "inmb_change", "quadrant", "cost_effective")
  if (!is.null(nat)) {
    v <- x$outcomes[, nat$name]
    at <- \(s, k) v[which(r$scenario == s & r$strategy == k)]
    d_out <- mapply(\(s, k) at(s, k) - at(s, comparator), out$scenario, out$strategy)
    out$inc_outcome <- unname(d_out)
    out$cost_per_outcome <- ifelse(d_out == 0, NA_real_, out$inc_cost / (nat$sign * d_out))
    keep <- c(keep, "inc_outcome", "cost_per_outcome")
  }
  out <- out[order(match(out$strategy, intervention), match(out$scenario, labels)), keep,
             drop = FALSE]
  rownames(out) <- NULL
  out
}

#' @export
print.pex_scenarios <- function(x, ...) {
  s <- x$model$settings
  cmp <- pex_compare_scenarios(x)
  n <- length(unique(x$runs$scenario)) - 1L
  cat("Scenario analysis: the base case and ", n, " scenario", if (n != 1L) "s", "\n",
      sep = "")
  if (nrow(cmp) > 0L) {
    cat("Compared with ", cmp$comparator[1L], " (threshold ", .pex_money(s$wtp, s$currency),
        " per QALY)\n", sep = "")
  }
  for (st in unique(cmp$strategy)) {
    d <- cmp[cmp$strategy == st, , drop = FALSE]
    cat("\n", st, "\n", sep = "")
    print(data.frame(Scenario = d$scenario, `Inc. cost` = .pex_fmt_cost(d$inc_cost),
                     `Inc. QALYs` = .pex_fmt_small(d$inc_qaly), ICER = .pex_fmt(d$icer, 0),
                     INMB = .pex_fmt(d$inmb, 0), check.names = FALSE),
          row.names = FALSE, right = FALSE)
  }
  if (nrow(x$checks) > 0L) {
    cat("\nWarnings\n")
    cat(paste0("  - Scenario ", .pex_q(x$checks$scenario), ": ", x$checks$message),
        sep = "\n")
  }
  invisible(x)
}
