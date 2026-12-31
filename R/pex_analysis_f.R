# PExEasy analyses -------------------------------------------------------------

`%||%` <- function(a, b) if (is.null(a)) b else a

.pex_comparator <- function(model, comparator = NULL) {
  comp <- comparator %||% model$settings$comparator
  if (is.null(comp) || is.na(comp)) comp <- model$strategies$name[1L]
  comp
}

.pex_assert_strategy <- function(x, strategies, fn, what) {
  if (length(x) != 1L || is.na(x) || !x %in% strategies) {
    stop(fn, "(): the ", what, " ", .pex_q(as.character(x)[1L]),
         " is not one of the strategies.", call. = FALSE)
  }
}

# Incremental analysis --------------------------------------------------------------

#' Full incremental cost-effectiveness analysis
#'
#' Sorts strategies by cost, removes strongly dominated and then extendedly
#' dominated strategies, and computes incremental cost-effectiveness ratios
#' (ICERs) along the efficiency frontier.
#'
#' A strategy is *dominated* if another costs the same or less and is at least
#' as effective (and better on one of the two). It is *extendedly dominated*
#' if its ICER is higher than that of the next more effective strategy on the
#' frontier, so a mix of its neighbours would do better. Strategies with
#' exactly the same costs and effects as a cheaper-listed one are marked
#' `"identical"`.
#'
#' @param cost,effect Numeric vectors of costs and effects (e.g. QALYs).
#' @param strategy Character vector of strategy names.
#'
#' @return A data frame ordered by cost with `strategy`, `cost`, `effect`,
#'   `status` (`"reference"`, `"frontier"`, `"dominated"`,
#'   `"extendedly dominated"` or `"identical"`), `compared_to`, `inc_cost`,
#'   `inc_effect`, `icer` and an explanatory `note`.
#' @seealso [pex_compare()] for comparisons against one comparator.
#' @export
#'
#' @examples
#' pex_icer(cost = c(0, 10000, 30000, 25000, 35000),
#'          effect = c(0, 1, 1.5, 1.2, 1.4),
#'          strategy = c("A", "B", "C", "D", "E"))
pex_icer <- function(cost, effect, strategy) {
  n <- length(strategy)
  if (length(cost) != n || length(effect) != n || n == 0L) {
    stop("pex_icer(): 'cost', 'effect' and 'strategy' must have the same ",
         "non-zero length.", call. = FALSE)
  }
  if (any(!is.finite(cost)) || any(!is.finite(effect))) {
    stop("pex_icer(): costs and effects must be finite numbers.", call. = FALSE)
  }
  o <- order(cost, -effect)
  cst <- cost[o]
  eff <- effect[o]
  nm <- as.character(strategy[o])
  status <- rep("", n)
  note <- rep("", n)
  for (a in seq_len(n)) {
    for (b in seq_len(a - 1L)) {
      if (status[b] != "identical" && cst[a] == cst[b] && eff[a] == eff[b]) {
        status[a] <- "identical"
        note[a] <- paste0("Same costs and effects as ", nm[b], ".")
        break
      }
    }
  }
  cand <- which(status == "")
  for (a in cand) {
    dom <- cand[cand != a & cst[cand] <= cst[a] & eff[cand] >= eff[a] &
                  (cst[cand] < cst[a] | eff[cand] > eff[a])]
    if (length(dom) > 0L) {
      status[a] <- "dominated"
      note[a] <- paste0("Dominated by ", nm[dom[1L]],
                        ": it costs at least as much and is no more effective.")
    }
  }
  fr <- which(status == "")
  repeat {
    m <- length(fr)
    if (m < 3L) break
    ic <- (cst[fr[-1L]] - cst[fr[-m]]) / (eff[fr[-1L]] - eff[fr[-m]])
    viol <- which(ic[-length(ic)] > ic[-1L])
    if (length(viol) == 0L) break
    k <- viol[1L]
    a <- fr[k + 1L]
    status[a] <- "extendedly dominated"
    note[a] <- paste0("Extendedly dominated by a mix of ", nm[fr[k]], " and ",
                      nm[fr[k + 2L]], ".")
    fr <- fr[-(k + 1L)]
  }
  compared_to <- rep(NA_character_, n)
  inc_cost <- inc_effect <- icer <- rep(NA_real_, n)
  status[fr[1L]] <- "reference"
  note[fr[1L]] <- "Lowest-cost strategy on the efficiency frontier."
  for (k in seq_along(fr)[-1L]) {
    a <- fr[k]
    b <- fr[k - 1L]
    status[a] <- "frontier"
    compared_to[a] <- nm[b]
    inc_cost[a] <- cst[a] - cst[b]
    inc_effect[a] <- eff[a] - eff[b]
    icer[a] <- inc_cost[a] / inc_effect[a]
    note[a] <- paste0("On the efficiency frontier, compared with ", nm[b], ".")
  }
  data.frame(strategy = nm, cost = cst, effect = eff, status = status,
             compared_to = compared_to, inc_cost = inc_cost,
             inc_effect = inc_effect, icer = icer, note = note,
             stringsAsFactors = FALSE)
}

#' Compare strategies with one comparator
#'
#' Computes incremental costs, effects, the ICER and the incremental net
#' monetary benefit (INMB) of every strategy against a comparator, and says
#' which quadrant of the cost-effectiveness plane each lies in. The ICER is
#' only reported when costs and effects move in the same direction; in the
#' south-west quadrant (less costly, less effective) it is the saving per QALY
#' lost, and the strategy is cost-effective when it exceeds the threshold.
#'
#' @inheritParams pex_icer
#' @param comparator Name of the comparator strategy.
#' @param wtp Willingness-to-pay threshold per unit of effect.
#'
#' @return A data frame with `strategy`, `comparator`, `inc_cost`,
#'   `inc_effect`, `icer`, `inmb`, `quadrant` and `cost_effective`
#'   (`inmb > 0`).
#' @export
#'
#' @examples
#' pex_compare(cost = c(100, 200), effect = c(1, 2),
#'             strategy = c("old", "new"), comparator = "old", wtp = 150)
pex_compare <- function(cost, effect, strategy, comparator, wtp) {
  if (length(comparator) != 1L || !comparator %in% strategy) {
    stop("pex_compare(): comparator '", comparator, "' is not one of the ",
         "strategies.", call. = FALSE)
  }
  ref <- match(comparator, strategy)
  others <- setdiff(seq_along(strategy), ref)
  dc <- cost[others] - cost[ref]
  de <- effect[others] - effect[ref]
  quadrant <- ifelse(
    de > 0 & dc <= 0, "dominant (less or equally costly, more effective)",
    ifelse(de < 0 & dc >= 0, "dominated (more or equally costly, less effective)",
    ifelse(de > 0, "more costly, more effective",
    ifelse(de < 0, "less costly, less effective",
    ifelse(dc < 0, "same effect, less costly",
    ifelse(dc > 0, "same effect, more costly", "same costs and effects"))))))
  same_sign <- (dc > 0 & de > 0) | (dc < 0 & de < 0)
  icer <- rep(NA_real_, length(others))
  icer[same_sign] <- dc[same_sign] / de[same_sign]
  inmb <- wtp * de - dc
  data.frame(strategy = as.character(strategy[others]),
             comparator = rep(comparator, length(others)),
             inc_cost = dc, inc_effect = de, icer = icer, inmb = inmb,
             quadrant = quadrant, cost_effective = inmb > 0,
             stringsAsFactors = FALSE)
}

#' Results by time horizon
#'
#' Gives the discounted costs, QALYs and life years of every strategy for
#' every time horizon from one cycle (one year in a patient-level
#' simulation) to the model's, with the incremental results against a
#' comparator and the strategy with the highest net monetary benefit at each
#' horizon.
#'
#' Nothing that happens in a cycle of a Markov cohort model depends on the
#' cycles after it, so the results with a horizon of k cycles are the totals
#' of the first k cycles of the full run, with the same half-cycle correction
#' and discounting. One run therefore gives the results of every horizon,
#' exactly as [pex_run()] would with that number of cycles. The values
#' counted at the start (see [pex_model()]) are in the first cycle, so every
#' horizon includes them.
#'
#' A patient-level simulation has no cycles: its horizons are whole years
#' (`cycle` and `years` are both the horizon in years), and its results with
#' a horizon of k years are the discounted totals of its first k years, the
#' yearly results of [pex_run()].
#'
#' @param results A `pex_results` object from [pex_run()].
#' @param wtp Willingness-to-pay threshold per QALY; defaults to the model
#'   setting.
#' @param comparator Comparator strategy; defaults to the model setting (or
#'   the first strategy).
#'
#' @return A data frame with one row per strategy and cycle, ordered by
#'   strategy and then cycle: `cycle` (the horizon in cycles), `years` (the
#'   horizon in years), `strategy`, the discounted `cost`, `qaly` and `ly` of
#'   a model with that horizon, the net monetary benefit `nmb`, `inc_cost`,
#'   `inc_qaly` and `inmb` against the comparator (0 for the comparator),
#'   `icer` (only when costs and QALYs move in the same direction, as in
#'   [pex_compare()]) and `optimal` (`TRUE` for the strategy with the highest
#'   net monetary benefit at that horizon, the first one on ties), with
#'   attributes `wtp`, `comparator` and `strategies`.
#' @seealso [pex_plot_horizon()]
#' @export
#'
#' @examples
#' h <- pex_horizon(pex_run(pex_example("hiv")))
#' h[h$optimal & h$cycle %in% c(1, 5, 10, 20), c("years", "strategy", "nmb")]
#' pex_plot_horizon(h, currency = "GBP")
pex_horizon <- function(results, wtp = NULL, comparator = NULL) {
  if (!inherits(results, "pex_results")) {
    stop("pex_horizon(): 'results' must come from pex_run().", call. = FALSE)
  }
  model <- results$model
  .pex_assert_not_tree(model, "pex_horizon", "a decision tree has no time")
  strategies <- model$strategies$name
  wtp <- wtp %||% model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp) || wtp < 0) {
    stop("pex_horizon(): 'wtp' must be a number of at least 0.", call. = FALSE)
  }
  comparator <- .pex_comparator(model, comparator)
  .pex_assert_strategy(comparator, strategies, "pex_horizon", "comparator")
  cycles <- results$cycles[strategies]
  n <- nrow(cycles[[1L]])
  K <- length(strategies)
  running_total <- function(column) {
    matrix(vapply(cycles, \(x) cumsum(x[[column]]), numeric(n)), n, K)
  }
  cost <- running_total("cost_disc")
  qaly <- running_total("qaly_disc")
  ly <- running_total("ly_disc")
  ic <- match(comparator, strategies)
  inc_cost <- cost - cost[, ic]
  inc_qaly <- qaly - qaly[, ic]
  same_sign <- (inc_cost > 0 & inc_qaly > 0) | (inc_cost < 0 & inc_qaly < 0)
  icer <- rep(NA_real_, n * K)
  icer[same_sign] <- inc_cost[same_sign] / inc_qaly[same_sign]
  nmb <- wtp * qaly - cost
  optimal <- col(nmb) == .pex_nmb_best(nmb)
  # A simulation's results are by year (D168).
  step <- if (model$type == "des") 1 else model$settings$cycle_length
  # Cycles that change length (item 137): the years at each cycle's end.
  ends <- if (model$type != "des" && .pex_varying_cycles(model$settings)) {
    .pex_cycle_times(model$settings)[seq_len(n) + 1L]
  } else {
    seq_len(n) * step
  }
  out <- data.frame(cycle = rep(seq_len(n), K), years = rep(ends, K),
                    strategy = rep(strategies, each = n),
                    cost = as.vector(cost), qaly = as.vector(qaly), ly = as.vector(ly),
                    nmb = as.vector(nmb), inc_cost = as.vector(inc_cost),
                    inc_qaly = as.vector(inc_qaly),
                    inmb = as.vector(wtp * inc_qaly - inc_cost), icer = icer,
                    optimal = as.vector(optimal), stringsAsFactors = FALSE)
  attr(out, "wtp") <- wtp
  attr(out, "comparator") <- comparator
  attr(out, "strategies") <- strategies
  out
}

# One sentence naming the strategy with the highest net monetary benefit over
# each range of horizons, from a pex_horizon() table.
.pex_horizon_sentence <- function(horizon, currency) {
  best <- horizon[horizon$optimal, , drop = FALSE]
  best <- best[order(best$cycle), , drop = FALSE]
  n <- nrow(best)
  first <- which(c(TRUE, best$strategy[-1L] != best$strategy[-n]))
  last <- c(first[-1L] - 1L, n)
  years <- function(k) {
    label <- .pex_num_label(best$years[k], 3)
    paste(label, ifelse(label == "1", "year", "years"))
  }
  r <- length(first)
  where <- if (r == 1L) {
    "at every time horizon"
  } else {
    c(paste("with time horizons up to", years(last[1L])),
      ifelse(first == last, paste("at", years(first)),
             paste("from", .pex_num_label(best$years[first], 3), "to", years(last)))[-c(1L, r)],
      paste("from", years(first[r])))
  }
  parts <- paste(best$strategy[first], where)
  listed <- if (r == 1L) parts else
    paste(paste(parts[-r], collapse = ", "), "and", parts[r])
  paste0("At ", .pex_money(attr(horizon, "wtp"), currency), " per QALY, the strategy ",
         "with the highest net monetary benefit is ", listed, ".")
}

#' Results by health state
#'
#' Tabulates the QALYs, life years or costs of each strategy by health state,
#' with the increments against a comparator: the disaggregated results that
#' health technology assessment submissions report, which show where a
#' strategy gains its QALYs and incurs its costs.
#'
#' The life years of a state are the time the cohort spends in it, and death
#' states have none. QALYs and costs on entry (the values counted when people
#' move into a state) count for the state entered, so a cost of dying
#' appears in the death state, and values counted at the start count for the
#' states where the cohort starts. Costs add up the cost categories (the
#' results of [pex_run()] also give the costs by category). A state that
#' tracks the time spent in it is one state.
#'
#' A patient-level simulation has results by health state when its setting
#' `state_item` names the item that holds each patient's health state (see
#' [pex_settings()]): the states are the values of that item, numbers in
#' increasing order or texts in the order they first appear. A time between
#' two events counts for the state the patient is in during it, and a value
#' counted at an event for the state after the event, so a cost of dying
#' appears in the death state.
#'
#' @param results A `pex_results` object from [pex_run()].
#' @param outcome `"qaly"` (the default), `"ly"` (life years) or `"cost"`.
#' @param comparator Comparator strategy; defaults to the model setting (or
#'   the first strategy).
#' @param discounted `TRUE` (the default) for discounted values, `FALSE` for
#'   undiscounted ones.
#' @param shares `TRUE` to add, after each increment, each state's share of
#'   the absolute increments: \eqn{100 |d_s| / \sum_k |d_k|}, where
#'   \eqn{d_s} is the increment in state \eqn{s}, as in NICE's tables of
#'   results by health state ("% absolute increment"). The shares add up to
#'   100 in the Total row; they are `NA` when the two strategies do not
#'   differ in any state.
#'
#' @return A data frame with one row per state and a last row `"Total"`
#'   (the totals of the results' summary): `state`, one column per strategy
#'   and, for each strategy other than the comparator, its increment against
#'   the comparator in a column named `"<strategy> vs <comparator>"`, followed
#'   with `shares = TRUE` by its shares in a column named
#'   `"<strategy> vs <comparator>, % of absolute increment"`, with attributes
#'   `outcome`, `comparator`, `discounted` and `shares`. All the values are
#'   in the `by_state` element of the results.
#' @seealso [pex_run()]
#' @export
#'
#' @examples
#' res <- pex_run(pex_example("sick_sicker"))
#' pex_by_state(res)
#' pex_by_state(res, "cost", comparator = "B")
#' pex_by_state(res, shares = TRUE)
pex_by_state <- function(results, outcome = c("qaly", "ly", "cost"), comparator = NULL,
                         discounted = TRUE, shares = FALSE) {
  outcome <- match.arg(outcome)
  if (!inherits(results, "pex_results")) {
    stop("pex_by_state(): 'results' must come from pex_run().", call. = FALSE)
  }
  .pex_assert_not_tree(results$model, "pex_by_state",
                       "a decision tree has nodes rather than health states")
  des <- results$model$type == "des"
  if (des && is.null(results$by_state)) {
    stop("pex_by_state() is not available for patient-level simulations unless their ",
         "setting state_item names the item that holds each patient's health state (see ",
         "pex_settings()): set it and run the model again with pex_run(). The checks of the ",
         "results say why a run with it has none.", call. = FALSE)
  }
  if (is.null(results$by_state)) {
    stop("pex_by_state(): these results have no values by health state; run the model ",
         "again with pex_run().", call. = FALSE)
  }
  if (!isTRUE(discounted) && !isFALSE(discounted)) {
    stop("pex_by_state(): 'discounted' must be TRUE or FALSE.", call. = FALSE)
  }
  if (!isTRUE(shares) && !isFALSE(shares)) {
    stop("pex_by_state(): 'shares' must be TRUE or FALSE.", call. = FALSE)
  }
  model <- results$model
  strategies <- model$strategies$name
  states <- if (des) unique(results$by_state$state) else model$states$name
  comparator <- .pex_comparator(model, comparator)
  .pex_assert_strategy(comparator, strategies, "pex_by_state", "comparator")
  column <- if (discounted) outcome else paste0(outcome, "_undisc")
  values <- matrix(results$by_state[[column]], length(states), length(strategies))
  ic <- match(comparator, strategies)
  others <- setdiff(seq_along(strategies), ic)
  inc <- values[, others, drop = FALSE] - rep(values[, ic], length(others))
  values <- rbind(cbind(values, inc), colSums(cbind(values, inc)))
  out <- data.frame(state = c(states, "Total"), values, stringsAsFactors = FALSE)
  names(out) <- make.unique(c("state", strategies, sprintf("%s vs %s", strategies[others],
                                                           comparator)))
  if (shares && length(others) > 0L) {
    # Each state's share of the absolute increments (D197), after its
    # increment; the Total row is 100, or NA where nothing differs.
    at <- 1L + length(strategies) + seq_along(others)
    pct <- lapply(seq_along(others), function(j) {
      a <- abs(inc[, j])
      if (sum(a) > 0) c(100 * a / sum(a), 100) else rep(NA_real_, length(a) + 1L)
    })
    names(pct) <- paste0(names(out)[at], ", % of absolute increment")
    out <- cbind(out, as.data.frame(pct, check.names = FALSE))
    out <- out[c(seq_len(1L + length(strategies)),
                 rbind(at, ncol(out) - length(others) + seq_along(others)))]
  }
  attr(out, "outcome") <- outcome
  attr(out, "comparator") <- comparator
  attr(out, "discounted") <- discounted
  attr(out, "shares") <- shares
  out
}

# Survival curves of the base case, from the trace: in a partitioned survival
# model, the curve of alive state j is the share in the alive states up to j
# (as the model used it, after any lowering); otherwise the only curve is
# the share alive. One data frame per strategy: the time of each cycle
# boundary, then one column per curve. A simulation's one curve is the share
# of its patients whose simulation has not ended, at time 0 and at each time
# one ends (D168).
.pex_survival_curves <- function(results, fn) {
  if (!inherits(results, "pex_results")) {
    stop(fn, "(): 'results' must come from pex_run().", call. = FALSE)
  }
  model <- results$model
  .pex_assert_not_tree(model, fn, "a decision tree has no time")
  if (model$type == "des") {
    sv <- results$survival
    if (is.null(sv)) {
      stop(fn, "(): the results hold no survival of the simulated patients: run the model ",
           "again with pex_run().", call. = FALSE)
    }
    parts <- split(sv[c("time", "alive")], factor(sv$strategy, model$strategies$name))
    return(lapply(parts, function(d) {
      names(d) <- c("time", "Alive (overall survival)")
      rownames(d) <- NULL
      d
    }))
  }
  alive <- !model$states$dead
  J <- sum(alive)
  if (model$type == "psm" && J > 1L) {
    states <- model$states$name[alive]
    curve_names <- c(vapply(seq_len(J - 1L),
                            function(j) paste(states[seq_len(j)], collapse = " or "), ""),
                     "Alive (overall survival)")
    sum_to <- 1 * upper.tri(diag(J), diag = TRUE)
  } else {
    curve_names <- "Alive (overall survival)"
    sum_to <- matrix(1, J, 1L)
  }
  s <- model$settings
  time <- .pex_cycle_times(s)
  lapply(results$trace, function(tr) {
    out <- data.frame(time, tr[, alive, drop = FALSE] %*% sum_to)
    names(out) <- c("time", curve_names)
    out
  })
}

# Years until a curve first falls to 50% or below, with straight lines
# between the cycle boundaries; NA if it stays above 50%.
.pex_median_time <- function(S, time) {
  k <- match(TRUE, S <= 0.5)
  if (is.na(k)) return(NA_real_)
  if (k == 1L) return(time[1L])
  time[k - 1L] + (time[k] - time[k - 1L]) * (S[k - 1L] - 0.5) / (S[k - 1L] - S[k])
}

#' Survival of each strategy
#'
#' Summarizes the share of the cohort alive (overall survival) of each
#' strategy and, in a partitioned survival model, the share under each of its
#' survival curves, as the base case uses them: their medians and their means
#' over the time horizon, to compare with a trial and to judge whether the
#' extrapolation is plausible. In a patient-level simulation, it summarizes
#' the share of the simulated patients whose simulation has not ended.
#'
#' The curves come from the trace of the results. In a partitioned survival
#' model, the curve of an alive state is the share in that state or an
#' earlier alive state of the states table, as the model used it: a curve
#' that was lowered because it crossed a later one is lowered here too. A
#' Markov model has overall survival only: the share in the states that are
#' not death.
#'
#' The median is the time when the curve first falls to 50% or below. In a
#' partitioned survival model it is solved from the curves' formulas between
#' the two cycle boundaries where the trace crosses 50% (lowered curves
#' included), except where a curve, or a later one it is lowered to, is built
#' cycle by cycle with `surv_from_tp()`; there, and in a Markov model, whose
#' curve is known at the cycle boundaries only, it takes straight lines
#' between the boundaries. The mean is the time under the
#' curve over the time horizon, undiscounted and with the model's half-cycle
#' correction, so the mean of overall survival equals the undiscounted life
#' years of the results. It is restricted to the time horizon: if a curve is
#' still well above zero at the end, the mean over a lifetime is longer.
#'
#' The curve of a patient-level simulation is a step curve, the `survival`
#' of [pex_run()]: it falls at each time a patient's simulation ends, and to
#' 0 when the last one ends. It is overall survival when a simulation ends
#' at death; a simulation that ends at a time horizon ends the curve there.
#' The median is the first time when the curve is 50% or less, and the mean
#' is the area under its steps, the mean time until a patient's simulation
#' ends, undiscounted. It equals the undiscounted life years of the results
#' when the first event of every patient is at time 0.
#'
#' @param results A `pex_results` object from [pex_run()].
#'
#' @return A data frame with one row per curve and strategy, by curve:
#'   `curve` (the names of the states it covers; the last one is
#'   `"Alive (overall survival)"`), `strategy`, `median` (years; `NA` if the
#'   curve stays above 50% over the time horizon), `mean` (years) and
#'   `at_end` (the share at the end of the time horizon; `NA` in a
#'   patient-level simulation, whose curve ends at 0).
#' @seealso [pex_plot_survival()] to plot the curves.
#' @export
#'
#' @examples
#' res <- pex_run(pex_example("cancer_psm"))
#' pex_survival_summary(res)
pex_survival_summary <- function(results) {
  curves <- .pex_survival_curves(results, "pex_survival_summary")
  if (results$model$type == "des") {
    # A step curve that ends at 0: its median is the first time it is 50% or
    # less, its mean the area under its steps.
    out <- do.call(rbind, lapply(names(curves), function(strategy) {
      time <- curves[[strategy]]$time
      S <- curves[[strategy]][[2L]]
      data.frame(curve = "Alive (overall survival)", strategy = strategy,
                 median = time[match(TRUE, S <= 0.5)], mean = sum(S[-length(S)] * diff(time)),
                 at_end = NA_real_, stringsAsFactors = FALSE)
    }))
    rownames(out) <- NULL
    return(out)
  }
  s <- results$model$settings
  n <- s$n_cycles
  out <- do.call(rbind, lapply(names(curves), function(strategy) {
    cv <- curves[[strategy]]
    S <- as.matrix(cv[-1L])
    before <- S[-(n + 1L), , drop = FALSE]
    after <- S[-1L, , drop = FALSE]
    w <- .pex_cycle_weights(s$correction, n)
    occupancy <- before * w[, 1L] + after * w[, 2L]
    # A partitioned survival model's medians solved from its curves where
    # possible (D63), else straight lines.
    median <- unname(apply(S, 2L, .pex_median_time, time = cv[[1L]]))
    exact <- results$medians[[strategy]]
    if (length(exact) == length(median)) median <- ifelse(is.na(exact), median, exact)
    data.frame(q = seq_len(ncol(S)), curve = names(cv)[-1L], strategy = strategy,
               median = median,
               # Each cycle's occupancy for its own length (item 137).
               mean = if (.pex_varying_cycles(s)) {
                 unname(colSums(occupancy * diff(.pex_cycle_times(s))))
               } else {
                 unname(colSums(occupancy)) * s$cycle_length
               },
               at_end = unname(S[n + 1L, ]), stringsAsFactors = FALSE)
  }))
  # order() is stable, so the strategies keep their order within a curve.
  out <- out[order(out$q), -1L]
  rownames(out) <- NULL
  out
}

#' Compare the model's survival with observed survival
#'
#' Compares each survival curve of the model, as [pex_survival_summary()]
#' names them, with the observed survival saved with the model (the
#' `observed` table of [pex_model()]), such as the Kaplan-Meier estimates of
#' the trial the curves were fitted to. A curve far from the data it was
#' fitted to often means a parameter in other units or another
#' parametrization than the formula expects; [pex_plot_survival()] draws the
#' data over the curves.
#'
#' The model's curve is joined by straight lines between the cycle
#' boundaries, as for the median, and compared with each observed point
#' within the time horizon. The absolute value of the largest difference is
#' the Kolmogorov-Smirnov distance between the curves at the observed times.
#' Rows that [pex_validate()] reports as unusable are left out. The step
#' curve of a patient-level simulation (see [pex_survival_summary()]) is
#' compared with the points up to the time its last simulation ends, with
#' its value at each observed time.
#'
#' @param results A `pex_results` object from [pex_run()].
#'
#' @return A data frame with one row per curve and strategy with observed
#'   points, by curve as in [pex_survival_summary()]: `curve`, `strategy`,
#'   `points` (the observed points within the time horizon, or before the
#'   last simulation ends, which are compared), `last_time` (years: the time
#'   of the last observed point),
#'   `largest_difference` (the model's survival minus the observed survival
#'   where their difference is largest in absolute value; `NA` without points
#'   to compare) and `at_time` (years: where it is).
#' @seealso [pex_plot_survival()] to draw the observed survival with the
#'   curves.
#' @export
#'
#' @examples
#' # Overall survival in the NCCTG lung cancer trial against the Weibull curve
#' # that flexsurv fits to it (shape 1.32, scale 1.14 years)
#' if (requireNamespace("survival", quietly = TRUE)) {
#'   os <- survival::Surv(survival::lung$time / 365.25,
#'                        survival::lung$status == 2)
#'   km <- summary(survival::survfit(os ~ 1), times = seq(0, 2.5, 0.5))
#'   m <- pex_model(
#'     type = "psm",
#'     settings = pex_settings(cycle_length = 1 / 12, n_cycles = 120),
#'     states = data.frame(name = c("Alive", "Dead"), dead = c(FALSE, TRUE)),
#'     strategies = "Trial cohort",
#'     curves = data.frame(state = "Alive",
#'                         expression = "surv_weibull(time, 1.32, 1.14)"),
#'     observed = data.frame(strategy = "Trial cohort", time = km$time,
#'                           survival = km$surv))
#'   pex_compare_observed(pex_run(m))
#' }
pex_compare_observed <- function(results) {
  curves <- .pex_survival_curves(results, "pex_compare_observed")
  model <- results$model
  des <- model$type == "des"
  ob <- .pex_observed(model)
  ob <- ob[is.na(ob$problem), , drop = FALSE]
  s <- model$settings
  # A point at the end of the time horizon is compared even if the product
  # below rounds the horizon down by a bit. A simulation's curve ends when
  # its last simulation ends.
  horizon <- (if (des) s$n_cycles * s$cycle_length else .pex_horizon_years(s)) * (1 + 1e-12)
  groups <- unique(ob[c("q", "strategy")])
  groups <- groups[order(groups$q, match(groups$strategy, model$strategies$name)), ,
                   drop = FALSE]
  rows <- lapply(seq_len(nrow(groups)), function(g) {
    d <- ob[ob$q == groups$q[g] & ob$strategy == groups$strategy[g], , drop = FALSE]
    d <- d[order(d$time), , drop = FALSE]
    cv <- curves[[groups$strategy[g]]]
    inside <- d$time <= if (des) cv$time[nrow(cv)] else horizon
    # A simulation's step curve takes at each time the share after the
    # simulations that end then.
    curve <- cv[[groups$q[g] + 1L]]
    modelled <- if (des) {
      curve[findInterval(d$time[inside], cv$time)]
    } else {
      stats::approx(cv$time, curve, xout = d$time[inside], rule = 2)$y
    }
    diff <- modelled - d$survival[inside]
    k <- which.max(abs(diff))
    data.frame(curve = names(cv)[groups$q[g] + 1L], strategy = groups$strategy[g],
               points = sum(inside), last_time = d$time[nrow(d)],
               largest_difference = if (length(k) == 1L) diff[k] else NA_real_,
               at_time = if (length(k) == 1L) d$time[inside][k] else NA_real_,
               stringsAsFactors = FALSE)
  })
  empty <- data.frame(curve = character(0), strategy = character(0), points = integer(0),
                      last_time = numeric(0), largest_difference = numeric(0),
                      at_time = numeric(0), stringsAsFactors = FALSE)
  do.call(rbind, c(list(empty), rows))
}

.pex_money <- function(x, currency, digits = 0) {
  sep <- if (nchar(currency) <= 1L) "" else " "
  paste0(currency, sep, formatC(x, format = "f", digits = digits, big.mark = ","))
}

.pex_interpret <- function(pairwise, incremental, currency, wtp,
                           effect = "QALY") {
  money <- \(x) .pex_money(abs(x), currency)
  # The decimals of the comparison table's increments (D120): its costs, and
  # its QALYs or other effects.
  cost_digits <- .pex_cost_digits(pairwise$inc_cost)
  inc_cost <- \(x) .pex_money(abs(x), currency, cost_digits)
  digits <- .pex_small_digits(pairwise$inc_effect)
  eff <- \(x) formatC(abs(x), format = "f", digits = digits)
  lines <- character(0)
  for (k in seq_len(nrow(pairwise))) {
    p <- pairwise[k, ]
    head <- paste0(p$strategy, " compared with ", p$comparator, ": ")
    more_less_cost <- if (p$inc_cost >= 0) "more" else "less"
    more_less_eff <- if (p$inc_effect >= 0) "more" else "fewer"
    base <- paste0("costs ", inc_cost(p$inc_cost), " ", more_less_cost, " and gives ",
                   eff(p$inc_effect), " ", more_less_eff, " ", effect, "s")
    detail <- if (grepl("^dominant", p$quadrant)) {
      paste0(base, ", so it is dominant (better and not more costly).")
    } else if (grepl("^dominated", p$quadrant)) {
      paste0(base, ", so it is dominated (worse and not cheaper).")
    } else if (!is.na(p$icer) && p$inc_effect > 0) {
      paste0(base, ": an ICER of ", money(p$icer), " per ", effect, " gained.")
    } else if (!is.na(p$icer)) {
      paste0(base, ": it saves ", money(p$icer), " per ", effect, " lost.")
    } else {
      paste0(base, ".")
    }
    verdict <- paste0(" At ", money(wtp), " per ", effect, " it is ",
                      if (p$inmb > 0) "cost-effective" else if (p$inmb < 0)
                        "not cost-effective" else "borderline",
                      " (incremental net monetary benefit ", if (p$inmb < 0) "-",
                      money(p$inmb), ").")
    lines <- c(lines, paste0(head, detail, verdict))
  }
  fr <- incremental$strategy[incremental$status %in% c("reference", "frontier")]
  lines <- c(lines, paste0("Efficiency frontier: ", paste(fr, collapse = " -> "), "."))
  for (st in c("dominated", "extendedly dominated")) {
    nm <- incremental$strategy[incremental$status == st]
    if (length(nm)) {
      lines <- c(lines, paste0(paste(nm, collapse = ", "),
                               if (length(nm) > 1L) " are " else " is ", st, "."))
    }
  }
  lines
}

#' @rdname pex_run
#' @param object A `pex_results` object.
#' @param comparator Comparator strategy; defaults to the model setting (or
#'   the first strategy).
#' @param wtp Willingness-to-pay threshold; defaults to the model setting.
#' @param ... Not used.
#' @export
summary.pex_results <- function(object, comparator = NULL, wtp = NULL, ...) {
  model <- object$model
  comparator <- .pex_comparator(model, comparator)
  wtp <- wtp %||% model$settings$wtp
  s <- object$summary
  pairwise <- pex_compare(s$cost, s$qaly, s$strategy, comparator, wtp)
  incremental <- pex_icer(s$cost, s$qaly, s$strategy)
  out <- list(results = s, pairwise = pairwise, incremental = incremental,
              comparator = comparator, wtp = wtp, currency = model$settings$currency,
              interpretation = .pex_interpret(pairwise, incremental,
                                              model$settings$currency, wtp))
  # A simulation's means come from a sample of patients.
  if (!is.null(object$mc_se)) out$mc_se <- .pex_des_mc_se(model, object$patients, comparator)
  # A decision tree's values are not discounted (D119).
  if (identical(model$type, "decision_tree")) out$discounted <- FALSE
  structure(out, class = "pex_summary")
}

#' @export
print.pex_summary <- function(x, ...) {
  cur <- x$currency
  s <- x$results
  cat(if (isFALSE(x$discounted)) "Results\n" else "Results (discounted)\n")
  print(data.frame(Strategy = s$strategy, Cost = .pex_fmt_cost(s$cost),
                   QALYs = .pex_fmt_small(s$qaly), `Life years` = .pex_fmt_small(s$ly),
                   check.names = FALSE), row.names = FALSE, right = FALSE)
  if (nrow(x$pairwise) > 0L) {
    cat("\nCompared with ", x$comparator, " (threshold ", .pex_money(x$wtp, cur),
        " per QALY)\n", sep = "")
    p <- x$pairwise
    print(data.frame(Strategy = p$strategy, `Inc. cost` = .pex_fmt_cost(p$inc_cost),
                     `Inc. QALYs` = .pex_fmt_small(p$inc_effect),
                     ICER = .pex_fmt(p$icer, 0), INMB = .pex_fmt(p$inmb, 0),
                     Quadrant = p$quadrant, check.names = FALSE),
          row.names = FALSE, right = FALSE)
  }
  se <- x$mc_se
  if (!is.null(se)) {
    pick <- function(measure, col) se[[col]][se$measure == measure]
    cat("\nMonte Carlo standard errors of the means (the simulated patients are a sample)\n")
    print(data.frame(Strategy = se$strategy[se$measure == "cost"],
                     Cost = .pex_fmt(pick("cost", "se"), 1),
                     QALYs = .pex_fmt_small(pick("qaly", "se"), 4),
                     `Inc. cost` = .pex_fmt(pick("cost", "se_difference"), 1),
                     `Inc. QALYs` = .pex_fmt_small(pick("qaly", "se_difference"), 4),
                     check.names = FALSE), row.names = FALSE, right = FALSE)
  }
  cat("\nFull incremental analysis\n")
  i <- x$incremental
  print(data.frame(Strategy = i$strategy, Status = i$status,
                   `Compared with` = ifelse(is.na(i$compared_to), "-", i$compared_to),
                   ICER = .pex_fmt(i$icer, 0), check.names = FALSE),
        row.names = FALSE, right = FALSE)
  cat("\n", paste(strwrap(x$interpretation, width = 78), collapse = "\n"), "\n",
      sep = "")
  invisible(x)
}

# Severity of the condition (D223) ---------------------------------------------------

# NICE's QALY weights for severity (health technology evaluations: the manual,
# 2022): each row's weight applies from its proportional or its absolute QALY
# shortfall on, and the weight is 1 below the first row.
.pex_nice_severity <- data.frame(weight = c(1.2, 1.7), proportional = c(0.85, 0.95),
                                 absolute = c(12, 18))

#' Severity rules of HTA agencies as QALY weights
#'
#' The severity rules of NICE, the Netherlands and Norway as the weights of
#' [pex_severity()] (D282). NICE weights QALYs by 1.2 or 1.7. The Netherlands
#' (Zorginstituut Nederland, Cost-effectiveness in practice, 2015) has
#' reference values of 20,000, 50,000 and 80,000 euros per QALY for a burden
#' of disease (proportional shortfall) from 0.1, 0.41 and 0.71: weights 1, 2.5
#' and 4 at 20,000 euros. Norway (Meld. St. 34 (2015-2016) and the Norwegian
#' Medicines Agency's guidelines) has six classes of absolute shortfall, from
#' 0, 4, 8, 12, 16 and 20 QALYs, with thresholds of 275,000 to 825,000 kroner
#' per QALY: weights 1 to 3 at 275,000 kroner. Each agency says how to compute
#' its shortfall (discounting, life tables and utilities): give
#' [pex_severity()] the general population's QALYs computed that way.
#'
#' @param agency `"nice"`, `"netherlands"` or `"norway"`.
#'
#' @return A data frame with columns `weight`, `proportional` and `absolute`,
#'   with attributes `wtp` (the threshold the weights multiply, `NULL` for
#'   NICE, which keeps the model's) and `currency`.
#' @seealso [pex_severity()]
#' @export
#'
#' @examples
#' pex_severity_weights("norway")
#' sev <- pex_severity(pex_run(pex_example("hiv")), general_qalys = 20,
#'                     weights = "netherlands")
pex_severity_weights <- function(agency = c("nice", "netherlands", "norway")) {
  agency <- match.arg(agency)
  switch(agency,
         nice = structure(.pex_nice_severity, currency = "GBP"),
         netherlands = structure(data.frame(weight = c(1, 2.5, 4),
                                            proportional = c(0.1, 0.41, 0.71),
                                            absolute = NA_real_),
                                 wtp = 20000, currency = "EUR"),
         norway = structure(data.frame(weight = c(1, 1.4, 1.8, 2.2, 2.6, 3),
                                       proportional = NA_real_,
                                       absolute = c(0, 4, 8, 12, 16, 20)),
                            wtp = 275000, currency = "NOK"))
}

#' Severity of the condition: the QALY shortfall and NICE's QALY weight
#'
#' `pex_severity()` gives how many of the general population's expected QALYs
#' the people with the condition lose under current care (the comparator), as
#' an absolute and a proportional QALY shortfall, the weight that NICE gives
#' their QALYs for that severity, and each strategy's results against current
#' care with its QALYs weighted. `pex_general_qalys()` works out the general
#' population's expected QALYs from a country's life table and utilities by
#' age.
#'
#' The absolute shortfall is the expected QALYs of the general population of
#' the same age and sex over the rest of their lives less the QALYs of current
#' care; the proportional shortfall is the absolute shortfall over the general
#' population's QALYs. Both use discounted QALYs: give the general
#' population's QALYs discounted as the model's (NICE: 3.5% a year), and run
#' the model over a lifetime, so that its QALYs are those of the rest of the
#' people's lives.
#'
#' NICE's manual (2022) weights the QALYs by 1.2 when the proportional
#' shortfall is at least 0.85 or the absolute at least 12, and by 1.7 when the
#' proportional shortfall is at least 0.95 or the absolute at least 18. The
#' higher weight applies when the two point to different weights, and a
#' shortfall on a cut-off takes the higher weight. `weights` gives other
#' cut-offs. The weight multiplies the QALYs each strategy gains (or loses)
#' against current care: the weighted ICER is its incremental cost over its
#' weighted incremental QALYs, and the weighted INMB uses the weighted QALYs.
#' The weight comes from the base case only. Since December 2026 NICE asks for
#' every utility of the shortfall, the general population's included, from the
#' UK's EQ-5D-5L value set of 2026 (manual, section 6.2.17): the general
#' population's from `pex_general_qalys(utility = "uk_5l")`, and the model's
#' from [pex_eq5d()]'s `"uk_5l"`.
#'
#' `pex_general_qalys()` follows men and women from `age` with the country's
#' life table of 2023 ([pex_life_table()]; the probability of death at 100
#' holds for every later age, up to 150): the years each lives in each year of
#' age (the mean of the shares alive at its start and at its end) times the
#' utility of that age, discounted at `discount` a year at the start, middle
#' or end of each year, summed, and weighted by the shares of men and women
#' at `age`. NICE's Decision Support Unit gives the data it advises for
#' England (Technical Support Document 23 and its calculator), with which the
#' result can differ slightly.
#'
#' @param results A base case from [pex_run()].
#' @param general_qalys The general population's expected QALYs, discounted
#'   as the model's; defaults to the model's analysis setting `general_qalys`
#'   (see [pex_analysis_settings()]).
#' @param comparator The strategy of current care; defaults to the model
#'   setting (or the first strategy).
#' @param wtp Willingness to pay per QALY of the INMB; defaults to the model
#'   setting.
#' @param weights `NULL` for NICE's weights, an agency of
#'   [pex_severity_weights()] (`"netherlands"`, `"norway"`; its threshold then
#'   becomes the default `wtp`), or a data frame of other weights
#'   with columns `weight`, `proportional` and `absolute`: each row's weight
#'   applies from that proportional or that absolute shortfall on (`NA` for a
#'   shortfall that does not count), the highest weight that applies is used,
#'   and the weight is 1 when none applies.
#' @param country,age,male_share The general population: a country's name or
#'   code, as for [pex_life_table()], the age at the start (a whole number
#'   from 0 to 100) and the share of men at that age.
#' @param utility The general population's utility by age: the name of a
#'   source of [pex_utility_norms()] (`"uk_5l"`, `"uk_3l"` or
#'   `"ara_brazier"`, by sex), one number for every age, or a data frame with
#'   a column `age` and either a column `utility` or columns `male` and
#'   `female`. Each row's utility holds from its age to the next row's, and
#'   the last row's for every later age; the first row must be at or below
#'   `age`.
#' @param discount Annual discount rate, e.g. `0.035` for 3.5%.
#' @param timing When each year's QALYs are discounted: at its `"start"` (the
#'   first year is not discounted), `"middle"` or `"end"`, as the model's
#'   setting `discount_timing`.
#'
#' @return `pex_severity()`: a list of class `pex_severity` with
#'   `general_qalys`, `comparator`, `comparator_qalys` (the QALYs of current
#'   care), `absolute` and `proportional` (the shortfalls), `weight`,
#'   `weights` (the cut-offs used), `wtp`, `currency` and `comparison`, a data
#'   frame with a row for each other strategy and columns `strategy`,
#'   `inc_cost`, `inc_qaly`, `weighted_inc_qaly`, `icer`, `weighted_icer`
#'   (`NA` unless costs and QALYs move in the same direction, as in
#'   [pex_compare()]), `inmb` and `weighted_inmb`. `pex_general_qalys()`: the
#'   expected QALYs per person, a number.
#' @seealso [pex_life_table()], [pex_compare()]
#' @export
#'
#' @examples
#' res <- pex_run(pex_example("hiv"))
#' sev <- pex_severity(res, general_qalys = 20)
#' sev
#' sev$weight
#' # Made-up utilities by age, for the example
#' norms <- data.frame(age = c(18, 25, 35, 45, 55, 65, 75),
#'                     utility = c(0.93, 0.92, 0.90, 0.87, 0.84, 0.81, 0.76))
#' pex_general_qalys("GBR", age = 60, utility = norms)
pex_severity <- function(results, general_qalys = NULL, comparator = NULL, wtp = NULL,
                         weights = NULL) {
  if (!inherits(results, "pex_results")) {
    stop("pex_severity(): 'results' must be a base case from pex_run().", call. = FALSE)
  }
  model <- results$model
  g <- general_qalys %||% model$analysis_settings$general_qalys
  if (!is.numeric(g) || length(g) != 1L || !is.finite(g) || g <= 0) {
    stop("pex_severity(): give the expected QALYs of the general population of the same ",
         "age and sex, a number above 0 (the argument general_qalys or the model's ",
         "analysis setting general_qalys).", call. = FALSE)
  }
  # An agency's rule brings its threshold and currency (D282).
  if (is.character(weights)) {
    if (length(weights) != 1L || !weights %in% c("nice", "netherlands", "norway")) {
      stop("pex_severity(): 'weights' must be \"nice\", \"netherlands\", \"norway\" or a ",
           "data frame.", call. = FALSE)
    }
    rule <- pex_severity_weights(weights)
    wtp <- wtp %||% attr(rule, "wtp")
    if (!is.null(attr(rule, "wtp")) && !identical(attr(rule, "currency"),
                                                  model$settings$currency)) {
      warning("pex_severity(): the rule's threshold is in ", attr(rule, "currency"),
              " but the model's currency is ", model$settings$currency, ".", call. = FALSE)
    }
    weights <- rule
  }
  w <- .pex_severity_weights(weights)
  s <- results$summary
  comparator <- .pex_comparator(model, comparator)
  .pex_assert_strategy(comparator, s$strategy, "pex_severity", "comparator")
  wtp <- wtp %||% model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp)) {
    stop("pex_severity(): 'wtp' must be a number.", call. = FALSE)
  }
  q_c <- s$qaly[s$strategy == comparator]
  absolute <- g - q_c
  proportional <- absolute / g
  # A shortfall on a cut-off takes the higher weight: rounding keeps errors in
  # the last digits from putting it below.
  hit <- (!is.na(w$proportional) & round(proportional, 10) >= w$proportional) |
    (!is.na(w$absolute) & round(absolute, 10) >= w$absolute)
  weight <- if (any(hit)) max(w$weight[hit]) else 1
  p <- pex_compare(s$cost, s$qaly, s$strategy, comparator, wtp)
  dq <- weight * p$inc_effect
  same_sign <- (p$inc_cost > 0 & dq > 0) | (p$inc_cost < 0 & dq < 0)
  comparison <- data.frame(strategy = p$strategy, inc_cost = p$inc_cost,
                           inc_qaly = p$inc_effect, weighted_inc_qaly = dq, icer = p$icer,
                           weighted_icer = ifelse(same_sign, p$inc_cost / dq, NA_real_),
                           inmb = p$inmb, weighted_inmb = wtp * dq - p$inc_cost)
  structure(list(general_qalys = g, comparator = comparator, comparator_qalys = q_c,
                 absolute = absolute, proportional = proportional, weight = weight,
                 weights = w, wtp = wtp, currency = model$settings$currency,
                 comparison = comparison), class = "pex_severity")
}

# The weights of pex_severity(): NICE's, or the data frame given, checked.
.pex_severity_weights <- function(weights) {
  if (is.null(weights)) return(.pex_nice_severity)
  ok <- is.data.frame(weights) && nrow(weights) > 0L &&
    all(c("weight", "proportional", "absolute") %in% names(weights))
  if (ok) {
    w <- data.frame(weight = weights$weight, proportional = weights$proportional,
                    absolute = weights$absolute)
    cut_off <- function(v) (is.numeric(v) || all(is.na(v))) && all(is.na(v) | is.finite(v))
    ok <- is.numeric(w$weight) && all(is.finite(w$weight) & w$weight > 0) &&
      cut_off(w$proportional) && cut_off(w$absolute) &&
      all(!is.na(w$proportional) | !is.na(w$absolute))
  }
  if (!ok) {
    stop("pex_severity(): 'weights' must be a data frame with columns weight (numbers above ",
         "0), proportional and absolute (the shortfalls from which each weight applies; NA ",
         "for one that does not count, but not for both).", call. = FALSE)
  }
  w$proportional <- as.numeric(w$proportional)
  w$absolute <- as.numeric(w$absolute)
  w
}

# The cut-offs of the weights in words, e.g. "by 1.2 from a proportional
# shortfall of 0.85 or an absolute shortfall of 12, and by 1.7 from ...".
.pex_severity_rule <- function(w) {
  each <- vapply(seq_len(nrow(w)), function(i) {
    from <- c(if (!is.na(w$proportional[i])) {
      paste("a proportional shortfall of", format(w$proportional[i]))
    }, if (!is.na(w$absolute[i])) paste("an absolute shortfall of", format(w$absolute[i])))
    paste0("by ", format(w$weight[i]), " from ", paste(from, collapse = " or "))
  }, character(1))
  paste(each, collapse = ", and ")
}

# The shortfalls and the weight, and each strategy's results with the QALYs
# weighted, as the app, the report and print() show them.
.pex_severity_table <- function(x) {
  data.frame(Measure = c("Expected QALYs of the general population",
                         paste0("QALYs under current care (", x$comparator, ")"),
                         "Absolute QALY shortfall", "Proportional QALY shortfall",
                         "QALY weight"),
             Value = c(.pex_fmt(c(x$general_qalys, x$comparator_qalys, x$absolute,
                                  x$proportional), 3), format(x$weight)))
}

.pex_severity_comparison_table <- function(x) {
  p <- x$comparison
  data.frame(Strategy = p$strategy, `Inc. cost` = .pex_fmt_cost(p$inc_cost),
             `Inc. QALYs` = .pex_fmt_small(p$inc_qaly),
             `Weighted inc. QALYs` = .pex_fmt_small(p$weighted_inc_qaly),
             ICER = .pex_fmt(p$icer, 0), `Weighted ICER` = .pex_fmt(p$weighted_icer, 0),
             `Weighted INMB` = .pex_fmt(p$weighted_inmb, 0), check.names = FALSE)
}

# What the shortfall compares and how the QALYs are weighted (report).
.pex_severity_note <- function(x) {
  paste0("The QALY shortfall compares the QALYs of current care (", x$comparator, ") with ",
         "the expected QALYs of the general population of the same age and sex. The QALYs ",
         "gained against current care are weighted ", .pex_severity_rule(x$weights),
         if (identical(x$weights, .pex_nice_severity)) " (NICE's weights)",
         ", the higher weight applying; here the weight is ", format(x$weight), ".")
}

#' @export
print.pex_severity <- function(x, ...) {
  cat("Severity of the condition: the QALY shortfall under ", x$comparator, "\n", sep = "")
  print(.pex_severity_table(x), row.names = FALSE, right = FALSE)
  if (nrow(x$comparison) > 0L) {
    cat("\nCompared with ", x$comparator, ", the QALYs weighted by ", format(x$weight),
        " (threshold ", .pex_money(x$wtp, x$currency), " per QALY)\n", sep = "")
    print(.pex_severity_comparison_table(x), row.names = FALSE, right = FALSE)
  }
  invisible(x)
}
