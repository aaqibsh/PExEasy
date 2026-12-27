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
#' frontier, so a mix of its neighbors would do better. Strategies with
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

#' Budget impact analysis
#'
#' Gives what adopting a new technology would cost a health care budget in
#' each year: the costs of the people who start each strategy in each year,
#' with the current mix of treatments (without the new technology) and with
#' the new mix, and the difference between the two. From a probabilistic
#' sensitivity analysis, it gives the budget impact of each sample, with its
#' mean and 95% interval; from a scenario analysis, the budget impact of the
#' base case and of each scenario.
#'
#' The people who start in a year follow the model from its start, so their
#' cost in each later year is the model's cost per person in that year after
#' starting: the sum of its undiscounted costs per cycle in that year, with
#' the model's half-cycle correction and one-off costs. A cycle that spans the
#' end of a year is shared between the two years in proportion to its time in
#' each, which is exact when the cycles divide a year. The costs counted at
#' the start (see [pex_model()]) are in the first year, whatever the cycle
#' length. The cost of a budget
#' year is the sum, over strategies and over the years up to it, of the
#' people who started in each year times their cost per person in that year.
#' Costs are not discounted, as a budget is the money spent in each year.
#'
#' The PSA of a model with a budget table ([pex_run_psa()]) keeps each
#' sample's costs per person in the years of the table, so that the budget
#' impact of a PSA is that of each sample, with the people of the budget
#' table. The table changes no result, so it may change after the PSA; a
#' table with more years than the PSA kept needs the PSA to be run again.
#'
#' The budget impact of a scenario is that of the scenario's model:
#' `pex_budget_impact(pex_run(pex_apply_scenario(model, scenario)))`, and the
#' PSA of a scenario gives the budget impact of its samples. A scenario
#' analysis ([pex_run_scenarios()]) keeps each run's costs per cycle, so that
#' its budget impact gives each run's, with the same people starting each
#' strategy and the costs of each scenario's own model, as ISPOR recommends
#' for the sensitivity analysis of a budget impact. A scenario whose time
#' horizon is shorter than the budget is not computed.
#'
#' The model's price changes (the `price_changes` argument of [pex_model()])
#' multiply the costs of a cost category in a strategy from a year of the
#' budget on, whichever year people started in, as when a price falls at the
#' end of a patent. They change only the budget impact: the model follows
#' each cohort from its start, so its own costs cannot change with the
#' calendar. `per_person` gives the costs per person before them.
#'
#' In a Markov model, the people already in a state at the start, such as
#' people already treated, can be given in the state they are in (the
#' `budget_prevalent` argument of [pex_model()]) rather than as people
#' starting in year 1. They follow the model from that state, from its first
#' cycle and without the values counted at the start: a run of the model in
#' which every strategy's cohort starts in the state gives their costs, life
#' years, QALYs and states in each year, which are added to those of the
#' year with each mix. Only the budget impact of a base-case run counts
#' them: that of a PSA or of a scenario analysis is refused while the model
#' has some.
#'
#' The model's scenarios of the budget table (the `budget_scenarios` argument
#' of [pex_model()]) give the budget impact with other people starting each
#' strategy, such as a faster uptake of the new technology or more people
#' eligible: each scenario's rows replace the rows of the budget table of the
#' same year and strategy. The budget impact of a base-case run gives them in
#' `scenarios`, with the same costs per person.
#'
#' In a patient-level simulation, the cost categories are its cost outcomes,
#' and the cost per person in a year after starting a strategy is the
#' simulated patients' mean undiscounted cost in that year of the
#' simulation, 0 after the last event of every patient, so a budget longer
#' than the simulation is not refused. Only its base case gives a budget
#' impact: the PSA and the scenario analysis of a simulation keep no yearly
#' costs, and the budget impact of a scenario is
#' `pex_budget_impact(pex_run(pex_apply_scenario(model, scenario)))`.
#'
#' @param results A `pex_results` object from [pex_run()], a `pex_psa`
#'   object from [pex_run_psa()] for the budget impact of each of its
#'   samples, or a `pex_scenarios` object from [pex_run_scenarios()] for the
#'   budget impact of the base case and of each scenario (the last two not
#'   from a patient-level simulation).
#' @param budget A data frame with `year`, `strategy`, `current` and `new`:
#'   the people who start each strategy in each year without and with the new
#'   technology, as the `budget` argument of [pex_model()]. Defaults to the
#'   model's budget table. A strategy without a row for a year has no one
#'   starting it that year.
#' @param categories The cost categories to include (the cost outcomes of a
#'   patient-level simulation); defaults to all.
#' @param price_changes A data frame with `strategy`, `category`, `year` and
#'   `multiplier`, as the `price_changes` argument of [pex_model()]. Defaults
#'   to the model's price changes.
#' @param prevalent A data frame with `strategy`, `state`, `current` and
#'   `new`: the people already in a state at the start, as the
#'   `budget_prevalent` argument of [pex_model()]. Defaults to the model's.
#'
#' @return An object of class `pex_budget_impact`, a list of data frames:
#'   * `years`: for each year, `cost_current` and `cost_new` (the costs with
#'     each mix), `impact` (new minus current) and `cumulative_impact`;
#'   * `by_strategy`: the same by year and strategy, with the people who start
#'     it that year (`people_current`, `people_new`);
#'   * `prevalent`: for a model with people already in a state at the start,
#'     the part of each year's costs that is theirs (`cost_current`,
#'     `cost_new` and `impact`, by `year`), which the costs above, the
#'     outcomes and the states include (`NULL` otherwise);
#'   * `by_category`: the costs by year and cost category;
#'   * `per_person`: the cost per person of each strategy in each year after
#'     starting it (year 1 is the first), before price changes;
#'   * `outcomes`: for each year, the life years lived in it (`ly_current`,
#'     `ly_new` and `ly_difference`, new minus current), which are the mean
#'     numbers of people alive in the year, and the QALYs (`qaly_current`,
#'     `qaly_new` and `qaly_difference`), undiscounted, counted as the costs
#'     are from the life years and QALYs per person in each year after
#'     starting (`NULL` for a PSA);
#'   * `states`: for a Markov or partitioned survival model, the people in
#'     each state at the end of each year (`people_current`, `people_new` and
#'     `difference`), from each strategy's trace at that time after starting,
#'     linear between cycles (`NULL` for other models and for a PSA);
#'   * `scenarios`: for a base-case run of a model with scenarios of its
#'     budget table, the budget impact of the base case and of each of them,
#'     as for a scenario analysis below (`NULL` otherwise).
#'
#'   Attributes `categories` (those included), `currency` and `strategies`.
#'
#'   For a PSA, the costs, the budget impact and the costs per person are
#'   means over the samples; `years` adds `impact_lower` and `impact_upper`
#'   (the 2.5th and 97.5th percentiles of the year's budget impact over the
#'   samples), `cumulative_lower` and `cumulative_upper` (those of the
#'   cumulative impact) and `prob_increase` (the share of samples in which
#'   the year's budget impact is above 0: the new mix costs more); `samples`
#'   gives each sample's `cost_current`, `cost_new`, `impact` and
#'   `cumulative_impact` by `sample` and `year`; and attributes `n_sim` and
#'   `scenario` (that of the PSA, or `NULL`) are added.
#'
#'   For a scenario analysis, an object of class `pex_budget_scenarios`, a
#'   list of two data frames: `years`, with the `scenario` (the base case is
#'   `"Base case"`), `year`, `cost_current`, `cost_new`, `impact` and
#'   `cumulative_impact`; and `totals`, with each run's `total_impact` over
#'   the years of the budget (its cumulative impact in the last year), its
#'   `change` from the base case and a `note` saying why a scenario has no
#'   budget impact (`NA` when it has one, and `NA` values in its rows). Its
#'   attributes are `categories`, `currency` and `strategies`.
#' @references Sullivan SD, Mauskopf JA, Augustovski F, et al. Budget impact
#'   analysis - principles of good practice: report of the ISPOR 2012 Budget
#'   Impact Analysis Good Practice II Task Force. Value Health.
#'   2014;17(1):5-14. \doi{10.1016/j.jval.2013.08.2291}
#' @seealso [pex_plot_budget_impact()], [pex_set_budget()] to fill the budget
#'   table from the eligible people and market shares
#' @export
#'
#' @examples
#' bia <- pex_budget_impact(pex_run(pex_example("hiv")))
#' bia
#' pex_plot_budget_impact(bia)
#' # The budget impact of each PSA sample
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1)
#' psa_bia <- pex_budget_impact(psa)
#' psa_bia
#' pex_plot_budget_impact(psa_bia)
#' # A price that halves from year 3, and a faster uptake as a scenario
#' m <- pex_example("hiv")
#' m$price_changes <- data.frame(strategy = "Combination", category = "drug",
#'                               year = 3, multiplier = 0.5)
#' m$budget_scenarios <- data.frame(scenario = "Faster uptake", year = 1,
#'                                  strategy = c("Monotherapy", "Combination"),
#'                                  current = c(1000, 0), new = c(500, 500))
#' pex_budget_impact(pex_run(m))
#' # The budget impact of each scenario
#' scenarios_bia <- pex_budget_impact(pex_run_scenarios(pex_example("hiv")))
#' scenarios_bia
#' pex_plot_budget_impact(scenarios_bia)
pex_budget_impact <- function(results, budget = NULL, categories = NULL,
                              price_changes = NULL, prevalent = NULL) {
  psa <- inherits(results, "pex_psa")
  scenarios <- inherits(results, "pex_scenarios")
  if (!inherits(results, "pex_results") && !psa && !scenarios) {
    stop("pex_budget_impact(): 'results' must come from pex_run() or pex_run_psa(), or be a ",
         "scenario analysis from pex_run_scenarios().", call. = FALSE)
  }
  if (psa && .pex_psa_from_samples(results)) {
    stop("pex_budget_impact(): 'results' is a PSA made from samples by pex_psa(), with no ",
         "model to compute the budget impact from.", call. = FALSE)
  }
  model <- results$model
  des <- model$type == "des"
  # A simulation keeps its yearly costs in its base case only (D168).
  if (des && (psa || scenarios)) {
    stop("pex_budget_impact(): the budget impact of ",
         if (psa) "a PSA" else "a scenario analysis",
         " is not available for patient-level simulations. ",
         if (psa) {
           paste("A simulation's budget impact comes from its base case (pex_run()): its PSA",
                 "keeps no yearly costs.")
         } else {
           paste("A simulation's scenario analysis keeps no yearly costs. For a scenario, use",
                 "pex_budget_impact(pex_run(pex_apply_scenario(model, scenario))).")
         }, call. = FALSE)
  }
  # The PSA of a scenario ran the scenario's model (D92).
  scenario <- if (psa) results$scenario
  if (!is.null(scenario)) model <- pex_apply_scenario(model, scenario)
  if (!is.null(budget)) {
    .pex_warn_unknown(list(budget = budget), "pex_budget_impact")
    model$budget <- .pex_norm_budget(budget)
  }
  if (!is.null(price_changes)) {
    .pex_warn_unknown(list(price_changes = price_changes), "pex_budget_impact")
    model$price_changes <- .pex_norm_price_changes(price_changes)
  }
  if (!is.null(prevalent)) {
    .pex_warn_unknown(list(budget_prevalent = prevalent), "pex_budget_impact")
    model$budget_prevalent <- .pex_norm_budget_prevalent(prevalent)
  }
  b <- .pex_budget(model)
  if (nrow(b) == 0L) {
    stop("pex_budget_impact(): the model has no budget table. Give the people who start ",
         "each strategy in each year in its 'budget' section, or as 'budget'.", call. = FALSE)
  }
  groups <- .pex_row_groups(b$problem)
  if (length(groups) > 0L) {
    stop("pex_budget_impact(): the budget table has rows that cannot be used: ",
         paste(vapply(groups, \(g) paste0(g$item, ": ", g$problem), ""), collapse = "; "),
         ".", call. = FALSE)
  }
  too_long <- .pex_budget_too_long(model, b)
  if (!is.null(too_long)) {
    stop("pex_budget_impact(): the budget ", too_long,
         if (!is.null(scenario)) paste0(" in scenario ", .pex_q(scenario)),
         ". Lengthen the time horizon to compute it.", call. = FALSE)
  }
  # A simulation's cost categories are its cost outcomes.
  cats <- .pex_cost_names(model)
  if (length(cats) == 0L) {
    stop("pex_budget_impact(): ", if (des) "the simulation has no cost outcomes" else
           "the model has no cost categories", ", so all its costs are zero.", call. = FALSE)
  }
  # The budget is the payer's: categories of society's perspective, such as
  # lost productivity, are left out unless named (D278).
  if (is.null(categories)) {
    categories <- if (des) cats else cats[!model$cost_categories$perspective %in% "societal"]
  }
  if (!is.character(categories) || length(categories) == 0L) {
    stop("pex_budget_impact(): 'categories' must name ", if (des)
           "cost outcomes of the simulation" else "cost categories of the model", ".",
         call. = FALSE)
  }
  unknown <- setdiff(categories, cats)
  if (length(unknown) > 0L) {
    stop("pex_budget_impact(): ", .pex_q(unknown[1L]), " is not a ", if (des)
           "cost outcome of the simulation" else "cost category of the model", ".",
         call. = FALSE)
  }
  categories <- cats[cats %in% categories]
  pc <- .pex_price_change_rows(model)
  groups <- .pex_row_groups(pc$problem)
  if (length(groups) > 0L) {
    stop("pex_budget_impact(): the price changes have rows that cannot be used: ",
         paste(vapply(groups, \(g) paste0(g$item, ": ", g$problem), ""), collapse = "; "),
         ".", call. = FALSE)
  }
  # The people already in a state at the start (D222) need a run of the model
  # for each state, which only a base case gives.
  bp <- .pex_budget_prevalent_rows(model)
  groups <- .pex_row_groups(bp$problem)
  if (length(groups) > 0L) {
    stop("pex_budget_impact(): the people already in a state at the start have rows that ",
         "cannot be used: ",
         paste(vapply(groups, \(g) paste0(g$item, ": ", g$problem), ""), collapse = "; "),
         ".", call. = FALSE)
  }
  bp <- bp[bp$current > 0 | bp$new > 0, , drop = FALSE]
  if (nrow(bp) > 0L && (psa || scenarios)) {
    stop("pex_budget_impact(): the people already in a state at the start are counted only ",
         "in the budget impact of a base case (pex_run()), not in that of ",
         if (psa) "a PSA" else "a scenario analysis", ". ",
         if (psa) {
           "Remove them (the model's 'budget_prevalent' rows) to see that of the PSA's samples."
         } else {
           paste("For a scenario, use",
                 "pex_budget_impact(pex_run(pex_apply_scenario(model, scenario))).")
         }, call. = FALSE)
  }

  strategies <- model$strategies$name
  K <- length(strategies)
  C <- length(categories)
  years <- seq_len(max(b$year))
  Y <- length(years)
  people <- .pex_budget_people(b, Y, strategies)
  mult <- .pex_budget_multipliers(pc, strategies, categories, Y)
  if (scenarios) return(.pex_budget_of_scenarios(results, b, people, categories, mult))
  # The cost per person of each strategy and category in each year after
  # starting it (years x strategies x categories): for a PSA, the mean over
  # its samples of the costs it kept (D94).
  if (psa) {
    problem <- .pex_psa_kept_problem(results, Y)
    if (!is.null(problem)) {
      stop("pex_budget_impact(): ", problem, ". Run the PSA again to see the budget impact ",
           "of its samples.", call. = FALSE)
    }
    kept <- results$costs_by_year[, years, strategies, categories, drop = FALSE]
    pp <- colMeans(kept)
  } else if (des) {
    # A simulated patient's mean cost in each year of the simulation, and 0
    # after its last year (D168).
    cc <- results$cycles_by_category
    keep <- cc$cycle <= Y & cc$category %in% categories
    pp <- array(0, c(Y, K, C))
    pp[cbind(cc$cycle[keep], match(cc$strategy[keep], strategies),
             match(cc$category[keep], categories))] <- cc$cost[keep]
  } else if (model$type == "decision_tree") {
    # A tree's costs all count in the year people start (D119).
    cc <- results$costs_by_category
    key <- paste(rep(strategies, C), rep(categories, each = K), sep = "\r")
    pp <- array(0, c(Y, K, C))
    pp[1L, , ] <- cc$cost_undisc[match(key, paste(cc$strategy, cc$category, sep = "\r"))]
  } else {
    pp <- .pex_budget_cohort_costs(results, categories, Y)
  }
  cost <- lapply(people, \(p) .pex_budget_costs(p, pp) * mult)
  prev <- if (nrow(bp) > 0L) .pex_budget_prevalent(model, bp, Y, categories)
  prev_total <- NULL
  if (!is.null(prev)) {
    cost <- Map(\(a, p) a + p * mult, cost, prev$cost)
    prev_total <- lapply(prev$cost, \(a) rowSums(a * mult))
  }
  per_person <- rowSums(pp, dims = 2L)
  total <- lapply(cost, rowSums)
  by_strategy <- lapply(cost, rowSums, dims = 2L)
  by_category <- lapply(cost, \(a) apply(a, c(1L, 3L), sum))
  by_year <- function(m) as.vector(t(m))
  out <- list(
    years = data.frame(year = years, cost_current = total$current, cost_new = total$new,
                       impact = total$new - total$current,
                       cumulative_impact = cumsum(total$new - total$current)),
    by_strategy = data.frame(
      year = rep(years, each = K), strategy = rep(strategies, Y),
      people_current = by_year(people$current), people_new = by_year(people$new),
      cost_current = by_year(by_strategy$current), cost_new = by_year(by_strategy$new),
      impact = by_year(by_strategy$new - by_strategy$current), stringsAsFactors = FALSE),
    by_category = data.frame(
      year = rep(years, each = C), category = rep(categories, Y),
      cost_current = by_year(by_category$current), cost_new = by_year(by_category$new),
      impact = by_year(by_category$new - by_category$current), stringsAsFactors = FALSE),
    per_person = data.frame(strategy = rep(strategies, each = Y), year = rep(years, K),
                            cost = as.vector(per_person), stringsAsFactors = FALSE))
  if (!is.null(prev)) {
    out$prevalent <- data.frame(year = years, cost_current = prev_total$current,
                                cost_new = prev_total$new,
                                impact = prev_total$new - prev_total$current)
  }
  # The life years, QALYs and people in each state of each year (D206); a
  # PSA keeps no yearly outcomes.
  if (!psa) {
    po <- .pex_budget_outcomes_per_person(results, Y)
    oc <- lapply(people, \(p) apply(.pex_budget_costs(p, po), c(1L, 3L), sum))
    if (!is.null(prev)) oc <- Map(\(a, p) a + apply(p, c(1L, 3L), sum), oc, prev$outcomes)
    out$outcomes <- data.frame(
      year = years, ly_current = oc$current[, 2L], ly_new = oc$new[, 2L],
      ly_difference = oc$new[, 2L] - oc$current[, 2L], qaly_current = oc$current[, 1L],
      qaly_new = oc$new[, 1L], qaly_difference = oc$new[, 1L] - oc$current[, 1L])
    if (model$type %in% c("markov", "psm")) {
      occ <- .pex_budget_state_shares(results, Y)
      sc <- lapply(people, \(p) apply(.pex_budget_costs(p, occ), c(1L, 3L), sum))
      if (!is.null(prev)) sc <- Map(\(a, p) a + apply(p, c(1L, 3L), sum), sc, prev$states)
      S <- dim(occ)[3L]
      out$states <- data.frame(
        year = rep(years, each = S), state = rep(model$states$name, Y),
        people_current = by_year(sc$current), people_new = by_year(sc$new),
        difference = by_year(sc$new - sc$current), stringsAsFactors = FALSE)
    }
    if (nrow(model$budget_scenarios) > 0L) {
      out$scenarios <- .pex_budget_table_scenarios(model, b, pp, mult, categories, prev_total)
    }
  }
  n_sim <- NULL
  if (psa) {
    n_sim <- dim(kept)[1L]
    # Each sample's costs per person (samples x years x strategies), and its
    # costs of each budget year with each mix (samples x years).
    # A price change multiplies each category's costs in the budget years
    # it holds (D214), so the categories stay apart where there are some.
    priced <- any(mult != 1)
    per_sample <- rowSums(kept, dims = 3L)
    sample_cost <- lapply(people, function(p) {
      m <- matrix(0, n_sim, Y)
      for (i in seq_len(K)) {
        for (x in which(p[, i] != 0)) {
          later <- x:Y
          add <- if (!priced) per_sample[, seq_along(later), i] else {
            Reduce(`+`, lapply(seq_len(C), \(j) kept[, seq_along(later), i, j] *
                                 rep(mult[later, i, j], each = n_sim)))
          }
          m[, later] <- m[, later] + p[x, i] * add
        }
      }
      m
    })
    impact <- sample_cost$new - sample_cost$current
    cumulative <- impact
    for (t in seq_len(Y)[-1L]) cumulative[, t] <- cumulative[, t - 1L] + impact[, t]
    interval <- function(m) apply(m, 2L, stats::quantile, probs = c(0.025, 0.975), names = FALSE)
    qi <- interval(impact)
    qc <- interval(cumulative)
    out$years$impact_lower <- qi[1L, ]
    out$years$impact_upper <- qi[2L, ]
    out$years$cumulative_lower <- qc[1L, ]
    out$years$cumulative_upper <- qc[2L, ]
    out$years$prob_increase <- colMeans(impact > 0)
    out$samples <- data.frame(sample = rep(seq_len(n_sim), each = Y), year = rep(years, n_sim),
                              cost_current = by_year(sample_cost$current),
                              cost_new = by_year(sample_cost$new), impact = by_year(impact),
                              cumulative_impact = by_year(cumulative))
  }
  structure(out, class = "pex_budget_impact", categories = categories,
            currency = model$settings$currency, strategies = strategies, n_sim = n_sim,
            scenario = scenario, wtp = model$settings$wtp)
}

# The multiplier of each strategy's costs of each category in each of the `Y`
# years of the budget (years x strategies x categories) from the usable rows
# of the price changes `pc` (D214): 1 until a row's year, and then the row's
# multiplier until a later year's row for the same strategy and category.
# Rows of categories left out of the budget impact change nothing.
.pex_budget_multipliers <- function(pc, strategies, categories, Y) {
  mult <- array(1, c(Y, length(strategies), length(categories)))
  pc <- pc[pc$category %in% categories & pc$year <= Y, , drop = FALSE]
  pc <- pc[order(pc$year), , drop = FALSE]
  for (r in seq_len(nrow(pc))) {
    mult[pc$year[r]:Y, match(pc$strategy[r], strategies), match(pc$category[r], categories)] <-
      pc$multiplier[r]
  }
  mult
}

# The budget impact of the base case and of each scenario of the budget table
# of `model` (D214) as a pex_budget_scenarios, from the costs per person in
# each year after starting (`pp`) and the price changes' multipliers
# (`mult`), both for the years of the budget table `b` (from .pex_budget(),
# without problems), and the yearly costs of the people already in a state at
# the start with each mix (`prevalent`, NULL without any), the same in every
# scenario. A scenario's usable rows replace the table's rows of the same year
# and strategy; a scenario with rows that cannot be used gets NA and a note.
.pex_budget_table_scenarios <- function(model, b, pp, mult, categories, prevalent = NULL) {
  strategies <- model$strategies$name
  Y <- dim(pp)[1L]
  bs <- .pex_budget_scenario_rows(model)
  names <- unique(bs$scenario[nzchar(bs$scenario) & bs$scenario != "Base case"])
  base <- b[c("year", "strategy", "current", "new")]
  run <- function(table) {
    cost <- lapply(.pex_budget_people(table, Y, strategies),
                   \(p) rowSums(.pex_budget_costs(p, pp) * mult))
    if (!is.null(prevalent)) cost <- Map(`+`, cost, prevalent)
    c(cost, note = NA_character_)
  }
  runs <- c(list(run(base)), lapply(names, function(name) {
    rows <- bs[bs$scenario == name, , drop = FALSE]
    if (any(!is.na(rows$problem))) {
      return(list(current = rep(NA_real_, Y), new = rep(NA_real_, Y),
                  note = "it has rows that cannot be used, which the checks of the model list"))
    }
    replaced <- paste(base$year, base$strategy) %in% paste(rows$year, rows$strategy)
    run(rbind(base[!replaced, , drop = FALSE], rows[names(base)]))
  }))
  labels <- c("Base case", names)
  impact <- lapply(runs, \(r) r$new - r$current)
  cumulative <- lapply(impact, cumsum)
  total <- vapply(cumulative, \(x) x[Y], numeric(1), USE.NAMES = FALSE)
  out <- list(
    years = data.frame(scenario = rep(labels, each = Y), year = rep(seq_len(Y), length(runs)),
                       cost_current = unlist(lapply(runs, `[[`, "current"), use.names = FALSE),
                       cost_new = unlist(lapply(runs, `[[`, "new"), use.names = FALSE),
                       impact = unlist(impact, use.names = FALSE),
                       cumulative_impact = unlist(cumulative, use.names = FALSE),
                       stringsAsFactors = FALSE),
    totals = data.frame(scenario = labels, total_impact = total, change = total - total[1L],
                        note = vapply(runs, `[[`, character(1), "note", USE.NAMES = FALSE),
                        stringsAsFactors = FALSE))
  structure(out, class = "pex_budget_scenarios", categories = categories,
            currency = model$settings$currency, strategies = strategies, table = TRUE)
}

#' @export
print.pex_budget_impact <- function(x, ...) {
  n_sim <- attr(x, "n_sim")
  scenario <- attr(x, "scenario")
  cat("Budget impact", if (!is.null(scenario)) paste(" of scenario", .pex_q(scenario)),
      ", undiscounted (", attr(x, "currency"), ")", sep = "")
  if (is.null(n_sim)) {
    cat("\n")
    print(.pex_budget_table(x), row.names = FALSE, right = TRUE)
    if (!is.null(x$prevalent)) {
      cat("Each year includes the costs of the people already in a state at the start",
          "(see $prevalent).\n")
    }
    if (!is.null(x$outcomes)) {
      cat("Life years and QALYs, undiscounted\n")
      print(.pex_budget_outcomes_table(x), row.names = FALSE, right = TRUE)
    }
    if (!is.null(x$scenarios)) {
      cat("Budget impact of each scenario of the budget table\n")
      print(.pex_budget_scenarios_table(x$scenarios), row.names = FALSE, right = TRUE)
      notes <- .pex_budget_scenarios_notes(x$scenarios)
      if (length(notes) > 0L) cat("Not computed:\n", paste0("  - ", notes, "\n"), sep = "")
    }
  } else {
    cat(": means over ", format(n_sim, big.mark = ","), " PSA samples, with 95% intervals\n",
        sep = "")
    print(.pex_budget_psa_table(x), row.names = FALSE, right = TRUE)
  }
  cat("Cost categories: ", paste(attr(x, "categories"), collapse = ", "), "\n", sep = "")
  invisible(x)
}

# The share of each cycle in each of the first `years` years after starting
# (years x cycles): 0 or 1 when the cycles divide a year, whose number of
# cycles is then made whole (D72). pex_budget_impact() and the engine (D94)
# share it. With cycles that change length (item 137), `times` are their
# boundaries and a cycle's share of a year is the part of its time in it.
.pex_year_shares <- function(n_cycles, cycle_length, years, times = NULL) {
  if (!is.null(times)) {
    snap <- round(times)
    times[abs(times - snap) < 1e-9 * pmax(1, abs(times))] <- snap[abs(times - snap) <
                                                                    1e-9 * pmax(1, abs(times))]
    start <- times[seq_len(n_cycles)]
    end <- times[seq_len(n_cycles) + 1L]
    y <- seq_len(years)
    share <- (outer(y, end, pmin) - outer(y - 1, start, pmax)) /
      matrix(end - start, years, n_cycles, byrow = TRUE)
    share[share < 0] <- 0
    return(share)
  }
  per_year <- 1 / cycle_length
  if (abs(per_year - round(per_year)) < 1e-9 * per_year) per_year <- round(per_year)
  y <- seq_len(years)
  k <- seq_len(n_cycles)
  share <- outer(y * per_year, k, pmin) - outer((y - 1) * per_year, k - 1, pmax)
  share[share < 0] <- 0
  share
}

# The people who start each strategy in each of the `Y` years of the budget
# table `b` (years x strategies), with the current and with the new mix.
.pex_budget_people <- function(b, Y, strategies) {
  K <- length(strategies)
  people <- list(current = matrix(0, Y, K), new = matrix(0, Y, K))
  for (i in seq_len(K)) {
    rows <- b$strategy == strategies[i]
    for (w in c("current", "new")) people[[w]][b$year[rows], i] <- b[[w]][rows]
  }
  people
}

# The cost per person of each strategy and category in each year after
# starting it (years x strategies x categories): the share of each cycle in
# each year (`share`, years x cycles, from .pex_year_shares()) times each
# strategy's undiscounted cost of each cycle and category (`per_cycle`, a
# list of cycles x categories matrices, one per strategy). The costs counted
# once at the start (`at_start`, strategies x categories, or NULL), which the
# first cycle includes, go to the first year whatever the cycle length (D98).
.pex_budget_per_person <- function(share, per_cycle, at_start = NULL) {
  pp <- array(0, c(nrow(share), length(per_cycle), ncol(per_cycle[[1L]])))
  for (i in seq_along(per_cycle)) {
    x <- per_cycle[[i]]
    if (is.null(at_start)) {
      pp[, i, ] <- share %*% x
    } else {
      x[1L, ] <- x[1L, ] - at_start[i, ]
      pp[, i, ] <- share %*% x
      pp[1L, i, ] <- pp[1L, i, ] + at_start[i, ]
    }
  }
  pp
}

# The cost in each budget year of the people who start each strategy in each
# year with one mix (`people`, years x strategies), from the cost per person
# in each year after starting (`pp`, years x strategies x categories).
.pex_budget_costs <- function(people, pp) {
  d <- dim(pp)
  cost <- array(0, d)
  for (i in seq_len(d[2L])) {
    for (j in seq_len(d[3L])) {
      cost[, i, j] <- vapply(seq_len(d[1L]), \(t) sum(people[seq_len(t), i] * pp[t:1, i, j]),
                             numeric(1))
    }
  }
  cost
}

# A cohort model's undiscounted cost per person of each strategy and category
# in each year after starting it (years x strategies x categories): the costs
# of its cycles shared between the years, with those counted at the start in
# the first year (D72, D98).
.pex_budget_cohort_costs <- function(results, categories, Y) {
  model <- results$model
  strategies <- model$strategies$name
  K <- length(strategies)
  C <- length(categories)
  N <- model$settings$n_cycles
  cc <- results$cycles_by_category
  per_cycle <- lapply(strategies, function(k) {
    x <- cc[cc$strategy == k, , drop = FALSE]
    matrix(vapply(categories, \(ct) x$cost[x$category == ct], numeric(N)), nrow = N)
  })
  sv <- results$start_values
  at_start <- if (!is.null(sv)) {
    key <- paste(rep(strategies, C), rep(categories, each = K), sep = "\r")
    matrix(sv$amount[match(key, paste(sv$strategy, sv$value, sep = "\r"))], K, C)
  }
  .pex_budget_per_person(.pex_year_shares(N, model$settings$cycle_length, Y,
                                          times = .pex_varying_times(model$settings)), per_cycle,
                         at_start)
}

# The costs (years x strategies x categories), QALYs and life years (years x
# strategies x 2) and people in each state at the end of each year (years x
# strategies x states) of the people already in a state at the start of the
# budget, with each mix (D222), from the usable rows `bp` with someone in
# them. A run of the model for each state, in which every strategy's cohort
# starts in it and no values are counted at the start, gives the results per
# person, weighted by the people of each strategy in the state.
.pex_budget_prevalent <- function(model, bp, Y, categories) {
  strategies <- model$strategies$name
  K <- length(strategies)
  zero <- function(n) list(current = array(0, c(Y, K, n)), new = array(0, c(Y, K, n)))
  out <- list(cost = zero(length(categories)), outcomes = zero(2L),
              states = zero(nrow(model$states)))
  for (s in unique(bp$state)) {
    m <- model
    m$initial_shares <- .pex_df(list(strategy = strategies, state = rep(s, K),
                                     expression = rep("1", K)), "initial_shares")
    m$start_values <- m$start_values[0L, , drop = FALSE]
    res <- pex_run(m)
    per_person <- list(cost = .pex_budget_cohort_costs(res, categories, Y),
                       outcomes = .pex_budget_outcomes_per_person(res, Y),
                       states = .pex_budget_state_shares(res, Y))
    rows <- bp[bp$state == s, , drop = FALSE]
    for (w in c("current", "new")) {
      n <- numeric(K)
      n[match(rows$strategy, strategies)] <- rows[[w]]
      # Each strategy's people, for every year and every category or state.
      weight <- rep(n, each = Y)
      for (part in names(out)) out[[part]][[w]] <- out[[part]][[w]] + per_person[[part]] * weight
    }
  }
  out
}

# Whether the model has people in usable rows of the people already in a state
# at the start of the budget (D222).
.pex_budget_has_prevalent <- function(model) {
  bp <- .pex_budget_prevalent_rows(model)
  any(is.na(bp$problem) & (bp$current > 0 | bp$new > 0))
}

# The QALYs and life years per person of each strategy in each year after
# starting it (years x strategies x 2, QALYs first), undiscounted and shared
# between the years as the costs are (D206): a decision tree's in the first
# year, a simulation's mean of each year of the simulation (0 after its
# last), and a cohort model's cycles shared by .pex_year_shares(), with the
# QALYs counted at the start in the first year.
.pex_budget_outcomes_per_person <- function(results, Y) {
  model <- results$model
  strategies <- model$strategies$name
  K <- length(strategies)
  po <- array(0, c(Y, K, 2L))
  if (model$type == "decision_tree") {
    i <- match(strategies, results$summary$strategy)
    po[1L, , 1L] <- results$summary$qaly_undisc[i]
    po[1L, , 2L] <- results$summary$ly_undisc[i]
  } else if (model$type == "des") {
    for (i in seq_len(K)) {
      cy <- results$cycles[[strategies[i]]]
      keep <- cy$cycle <= Y
      po[cy$cycle[keep], i, 1L] <- cy$qaly[keep]
      po[cy$cycle[keep], i, 2L] <- cy$ly[keep]
    }
  } else {
    per_cycle <- lapply(strategies, \(k) cbind(results$cycles[[k]]$qaly, results$cycles[[k]]$ly))
    sv <- results$start_values
    at_start <- if (!is.null(sv)) {
      cbind(sv$amount[match(paste(strategies, "qaly", sep = "\r"),
                            paste(sv$strategy, sv$value, sep = "\r"))], 0)
    }
    po <- .pex_budget_per_person(
      .pex_year_shares(model$settings$n_cycles, model$settings$cycle_length, Y,
                       times = .pex_varying_times(model$settings)), per_cycle,
      at_start)
  }
  po
}

# The share of each strategy's cohort in each state at the end of each year
# after starting it (years x strategies x states), from its trace, linear
# between the cycles around the end of a year, so exact when cycles divide a
# year (D206). The budget is never longer than the time horizon.
.pex_budget_state_shares <- function(results, Y) {
  model <- results$model
  strategies <- model$strategies$name
  states <- model$states$name
  times <- .pex_varying_times(model$settings)
  at <- if (is.null(times)) seq_len(Y) / model$settings$cycle_length else
    stats::approx(times, seq_along(times) - 1, seq_len(Y), rule = 2)$y
  whole <- abs(at - round(at)) < 1e-9 * at
  at[whole] <- round(at[whole])
  lo <- floor(at)
  w <- at - lo
  occ <- array(0, c(Y, length(strategies), length(states)))
  for (i in seq_along(strategies)) {
    tr <- results$trace[[strategies[i]]][, states, drop = FALSE]
    hi <- pmin(lo + 2, nrow(tr))
    occ[, i, ] <- tr[lo + 1, , drop = FALSE] * (1 - w) + tr[hi, , drop = FALSE] * w
  }
  occ
}

#' Fill a model's budget table from the eligible people and market shares
#'
#' Sets the budget table of a model, the people who start each strategy in
#' each year (see [pex_budget_impact()]), from the number of people eligible
#' to start in each year and the market share of each strategy in each year,
#' without the new technology (the current mix) and with it (the new mix):
#' the people who start a strategy in a year are the year's eligible people
#' times the strategy's share.
#'
#' The number of years is the longest of `eligible` and the rows of
#' `current` and `new`, each of which gives one value for every year or one
#' for each year. Count the people already treated as eligible in year 1:
#' each year's people follow the model from its start. The table replaces
#' the model's budget table, with a row for each year and each strategy that
#' either mix names.
#'
#' @param model A `pex_model` from [pex_model()].
#' @param eligible The number of people eligible to start a strategy in each
#'   year: one number for every year, or one for each year.
#' @param current,new The market shares of the strategies in each year
#'   without and with the new technology, as fractions from 0 to 1 that add
#'   up to 1 in each year: a vector named by strategy (the same shares every
#'   year), or a matrix or data frame with a column named by each strategy
#'   and a row for each year (one row for every year). A strategy not named
#'   has a share of 0. `new` may be left out for `uptake`.
#' @param uptake,strategy Instead of `new` (D268): the share that the new
#'   technology `strategy` takes in each year, such as from [pex_uptake()],
#'   from the other strategies in proportion to their current shares: the new
#'   mix is the current mix times `1 - uptake`, plus `uptake` of `strategy`.
#' @param scenario `NULL` to set the budget table, or the name of a scenario
#'   of the budget table (the `budget_scenarios` argument of [pex_model()])
#'   whose rows to set in place of its rows so far.
#'
#' @return The model, with its budget table or the scenario's rows set.
#' @seealso [pex_budget_impact()]
#' @export
#'
#' @examples
#' m <- pex_set_budget(pex_example("hiv"), eligible = c(1000, 250, 250, 250),
#'                     current = c(Monotherapy = 1, Combination = 0),
#'                     new = rbind(c(Monotherapy = 0.75, Combination = 0.25),
#'                                 c(0.5, 0.5), c(0.3, 0.7), c(0.2, 0.8)))
#' m$budget
#' pex_budget_impact(pex_run(m))
#' # A scenario with twice as many people eligible
#' m <- pex_set_budget(m, eligible = c(2000, 500, 500, 500),
#'                     current = c(Monotherapy = 1, Combination = 0),
#'                     new = rbind(c(Monotherapy = 0.75, Combination = 0.25),
#'                                 c(0.5, 0.5), c(0.3, 0.7), c(0.2, 0.8)),
#'                     scenario = "More people eligible")
#' pex_budget_impact(pex_run(m))$scenarios
pex_set_budget <- function(model, eligible, current, new = NULL, scenario = NULL,
                           uptake = NULL, strategy = NULL) {
  model <- .pex_read_model(model, "pex_set_budget")
  fn <- "pex_set_budget(): "
  if (!is.null(scenario) && (!is.character(scenario) || length(scenario) != 1L ||
                             is.na(scenario) || !nzchar(trimws(scenario)))) {
    stop(fn, "'scenario' must be the name of a scenario of the budget table, or NULL.",
         call. = FALSE)
  }
  strategies <- model$strategies$name
  if (!is.numeric(eligible) || length(eligible) == 0L || anyNA(eligible) ||
      any(!is.finite(eligible)) || any(eligible < 0)) {
    stop(fn, "'eligible' must be numbers of people, 0 or more.", call. = FALSE)
  }
  shares <- function(x, arg) {
    if (is.data.frame(x)) x <- as.matrix(x)
    if (is.null(dim(x)) && is.numeric(x)) {
      x <- matrix(x, nrow = 1L, dimnames = list(NULL, names(x)))
    }
    if (!is.numeric(x) || length(dim(x)) != 2L || length(x) == 0L) {
      stop(fn, "'", arg, "' must be shares named by strategy: a named vector, or a matrix ",
           "or data frame with a column for each strategy.", call. = FALSE)
    }
    nm <- colnames(x)
    if (is.null(nm) || anyNA(nm) || any(!nzchar(nm))) {
      stop(fn, "'", arg, "' must name the strategy of each share.", call. = FALSE)
    }
    if (anyDuplicated(nm) > 0L) {
      stop(fn, "'", arg, "' names ", .pex_q(nm[anyDuplicated(nm)]), " twice.", call. = FALSE)
    }
    unknown <- setdiff(nm, strategies)
    if (length(unknown) > 0L) {
      stop(fn, .pex_q(unknown[1L]), " in '", arg, "' is not a strategy of the model.",
           call. = FALSE)
    }
    if (anyNA(x) || any(!is.finite(x)) || any(x < 0) || any(x > 1)) {
      stop(fn, "the shares in '", arg, "' must be fractions from 0 to 1 (0.8 for 80%).",
           call. = FALSE)
    }
    sums <- rowSums(x)
    bad <- which(abs(sums - 1) > 0.001)
    if (length(bad) > 0L) {
      stop(fn, "the shares in '", arg, "' add up to ", format(sums[bad[1L]], digits = 4),
           if (nrow(x) > 1L) paste(" in year", bad[1L]), " rather than 1.", call. = FALSE)
    }
    x
  }
  current <- shares(current, "current")
  if (is.null(new)) {
    # The new mix from the new technology's uptake (D268).
    if (!is.numeric(uptake) || length(uptake) == 0L || any(!is.finite(uptake)) ||
        any(uptake < 0 | uptake > 1) || !is.character(strategy) || length(strategy) != 1L ||
        !strategy %in% strategies) {
      stop(fn, "give 'new', or the new technology's 'uptake' (shares from 0 to 1 by year) ",
           "and its 'strategy'.", call. = FALSE)
    }
    Yu <- max(nrow(current), length(uptake))
    cur <- matrix(0, Yu, length(strategies), dimnames = list(NULL, strategies))
    cur[, colnames(current)] <- current[rep_len(seq_len(nrow(current)), Yu), , drop = FALSE]
    u <- rep_len(uptake, Yu)
    new <- cur * (1 - u)
    new[, strategy] <- new[, strategy] + u
    new <- new[, colSums(new) > 0 | colnames(new) %in% colnames(current), drop = FALSE]
  }
  new <- shares(new, "new")
  given <- c(eligible = length(eligible), current = nrow(current), new = nrow(new))
  Y <- max(given)
  odd <- given[!given %in% c(1L, Y)]
  if (length(odd) > 0L) {
    stop(fn, "'", names(odd)[1L], "' gives ", odd[1L], " years where another gives ", Y,
         ": give one value for every year, or one for each year.", call. = FALSE)
  }
  named <- strategies[strategies %in% c(colnames(current), colnames(new))]
  eligible <- rep_len(eligible, Y)
  # The people of each year and strategy, year after year.
  people <- function(x) {
    m <- matrix(0, Y, length(named))
    for (j in seq_along(named)) {
      if (named[j] %in% colnames(x)) m[, j] <- x[rep_len(seq_len(nrow(x)), Y), named[j]]
    }
    as.vector(t(m * eligible))
  }
  rows <- data.frame(year = rep(seq_len(Y), each = length(named)), strategy = rep(named, Y),
                     current = people(current), new = people(new), stringsAsFactors = FALSE)
  if (is.null(scenario)) {
    model$budget <- .pex_norm_budget(rows)
  } else {
    scenario <- .pex_utf8(trimws(scenario))
    bs <- model$budget_scenarios
    model$budget_scenarios <- .pex_norm_budget_scenarios(
      rbind(bs[bs$scenario != scenario, , drop = FALSE], data.frame(scenario = scenario, rows)))
  }
  model
}

# The budget impact of the base case and of each scenario of a scenario
# analysis `sc` (D95), each from its own run's costs per cycle, with the
# budget table `b` (whose people are `people`, from .pex_budget_people()),
# the cost categories `categories` and the price changes' multipliers `mult`
# (D214). pex_budget_impact() has checked the base
# case; a scenario whose time horizon is shorter than the budget gets NA and
# a note.
.pex_budget_of_scenarios <- function(sc, b, people, categories, mult) {
  kept <- sc$costs_by_cycle
  if (is.null(kept)) {
    stop("pex_budget_impact(): the scenario analysis has no costs per cycle, as an earlier ",
         "version of PExEasy ran it. Run it again to see the budget impact of each ",
         "scenario.", call. = FALSE)
  }
  model <- sc$model
  strategies <- model$strategies$name
  Y <- nrow(people$current)
  # The costs each run counts once at the start (D98); none in a scenario
  # analysis of an earlier version, whose first cycles hold them.
  at_start <- if (is.null(sc$costs_at_start)) {
    vector("list", length(kept))
  } else {
    sc$costs_at_start[names(kept)]
  }
  runs <- Map(function(costs, start) {
    n <- dim(costs)[1L]
    run_model <- model
    run_model$settings$n_cycles <- n
    too_long <- .pex_budget_too_long(run_model, b)
    if (!is.null(too_long)) {
      return(list(current = rep(NA_real_, Y), new = rep(NA_real_, Y),
                  note = paste("the budget", too_long)))
    }
    per_cycle <- lapply(strategies, \(k) matrix(costs[, k, categories], nrow = n))
    # A decision tree's one "cycle" is all in the year people start (D119).
    share <- if (model$type == "decision_tree") {
      matrix(c(1, numeric(Y - 1L)), Y, 1L)
    } else {
      .pex_year_shares(n, model$settings$cycle_length, Y,
                       times = .pex_varying_times(model$settings))
    }
    pp <- .pex_budget_per_person(share, per_cycle,
                                 if (!is.null(start)) start[strategies, categories, drop = FALSE])
    c(lapply(people, \(p) rowSums(.pex_budget_costs(p, pp) * mult)), note = NA_character_)
  }, kept, at_start)
  labels <- names(kept)
  impact <- lapply(runs, \(r) r$new - r$current)
  cumulative <- lapply(impact, cumsum)
  total <- vapply(cumulative, \(x) x[Y], numeric(1), USE.NAMES = FALSE)
  out <- list(
    years = data.frame(scenario = rep(labels, each = Y), year = rep(seq_len(Y), length(runs)),
                       cost_current = unlist(lapply(runs, `[[`, "current"), use.names = FALSE),
                       cost_new = unlist(lapply(runs, `[[`, "new"), use.names = FALSE),
                       impact = unlist(impact, use.names = FALSE),
                       cumulative_impact = unlist(cumulative, use.names = FALSE),
                       stringsAsFactors = FALSE),
    totals = data.frame(scenario = labels, total_impact = total, change = total - total[1L],
                        note = vapply(runs, `[[`, character(1), "note", USE.NAMES = FALSE),
                        stringsAsFactors = FALSE))
  structure(out, class = "pex_budget_scenarios", categories = categories,
            currency = model$settings$currency, strategies = strategies)
}

#' @export
print.pex_budget_scenarios <- function(x, ...) {
  cat("Budget impact of each scenario, undiscounted (", attr(x, "currency"), ")\n", sep = "")
  t <- .pex_budget_scenarios_table(x)
  # The names of the scenarios read best on the left, the numbers on the right.
  padded <- format(c("Scenario", t$Scenario))
  t$Scenario <- padded[-1L]
  names(t)[1L] <- padded[1L]
  print(t, row.names = FALSE, right = TRUE)
  cat("Cost categories: ", paste(attr(x, "categories"), collapse = ", "), "\n", sep = "")
  notes <- .pex_budget_scenarios_notes(x)
  if (length(notes) > 0L) cat("Not computed:\n", paste0("  - ", notes, "\n"), sep = "")
  invisible(x)
}

# Why a PSA cannot give the budget impact of a budget of `years` years, or
# NULL when it kept the yearly costs this needs (D94).
.pex_psa_kept_problem <- function(psa, years) {
  kept <- psa$costs_by_year
  if (is.null(kept)) {
    return(paste("the PSA kept no yearly costs, as the model had no budget table it could use",
                 "when the PSA ran"))
  }
  n_kept <- dim(kept)[2L]
  if (n_kept >= years) return(NULL)
  first <- if (n_kept == 1L) "first year" else paste("first", n_kept, "years")
  paste0("the PSA kept the costs of the ", first, " after starting, the years of the budget ",
         "table when it ran, and this budget runs for ", years, " years")
}

# The years after starting whose costs the PSA of `model` keeps for the budget
# impact of its samples: those of the budget table, or none (0) when the
# budget impact cannot be computed (D94).
.pex_psa_budget_years <- function(model) {
  b <- .pex_budget(model)
  if (nrow(b) == 0L || !is.null(.pex_budget_problem(model, b, extras = FALSE))) return(0L)
  as.integer(max(b$year))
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

# PSA -------------------------------------------------------------------------------

.pex_qtriangle <- function(u, a, mode, b) {
  fc <- (mode - a) / (b - a)
  ifelse(u < fc, a + sqrt(u * (b - a) * (mode - a)),
         b - sqrt((1 - u) * (b - a) * (b - mode)))
}

# Quantiles of a beta-PERT distribution from a to b with its mode at `mode`
# (D194): a + (b - a) times a beta quantile of shapes 1 + 4 (mode - a) / (b - a)
# and 1 + 4 (b - mode) / (b - a); its mean is (a + 4 mode + b) / 6.
.pex_qpert <- function(u, a, mode, b) {
  r <- b - a
  a + r * stats::qbeta(u, 1 + 4 * (mode - a) / r, 1 + 4 * (b - mode) / r)
}

# Quantiles of a distribution cut at `a` and `b`, either missing for none
# (D209, D329): `p` and `q` are its distribution and quantile functions, with
# their parameters set. Where the lower bound is above `mid`, the upper
# tail's probabilities keep their digits.
.pex_qtrunc <- function(u, p, q, a, b, mid) {
  a <- if (length(a) == 0L || is.na(a)) -Inf else a
  b <- if (length(b) == 0L || is.na(b)) Inf else b
  x <- if (a > mid) {
    qa <- p(a, lower.tail = FALSE)
    qb <- p(b, lower.tail = FALSE)
    q(qa - u * (qa - qb), lower.tail = FALSE)
  } else {
    pa <- p(a)
    pb <- p(b)
    q(pa + u * (pb - pa))
  }
  pmin(pmax(x, a), b)
}

# A normal distribution with mean `mu` and standard deviation `sigma`, a
# gamma with mean `mu` and standard error `sigma` (shape mu^2 / sigma^2), and
# a lognormal with median `mu` and log-scale standard error `sigma`, each cut
# at `a` and `b`.
.pex_qtruncnorm <- function(u, mu, sigma, a, b) {
  .pex_qtrunc(u, function(x, ...) stats::pnorm(x, mu, sigma, ...),
              function(p, ...) stats::qnorm(p, mu, sigma, ...), a, b, mu)
}
.pex_qtruncgamma <- function(u, mu, sigma, a, b) {
  shape <- mu^2 / sigma^2
  scale <- sigma^2 / mu
  .pex_qtrunc(u, function(x, ...) stats::pgamma(x, shape, scale = scale, ...),
              function(p, ...) stats::qgamma(p, shape, scale = scale, ...), a, b, mu)
}
.pex_qtrunclnorm <- function(u, mu, sigma, a, b) {
  .pex_qtrunc(u, function(x, ...) stats::plnorm(x, log(mu), sigma, ...),
              function(p, ...) stats::qlnorm(p, log(mu), sigma, ...), a, b, mu)
}

.pex_quantile <- function(par, u) {
  v <- par$value
  switch(par$dist,
         normal = stats::qnorm(u, v, par$se),
         beta = qbeta_mse(u, v, par$se),
         gamma = qgamma_mse(u, v, par$se),
         lognormal = stats::qlnorm(u, log(v), par$se),
         uniform = stats::qunif(u, par$min, par$max),
         triangular = .pex_qtriangle(u, par$min, v, par$max),
         pert = .pex_qpert(u, par$min, v, par$max),
         truncnormal = .pex_qtruncnorm(u, v, par$se, par$min, par$max),
         truncgamma = .pex_qtruncgamma(u, v, par$se, par$min, par$max),
         trunclognormal = .pex_qtrunclnorm(u, v, par$se, par$min, par$max),
         # Moved to start at min (item 230).
         shiftedgamma = par$min + qgamma_mse(u, v - par$min, par$se),
         shiftedlognormal = par$min + stats::qlnorm(u, log(v - par$min), par$se),
         rep(v, length(u)))
}

#' Standard error from a confidence interval
#'
#' Converts a confidence interval into the standard error that a PExEasy
#' parameter's distribution takes, for estimates published with an interval
#' only.
#'
#' For a lognormal distribution the standard error is on the log scale,
#' \eqn{(\log(upper) - \log(lower)) / (2 z)}{(log(upper) - log(lower)) /
#' (2 z)}, where \eqn{z} is the standard normal quantile of the confidence
#' level (1.96 for 95%): the interval of a ratio, such as a hazard ratio, is
#' symmetric on that scale. For the normal, beta and gamma distributions it
#' is \eqn{(upper - lower) / (2 z)}{(upper - lower) / (2 z)}, the normal
#' approximation; beta and gamma distributions with this standard error have
#' an interval close to the published one unless it is very skewed. Given
#' the parameter's `value`, the standard error of a beta or gamma
#' distribution is instead fitted to both limits: the one whose distribution
#' with that mean has the interval closest to them (least squares of the two
#' limits). The normal's formula above is already that fit, and the
#' lognormal's is the fit on the log scale. The app shows the interval each
#' distribution then has, to check.
#'
#' @param lower,upper Lower and upper limits of the interval (vectors of the
#'   same length).
#' @param dist The parameter's distribution: `"normal"`, `"lognormal"`,
#'   `"beta"` or `"gamma"`. It has no default, because the lognormal's
#'   standard error is on another scale.
#' @param level Confidence level of the interval.
#' @param value The parameter's value (the mean of a beta or gamma
#'   distribution), one for all intervals or one each, to fit the standard
#'   error of a beta or gamma distribution to both limits; `NULL`, the
#'   default, gives the normal approximation.
#'
#' @return The standard error, one per interval.
#' @export
#'
#' @examples
#' # A hazard ratio of 0.509 (95% CI 0.365 to 0.710), a lognormal parameter
#' pex_se_from_ci(0.365, 0.710, "lognormal")
#' # A utility of 0.85 (95% CI 0.79 to 0.91), a beta parameter
#' pex_se_from_ci(0.79, 0.91, "beta")
#' # A cost of 2,756 (95% CI 1,500 to 4,500), a gamma parameter fitted to both
#' # limits
#' pex_se_from_ci(1500, 4500, "gamma", value = 2756)
pex_se_from_ci <- function(lower, upper, dist, level = 0.95, value = NULL) {
  dist <- match.arg(dist, c("normal", "lognormal", "beta", "gamma"))
  if (length(lower) != length(upper)) {
    stop("pex_se_from_ci(): 'lower' and 'upper' must have the same length.", call. = FALSE)
  }
  if (!is.numeric(lower) || !is.numeric(upper) || length(lower) == 0L ||
      !all(is.finite(lower) & is.finite(upper) & lower < upper)) {
    stop("pex_se_from_ci(): 'lower' and 'upper' must be numbers, each lower limit below ",
         "its upper limit.", call. = FALSE)
  }
  if (!is.numeric(level) || length(level) != 1L || !is.finite(level) || level <= 0 ||
      level >= 1) {
    stop("pex_se_from_ci(): 'level' must be a number between 0 and 1, such as 0.95.",
         call. = FALSE)
  }
  bad <- switch(dist, lognormal = any(lower <= 0), beta = any(lower < 0 | upper > 1),
                gamma = any(lower < 0), FALSE)
  if (bad) {
    stop("pex_se_from_ci(): a ", dist, " interval needs limits ",
         switch(dist, lognormal = "greater than 0", beta = "between 0 and 1",
                gamma = "of 0 or more"), ".", call. = FALSE)
  }
  if (!is.null(value)) {
    if (!is.numeric(value) || !length(value) %in% c(1L, length(lower)) ||
        !all(is.finite(value))) {
      stop("pex_se_from_ci(): 'value' must be numbers, one for all intervals or one each.",
           call. = FALSE)
    }
    value <- rep_len(value, length(lower))
    if (dist %in% c("beta", "gamma")) {
      ok <- if (dist == "beta") value > 0 & value < 1 else value > 0
      if (!all(ok)) {
        stop("pex_se_from_ci(): a ", dist, " distribution needs a value ",
             if (dist == "beta") "between 0 and 1" else "above 0", ".", call. = FALSE)
      }
      return(vapply(seq_along(lower), function(k) {
        .pex_se_fit(lower[k], upper[k], dist, level, value[k])
      }, numeric(1)))
    }
  }
  z <- stats::qnorm((1 + level) / 2)
  if (dist == "lognormal") (log(upper) - log(lower)) / (2 * z) else (upper - lower) / (2 * z)
}

# The standard error whose beta or gamma distribution with mean `value` has the
# interval closest to the limits: the least squares fit of the two quantiles
# (D60). A grid of standard errors, evenly spaced on the log scale from far
# below the normal approximation to the largest a beta can have (or far above
# the approximation for a gamma), finds the region of the best fit, and
# optimize() refines it between the grid's neighbors, so that a flat or
# uneven loss does not stop the search at a poor value.
.pex_se_fit <- function(lower, upper, dist, level, value) {
  p <- c(1 - level, 1 + level) / 2
  width <- (upper - lower) / (2 * stats::qnorm(p[2L]))
  top <- if (dist == "beta") sqrt(value * (1 - value)) * (1 - 1e-9) else 100 * width
  bottom <- min(width / 100, top / 1e4)
  loss <- function(se) {
    q <- .pex_quantile(list(value = value, dist = dist, se = se), p)
    sum((q - c(lower, upper))^2)
  }
  grid <- exp(seq(log(bottom), log(top), length.out = 200L))
  k <- which.min(vapply(grid, loss, numeric(1)))
  ends <- grid[c(max(k - 1L, 1L), min(k + 1L, length(grid)))]
  stats::optimize(loss, ends, tol = 1e-10 * width)$minimum
}

.pex_check_n <- function(x, arg, max = Inf) {
  if (!is.numeric(x) || length(x) != 1L || !is.finite(x) || x < 1 ||
      x != round(x) || x > max) {
    range <- if (is.finite(max)) {
      paste("between 1 and", format(max, big.mark = ",", scientific = FALSE))
    } else {
      "of at least 1"
    }
    stop("'", arg, "' must be a whole number ", range, ".", call. = FALSE)
  }
  as.integer(x)
}

#' Sample parameter values for probabilistic sensitivity analysis
#'
#' Draws `n_sim` values of every parameter from its distribution by inverse
#' transform sampling: one uniform draw per sample and uncertain parameter,
#' in the order of the parameters table, mapped through the distribution's
#' quantile function ([qbeta_mse()], [qgamma_mse()], [stats::qnorm()],
#' [stats::qlnorm()], [stats::qunif()], a triangular, a beta-PERT or a
#' truncated normal quantile). Fixed parameters keep their value.
#'
#' Correlated parameters (the `correlations` of [pex_model()]) are sampled
#' with a Gaussian copula, as in heemod: their uniform draws are turned into
#' standard normal scores, multiplied by the Cholesky factor of their
#' correlation matrix and turned back into uniforms before the quantile
#' functions. Normal parameters then have exactly the given correlations (and
#' with their standard errors a multivariate normal distribution), lognormal
#' parameters have them between their logarithms, and the other
#' distributions between their normal scores, whose rank (Spearman)
#' correlation is \eqn{6 \arcsin(\rho / 2) / \pi}, within 0.02 of
#' \eqn{\rho}. A correlation of the kind `"rank"` is first turned into the
#' correlation of normal scores that gives it, \eqn{2 \sin(\pi \rho / 6)},
#' so the two parameters have exactly that rank correlation whatever their
#' distributions. Each parameter keeps its own distribution, and parameters
#' without correlations get the same samples as in a model without any.
#'
#' Parameters with the distribution `"samples"` take no uniform number: they
#' are drawn from their sets of samples (the `samples` of [pex_model()], see
#' [pex_set_samples()]), after the uniform numbers of the other parameters,
#' so that these take the values they would take with those parameters
#' fixed. In each sample, the parameters of a set take the values of one of
#' its samples together, which keeps their joint distribution; the sets are
#' drawn independently, in the order of their first rows, with the rule of
#' hesim's `custom()` distribution: a set with as many samples as `n_sim`
#' gives sample i its sample i; a larger set, the first `n_sim` of its
#' samples in a random order (`order(runif(n))`, without replacement); a
#' smaller one, samples drawn with replacement (`ceiling(n * runif(n_sim))`
#' for a set of `n` samples).
#'
#' The parameters of a group of the `dirichlet` table of [pex_model()] are
#' drawn together from a Dirichlet distribution with parameters
#' \eqn{\alpha_i = n v_i / \sum_j v_j}, where \eqn{v_i} are their values and
#' \eqn{n} the total of their counts: each takes its uniform number, in the
#' order of the parameters table, through the quantile function of a gamma
#' distribution of shape \eqn{\alpha_i} ([stats::qgamma()]), and is divided
#' by the sum of its group's draws. Their means are then their values, each
#' has a beta distribution with parameters \eqn{\alpha_i} and
#' \eqn{n - \alpha_i}, and each sample of the group adds up to exactly 1.
#'
#' The model's `constraints` (item 123) are kept in every sample: a sample
#' in which a `lower` parameter is above its `upper` one is drawn again,
#' with all its drawn parameters (independent uniform numbers whatever the
#' sampling; the parameters of sets of samples keep their values), until it
#' keeps them all, so that the samples come from the parameters' joint
#' distribution restricted to the orders. The attribute `redrawn` of the
#' result counts the draws made again.
#'
#' With `sampling = "latin"`, the uniform numbers form a Latin hypercube
#' (McKay, Beckman and Conover, 1979): for each uncertain parameter, the
#' interval from 0 to 1 is split into `n_sim` equal parts, and each sample
#' takes a point drawn uniformly in one of them, the parts in a random order
#' of their own for each parameter. Each parameter's samples then cover its
#' distribution evenly, which makes the PSA's means and percentiles more
#' precise for the same number of samples. The points are drawn first, then
#' each parameter's order (`order(runif(n_sim))`), so that the draws take
#' twice as many random numbers. The Gaussian copula and the Dirichlet
#' division come after: the first parameter of a correlated group keeps
#' exactly one sample in each part, and the others, and the parameters of a
#' Dirichlet group, keep it only approximately.
#'
#' With `sampling = "sobol"`, the uniform numbers are Sobol points (Sobol,
#' 1967) with the direction numbers of Joe and Kuo (2008), for up to 500
#' uncertain parameters, each parameter's coordinates shifted by a random
#' 31-bit number (a random digital shift, drawn with the seed), so that the
#' samples are random and their means unbiased, yet spread more evenly than
#' random ones, in every pair of parameters too; a number of samples that is a
#' power of 2 keeps that balance best (D299).
#'
#' With `sampling = "antithetic"`, each uniform number drawn is followed by
#' its mirror, one minus it, for every parameter at once (item 177): the
#' samples come in pairs whose errors in the PSA's means largely cancel when
#' the results move with the parameters in one direction, so the means are
#' more precise for the same number of samples; the pairs also show whether
#' the random numbers sway a result. An odd number of samples ends on an
#' unpaired one. The Gaussian copula and the Dirichlet division keep each
#' pair's mirroring for the normal scores (a sample's scores are the other's
#' with the sign changed).
#' @param model A `pex_model`.
#' @param n_sim Number of samples.
#' @param seed Random seed. If not `NULL`, [set.seed()] is called with it, so
#'   the same seed always gives the same samples.
#' @param sampling How the uniform numbers are drawn: `"random"` (independent
#'   draws, simple Monte Carlo), `"latin"` (a Latin hypercube), `"sobol"`
#'   (randomly shifted Sobol points) or `"antithetic"` (mirrored pairs).
#'
#' @return A numeric matrix with one row per sample and one column per
#'   parameter.
#' @export
#'
#' @examples
#' head(pex_sample_parameters(pex_example("hiv"), n_sim = 5, seed = 1))
#' # A Latin hypercube: one sample in each tenth of each distribution, such
#' # as that of n_AA, a gamma distribution of shape 1251
#' x <- pex_sample_parameters(pex_example("hiv"), n_sim = 10, seed = 1,
#'                            sampling = "latin")
#' sort(ceiling(10 * pgamma(x[, "n_AA"], 1251)))
pex_sample_parameters <- function(model, n_sim, seed = NULL,
                                  sampling = c("random", "latin", "sobol", "antithetic")) {
  model <- .pex_read_model(model, "pex_sample_parameters")
  n_sim <- .pex_check_n(n_sim, "n_sim", max = 1e6)
  sampling <- .pex_match_arg(sampling, "sampling", "pex_sample_parameters")
  log <- .pex_new_log()
  .pex_check_parameters(log, model)
  .pex_check_correlations(log, model)
  .pex_check_constraints(log, model)
  .pex_stop_on_errors(.pex_log_df(log))
  p <- model$parameters
  out <- matrix(rep(p$value, each = n_sim), n_sim, nrow(p),
                dimnames = list(NULL, p$name))
  unc <- which(!p$dist %in% c("fixed", "samples"))
  groups <- .pex_dirichlet_groups(model)
  alpha <- stats::setNames(unlist(lapply(groups, `[[`, "alpha")),
                           unlist(lapply(groups, `[[`, "parameter")))
  # The PSA's generator (item 232), the session's put back afterwards.
  rng <- model$settings$psa_rng %||% "Mersenne-Twister"
  if (!identical(rng, RNGkind()[1L])) {
    old_kind <- RNGkind()
    restore <- .pex_keep_random()
    on.exit({
      RNGkind(old_kind[1L], old_kind[2L], old_kind[3L])
      restore()
    }, add = TRUE)
    suppressWarnings(RNGkind(rng))
  }
  if (!is.null(seed)) set.seed(seed)
  u <- .pex_psa_uniforms(n_sim, length(unc), sampling)
  inside <- \(x) pmin(pmax(x, .Machine$double.xmin), 1 - .Machine$double.eps / 2)
  r <- .pex_correlation_matrix(model)
  if (!is.null(r)) {
    # Gaussian copula, or Student's t (item 227): the normal scores divided by
    # the square root of a chi-squared over its degrees of freedom, one per
    # sample, drawn after the uniforms so that the Gaussian's draws stay as
    # they were. pnorm() rounds to exactly 1 above about 8.3 standard
    # deviations; the uniforms stay inside (0, 1), as those of runif() do, so
    # that every quantile is finite.
    cols <- match(rownames(r), p$name[unc])
    z <- stats::qnorm(u[, cols, drop = FALSE]) %*% chol(r)
    if (identical(model$settings$psa_copula, "t")) {
      df <- model$settings$psa_copula_df %||% 4
      z <- z / sqrt(stats::rchisq(n_sim, df) / df)
      u[, cols] <- inside(stats::pt(z, df))
    } else {
      u[, cols] <- inside(stats::pnorm(z))
    }
  }
  # Archimedean copulas, a group of parameters each (item 227).
  for (g in .pex_archimedean_groups(model)) {
    cols <- match(g$parameters, p$name[unc])
    u[, cols] <- inside(.pex_archimedean_uniforms(u[, cols, drop = FALSE], g$kind, g$tau))
  }
  for (q in seq_along(unc)) {
    k <- unc[q]
    out[, k] <- if (p$dist[k] == "dirichlet") {
      stats::qgamma(u[, q], alpha[[p$name[k]]])
    } else {
      .pex_quantile(p[k, ], u[, q])
    }
  }
  for (g in groups) {
    total <- rowSums(out[, g$col, drop = FALSE])
    if (any(total == 0)) {
      stop("Dirichlet group ", .pex_q(g$group), ": its counts are too small to draw from ",
           "(every draw of a sample was 0). Use larger counts.", call. = FALSE)
    }
    out[, g$col] <- out[, g$col, drop = FALSE] / total
  }
  for (set in .pex_samples_sets(model)) {
    out[, colnames(set$values)] <- set$values[.pex_samples_rows(set$n, n_sim), , drop = FALSE]
  }
  if (nrow(model$constraints %||% data.frame()) > 0L) out <- .pex_apply_constraints(model, out)
  out
}

# Orders that every sample keeps (item 123): the samples that break one are
# drawn again, all their drawn parameters (those of sets of samples stay),
# with independent uniform numbers whatever the sampling, until none breaks
# one; the samples thus come from the parameters' joint distribution
# restricted to the orders. The attribute `redrawn` counts the draws made
# again. Draws that keep the orders less than once in 1,000 stop it.
.pex_apply_constraints <- function(model, out) {
  cs <- model$constraints
  free <- model
  free$constraints <- cs[0L, , drop = FALSE]
  drawn <- which(model$parameters$dist != "samples")
  broken <- function(x) {
    which(rowSums(x[, cs$lower, drop = FALSE] > x[, cs$upper, drop = FALSE]) > 0L)
  }
  bad <- broken(out)
  redrawn <- 0L
  while (length(bad) > 0L) {
    redrawn <- redrawn + length(bad)
    if (redrawn > 1000 * nrow(out)) {
      stop("The PSA's constraints hold in fewer than 1 draw in 1,000 (",
           paste(paste(cs$lower, "at most", cs$upper), collapse = "; "), "): check that the ",
           "parameters' distributions can keep them.", call. = FALSE)
    }
    new <- pex_sample_parameters(free, length(bad), seed = NULL, sampling = "random")
    out[bad, drawn] <- new[, drawn]
    bad <- bad[broken(out[bad, , drop = FALSE])]
  }
  attr(out, "redrawn") <- redrawn
  out
}

# The PSA's uniform numbers, a matrix with a row per sample and a column per
# uncertain parameter: independent draws, or a Latin hypercube (D196), whose
# columns each take a point in every one of n equal parts of (0, 1), the parts
# in a random order. A Latin hypercube draws the points, then each column's
# order, so that it always takes 2 n k random numbers (.pex_psa_draws()).
.pex_psa_uniforms <- function(n, k, sampling = "random") {
  if (sampling == "sobol") return(.pex_sobol(n, k))
  # Mirrored pairs (item 177): ceiling(n / 2) rows of uniforms, each followed
  # by one minus it.
  if (sampling == "antithetic") {
    half <- ceiling(n / 2)
    u <- matrix(stats::runif(half * k), half, k)
    both <- matrix(0, 2L * half, k)
    both[2L * seq_len(half) - 1L, ] <- u
    both[2L * seq_len(half), ] <- 1 - u
    return(both[seq_len(n), , drop = FALSE])
  }
  u <- matrix(stats::runif(n * k), n, k)
  if (sampling == "latin" && k > 0L) {
    parts <- matrix(vapply(seq_len(k), \(j) order(stats::runif(n)), integer(n)), n, k)
    # runif() never gives 0 or 1; the bound keeps a sum rounded up to 1 out.
    u <- pmin((parts - 1 + u) / n, 1 - .Machine$double.eps / 2)
  }
  u
}

# Sobol points (D299): n points in k dimensions in their natural order, the
# j-th coordinate of point i the exclusive-or of the direction numbers of
# the bits of i - 1, as 31-bit integers, each dimension shifted by a random
# 31-bit number (a random digital shift, k uniforms) so that the points are
# random but keep their balance; coordinates in (0, 1). Joe and Kuo's
# direction numbers give up to 500 dimensions.
.pex_sobol <- function(n, k) {
  if (k > length(.pex_sobol_table) + 1L) {
    stop("Sobol points are available for up to ", length(.pex_sobol_table) + 1L,
         " uncertain parameters; this model has ", k, ": use Latin hypercube sampling.",
         call. = FALSE)
  }
  shift <- floor(stats::runif(k) * 2^31)
  bits <- max(1L, ceiling(log2(n)))
  index <- seq_len(n) - 1L
  out <- matrix(0, n, k)
  for (d in seq_len(k)) {
    m <- rep(1L, bits)
    if (d > 1L) {
      row <- as.integer(strsplit(.pex_sobol_table[d - 1L], " ", fixed = TRUE)[[1L]])
      s <- row[1L]
      a <- row[2L]
      m <- c(row[-(1:2)], integer(max(0L, bits - s)))[seq_len(max(bits, s))]
      for (i in seq_len(bits)[seq_len(bits) > s]) {
        mi <- bitwXor(m[i - s], bitwShiftL(m[i - s], s))
        for (t in seq_len(s - 1L)) {
          if (bitwAnd(bitwShiftR(a, s - 1L - t), 1L) == 1L) {
            mi <- bitwXor(mi, bitwShiftL(m[i - t], t))
          }
        }
        m[i] <- mi
      }
    }
    x <- integer(n)
    for (b in seq_len(bits)) {
      on <- bitwAnd(index, bitwShiftL(1L, b - 1L)) != 0L
      x[on] <- bitwXor(x[on], bitwShiftL(m[b], 31L - b))
    }
    out[, d] <- (bitwXor(x, as.integer(shift[d])) + 0.5) / 2^31
  }
  out
}

# The direction numbers of Sobol points for dimensions 2 to 500 (Joe and Kuo,
# 2008; their file new-joe-kuo-6.21201): the degree s of each dimension's
# primitive polynomial, its coefficients a and the first numbers m_1 to m_s.
# Copyright (c) 2008, Frances Y. Kuo and Stephen Joe, under their BSD-style
# license (inst/COPYRIGHTS).
.pex_sobol_table <- c(
  "1 0 1", "2 1 1 3", "3 1 1 3 1", "3 2 1 1 1", "4 1 1 1 3 3", "4 4 1 3 5 13", "5 2 1 1 5 5 17",
  "5 4 1 1 5 5 5", "5 7 1 1 7 11 19", "5 11 1 1 5 1 1", "5 13 1 1 1 3 11", "5 14 1 3 5 5 31",
  "6 1 1 3 3 9 7 49", "6 13 1 1 1 15 21 21", "6 16 1 3 1 13 27 49", "6 19 1 1 1 15 7 5",
  "6 22 1 3 1 15 13 25", "6 25 1 1 5 5 19 61", "7 1 1 3 7 11 23 15 103", "7 4 1 3 7 13 13 15 69",
  "7 7 1 1 3 13 7 35 63", "7 8 1 3 5 9 1 25 53", "7 14 1 3 1 13 9 35 107",
  "7 19 1 3 1 5 27 61 31", "7 21 1 1 5 11 19 41 61", "7 28 1 3 5 3 3 13 69",
  "7 31 1 1 7 13 1 19 1", "7 32 1 3 7 5 13 19 59", "7 37 1 1 3 9 25 29 41",
  "7 41 1 3 5 13 23 1 55", "7 42 1 3 7 3 13 59 17", "7 50 1 3 1 3 5 53 69",
  "7 55 1 1 5 5 23 33 13", "7 56 1 1 7 7 1 61 123", "7 59 1 1 7 9 13 61 49",
  "7 62 1 3 3 5 3 55 33", "8 14 1 3 1 15 31 13 49 245", "8 21 1 3 5 15 31 59 63 97",
  "8 22 1 3 1 11 11 11 77 249", "8 38 1 3 1 11 27 43 71 9", "8 47 1 1 7 15 21 11 81 45",
  "8 49 1 3 7 3 25 31 65 79", "8 50 1 3 1 1 19 11 3 205", "8 52 1 1 5 9 19 21 29 157",
  "8 56 1 3 7 11 1 33 89 185", "8 67 1 3 3 3 15 9 79 71", "8 70 1 3 7 11 15 39 119 27",
  "8 84 1 1 3 1 11 31 97 225", "8 97 1 1 1 3 23 43 57 177", "8 103 1 3 7 7 17 17 37 71",
  "8 115 1 3 1 5 27 63 123 213", "8 122 1 1 3 5 11 43 53 133", "9 8 1 3 5 5 29 17 47 173 479",
  "9 13 1 3 3 11 3 1 109 9 69", "9 16 1 1 1 5 17 39 23 5 343", "9 22 1 3 1 5 25 15 31 103 499",
  "9 25 1 1 1 11 11 17 63 105 183", "9 44 1 1 5 11 9 29 97 231 363",
  "9 47 1 1 5 15 19 45 41 7 383", "9 52 1 3 7 7 31 19 83 137 221",
  "9 55 1 1 1 3 23 15 111 223 83", "9 59 1 1 5 13 31 15 55 25 161",
  "9 62 1 1 3 13 25 47 39 87 257", "9 67 1 1 1 11 21 53 125 249 293",
  "9 74 1 1 7 11 11 7 57 79 323", "9 81 1 1 5 5 17 13 81 3 131", "9 82 1 1 7 13 23 7 65 251 475",
  "9 87 1 3 5 1 9 43 3 149 11", "9 91 1 1 3 13 31 13 13 255 487", "9 94 1 3 3 1 5 63 89 91 127",
  "9 103 1 1 3 3 1 19 123 127 237", "9 104 1 1 5 7 23 31 37 243 289",
  "9 109 1 1 5 11 17 53 117 183 491", "9 122 1 1 1 5 1 13 13 209 345",
  "9 124 1 1 3 15 1 57 115 7 33", "9 137 1 3 1 11 7 43 81 207 175",
  "9 138 1 3 1 1 15 27 63 255 49", "9 143 1 3 5 3 27 61 105 171 305",
  "9 145 1 1 5 3 1 3 57 249 149", "9 152 1 1 3 5 5 57 15 13 159",
  "9 157 1 1 1 11 7 11 105 141 225", "9 167 1 3 3 5 27 59 121 101 271",
  "9 173 1 3 5 9 11 49 51 59 115", "9 176 1 1 7 1 23 45 125 71 419",
  "9 181 1 1 3 5 23 5 105 109 75", "9 182 1 1 7 15 7 11 67 121 453",
  "9 185 1 3 7 3 9 13 31 27 449", "9 191 1 3 1 15 19 39 39 89 15",
  "9 194 1 1 1 1 1 33 73 145 379", "9 199 1 3 1 15 15 43 29 13 483",
  "9 218 1 1 7 3 19 27 85 131 431", "9 220 1 3 3 3 5 35 23 195 349",
  "9 227 1 3 3 7 9 27 39 59 297", "9 229 1 1 3 9 11 17 13 241 157",
  "9 230 1 3 7 15 25 57 33 189 213", "9 234 1 1 7 1 9 55 73 83 217",
  "9 236 1 3 3 13 19 27 23 113 249", "9 241 1 3 5 3 23 43 3 253 479",
  "9 244 1 1 5 5 11 5 45 117 217", "9 253 1 3 3 7 29 37 33 123 147",
  "10 4 1 3 1 15 5 5 37 227 223 459", "10 13 1 1 7 5 5 39 63 255 135 487",
  "10 19 1 3 1 7 9 7 87 249 217 599", "10 22 1 1 3 13 9 47 7 225 363 247",
  "10 50 1 3 7 13 19 13 9 67 9 737", "10 55 1 3 5 5 19 59 7 41 319 677",
  "10 64 1 1 5 3 31 63 15 43 207 789", "10 69 1 1 7 9 13 39 3 47 497 169",
  "10 98 1 3 1 7 21 17 97 19 415 905", "10 107 1 3 7 1 3 31 71 111 165 127",
  "10 115 1 1 5 11 1 61 83 119 203 847", "10 121 1 3 3 13 9 61 19 97 47 35",
  "10 127 1 1 7 7 15 29 63 95 417 469", "10 134 1 3 1 9 25 9 71 57 213 385",
  "10 140 1 3 5 13 31 47 101 57 39 341", "10 145 1 1 3 3 31 57 125 173 365 551",
  "10 152 1 3 7 1 13 57 67 157 451 707", "10 158 1 1 1 7 21 13 105 89 429 965",
  "10 161 1 1 5 9 17 51 45 119 157 141", "10 171 1 3 7 7 13 45 91 9 129 741",
  "10 181 1 3 7 1 23 57 67 141 151 571", "10 194 1 1 3 11 17 47 93 107 375 157",
  "10 199 1 3 3 5 11 21 43 51 169 915", "10 203 1 1 5 3 15 55 101 67 455 625",
  "10 208 1 3 5 9 1 23 29 47 345 595", "10 227 1 3 7 7 5 49 29 155 323 589",
  "10 242 1 3 3 7 5 41 127 61 261 717", "10 251 1 3 7 7 17 23 117 67 129 1009",
  "10 253 1 1 3 13 11 39 21 207 123 305", "10 265 1 1 3 9 29 3 95 47 231 73",
  "10 266 1 3 1 9 1 29 117 21 441 259", "10 274 1 3 1 13 21 39 125 211 439 723",
  "10 283 1 1 7 3 17 63 115 89 49 773", "10 289 1 3 7 13 11 33 101 107 63 73",
  "10 295 1 1 5 5 13 57 63 135 437 177", "10 301 1 1 3 7 27 63 93 47 417 483",
  "10 316 1 1 3 1 23 29 1 191 49 23", "10 319 1 1 3 15 25 55 9 101 219 607",
  "10 324 1 3 1 7 7 19 51 251 393 307", "10 346 1 3 3 3 25 55 17 75 337 3",
  "10 352 1 1 1 13 25 17 65 45 479 413", "10 361 1 1 7 7 27 49 99 161 213 727",
  "10 367 1 3 5 1 23 5 43 41 251 857", "10 382 1 3 3 7 11 61 39 87 383 835",
  "10 395 1 1 3 15 13 7 29 7 505 923", "10 398 1 3 7 1 5 31 47 157 445 501",
  "10 400 1 1 3 7 1 43 9 147 115 605", "10 412 1 3 3 13 5 1 119 211 455 1001",
  "10 419 1 1 3 5 13 19 3 243 75 843", "10 422 1 3 7 7 1 19 91 249 357 589",
  "10 426 1 1 1 9 1 25 109 197 279 411", "10 428 1 3 1 15 23 57 59 135 191 75",
  "10 433 1 1 5 15 29 21 39 253 383 349", "10 446 1 3 3 5 19 45 61 151 199 981",
  "10 454 1 3 5 13 9 61 107 141 141 1", "10 457 1 3 1 11 27 25 85 105 309 979",
  "10 472 1 3 3 11 19 7 115 223 349 43", "10 493 1 1 7 9 21 39 123 21 275 927",
  "10 505 1 1 7 13 15 41 47 243 303 437", "10 508 1 1 1 7 7 3 15 99 409 719",
  "11 2 1 3 3 15 27 49 113 123 113 67 469", "11 11 1 3 7 11 3 23 87 169 119 483 199",
  "11 21 1 1 5 15 7 17 109 229 179 213 741", "11 22 1 1 5 13 11 17 25 135 403 557 1433",
  "11 35 1 3 1 1 1 61 67 215 189 945 1243", "11 49 1 1 7 13 17 33 9 221 429 217 1679",
  "11 50 1 1 3 11 27 3 15 93 93 865 1049", "11 56 1 3 7 7 25 41 121 35 373 379 1547",
  "11 61 1 3 3 9 11 35 45 205 241 9 59", "11 70 1 3 1 7 3 51 7 177 53 975 89",
  "11 74 1 1 3 5 27 1 113 231 299 759 861", "11 79 1 3 3 15 25 29 5 255 139 891 2031",
  "11 84 1 3 1 1 13 9 109 193 419 95 17", "11 88 1 1 7 9 3 7 29 41 135 839 867",
  "11 103 1 1 7 9 25 49 123 217 113 909 215", "11 104 1 1 7 3 23 15 43 133 217 327 901",
  "11 112 1 1 3 3 13 53 63 123 477 711 1387", "11 115 1 1 3 15 7 29 75 119 181 957 247",
  "11 117 1 1 1 11 27 25 109 151 267 99 1461", "11 122 1 3 7 15 5 5 53 145 11 725 1501",
  "11 134 1 3 7 1 9 43 71 229 157 607 1835", "11 137 1 3 3 13 25 1 5 27 471 349 127",
  "11 146 1 1 1 1 23 37 9 221 269 897 1685", "11 148 1 1 3 3 31 29 51 19 311 553 1969",
  "11 157 1 3 7 5 5 55 17 39 475 671 1529", "11 158 1 1 7 1 1 35 47 27 437 395 1635",
  "11 162 1 1 7 3 13 23 43 135 327 139 389", "11 164 1 3 7 3 9 25 91 25 429 219 513",
  "11 168 1 1 3 5 13 29 119 201 277 157 2043", "11 173 1 3 5 3 29 57 13 17 167 739 1031",
  "11 185 1 3 3 5 29 21 95 27 255 679 1531", "11 186 1 3 7 15 9 5 21 71 61 961 1201",
  "11 191 1 3 5 13 15 57 33 93 459 867 223", "11 193 1 1 1 15 17 43 127 191 67 177 1073",
  "11 199 1 1 1 15 23 7 21 199 75 293 1611", "11 213 1 3 7 13 15 39 21 149 65 741 319",
  "11 214 1 3 7 11 23 13 101 89 277 519 711", "11 220 1 3 7 15 19 27 85 203 441 97 1895",
  "11 227 1 3 1 3 29 25 21 155 11 191 197", "11 236 1 1 7 5 27 11 81 101 457 675 1687",
  "11 242 1 3 1 5 25 5 65 193 41 567 781", "11 251 1 3 1 5 11 15 113 77 411 695 1111",
  "11 256 1 1 3 9 11 53 119 171 55 297 509", "11 259 1 1 1 1 11 39 113 139 165 347 595",
  "11 265 1 3 7 11 9 17 101 13 81 325 1733", "11 266 1 3 1 1 21 43 115 9 113 907 645",
  "11 276 1 1 7 3 9 25 117 197 159 471 475", "11 292 1 3 1 9 11 21 57 207 485 613 1661",
  "11 304 1 1 7 7 27 55 49 223 89 85 1523", "11 310 1 1 5 3 19 41 45 51 447 299 1355",
  "11 316 1 3 1 13 1 33 117 143 313 187 1073", "11 319 1 1 7 7 5 11 65 97 377 377 1501",
  "11 322 1 3 1 1 21 35 95 65 99 23 1239", "11 328 1 1 5 9 3 37 95 167 115 425 867",
  "11 334 1 3 3 13 1 37 27 189 81 679 773", "11 339 1 1 3 11 1 61 99 233 429 969 49",
  "11 341 1 1 1 7 25 63 99 165 245 793 1143", "11 345 1 1 5 11 11 43 55 65 71 283 273",
  "11 346 1 1 5 5 9 3 101 251 355 379 1611", "11 362 1 1 1 15 21 63 85 99 49 749 1335",
  "11 367 1 1 5 13 27 9 121 43 255 715 289", "11 372 1 3 1 5 27 19 17 223 77 571 1415",
  "11 375 1 1 5 3 13 59 125 251 195 551 1737", "11 376 1 3 3 15 13 27 49 105 389 971 755",
  "11 381 1 3 5 15 23 43 35 107 447 763 253", "11 385 1 3 5 11 21 3 17 39 497 407 611",
  "11 388 1 1 7 13 15 31 113 17 23 507 1995", "11 392 1 1 7 15 3 15 31 153 423 79 503",
  "11 409 1 1 7 9 19 25 23 171 505 923 1989", "11 415 1 1 5 9 21 27 121 223 133 87 697",
  "11 416 1 1 5 5 9 19 107 99 319 765 1461", "11 421 1 1 3 3 19 25 3 101 171 729 187",
  "11 428 1 1 3 1 13 23 85 93 291 209 37", "11 431 1 1 1 15 25 25 77 253 333 947 1073",
  "11 434 1 1 3 9 17 29 55 47 255 305 2037", "11 439 1 3 3 9 29 63 9 103 489 939 1523",
  "11 446 1 3 7 15 7 31 89 175 369 339 595", "11 451 1 3 7 13 25 5 71 207 251 367 665",
  "11 453 1 3 3 3 21 25 75 35 31 321 1603", "11 457 1 1 1 9 11 1 65 5 11 329 535",
  "11 458 1 1 5 3 19 13 17 43 379 485 383", "11 471 1 3 5 13 13 9 85 147 489 787 1133",
  "11 475 1 3 1 1 5 51 37 129 195 297 1783", "11 478 1 1 3 15 19 57 59 181 455 697 2033",
  "11 484 1 3 7 1 27 9 65 145 325 189 201", "11 493 1 3 1 15 31 23 19 5 485 581 539",
  "11 494 1 1 7 13 11 15 65 83 185 847 831", "11 499 1 3 5 7 7 55 73 15 303 511 1905",
  "11 502 1 3 5 9 7 21 45 15 397 385 597", "11 517 1 3 7 3 23 13 73 221 511 883 1265",
  "11 518 1 1 3 11 1 51 73 185 33 975 1441", "11 524 1 3 3 9 19 59 21 39 339 37 143",
  "11 527 1 1 7 1 31 33 19 167 117 635 639", "11 555 1 1 1 3 5 13 59 83 355 349 1967",
  "11 560 1 1 1 5 19 3 53 133 97 863 983", "11 565 1 3 1 13 9 41 91 105 173 97 625",
  "11 569 1 1 5 3 7 49 115 133 71 231 1063", "11 578 1 1 7 5 17 43 47 45 497 547 757",
  "11 580 1 3 5 15 21 61 123 191 249 31 631", "11 587 1 3 7 9 17 7 11 185 127 169 1951",
  "11 589 1 1 5 13 11 11 9 49 29 125 791", "11 590 1 1 1 15 31 41 13 167 273 429 57",
  "11 601 1 3 5 3 27 7 35 209 65 265 1393", "11 607 1 3 1 13 31 19 53 143 135 9 1021",
  "11 611 1 1 7 13 31 5 115 153 143 957 623", "11 614 1 1 5 11 25 19 29 31 297 943 443",
  "11 617 1 3 3 5 21 11 127 81 479 25 699", "11 618 1 1 3 11 25 31 97 19 195 781 705",
  "11 625 1 1 5 5 31 11 75 207 197 885 2037", "11 628 1 1 1 11 9 23 29 231 307 17 1497",
  "11 635 1 1 5 11 11 43 111 233 307 523 1259", "11 641 1 1 7 5 1 21 107 229 343 933 217",
  "11 647 1 1 1 11 3 21 125 131 405 599 1469", "11 654 1 3 5 5 9 39 33 81 389 151 811",
  "11 659 1 1 7 7 7 1 59 223 265 529 2021", "11 662 1 3 1 3 9 23 85 181 47 265 49",
  "11 672 1 3 5 11 19 23 9 7 157 299 1983", "11 675 1 3 1 5 15 5 21 105 29 339 1041",
  "11 682 1 1 1 1 5 33 65 85 111 705 479", "11 684 1 1 1 7 9 35 77 87 151 321 101",
  "11 689 1 1 5 7 17 1 51 197 175 811 1229", "11 695 1 3 3 15 23 37 85 185 239 543 731",
  "11 696 1 3 1 7 7 55 111 109 289 439 243", "11 713 1 1 7 11 17 53 35 217 259 853 1667",
  "11 719 1 3 1 9 1 63 87 17 73 565 1091", "11 724 1 1 3 3 11 41 1 57 295 263 1029",
  "11 733 1 1 5 1 27 45 109 161 411 421 1395", "11 734 1 3 5 11 25 35 47 191 339 417 1727",
  "11 740 1 1 5 15 21 1 93 251 351 217 1767", "11 747 1 3 3 11 3 7 75 155 313 211 491",
  "11 749 1 3 3 5 11 9 101 161 453 913 1067", "11 752 1 1 3 1 15 45 127 141 163 727 1597",
  "11 755 1 3 3 7 1 33 63 73 73 341 1691", "11 762 1 3 5 13 15 39 53 235 77 99 949",
  "11 770 1 1 5 13 31 17 97 13 215 301 1927", "11 782 1 1 7 1 1 37 91 93 441 251 1131",
  "11 784 1 3 7 9 25 5 105 69 81 943 1459", "11 787 1 3 7 11 31 43 13 209 27 1017 501",
  "11 789 1 1 7 15 1 33 31 233 161 507 387", "11 793 1 3 3 5 5 53 33 177 503 627 1927",
  "11 796 1 1 7 11 7 61 119 31 457 229 1875", "11 803 1 1 5 15 19 5 53 201 157 885 1057",
  "11 805 1 3 7 9 1 35 51 113 249 425 1009", "11 810 1 3 5 7 21 53 37 155 119 345 631",
  "11 815 1 3 5 7 15 31 109 69 503 595 1879", "11 824 1 3 3 1 25 35 65 131 403 705 503",
  "11 829 1 3 7 7 19 33 11 153 45 633 499", "11 830 1 3 3 5 11 3 29 93 487 33 703",
  "11 832 1 1 3 15 21 53 107 179 387 927 1757", "11 841 1 1 3 7 21 45 51 147 175 317 361",
  "11 847 1 1 1 7 7 13 15 243 269 795 1965", "11 849 1 1 3 5 19 33 57 115 443 537 627",
  "11 861 1 3 3 9 3 39 25 61 185 717 1049", "11 871 1 3 7 3 7 37 107 153 7 269 1581",
  "11 878 1 1 7 3 7 41 91 41 145 489 1245", "11 889 1 1 5 9 7 7 105 81 403 407 283",
  "11 892 1 1 7 9 27 55 29 77 193 963 949", "11 901 1 1 5 3 25 51 107 63 403 917 815",
  "11 908 1 1 7 3 7 61 19 51 457 599 535", "11 920 1 3 7 1 23 51 105 153 239 215 1847",
  "11 923 1 1 3 5 27 23 79 49 495 45 1935", "11 942 1 1 1 11 11 47 55 133 495 999 1461",
  "11 949 1 1 3 15 27 51 93 17 355 763 1675", "11 950 1 3 1 3 1 3 79 119 499 17 995",
  "11 954 1 1 1 1 15 43 45 17 167 973 799", "11 961 1 1 1 3 27 49 89 29 483 913 2023",
  "11 968 1 1 3 3 5 11 75 7 41 851 611", "11 971 1 3 1 3 7 57 39 123 257 283 507",
  "11 973 1 3 3 11 27 23 113 229 187 299 133", "11 979 1 1 3 13 9 63 101 77 451 169 337",
  "11 982 1 3 7 3 3 59 45 195 229 415 409", "11 986 1 3 5 3 11 19 71 93 43 857 369",
  "11 998 1 3 7 9 19 33 115 19 241 703 247", "11 1001 1 3 5 11 5 35 21 155 463 1005 1073",
  "11 1010 1 3 7 3 25 15 109 83 93 69 1189", "11 1012 1 3 5 7 5 21 93 133 135 167 903",
  "12 41 1 1 7 7 3 59 121 161 285 815 1769 3705", "12 52 1 3 1 1 3 47 103 171 381 609 185 373",
  "12 61 1 3 3 15 23 33 107 131 441 445 689 2059",
  "12 62 1 3 3 11 7 53 101 167 435 803 1255 3781", "12 76 1 1 5 11 15 59 41 19 135 835 1263 505",
  "12 104 1 1 7 11 21 49 23 219 127 961 1065 385",
  "12 117 1 3 5 15 7 47 117 217 45 731 1639 733", "12 131 1 1 7 11 27 57 91 87 81 35 1269 1007",
  "12 143 1 1 3 11 15 37 53 219 193 937 1899 3733",
  "12 145 1 3 5 3 13 11 27 19 199 393 965 2195", "12 157 1 3 1 3 5 1 37 173 413 1023 553 409",
  "12 167 1 3 1 7 15 29 123 95 255 373 1799 3841",
  "12 171 1 3 5 13 21 57 51 17 511 195 1157 1831", "12 176 1 1 1 15 29 19 7 73 295 519 587 3523",
  "12 181 1 1 5 13 13 35 115 191 123 535 717 1661",
  "12 194 1 3 3 5 23 21 47 251 379 921 1119 297",
  "12 217 1 3 3 9 29 53 121 201 135 193 523 2943", "12 236 1 1 1 7 29 45 125 9 99 867 425 601",
  "12 239 1 3 1 9 13 15 67 181 109 293 1305 3079", "12 262 1 3 3 9 5 35 15 209 305 87 767 2795",
  "12 283 1 3 3 11 27 57 113 123 179 643 149 523",
  "12 286 1 1 3 15 11 17 67 223 63 657 335 3309", "12 307 1 1 1 9 25 29 109 159 39 513 571 1761",
  "12 313 1 1 3 1 5 63 75 19 455 601 123 691", "12 319 1 1 1 3 21 5 45 169 377 513 1951 2565",
  "12 348 1 1 3 11 3 33 119 69 253 907 805 1449", "12 352 1 1 5 13 31 15 17 7 499 61 687 1867",
  "12 357 1 3 7 11 17 33 73 77 299 243 641 2345", "12 391 1 1 7 11 9 35 31 235 359 647 379 1161",
  "12 398 1 3 3 15 31 25 5 67 33 45 437 4067", "12 400 1 1 3 11 7 17 37 87 333 253 1517 2921",
  "12 412 1 1 7 15 7 15 107 189 153 769 1521 3427", "12 415 1 3 5 13 5 61 113 37 293 393 113 43",
  "12 422 1 1 1 15 29 43 107 31 167 147 301 1021", "12 440 1 1 1 13 3 1 35 93 195 181 2027 1491",
  "12 460 1 3 3 3 13 33 77 199 153 221 1699 3671",
  "12 465 1 3 5 13 7 49 123 155 495 681 819 809",
  "12 468 1 3 5 15 27 61 117 189 183 887 617 4053",
  "12 515 1 1 1 7 31 59 125 235 389 369 447 1039", "12 536 1 3 5 1 5 39 115 89 249 377 431 3747",
  "12 539 1 1 1 5 7 47 59 157 77 445 699 3439", "12 551 1 1 3 5 11 21 19 75 11 599 1575 735",
  "12 558 1 3 5 3 19 13 41 69 199 143 1761 3215", "12 563 1 3 5 7 19 43 25 41 41 11 1647 2783",
  "12 570 1 3 1 9 19 45 111 97 405 399 457 3219", "12 595 1 1 3 1 23 15 65 121 59 985 829 2259",
  "12 598 1 1 3 7 17 13 107 229 75 551 1299 2363",
  "12 617 1 1 5 5 21 57 23 199 509 139 2007 3875",
  "12 647 1 3 1 11 19 53 15 229 215 741 695 823", "12 654 1 3 7 1 29 3 17 163 417 559 549 319",
  "12 678 1 3 1 13 17 9 47 133 365 7 1937 1071", "12 713 1 3 5 7 19 37 55 163 301 249 689 2327",
  "12 738 1 3 5 13 11 23 61 205 257 377 615 1457", "12 747 1 3 5 1 23 37 13 75 331 495 579 3367",
  "12 750 1 1 1 9 1 23 49 129 475 543 883 2531", "12 757 1 3 1 5 23 59 51 35 343 695 219 369",
  "12 772 1 3 3 1 27 17 63 97 71 507 1929 613", "12 803 1 1 5 1 21 31 11 109 247 409 1817 2173",
  "12 810 1 1 3 15 23 9 7 209 301 23 147 1691", "12 812 1 1 7 5 5 19 37 229 249 277 1115 2309",
  "12 850 1 1 1 5 5 63 5 249 285 431 343 2467", "12 862 1 1 1 11 7 45 35 75 505 537 29 2919",
  "12 906 1 3 5 15 11 39 15 63 263 9 199 445", "12 908 1 3 3 3 27 63 53 171 227 63 1049 827",
  "12 929 1 1 3 13 7 11 115 183 179 937 1785 381",
  "12 930 1 3 1 11 13 15 107 81 53 295 1785 3757", "12 954 1 3 3 13 11 5 109 243 3 505 323 1373",
  "12 964 1 3 3 11 21 51 17 177 381 937 1263 3889",
  "12 982 1 3 5 9 27 25 85 193 143 573 1189 2995", "12 985 1 3 5 11 13 9 81 21 159 953 91 1751",
  "12 991 1 1 3 3 27 61 11 253 391 333 1105 635", "12 992 1 3 3 15 9 57 95 81 419 735 251 1141",
  "12 1067 1 1 5 9 31 39 59 13 319 807 1241 2433",
  "12 1070 1 3 3 5 27 13 107 141 423 937 2027 3233",
  "12 1096 1 3 3 9 9 25 125 23 443 835 1245 847",
  "12 1099 1 1 7 15 17 17 83 107 411 285 847 1571",
  "12 1116 1 1 3 13 29 61 37 81 349 727 1453 1957",
  "12 1143 1 3 7 11 31 13 59 77 273 591 1265 1533",
  "12 1165 1 1 7 7 13 17 25 25 187 329 347 1473", "12 1178 1 3 7 7 5 51 37 99 221 153 503 2583",
  "12 1184 1 3 1 13 19 27 11 69 181 479 1183 3229",
  "12 1202 1 3 3 13 23 21 103 147 323 909 947 315", "12 1213 1 3 1 3 23 1 31 59 93 513 45 2271",
  "12 1221 1 3 5 1 7 43 109 59 231 41 1515 2385", "12 1240 1 3 1 5 31 57 49 223 283 1013 11 701",
  "12 1246 1 1 5 1 19 53 55 31 31 299 495 693", "12 1252 1 3 3 9 5 33 77 253 427 791 731 1019",
  "12 1255 1 3 7 11 1 9 119 203 53 877 1707 3499",
  "12 1267 1 1 3 7 13 39 55 159 423 113 1653 3455", "12 1293 1 1 3 5 21 47 51 59 55 411 931 251",
  "12 1301 1 3 7 3 31 25 81 115 405 239 741 455",
  "12 1305 1 1 5 1 31 3 101 83 479 491 1779 2225",
  "12 1332 1 3 3 3 9 37 107 161 203 503 767 3435",
  "12 1349 1 3 7 9 1 27 61 119 233 39 1375 4089", "12 1384 1 1 5 9 1 31 45 51 369 587 383 2813",
  "12 1392 1 3 7 5 31 7 49 119 487 591 1627 53", "12 1402 1 1 7 1 9 47 1 223 369 711 1603 1917",
  "12 1413 1 3 5 3 21 37 111 17 483 739 1193 2775",
  "12 1417 1 3 3 7 17 11 51 117 455 191 1493 3821",
  "12 1423 1 1 5 9 23 39 99 181 343 485 99 1931",
  "12 1451 1 3 1 7 29 49 31 71 489 527 1763 2909",
  "12 1480 1 1 5 11 5 5 73 189 321 57 1191 3685",
  "12 1491 1 1 5 15 13 45 125 207 371 415 315 983",
  "12 1503 1 3 3 5 25 59 33 31 239 919 1859 2709",
  "12 1504 1 3 5 13 27 61 23 115 61 413 1275 3559",
  "12 1513 1 3 7 15 5 59 101 81 47 967 809 3189",
  "12 1538 1 1 5 11 31 15 39 25 173 505 809 2677",
  "12 1544 1 1 5 9 19 13 95 89 511 127 1395 2935", "12 1547 1 1 5 5 31 45 9 57 91 303 1295 3215",
  "12 1555 1 3 3 3 19 15 113 187 217 489 1285 1803",
  "12 1574 1 1 3 1 13 29 57 139 255 197 537 2183", "12 1603 1 3 1 15 11 7 53 255 467 9 757 3167",
  "12 1615 1 3 3 15 21 13 9 189 359 323 49 333",
  "12 1618 1 3 7 11 7 37 21 119 401 157 1659 1069",
  "12 1629 1 1 5 7 17 33 115 229 149 151 2027 279",
  "12 1634 1 1 5 15 5 49 77 155 383 385 1985 945",
  "12 1636 1 3 7 3 7 55 85 41 357 527 1715 1619",
  "12 1639 1 1 3 1 21 45 115 21 199 967 1581 3807",
  "12 1657 1 1 3 7 21 39 117 191 169 73 413 3417",
  "12 1667 1 1 1 13 1 31 57 195 231 321 367 1027",
  "12 1681 1 3 7 3 11 29 47 161 71 419 1721 437", "12 1697 1 1 7 3 11 9 43 65 157 1 1851 823",
  "12 1704 1 1 1 5 21 15 31 101 293 299 127 1321", "12 1709 1 1 7 1 27 1 11 229 241 705 43 1475",
  "12 1722 1 3 7 1 5 15 73 183 193 55 1345 49", "12 1730 1 3 3 3 19 3 55 21 169 663 1675 137",
  "12 1732 1 1 1 13 7 21 69 67 373 965 1273 2279",
  "12 1802 1 1 7 7 21 23 17 43 341 845 465 3355", "12 1804 1 3 5 5 25 5 81 101 233 139 359 2057",
  "12 1815 1 1 3 11 15 39 55 3 471 765 1143 3941",
  "12 1826 1 1 7 15 9 57 81 79 215 433 333 3855", "12 1832 1 1 5 5 19 45 83 31 209 363 701 1303",
  "12 1843 1 3 7 5 1 13 55 163 435 807 287 2031", "12 1849 1 3 3 7 3 3 17 197 39 169 489 1769",
  "12 1863 1 1 3 5 29 43 87 161 289 339 1233 2353",
  "12 1905 1 3 3 9 21 9 77 1 453 167 1643 2227", "12 1928 1 1 7 1 15 7 67 33 193 241 1031 2339",
  "12 1933 1 3 1 11 1 63 45 65 265 661 849 1979", "12 1939 1 3 1 13 19 49 3 11 159 213 659 2839",
  "12 1976 1 3 5 11 9 29 27 227 253 449 1403 3427",
  "12 1996 1 1 3 1 7 3 77 143 277 779 1499 475", "12 2013 1 1 1 5 11 23 87 131 393 849 193 3189",
  "12 2014 1 3 5 11 3 3 89 9 449 243 1501 1739", "12 2020 1 3 1 9 29 29 113 15 65 611 135 3687",
  "13 13 1 1 1 9 21 19 39 151 395 501 1339 959 2725",
  "13 19 1 3 7 1 7 35 45 33 119 225 1631 1695 1459",
  "13 26 1 1 1 3 25 55 37 79 167 907 1075 271 4059",
  "13 41 1 3 5 13 5 13 53 165 437 67 1705 3177 8095",
  "13 50 1 3 3 13 27 57 95 55 443 245 1945 1725 1929",
  "13 55 1 3 1 9 5 33 109 35 99 827 341 2401 2411",
  "13 69 1 1 5 9 7 33 43 39 87 799 635 3481 7159",
  "13 70 1 3 1 1 31 15 45 27 337 113 987 2065 2529",
  "13 79 1 1 5 9 5 15 105 123 479 289 1609 2177 4629",
  "13 82 1 3 5 11 31 47 97 87 385 195 1041 651 3271",
  "13 87 1 1 3 7 17 3 101 55 87 629 1687 1387 2745",
  "13 93 1 3 5 5 7 21 9 237 313 549 1107 117 6183",
  "13 94 1 1 3 9 9 5 55 201 487 851 1103 2993 4055",
  "13 97 1 1 5 9 31 19 59 7 363 381 1167 2057 5715",
  "13 100 1 3 3 15 23 63 19 227 387 827 487 1049 7471",
  "13 112 1 3 1 5 23 25 61 245 363 863 963 3583 6475",
  "13 121 1 1 5 1 5 27 81 85 275 49 235 3291 1195",
  "13 134 1 1 5 7 23 53 85 107 511 779 1265 1093 7859",
  "13 138 1 3 3 1 9 21 75 219 59 485 1739 3845 1109"
)

# The random numbers that a PSA took (D196): its uniform numbers, twice as
# many for a Latin hypercube, and the draws of its sets of samples. A PSA's
# `params` hold every parameter, fixed ones too, so that this counts at least
# as many as it drew, and the draws that start past them are independent of
# its samples.
.pex_psa_draws <- function(psa, model) {
  n <- nrow(psa$params)
  switch(psa$sampling %||% "random", latin = 2 * n, antithetic = ceiling(n / 2), n) *
    ncol(psa$params) +
    .pex_samples_draws(model, n)
}

# The number of samples of each set of a model (D127) from which parameters
# are drawn, named by set, in the order of the sets' first rows in the table
# (whichever parameters are drawn). Only for samples that pass
# .pex_check_samples().
.pex_samples_sizes <- function(model) {
  sm <- model$samples
  p <- model$parameters
  drawn <- .pex_rows(sm, sm$parameter %in% p$name[p$dist == "samples"])
  if (nrow(drawn) == 0L) return(stats::setNames(numeric(), character()))
  n <- tapply(drawn$sample, drawn$set, max)
  sets <- intersect(unique(sm$set), names(n))
  stats::setNames(as.vector(n[sets]), sets)
}

# The sets of .pex_samples_sizes(), each a list of its `name`, its number of
# samples `n` and its `values`, a matrix with a row per sample and a column
# per parameter drawn from it.
.pex_samples_sets <- function(model) {
  sizes <- .pex_samples_sizes(model)
  sm <- model$samples
  p <- model$parameters
  sm <- .pex_rows(sm, sm$parameter %in% p$name[p$dist == "samples"])
  lapply(names(sizes), function(set) {
    rows <- sm$set == set
    pars <- unique(sm$parameter[rows])
    values <- matrix(NA_real_, sizes[[set]], length(pars), dimnames = list(NULL, pars))
    values[cbind(sm$sample[rows], match(sm$parameter[rows], pars))] <- sm$value[rows]
    list(name = set, n = sizes[[set]], values = values)
  })
}

# The rows of a set of n samples that the N samples of a PSA take, as hesim's
# custom() takes them: in order when there are as many, the first N of a
# random order when there are more, and drawn with replacement when there are
# fewer. runif() gives numbers strictly between 0 and 1, so the rows drawn
# with replacement are 1 to n.
.pex_samples_rows <- function(n, N) {
  if (n == N) return(seq_len(n))
  if (n > N) return(order(stats::runif(n))[seq_len(N)])
  ceiling(n * stats::runif(N))
}

# The uniform numbers that .pex_samples_rows() draws for the sets of a model
# in a PSA of N samples.
.pex_samples_draws <- function(model, N) {
  n <- .pex_samples_sizes(model)
  sum(n[n > N]) + N * sum(n < N)
}

#' Run a probabilistic sensitivity analysis
#'
#' Samples all uncertain parameters with [pex_sample_parameters()] and runs
#' the model once per sample. All samples are evaluated together as vectors,
#' in chunks of `chunk_size` samples to bound memory.
#'
#' @param model A `pex_model`.
#' @param n_sim Number of samples.
#' @param seed Random seed (see [pex_sample_parameters()]).
#' @param chunk_size Maximum number of samples evaluated at once.
#' @param progress Optional function called as `progress(done, total)` after
#'   each chunk.
#' @param cores Number of the computer's cores to run a patient-level
#'   simulation's samples on, from 1 to the cores available. With more than
#'   one, [run_sim_parallel()] runs the samples in that many R sessions,
#'   which take a few seconds to start; the results are the same, as the
#'   simulation engine seeds each sample by its number. Each of those sessions loads
#'   the installed PExEasy, so more than one core needs PExEasy loaded with
#'   `library(PExEasy)` (not `devtools::load_all()`). A cohort model's
#'   samples are evaluated together as vectors, so it does not use them. Not
#'   available in the web version. `"plan"` runs a simulation's samples on the
#'   future plan the session has set, such as a cluster of computers
#'   (`future::plan(future::cluster, workers = ...)`), left as it is (item
#'   241).
#' @param scenario `NULL` for the PSA of the base case, or the name of one of
#'   the model's scenarios (see the `scenarios` argument of [pex_model()]) for
#'   the PSA of that scenario: exactly the PSA of
#'   `pex_apply_scenario(model, scenario)`. A parameter whose value the
#'   scenario changes keeps its distribution and standard error, centered on
#'   the new value (its mean; its median for lognormal and its mode for
#'   triangular and PERT distributions); a uniform distribution is drawn from
#'   its minimum to its maximum, and a parameter of a set of samples from its
#'   samples, whatever the value. With the same seed, the other
#'   parameters take the same values in every sample as in the base case's
#'   PSA, so the two analyses differ by the scenario, not by the samples.
#' @param sampling `"random"` (simple Monte Carlo), `"latin"` (a Latin
#'   hypercube, which covers each distribution evenly), `"sobol"` (randomly
#'   shifted Sobol points, even in every pair of parameters too) or
#'   `"antithetic"` (mirrored pairs of samples); see
#'   [pex_sample_parameters()].
#' @param target_se With a number, the PSA takes as many samples as needed
#'   for the Monte Carlo standard error of the mean incremental net monetary
#'   benefit of each strategy against the comparator, at the model's
#'   threshold, to be at most this amount (item 100): it runs `n_sim`
#'   samples, estimates from their spread how many it needs and runs again
#'   with that many, at most five times and at most `max_sim` samples. The
#'   result is exactly the PSA of its final number of samples with `seed`,
#'   and its attribute `"precision"` gives the target, the standard error
#'   reached, the number of samples and whether the target was met. `NULL`
#'   (the default) runs `n_sim` samples.
#' @param max_sim The most samples `target_se` may take.
#' @param parameters Optional names of the parameters to sample (item 124):
#'   every other parameter with a distribution stays at its value, as if it
#'   were fixed, and its correlations are left out. A Dirichlet group or a set
#'   of samples is sampled whole or not at all. `NULL` (the default) samples
#'   every parameter with a distribution.
#'
#' @param x A `pex_psa` object from `pex_run_psa()` or [pex_psa()].
#' @param row.names,optional Not used; for compatibility with the generic.
#'
#' @return An object of class `pex_psa`: a list with the `model` (the model
#'   given, with its scenarios), the `scenario` (its name, or `NULL`),
#'   `checks` (the warnings of the scenario's model that the base case does
#'   not have, with the parameter warnings about distributions but not those
#'   about DSA ranges or the calibration; the rounding of its time horizon to
#'   whole cycles; and its changes of uniform parameters and of parameters
#'   drawn from samples, which the PSA does not use), then, for the base case
#'   too, the sets of samples smaller than the PSA, whose samples are drawn
#'   with replacement (section `"Samples"`): a data frame with `section`,
#'   `item` and `message`; `n_sim`, `seed`, `sampling`, the sampled
#'   parameters `params` (samples x parameters), matrices (samples x
#'   strategies) `cost`, `qaly`,
#'   `ly` and their undiscounted versions, and `costs_by_year`: for a cohort
#'   model whose budget impact can be computed, each sample's undiscounted
#'   cost per person of each strategy, by cost category, in each year after
#'   starting it up to the last year of the budget table (an array of samples
#'   x years x strategies x cost categories, for [pex_budget_impact()]), and
#'   `NULL` otherwise. Use [summary()], [pex_ceac()], [pex_evpi()],
#'   [pex_plot_ce_plane()] and [pex_budget_impact()]. `summary()` compares
#'   each strategy with the comparator in `pairwise`, with the shares of the
#'   samples in each quadrant of the cost-effectiveness plane: `share_ne`
#'   (more costly, more effective), `share_se` (dominant: more effective, not
#'   more costly), `share_sw` (less costly, less effective), `share_nw`
#'   (dominated) and `share_same_effect`. [pex_psa()] makes a
#'   `pex_psa` from the samples of a PSA made elsewhere. `as.data.frame()`
#'   gives a data frame with one row per sample: `sample` (its number;
#'   `Sample number` when a parameter is called `sample`), the value of each
#'   parameter in the sample (a parameter without a distribution keeps its
#'   value), then each strategy's discounted costs, QALYs and life years (none
#'   for a PSA made by [pex_psa()]), in columns named `Cost (<strategy>)`,
#'   `QALYs (<strategy>)` and `Life years (<strategy>)`.
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1)
#' summary(psa)
#' # Only the treatment effect drawn, the others at their values (item 124)
#' rr_only <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1,
#'                        parameters = "rr_comb")
#' head(as.data.frame(psa))
#' # The PSA of a scenario
#' short <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1,
#'                      scenario = "Time horizon 10 years")
#' summary(short)
pex_run_psa <- function(model, n_sim = 1000L, seed = 12345L, chunk_size = 5000L,
                        progress = NULL, cores = 1L, scenario = NULL,
                        sampling = c("random", "latin", "sobol", "antithetic"), target_se = NULL,
                        max_sim = 100000L, parameters = NULL) {
  model <- .pex_read_model(model, "pex_run_psa", analysis = TRUE)
  if (!is.null(parameters)) model <- .pex_psa_only(model, parameters, "pex_run_psa")
  .pex_check_n(n_sim, "n_sim", max = 1e6)
  sampling <- .pex_match_arg(sampling, "sampling", "pex_run_psa")
  chunk_size <- .pex_check_n(chunk_size, "chunk_size")
  cores <- .pex_check_cores(cores, "pex_run_psa", simulation = model$type == "des")
  begin <- .pex_psa_begin(model, scenario)
  if (is.null(target_se)) {
    return(.pex_psa_samples(model, begin, n_sim, seed, chunk_size, progress, cores, sampling))
  }
  if (!is.numeric(target_se) || length(target_se) != 1L || !is.finite(target_se) ||
      target_se <= 0) {
    stop("pex_run_psa(): 'target_se' must be a number above 0, or NULL.", call. = FALSE)
  }
  max_sim <- .pex_check_n(max_sim, "max_sim", max = 1e6)
  if (max_sim < n_sim) {
    stop("pex_run_psa(): 'max_sim' must be at least 'n_sim'.", call. = FALSE)
  }
  # Each round runs the PSA of n samples from the start, so the result is
  # that of its final n with this seed; the spread of a round's net
  # benefits gives the n of the next, with a tenth more for its own error.
  n <- n_sim
  for (round in 1:5) {
    psa <- .pex_psa_samples(model, begin, n, seed, chunk_size, progress, cores, sampling)
    se <- .pex_psa_inmb_se(psa)
    if (se <= target_se || n >= max_sim || round == 5L) break
    n <- min(max_sim, max(2L * n, ceiling(1.1 * n * (se / target_se)^2)))
  }
  attr(psa, "precision") <- list(target_se = target_se, se = se, n_sim = n,
                                 reached = se <= target_se, rounds = round)
  psa
}

# The model whose PSA samples only `parameters` (item 124): every other
# parameter with a distribution is fixed at its value, with its correlations,
# Dirichlet rows and samples left out. A Dirichlet group or a set of samples
# is chosen whole or not at all.
.pex_psa_only <- function(model, parameters, fn) {
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  p <- model$parameters
  if (!is.character(parameters) || length(parameters) == 0L || anyNA(parameters)) {
    refuse("'parameters' must name the parameters to sample.")
  }
  unknown <- setdiff(parameters, p$name)
  if (length(unknown) > 0L) refuse(.pex_q(unknown[1L]), " is not a parameter of the model.")
  uncertain <- p$name[p$dist != "fixed"]
  fixed <- setdiff(parameters, uncertain)
  if (length(fixed) > 0L) {
    refuse(.pex_q(fixed[1L]), " has no distribution, so the PSA cannot sample it.")
  }
  whole <- function(members, what) {
    for (g in names(members)) {
      chosen <- members[[g]] %in% parameters
      if (any(chosen) && !all(chosen)) {
        refuse("sample all the parameters of ", what, " ", .pex_q(g), " or none: ",
               paste(.pex_q(members[[g]][!chosen]), collapse = ", "), " ",
               if (sum(!chosen) == 1L) "is" else "are", " not chosen.")
      }
    }
  }
  dg <- model$dirichlet
  whole(split(dg$parameter, dg$group), "the Dirichlet group")
  sm <- model$samples
  whole(lapply(split(sm$parameter, sm$set), unique), "the set of samples")
  off <- setdiff(uncertain, parameters)
  x <- unclass(model)
  x$parameters$dist[x$parameters$name %in% off] <- "fixed"
  cr <- x$correlations
  x$correlations <- cr[!(cr$parameter_1 %in% off | cr$parameter_2 %in% off), , drop = FALSE]
  x$dirichlet <- dg[!dg$parameter %in% off, , drop = FALSE]
  x$samples <- sm[!sm$parameter %in% off, , drop = FALSE]
  out <- .pex_as_model(x)
  attr(out, "psa_only") <- parameters
  out
}

# The largest Monte Carlo standard error of a PSA's mean incremental net
# monetary benefit, of each strategy against the comparator at the model's
# threshold (of the net benefit, for a model of one strategy).
.pex_psa_inmb_se <- function(psa) {
  wtp <- psa$model$settings$wtp
  nmb <- wtp * psa$qaly - psa$cost
  comp <- match(.pex_comparator(psa$model), psa$strategies)
  inc <- if (ncol(nmb) > 1L) nmb[, -comp, drop = FALSE] - nmb[, comp] else nmb
  max(apply(inc, 2L, stats::sd)) / sqrt(nrow(nmb))
}

# The model a PSA runs (.pex_psa_model()) after the checks and the base case's
# run, which stops on errors; the app's browser workers start from it (D331).
.pex_psa_begin <- function(model, scenario = NULL, fn = "pex_run_psa") {
  rows <- if (!is.null(scenario)) .pex_scenario_rows(model, scenario, fn)
  base <- .pex_check_and_run(model)
  .pex_stop_on_errors(base$checks)
  .pex_psa_model(model, base$checks, scenario, rows)
}

# The model a PSA runs and its warnings (D92): the model given for the base
# case (`scenario` NULL), else the scenario's (`rows`, its changes), checked
# and run once as in pex_run_scenarios(), with the warnings that the base
# case's `base_checks` do not have and the changes the PSA does not use. A
# list with `model`, `scenario` and `checks`.
.pex_psa_model <- function(model, base_checks, scenario, rows, kind = "scenario") {
  run_model <- model
  checks <- data.frame(section = character(), item = character(), message = character(),
                       stringsAsFactors = FALSE)
  if (!is.null(scenario)) {
    run_model <- .pex_apply_changes(model, rows)
    res <- .pex_check_and_run(run_model)
    .pex_stop_on_problems(res$checks$message[res$checks$severity == "error"],
                          paste0(if (kind == "scenario") "Scenario " else "Subgroup ",
                                 .pex_q(scenario), " cannot be run"))
    base_keys <- .pex_warning_key(base_checks$message[base_checks$severity == "warning"])
    checks <- .pex_scenario_warnings(res$checks, base_keys, rows, parameters = TRUE)
    uniform <- .pex_uniform_changes(model, rows)
    if (nrow(uniform) > 0L) {
      checks <- rbind(checks, data.frame(
        section = "Parameters", item = uniform$parameter,
        message = paste0("Parameter ", .pex_q(uniform$parameter), ": its uniform ",
                         "distribution is drawn from its minimum to its maximum (",
                         .pex_num_label(uniform$min, 6), " to ",
                         .pex_num_label(uniform$max, 6), ") whatever its value, ",
                         "so the PSA does not use the ", kind, "'s value (",
                         .pex_num_label(uniform$value, 6), ")."),
        stringsAsFactors = FALSE))
    }
    drawn <- .pex_samples_changes(model, rows)
    if (nrow(drawn) > 0L) {
      checks <- rbind(checks, data.frame(
        section = "Parameters", item = drawn$parameter,
        message = paste0("Parameter ", .pex_q(drawn$parameter), ": its samples are drawn ",
                         "from the set ", .pex_q(drawn$set), " whatever its value, so the ",
                         "PSA does not use the ", kind, "'s value (",
                         .pex_num_label(drawn$value, 6), ")."),
        stringsAsFactors = FALSE))
    }
  }
  list(model = run_model, scenario = scenario, checks = checks)
}

# The samples of a PSA and the results of `run`'s model (from
# .pex_psa_model()) in each: a pex_psa object of `model`, the model given.
.pex_psa_samples <- function(model, run, n_sim, seed, chunk_size, progress, cores,
                             sampling = "random") {
  start <- .pex_psa_start(model, run, n_sim, seed, sampling)
  prep <- start$prep
  pm <- start$pm
  n_sim <- start$n_sim
  run_model <- start$run_model
  costs_by_year <- natural_outcomes <- NULL
  if (model$type == "des") {
    # A simulation's samples are one run_sim(), which seeds each sample by
    # its number; the website's workers run some of them each (D331).
    parts <- list(.pex_des_engine(prep, pm, \(i) paste("PSA sample", i), psa = TRUE,
                                  cores = cores))
    if (is.function(progress)) progress(n_sim, n_sim)
  } else {
    # With a budget table, each sample's costs per person in its years, for
    # the budget impact of the samples (D94).
    years <- .pex_psa_budget_years(run_model)
    if (years > 0L) {
      costs_by_year <- array(0, c(n_sim, years, prep$K, length(prep$cats)),
                             dimnames = list(NULL, NULL, prep$strategies, prep$cats))
    }
    # Each sample's outcomes counted in their own units, as each counts them
    # (D255).
    n_out <- length(prep$outs)
    natural_outcomes <- if (n_out > 0L) {
      array(0, c(n_sim, n_out, prep$K), dimnames = list(NULL, prep$outs, prep$strategies))
    }
    chunks <- split(seq_len(n_sim), ceiling(seq_len(n_sim) / chunk_size))
    parts <- vector("list", length(chunks))
    done <- 0L
    for (k in seq_along(chunks)) {
      idx <- chunks[[k]]
      parts[[k]] <- .pex_engine(prep, pm[idx, , drop = FALSE],
                                run_labels = function(i) paste("PSA sample", idx[i]),
                                budget_years = years)
      if (years > 0L) costs_by_year[idx, , , ] <- parts[[k]]$cat_years
      if (n_out > 0L) {
        counted <- parts[[k]]$oc_undisc
        counted[, prep$out_disc, ] <- parts[[k]]$oc_disc[, prep$out_disc, , drop = FALSE]
        natural_outcomes[idx, , ] <- counted
      }
      done <- done + length(idx)
      if (is.function(progress)) progress(done, n_sim)
    }
  }
  .pex_psa_end(start, parts, costs_by_year, natural_outcomes)
}

# The first part of a PSA (D331): its samples, the notes on sets with fewer
# samples than the PSA, and the prepared model of `run` (.pex_psa_model()).
.pex_psa_start <- function(model, run, n_sim, seed, sampling = "random") {
  run_model <- run$model
  checks <- run$checks
  pm <- pex_sample_parameters(run_model, n_sim, seed, sampling)
  n_sim <- nrow(pm)
  redrawn <- attr(pm, "redrawn") %||% 0L
  if (redrawn > 0L) {
    checks <- rbind(checks, data.frame(
      section = "Parameters", item = "Constraints",
      message = paste0(formatC(redrawn, format = "d", big.mark = ","), " draws broke a ",
                       "constraint and were drawn again, so that every sample keeps them."),
      stringsAsFactors = FALSE))
  }
  sizes <- .pex_samples_sizes(run_model)
  few <- sizes[sizes < n_sim]
  if (length(few) > 0L) {
    checks <- rbind(checks, data.frame(
      section = "Samples", item = names(few),
      message = paste0("Set ", .pex_q(names(few)), " has ",
                       formatC(unname(few), format = "d", big.mark = ","),
                       " samples, fewer than the PSA's ",
                       formatC(n_sim, format = "d", big.mark = ","),
                       ", so they are drawn with replacement and some are used more than ",
                       "once."),
      stringsAsFactors = FALSE))
  }
  list(model = model, run_model = run_model, scenario = run$scenario, checks = checks,
       pm = pm, n_sim = n_sim, seed = seed, sampling = sampling,
       prep = .pex_prepare(run_model))
}

# The PSA from its start (.pex_psa_start()) and the engine's results of its
# samples, in parts of consecutive samples.
.pex_psa_end <- function(start, parts, costs_by_year = NULL, natural_outcomes = NULL) {
  stack <- function(field) do.call(rbind, lapply(parts, `[[`, field))
  structure(list(model = start$model, scenario = start$scenario, checks = start$checks,
                 n_sim = start$n_sim, seed = start$seed, sampling = start$sampling,
                 strategies = start$model$strategies$name, params = start$pm,
                 cost = stack("cost"), qaly = stack("qaly"), ly = stack("ly"),
                 cost_undisc = stack("cost_undisc"),
                 qaly_undisc = stack("qaly_undisc"),
                 ly_undisc = stack("ly_undisc"), costs_by_year = costs_by_year,
                 natural_outcomes = natural_outcomes),
            class = "pex_psa")
}

#' @rdname pex_run_psa
#' @export
as.data.frame.pex_psa <- function(x, row.names = NULL, optional = FALSE, ...) {
  label <- \(what) paste0(what, " (", x$strategies, ")")
  pars <- colnames(x$params)
  # A parameter may be called "sample". A model's parameters have no spaces
  # in their names, but those of a PSA made from samples (pex_psa()) may
  # have the name of another column.
  id <- if ("sample" %in% pars) "Sample number" else "sample"
  others <- c(id, label("Cost"), label("QALYs"), if (!is.null(x$ly)) label("Life years"))
  clash <- pars[pars %in% others]
  if (length(clash) > 0L) {
    stop("as.data.frame(): the parameter ", .pex_q(clash[1L]), " has the name of another ",
         "column; rename it.", call. = FALSE)
  }
  # data.frame() takes a matrix of no columns, the parameters of a PSA
  # without them, for one of no rows; a PSA made from samples has no life
  # years.
  tables <- list(x$params, x$cost, x$qaly, x$ly)
  tables <- tables[vapply(tables, \(m) !is.null(m) && ncol(m) > 0L, logical(1))]
  out <- do.call(data.frame, c(list(sample = seq_len(nrow(x$cost))), tables,
                               list(check.names = FALSE)))
  names(out) <- c(id, pars, others[-1L])
  out
}

.pex_nmb_best <- function(nmb) max.col(nmb, ties.method = "first")

# The shares of samples in each quadrant of the cost-effectiveness plane, by
# pex_compare()'s rule: a sample of the same costs is dominant or dominated,
# and one of the same effect counts apart (D201).
.pex_quadrant_shares <- function(dq, dc) {
  c(share_ne = mean(dq > 0 & dc > 0), share_se = mean(dq > 0 & dc <= 0),
    share_sw = mean(dq < 0 & dc < 0), share_nw = mean(dq < 0 & dc >= 0),
    share_same_effect = mean(dq == 0))
}

# The shares of row `k` of a PSA summary's comparisons as words, the share of
# the same effect only when there is one (D201).
.pex_quadrant_words <- function(pairwise, k) {
  words <- c(share_ne = "more costly, more effective", share_se = "dominant",
             share_sw = "less costly, less effective", share_nw = "dominated",
             share_same_effect = "same effect")
  shares <- unlist(pairwise[k, names(words)])
  keep <- shares > 0 | names(words) != "share_same_effect"
  paste0(words[keep], " ", .pex_pct(shares[keep], TRUE), collapse = "; ")
}

#' @rdname pex_run_psa
#' @param object A `pex_psa` object.
#' @param comparator Comparator strategy; defaults to the model setting.
#' @param wtp Willingness-to-pay threshold; defaults to the model setting.
#' @param ... Not used.
#' @export
summary.pex_psa <- function(object, comparator = NULL, wtp = NULL, ...) {
  model <- object$model
  comparator <- .pex_comparator(model, comparator)
  .pex_assert_strategy(comparator, object$strategies, "summary", "comparator")
  wtp <- wtp %||% model$settings$wtp
  ci <- function(m) {
    q <- apply(m, 2L, stats::quantile, probs = c(0.025, 0.975), names = FALSE)
    list(mean = unname(colMeans(m)), lower = unname(q[1L, ]), upper = unname(q[2L, ]))
  }
  cs <- ci(object$cost)
  qs <- ci(object$qaly)
  # A PSA made from samples (pex_psa()) has no life years.
  none <- rep(NA_real_, length(object$strategies))
  ls <- if (is.null(object$ly)) list(mean = none, lower = none, upper = none) else ci(object$ly)
  results <- data.frame(strategy = object$strategies,
                        cost_mean = cs$mean, cost_lower = cs$lower, cost_upper = cs$upper,
                        qaly_mean = qs$mean, qaly_lower = qs$lower, qaly_upper = qs$upper,
                        ly_mean = ls$mean, ly_lower = ls$lower, ly_upper = ls$upper,
                        stringsAsFactors = FALSE)
  ref <- match(comparator, object$strategies)
  others <- setdiff(seq_along(object$strategies), ref)
  pair <- lapply(others, function(k) {
    dc <- object$cost[, k] - object$cost[, ref]
    dq <- object$qaly[, k] - object$qaly[, ref]
    qc <- stats::quantile(dc, c(0.025, 0.975), names = FALSE)
    qq <- stats::quantile(dq, c(0.025, 0.975), names = FALSE)
    data.frame(strategy = object$strategies[k], comparator = comparator,
               inc_cost_mean = mean(dc), inc_cost_lower = qc[1L], inc_cost_upper = qc[2L],
               inc_qaly_mean = mean(dq), inc_qaly_lower = qq[1L], inc_qaly_upper = qq[2L],
               icer = if (mean(dq) != 0) mean(dc) / mean(dq) else NA_real_,
               inmb_mean = mean(wtp * dq - dc), prob_cost_effective = mean(wtp * dq - dc > 0),
               as.list(.pex_quadrant_shares(dq, dc)), stringsAsFactors = FALSE)
  })
  pairwise <- do.call(rbind, pair)
  best <- .pex_nmb_best(wtp * object$qaly - object$cost)
  prob <- data.frame(strategy = object$strategies,
                     prob = tabulate(best, length(object$strategies)) / object$n_sim,
                     stringsAsFactors = FALSE)
  structure(list(results = results, pairwise = pairwise, prob_cost_effective = prob,
                 comparator = comparator, wtp = wtp, n_sim = object$n_sim,
                 currency = model$settings$currency, scenario = object$scenario,
                 checks = object$checks, precision = attr(object, "precision")),
            class = "pex_psa_summary")
}

#' @export
print.pex_psa_summary <- function(x, ...) {
  r <- x$results
  cat(if (is.null(x$scenario)) "PSA results" else paste0("PSA results of scenario ",
                                                          .pex_q(x$scenario)),
      ", mean (95% interval) over ", x$n_sim, " samples\n", sep = "")
  print(data.frame(Strategy = r$strategy,
                   Cost = .pex_fmt_interval(r$cost_mean, r$cost_lower, r$cost_upper, 0,
                                            cost = TRUE),
                   QALYs = .pex_fmt_interval(r$qaly_mean, r$qaly_lower, r$qaly_upper, 3,
                                             small = TRUE),
                   check.names = FALSE), row.names = FALSE, right = FALSE)
  if (!is.null(x$pairwise) && nrow(x$pairwise) > 0L) {
    p <- x$pairwise
    cat("\nCompared with ", x$comparator, "\n", sep = "")
    print(data.frame(Strategy = p$strategy,
                     `Inc. cost` = .pex_fmt_interval(p$inc_cost_mean, p$inc_cost_lower,
                                                     p$inc_cost_upper, 0, cost = TRUE),
                     `Inc. QALYs` = .pex_fmt_interval(p$inc_qaly_mean, p$inc_qaly_lower,
                                                      p$inc_qaly_upper, 3, small = TRUE),
                     ICER = .pex_fmt(p$icer, 0),
                     `P(cost-effective)` = .pex_fmt(p$prob_cost_effective, 3),
                     check.names = FALSE), row.names = FALSE, right = FALSE)
    cat("\nShare of samples in each quadrant of the cost-effectiveness plane\n")
    cat(paste0("  ", p$strategy, ": ",
               vapply(seq_len(nrow(p)), \(k) .pex_quadrant_words(p, k), ""), collapse = "\n"),
        "\n")
  }
  cat("\nProbability each strategy is optimal at ", .pex_money(x$wtp, x$currency),
      " per QALY:\n", sep = "")
  pr <- x$prob_cost_effective
  cat(paste0("  ", pr$strategy, ": ", .pex_fmt(pr$prob, 3), collapse = "\n"), "\n")
  pc <- x$precision
  if (!is.null(pc)) {
    cat("\nSamples chosen for a standard error of the mean INMB of at most ",
        .pex_money(pc$target_se, x$currency, 2), ": ", pc$n_sim, " samples give ",
        .pex_money(pc$se, x$currency, 2),
        if (!pc$reached) " (the target was not reached within the most samples allowed)",
        ".\n", sep = "")
  }
  chk <- x$checks
  sets <- chk$section == "Samples"
  if (any(!sets)) {
    cat("\nWarnings of the scenario's model\n")
    cat(paste0("  - ", chk$message[!sets]), sep = "\n")
  }
  if (any(sets)) {
    cat("\nSamples for the PSA\n")
    cat(paste0("  - ", chk$message[sets]), sep = "\n")
  }
  invisible(x)
}

#' Run the PSA of every scenario
#'
#' Runs the probabilistic sensitivity analysis (PSA) of the base case and of
#' each scenario of a model with the same number of samples and seed: the
#' base case's is that of [pex_run_psa()], and each scenario's that of
#' `pex_run_psa(model, scenario = <its name>)`. The parameters a scenario
#' does not change take the same values in every sample of every analysis,
#' so the analyses differ by the scenarios, not by the samples.
#'
#' @inheritParams pex_run_psa
#' @param scenarios Names of the scenarios; all by default.
#' @param progress Optional function called as `progress(done, total)` after
#'   each chunk, with the samples run in all the analyses.
#'
#' @return An object of class `pex_psa_scenarios`: a list with the `model`
#'   and `runs`, the `pex_psa` objects of the base case (`"Base case"`) and
#'   of each scenario, named after them. Every scenario is checked and run
#'   once before the first sample is drawn. [summary()] gives each analysis's
#'   mean costs and QALYs, the incremental net benefit of each strategy and
#'   the probability that each strategy is the most cost-effective at a
#'   threshold, with the warnings of the scenarios' models; [pex_ceac()]
#'   gives their acceptability curves, with a column `scenario`, which
#'   [pex_plot_ceac()] draws side by side.
#' @seealso [pex_run_scenarios()] for the scenarios' results without
#'   uncertainty.
#' @export
#'
#' @examples
#' all <- pex_run_psa_scenarios(pex_example("hiv"), n_sim = 200, seed = 1)
#' all
#' pex_plot_ceac(pex_ceac(all, wtp = seq(0, 20000, 500)))
pex_run_psa_scenarios <- function(model, scenarios = NULL, n_sim = 1000L, seed = 12345L,
                                  chunk_size = 5000L, progress = NULL, cores = 1L,
                                  sampling = c("random", "latin", "sobol", "antithetic")) {
  fn <- "pex_run_psa_scenarios"
  model <- .pex_read_model(model, fn)
  sampling <- .pex_match_arg(sampling, "sampling", fn)
  .pex_check_n(n_sim, "n_sim", max = 1e6)
  chunk_size <- .pex_check_n(chunk_size, "chunk_size")
  cores <- .pex_check_cores(cores, fn, simulation = model$type == "des")
  ch <- .pex_scenario_changes(model)
  named <- unique(ch$scenario[nzchar(ch$scenario)])
  if (length(named) == 0L) {
    stop(fn, "(): the model has no scenarios. Add them to its scenarios table.",
         call. = FALSE)
  }
  if (is.null(scenarios)) {
    scenarios <- named
  } else {
    if (!is.character(scenarios) || length(scenarios) == 0L || anyNA(scenarios)) {
      stop(fn, "(): 'scenarios' must be scenario names.", call. = FALSE)
    }
    unknown <- setdiff(scenarios, named)
    if (length(unknown) > 0L) {
      stop(fn, "(): ", paste(.pex_q(unknown), collapse = ", "),
           if (length(unknown) > 1L) " are not scenarios" else " is not a scenario",
           " of the model.", call. = FALSE)
    }
    scenarios <- unique(scenarios)
  }
  base <- .pex_check_and_run(model)
  .pex_stop_on_errors(base$checks)
  runs <- c(list(.pex_psa_model(model, base$checks, NULL, NULL)),
            lapply(scenarios, function(s) {
              .pex_psa_model(model, base$checks, s, .pex_scenario_rows(model, s, fn))
            }))
  out <- lapply(seq_along(runs), function(i) {
    tick <- if (is.function(progress)) {
      function(done, n) progress((i - 1L) * n + done, length(runs) * n)
    }
    .pex_psa_samples(model, runs[[i]], n_sim, seed, chunk_size, tick, cores, sampling)
  })
  names(out) <- c(.pex_base_label, scenarios)
  structure(list(model = model, runs = out), class = "pex_psa_scenarios")
}

#' @rdname pex_run_psa_scenarios
#' @param object A `pex_psa_scenarios` object.
#' @param comparator Comparator strategy; defaults to the model setting.
#' @param wtp Willingness-to-pay threshold; defaults to the model setting.
#' @param ... Not used.
#' @export
summary.pex_psa_scenarios <- function(object, comparator = NULL, wtp = NULL, ...) {
  structure(.pex_psa_runs_summary(object, comparator, wtp, "scenario"),
            class = "pex_psa_scenarios_summary")
}

# The summary of several PSAs of one model (`object$runs`, named), each named
# in the first column, `key`, of the table and of the warnings: its means,
# the INMB of each strategy against the comparator and the probability that
# each is the most cost-effective, at `wtp`.
.pex_psa_runs_summary <- function(object, comparator, wtp, key) {
  sms <- lapply(object$runs, summary, comparator = comparator, wtp = wtp)
  table <- do.call(rbind, lapply(names(sms), function(s) {
    sm <- sms[[s]]
    r <- sm$results
    data.frame(run = s, strategy = r$strategy, cost_mean = r$cost_mean,
               qaly_mean = r$qaly_mean,
               inmb_mean = sm$pairwise$inmb_mean[match(r$strategy, sm$pairwise$strategy)],
               prob_cost_effective = sm$prob_cost_effective$prob,
               stringsAsFactors = FALSE)
  }))
  checks <- do.call(rbind, lapply(names(sms), function(s) {
    data.frame(run = rep(s, nrow(sms[[s]]$checks)), sms[[s]]$checks,
               stringsAsFactors = FALSE)
  }))
  names(table)[1L] <- key
  names(checks)[1L] <- key
  rownames(table) <- NULL
  rownames(checks) <- NULL
  list(table = table, checks = checks, comparator = sms[[1L]]$comparator,
       wtp = sms[[1L]]$wtp, n_sim = sms[[1L]]$n_sim,
       currency = object$model$settings$currency)
}

#' @export
print.pex_psa_scenarios <- function(x, ...) {
  print(summary(x))
  invisible(x)
}

#' @export
print.pex_psa_scenarios_summary <- function(x, ...) {
  n <- length(unique(x$table$scenario)) - 1L
  .pex_print_psa_runs(x, "scenario", paste0("PSA of the base case and ", n,
                                            if (n == 1L) " scenario" else " scenarios"))
}

# Prints a .pex_psa_runs_summary() whose runs are named in the column `key`,
# under the heading `head`.
.pex_print_psa_runs <- function(x, key, head) {
  t <- x$table
  cat(head, ", ", formatC(x$n_sim, format = "d", big.mark = ","), " samples each, at ",
      .pex_money(x$wtp, x$currency), " per QALY\n", sep = "")
  cat("Means; INMB: incremental net monetary benefit against ", x$comparator,
      "; P(optimal): probability of being the most cost-effective\n", sep = "")
  inmb <- .pex_fmt_cost(t$inmb_mean)
  inmb[is.na(t$inmb_mean)] <- "comparator"
  runs <- data.frame(ifelse(duplicated(t[[key]]), "", t[[key]]))
  names(runs) <- paste0(toupper(substring(key, 1L, 1L)), substring(key, 2L))
  print(cbind(runs, data.frame(Strategy = t$strategy, Cost = .pex_fmt_cost(t$cost_mean),
                               QALYs = .pex_fmt_small(t$qaly_mean), INMB = inmb,
                               `P(optimal)` = .pex_fmt(t$prob_cost_effective, 3),
                               check.names = FALSE)), row.names = FALSE, right = FALSE)
  chk <- x$checks
  if (nrow(chk) > 0L) {
    cat("\nWarnings of the ", key, "s' models and samples\n", sep = "")
    cat(paste0("  - ", chk[[key]], ": ", chk$message), sep = "\n")
  }
  invisible(x)
}

#' A PSA made elsewhere
#'
#' Makes a probabilistic sensitivity analysis (PSA) from its samples, made
#' in a spreadsheet, in TreeAge or with another R package: each sample's
#' costs and effects of each strategy and, for the value of information of
#' parameters, each sample's values of the parameters. The result is a
#' `pex_psa`, as [pex_run_psa()] gives, so that [`summary()`][pex_run_psa()],
#' [pex_ceac()], [pex_expected_loss()], [pex_evpi()], [pex_evppi()],
#' [pex_evsi()] (and with it [pex_enbs()]), [pex_convergence()] and
#' [pex_plot_ce_plane()] take it, as the web tools SAVI and BCEAweb take a
#' PSA's samples (Tuffaha et al. 2021).
#'
#' The columns of `cost` and `effect` are the strategies, taken in order, as
#' dampack, BCEA and voi take them. A file written by [utils::write.csv()]
#' keeps the row names as a first column unless `row.names = FALSE`: leave
#' that column out, or it is read as a strategy. The strategies are named by
#' `strategies`, else by the column names of `cost`, else by those of
#' `effect`, else "Strategy 1", "Strategy 2" and so on. Without
#' `strategies`, columns of `cost` and `effect` named differently are
#' refused, as they may be in different orders: `strategies` takes them in
#' their order. With `strategies`, a table whose columns are those
#' strategies in another order is refused.
#'
#' The effects are called QALYs in the results: the net benefit is the
#' threshold times the effects less the costs, so with another measure of
#' effect, such as life years, the threshold is per unit of it. Each column
#' of `parameters` is a parameter, named as the column is, spaces included.
#' One that takes the same value in every sample is fixed, so that
#' [pex_evppi()] estimates by default the EVPPI of the others; groups of
#' parameters are given to [pex_evppi()].
#'
#' Such a PSA has no model, so [pex_report()], [pex_methods()] and
#' [pex_budget_impact()] refuse it, and no life years (its summary gives
#' `NA`), undiscounted results or costs by year.
#'
#' @param cost The costs: a data frame or matrix of numbers with a row per
#'   sample and a column per strategy.
#' @param effect The effects, usually QALYs, as `cost`: the same samples and
#'   strategies, in the same order.
#' @param parameters `NULL`, or the values of the parameters: a data frame
#'   or matrix of numbers with a row per sample (the samples of `cost`, in
#'   the same order) and a column per parameter, named by the parameter.
#' @param strategies The names of the strategies, one per column of `cost`;
#'   by default the column names of `cost` (or of `effect`).
#' @param wtp Willingness-to-pay threshold per QALY, the default of the
#'   functions that analyze the PSA, as a model's setting.
#' @param comparator The strategy the others are compared with, or `NA` for
#'   the first.
#' @param currency Currency label used when displaying results.
#' @param seed Random seed of the standard errors of [pex_evppi()] and of
#'   the study's data in [pex_evsi()] (their default `seed`), or `NULL` to
#'   continue the session's random numbers. If the samples were drawn in R,
#'   give a seed other than theirs: [pex_evppi()] and [pex_evsi()] start
#'   their draws past one uniform per sample and parameter, and the samples
#'   may have taken more (two per draw of [stats::rnorm()], for one), which
#'   those draws would then reuse.
#'
#' @return A `pex_psa` object (see [pex_run_psa()]) whose `model` is not a
#'   model but a list of what the functions that analyze a PSA read:
#'   `strategies`, `settings` (`wtp`, `comparator` and `currency`),
#'   `parameters` (`name`, `description` and `dist`, `"fixed"` for a
#'   parameter with one value and `"samples"` for the others) and
#'   `parameter_groups` (none). `ly`, the undiscounted results and
#'   `costs_by_year` are `NULL`.
#' @references Tuffaha H, Rothery C, Kunst N, Jackson C, Strong M, Birch S.
#'   A review of web-based tools for value-of-information analysis. Appl
#'   Health Econ Health Policy. 2021;19(5):645-651.
#'   \doi{10.1007/s40258-021-00662-4}
#' @seealso [pex_run_psa()] for the PSA of a model.
#' @export
#'
#' @examples
#' # A PSA's costs, effects and parameters, as a spreadsheet would write
#' # them: here those of a PSA of the HIV example.
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 500, seed = 1)
#' files <- tempfile(c("costs", "effects", "parameters"), fileext = ".csv")
#' utils::write.csv(psa$cost, files[1], row.names = FALSE)
#' utils::write.csv(psa$qaly, files[2], row.names = FALSE)
#' utils::write.csv(psa$params, files[3], row.names = FALSE)
#' made <- pex_psa(utils::read.csv(files[1]), utils::read.csv(files[2]),
#'                 utils::read.csv(files[3]), wtp = 6300)
#' summary(made)
#' pex_evppi(made)
pex_psa <- function(cost, effect, parameters = NULL, strategies = NULL, wtp = 20000,
                    comparator = NA, currency = "GBP", seed = 12345L) {
  fail <- function(...) stop("pex_psa(): ", ..., call. = FALSE)
  count <- \(n) formatC(n, format = "d", big.mark = ",")
  # A column named in messages by its name, or by its number when it has none.
  column <- function(names, j, arg) {
    name <- if (is.null(names)) "" else trimws(names[j])
    paste0("column ", if (is.na(name) || !nzchar(name)) j else .pex_q(name), " of '", arg, "'")
  }
  # A data frame or matrix of finite numbers as a matrix of doubles with its
  # column names, if any, and no row names.
  read_table <- function(x, arg, per) {
    if (is.data.frame(x)) {
      plain <- vapply(x, \(v) is.numeric(v) && is.null(dim(v)), logical(1))
      if (!all(plain)) {
        fail(column(names(x), which(!plain)[1L], arg), " must be a column of numbers.")
      }
      x <- matrix(as.double(unlist(x, use.names = FALSE)), nrow(x), ncol(x),
                  dimnames = list(NULL, names(x)))
    } else if (is.matrix(x) && is.numeric(x)) {
      storage.mode(x) <- "double"
      dimnames(x) <- list(NULL, colnames(x))
    } else {
      fail("'", arg, "' must be a data frame or matrix of numbers, with a row per sample and a ",
           "column per ", per, ".")
    }
    bad <- which(!is.finite(x), arr.ind = TRUE)
    if (nrow(bad) > 0L) {
      bad <- bad[order(bad[, "col"], bad[, "row"]), , drop = FALSE]
      fail(column(colnames(x), bad[1L, "col"], arg), " has a value that is not a finite number ",
           "(sample ", bad[1L, "row"], ").")
    }
    x
  }
  cost <- read_table(cost, "cost", "strategy")
  effect <- read_table(effect, "effect", "strategy")
  if (!is.null(parameters)) {
    parameters <- read_table(parameters, "parameters", "parameter, or NULL")
  }
  n <- nrow(cost)
  k <- ncol(cost)
  if (n < 2L) fail("a PSA needs two or more samples; 'cost' has ", count(n), ".")
  if (k < 2L) {
    fail("a PSA compares two or more strategies; 'cost' has ", k, if (k == 1L) " column." else
      " columns.")
  }
  if (!identical(dim(effect), dim(cost))) {
    size <- \(x) paste(count(nrow(x)), "x", count(ncol(x)))
    fail("'effect' must have a row per sample and a column per strategy, as 'cost' (",
         size(cost), "); it has ", size(effect), ".")
  }
  if (is.null(parameters)) parameters <- matrix(numeric(0), n, 0L)
  if (nrow(parameters) != n) {
    fail("'parameters' must have a row per sample, as 'cost' (", count(n), "); it has ",
         count(nrow(parameters)), ".")
  }
  pars <- .pex_text(colnames(parameters) %||% character(ncol(parameters)))
  if (!all(nzchar(pars))) {
    fail("column ", which(!nzchar(pars))[1L], " of 'parameters' needs a name, the parameter's.")
  }
  if (anyDuplicated(pars)) {
    fail(.pex_q(pars[anyDuplicated(pars)]), " names more than one column of 'parameters'.")
  }
  if (ncol(parameters) > 0L) colnames(parameters) <- pars
  # The strategies, whose columns are taken in order (D137).
  named <- list(cost = colnames(cost), effect = colnames(effect))
  named <- lapply(named[!vapply(named, is.null, logical(1))], .pex_text)
  if (is.null(strategies) && length(named) == 0L) {
    strategies <- paste("Strategy", seq_len(k))
  } else if (is.null(strategies)) {
    from <- names(named)[1L]
    strategies <- named[[from]]
    if (!all(nzchar(strategies)) || anyDuplicated(strategies)) {
      fail("the columns of '", from, "' must have different names, the strategies'; or give ",
           "them in 'strategies'.")
    }
    j <- if (length(named) == 2L) match(TRUE, named$effect != strategies) else NA
    if (!is.na(j)) {
      fail("column ", j, " of 'cost' is ", .pex_q(strategies[j]), " but column ", j,
           " of 'effect' is ", .pex_q(named$effect[j]), ": give the strategies' names in ",
           "'strategies' to take the columns in their order.")
    }
  } else {
    each <- paste0("'strategies' must name the ", k, " strategies, one per column of 'cost', ",
                   "each once.")
    if (!(is.character(strategies) || is.factor(strategies)) || length(strategies) != k) {
      fail(each)
    }
    strategies <- .pex_text(strategies)
    if (!all(nzchar(strategies)) || anyDuplicated(strategies)) fail(each)
    for (arg in names(named)) {
      given <- named[[arg]]
      j <- match(TRUE, given != strategies)
      if (!is.na(j) && setequal(given, strategies)) {
        fail("the columns of '", arg, "' are the strategies in another order (column ", j,
             " is ", .pex_q(given[j]), "): put them in the order of 'strategies'.")
      }
    }
  }
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp) || wtp < 0) {
    fail("'wtp' must be a number of at least 0.")
  }
  if (is.null(comparator) || (length(comparator) == 1L && is.na(comparator))) {
    comparator <- NA_character_
  } else {
    .pex_assert_strategy(comparator, strategies, "pex_psa", "comparator")
    comparator <- as.character(comparator)
  }
  if (!is.character(currency) || length(currency) != 1L || is.na(currency)) {
    fail("'currency' must be a single string.")
  }
  .pex_check_seed(seed, "pex_psa")
  dimnames(cost) <- list(NULL, strategies)
  dimnames(effect) <- list(NULL, strategies)
  # A parameter with one value in every sample is fixed, so that the EVPPI
  # by default estimates the others, as a model's with distributions.
  varies <- vapply(seq_len(ncol(parameters)), \(j) any(parameters[, j] != parameters[1L, j]),
                   logical(1))
  model <- list(strategies = data.frame(name = strategies),
                settings = list(wtp = as.numeric(wtp), comparator = comparator,
                                currency = .pex_text(currency)),
                parameters = data.frame(name = pars, description = rep("", length(pars)),
                                        dist = c("fixed", "samples")[varies + 1L]),
                parameter_groups = data.frame(group = character(), parameter = character()))
  checks <- data.frame(section = character(), item = character(), message = character(),
                       stringsAsFactors = FALSE)
  structure(list(model = model, scenario = NULL, checks = checks, n_sim = n, seed = seed,
                 strategies = strategies, params = parameters, cost = cost, qaly = effect,
                 ly = NULL, cost_undisc = NULL, qaly_undisc = NULL, ly_undisc = NULL,
                 costs_by_year = NULL),
            class = "pex_psa")
}

# Whether a PSA was made from samples by pex_psa(), with no model of its own.
.pex_psa_from_samples <- function(psa) !inherits(psa$model, "pex_model")

#' Cost-effectiveness acceptability curve
#'
#' For each willingness-to-pay threshold, the probability that each strategy
#' has the highest net monetary benefit across PSA samples, and whether it is
#' the strategy with the highest *expected* net monetary benefit (the
#' cost-effectiveness acceptability frontier). Ties go to the first strategy.
#'
#' @param psa A `pex_psa` object from [pex_run_psa()] or [pex_psa()].
#' @param wtp Numeric vector of thresholds.
#'
#' @return A data frame with `wtp`, `strategy`, `prob` and `optimal`; for the
#'   PSAs of every scenario ([pex_run_psa_scenarios()]), first a column
#'   `scenario`, and for those of every subgroup ([pex_run_psa_subgroups()]),
#'   a column `subgroup`.
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1)
#' pex_ceac(psa, wtp = c(0, 5000, 10000))
pex_ceac <- function(psa, wtp) {
  if (inherits(psa, c("pex_psa_scenarios", "pex_psa_subgroups"))) {
    out <- do.call(rbind, lapply(names(psa$runs), function(s) {
      data.frame(run = s, pex_ceac(psa$runs[[s]], wtp), stringsAsFactors = FALSE)
    }))
    names(out)[1L] <- if (inherits(psa, "pex_psa_scenarios")) "scenario" else "subgroup"
    rownames(out) <- NULL
    return(out)
  }
  .pex_assert_psa(psa)
  K <- length(psa$strategies)
  res <- lapply(wtp, function(w) {
    nmb <- w * psa$qaly - psa$cost
    data.frame(wtp = w, strategy = psa$strategies,
               prob = tabulate(.pex_nmb_best(nmb), K) / nrow(nmb),
               optimal = seq_len(K) == which.max(colSums(nmb)),
               stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, res)
  rownames(out) <- NULL
  out
}

#' Expected value of perfect information
#'
#' EVPI from a PSA: the expected net monetary benefit with perfect
#' information (the mean over samples of the best strategy's NMB) minus the
#' expected NMB of the strategy that is best on average, per person or, with
#' `population`, for everyone the decision affects.
#'
#' @inheritParams pex_ceac
#' @param population Number of people the decision affects, usually from
#'   [pex_population()]; the default 1 gives values per person.
#'
#' @return A data frame with `wtp` and `evpi` (per person times
#'   `population`), with the attribute `population`.
#' @seealso [pex_evppi()], [pex_plot_evpi()]
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1)
#' pex_evpi(psa, wtp = c(0, 5000, 10000))
#' pex_evpi(psa, wtp = c(0, 5000, 10000), population = pex_population(1000, 10))
pex_evpi <- function(psa, wtp, population = 1) {
  .pex_assert_psa(psa)
  .pex_check_population(population, "pex_evpi")
  n <- nrow(psa$cost)
  evpi <- vapply(wtp, function(w) {
    nmb <- w * psa$qaly - psa$cost
    best <- nmb[cbind(seq_len(n), .pex_nmb_best(nmb))]
    max_mean <- max(colSums(nmb)) / n
    e <- sum(best) / n - max_mean
    if (e < 0 && e > -1e-9 * max(1, abs(max_mean))) e <- 0
    e
  }, numeric(1))
  .pex_voi_population(data.frame(wtp = wtp, evpi = evpi), "evpi", population)
}

#' Expected loss curves
#'
#' For each willingness-to-pay threshold, the expected loss of each strategy:
#' the net monetary benefit given up on average, over the PSA samples, by
#' choosing it rather than the strategy that is best in each sample
#' (Alarid-Escudero et al. 2019). The strategy with the lowest expected loss
#' has the highest expected net monetary benefit, and its expected loss is
#' the EVPI. Unlike the acceptability curves, which say how often a strategy
#' is best, the expected loss also counts how much is lost when it is not.
#'
#' @inheritParams pex_evpi
#'
#' @return A data frame with `wtp`, `strategy`, `loss` (per person times
#'   `population`) and `optimal` (the strategy with the highest expected net
#'   monetary benefit, as in [pex_ceac()]; ties go to the first strategy),
#'   with the attribute `population`.
#' @references Alarid-Escudero F, Enns EA, Kuntz KM, Michaud TL, Jalal H.
#'   "Time traveling is just too dangerous" but some methods are worth
#'   revisiting: the advantages of expected loss curves over
#'   cost-effectiveness acceptability curves and frontier. Value Health.
#'   2019;22(5):611-618. \doi{10.1016/j.jval.2019.02.008}
#' @seealso [pex_ceac()], [pex_evpi()], [pex_plot_expected_loss()]
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1)
#' pex_expected_loss(psa, wtp = c(0, 5000, 10000))
pex_expected_loss <- function(psa, wtp, population = 1) {
  .pex_assert_psa(psa)
  .pex_check_population(population, "pex_expected_loss")
  n <- nrow(psa$cost)
  K <- length(psa$strategies)
  res <- lapply(wtp, function(w) {
    nmb <- w * psa$qaly - psa$cost
    best <- sum(nmb[cbind(seq_len(n), .pex_nmb_best(nmb))]) / n
    sums <- colSums(nmb)
    loss <- best - sums / n
    # The same guard as pex_evpi(): each sample's best is at least every
    # strategy's net benefit, so a loss below 0 is rounding.
    loss[loss < 0 & loss > -1e-9 * max(1, abs(max(sums) / n))] <- 0
    data.frame(wtp = w, strategy = psa$strategies, loss = loss,
               optimal = seq_len(K) == which.max(sums), stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, res)
  rownames(out) <- NULL
  .pex_voi_population(out, "loss", population)
}

#' Number of people a decision affects
#'
#' The number of people who would receive the chosen strategy while the
#' decision applies, with later years discounted, to turn per-person values
#' of information into population values (Rothery et al. 2020, equation 15):
#' \deqn{\sum_{k=1}^{years} \frac{n_k}{(1 + discount)^{k - 1}}}{
#' sum over k = 1, ..., years of n[k] / (1 + discount)^(k - 1)}
#' where \eqn{n_k}{n[k]} is the number of people treated in year k
#' (`per_year`). People treated in the first year are not discounted, as
#' costs and effects in the first cycle of a model that discounts from the
#' start of each cycle.
#'
#' With `continuous = TRUE`, the people of each year are spread evenly over
#' it and discounted continuously at the rate `discount`, as the voi
#' package's `pop_voi()` and `enbs()` do:
#' \deqn{\sum_{k=1}^{years} n_k \int_{k-1}^{k} e^{-discount \, t} dt}{
#' sum over k = 1, ..., years of n[k] times the integral from k - 1 to k of
#' exp(-discount t)}
#' which is `per_year * (1 - exp(-discount * years)) / discount` for the same
#' number each year (and `per_year * years` at a rate of 0): about 2% fewer
#' people over 10 years at 3.5% (388,124 rather than 395,954 for 46,000 a
#' year).
#'
#' @param per_year Number of people who would be treated each year: one
#'   number, or one per year (to allow for a growing uptake, for example).
#' @param years Number of years the decision applies (often 10 to 20), a
#'   whole number from 1 to 1,000.
#' @param discount Discount rate per year, e.g. `0.035` for 3.5%.
#' @param continuous `TRUE` to discount continuously, as the voi package
#'   does, rather than once a year (`FALSE`, the default).
#'
#' @return One number.
#' @references Rothery C, Strong M, Koffijberg HE, et al. Value of
#'   information analytical methods: report 2 of the ISPOR Value of
#'   Information Analysis Emerging Good Practices Task Force. Value Health.
#'   2020;23(3):277-286. \doi{10.1016/j.jval.2020.01.004}
#' @seealso [pex_evpi()], [pex_evppi()]
#' @export
#'
#' @examples
#' pex_population(1000, years = 10, discount = 0.035)
#' pex_population(c(500, 800, 1000, 1000, 1000), years = 5)
#' # As voi's pop_voi(): 388,124 people
#' pex_population(46000, years = 10, continuous = TRUE)
pex_population <- function(per_year, years, discount = 0.035, continuous = FALSE) {
  if (!is.numeric(years) || length(years) != 1L || !is.finite(years) ||
      years < 1 || years > 1000 || years != round(years)) {
    stop("pex_population(): 'years' must be a whole number from 1 to 1,000.",
         call. = FALSE)
  }
  if (!is.numeric(per_year) || !length(per_year) %in% c(1L, years) ||
      !all(is.finite(per_year)) || any(per_year < 0)) {
    stop("pex_population(): 'per_year' must be one number of 0 or more, or one ",
         "per year (", years, ").", call. = FALSE)
  }
  if (!is.numeric(discount) || length(discount) != 1L || !is.finite(discount) ||
      discount < 0) {
    stop("pex_population(): 'discount' must be a number of 0 or more.", call. = FALSE)
  }
  if (!isTRUE(continuous) && !isFALSE(continuous)) {
    stop("pex_population(): 'continuous' must be TRUE or FALSE.", call. = FALSE)
  }
  n <- rep_len(per_year, years)
  start <- seq_len(years) - 1L
  if (!continuous) return(sum(n / (1 + discount)^start))
  if (discount == 0) return(sum(n))
  # The integral over year k is exp(-r (k - 1)) (1 - exp(-r)) / r; expm1()
  # keeps its digits at small rates.
  sum(n * exp(-discount * start)) * -expm1(-discount) / discount
}

.pex_check_population <- function(population, fn) {
  if (!is.numeric(population) || length(population) != 1L ||
      !is.finite(population) || population < 0) {
    stop(fn, "(): 'population' must be a number of 0 or more.", call. = FALSE)
  }
}

# Multiplies the per-person values of information in `column`, their
# standard errors (a column `se`) and the EVPI and EVPPI that an EVPPI or
# EVSI result carries by the population, and records it.
.pex_voi_population <- function(x, column, population) {
  x[[column]] <- x[[column]] * population
  if (!is.null(x[["se"]])) x[["se"]] <- x[["se"]] * population
  if (!is.null(attr(x, "evpi"))) attr(x, "evpi") <- attr(x, "evpi") * population
  if (!is.null(attr(x, "evppi"))) attr(x, "evppi") <- attr(x, "evppi") * population
  attr(x, "population") <- population
  x
}

.pex_assert_psa <- function(psa) {
  if (!inherits(psa, "pex_psa")) {
    stop("'psa' must be a pex_psa object from pex_run_psa() or pex_psa().", call. = FALSE)
  }
}

# Stops `fn` unless `seed` is NULL or a seed for set.seed().
.pex_check_seed <- function(seed, fn) {
  if (!is.null(seed) &&
      (!is.numeric(seed) || length(seed) != 1L || !is.finite(seed) || seed != round(seed) ||
       abs(seed) > .Machine$integer.max)) {
    stop(fn, "(): 'seed' must be NULL or a whole number between -2147483647 and ",
         "2147483647.", call. = FALSE)
  }
}

# A function that puts the session's random number state back as it is now,
# or removes the state if there is none, for on.exit().
.pex_keep_random <- function() {
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old <- if (had) get(".Random.seed", envir = globalenv(), inherits = FALSE)
  function() {
    if (had) {
      assign(".Random.seed", old, envir = globalenv())
    } else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) {
      rm(".Random.seed", envir = globalenv())
    }
  }
}

# Sets the random numbers to `seed`, skips `skip` uniforms (those the PSA
# drew), a million at a time, and returns the state there.
.pex_seed_past <- function(seed, skip) {
  set.seed(seed)
  while (skip > 0) {
    k <- min(skip, 1e6)
    stats::runif(k)
    skip <- skip - k
  }
  get(".Random.seed", envir = globalenv())
}

#' Expected value of partial perfect information
#'
#' Estimates, for each parameter or group of parameters, the expected value
#' of partial perfect information (EVPPI) per person: how much removing the
#' uncertainty in that parameter alone, or in the parameters of the group
#' together, would be worth at one willingness-to-pay threshold. It shows
#' which parameters most deserve further research; a group answers what a
#' study that measures several parameters at once would be worth, which the
#' EVPPIs of its parameters do not (they do not add up). The EVPI (all
#' parameters at once) is the most any parameter or group can be worth.
#'
#' The estimates use the PSA samples only, with the regression method of
#' Strong, Oakley and Brennan (2014): each strategy's incremental net benefit
#' against the comparator is regressed on the parameter, and the fitted
#' values estimate the expected net benefit given the parameter. The EVPPI is
#' the mean of the best fitted value minus the best mean. The regression is a
#' penalized cubic regression spline with 10 knots at evenly spaced distinct
#' values of the parameter, or a straight line, whichever has the lower
#' generalized cross-validation score. The score has a factor of 1.4 on the
#' degrees of freedom so the fit does not follow noise; the spline is the one
#' of `mgcv::gam(y ~ s(x, bs = "cr"), method = "GCV.Cp", gamma = 1.4)` with
#' the same knots. A parameter spread over many orders of magnitude has its
#' spline built on its ranks, and one with fewer than four distinct values (a
#' fixed one) uses the mean at each value.
#'
#' A group of two to four parameters is regressed on the tensor product of
#' the parameters' splines, as the voi package does: the spline of
#' `mgcv::gam(y ~ te(x1, x2, bs = "cr", k = 5), method = "GCV.Cp",
#' gamma = 1.4)`, with 5 knots per parameter (4 for four parameters) and one
#' penalty per parameter. It has many more coefficients, so a group needs at
#' least 50 PSA samples for two parameters, 250 for three and 512 for four;
#' four parameters take a few seconds per strategy. Parameters without
#' uncertainty in the PSA (fixed ones) are left out of a group: they change
#' nothing.
#'
#' A group of five or more parameters, which would need too many
#' coefficients, is estimated by Gaussian process regression (Strong, Oakley
#' and Brennan 2014), as voi's `evppi(method = "gp")` does: the incremental
#' net benefit is a linear function of the parameters plus a Gaussian
#' process with squared exponential correlations and a nugget, each
#' parameter rescaled to 0 to 1. The correlation lengths and the nugget are
#' at their posterior mode, with voi's priors, found by Nelder-Mead on the
#' first min(30 x parameters, 250) samples. The fit uses the first 5,000
#' samples at most, as its cost grows with the cube of their number. With
#' 1,000 samples, a group of five takes a few seconds per strategy and one of
#' a dozen up to a minute, as the search for the correlation lengths grows
#' with the number of parameters; 5,000 samples add about 15 seconds. With
#' more samples, the EVPPI of such a group comes from the first 5,000 and the
#' EVPI (attribute `evpi`) from all of them. Such a group needs at least 512
#' samples and has at most 100 parameters.
#'
#' The estimates vary with the samples, most when the EVPPI comes from a few
#' samples in a tail of the parameter's distribution, and can then even
#' exceed the EVPI, which the true values cannot, or put a group below one of
#' its parameters: use several thousand samples. The app and [pex_report()]
#' say when an estimate is more than 1% above the EVPI or a group's is more
#' than 1% below that of one of its parameters.
#'
#' With `se = TRUE`, each estimate has a standard error, as voi's
#' `evppi(se = TRUE)` gives for its regressions by mgcv, following Strong,
#' Oakley and Brennan (2014): for each strategy, 1,000 sets of the regression's
#' coefficients are drawn from their approximate posterior, normal with the
#' fitted coefficients as mean and the covariance of mgcv's `vcov()` for the
#' fit's penalties (the residual variance times the inverse of the penalized
#' cross-products), independently for each strategy; each set gives fitted
#' values and their EVPPI, and the standard error is the standard deviation of
#' the 1,000 EVPPIs. It shows how precisely the samples determine the
#' regressions, not the estimates' tendency to be too high when few samples
#' change the decision, nor any doubt about the form of the regression: an
#' estimate can be two standard errors above the true value. A parameter without
#' uncertainty in the PSA has a standard error of 0, and a group of five or more
#' (a Gaussian process) has none (`NA`). With a seed, the draws of each
#' parameter or group start again from the same point of the seeded random
#' numbers, past the PSA's own uniforms, so that a standard error does not
#' depend on the other estimates and its draws do not depend on the samples; the
#' session's random number state is restored afterwards. Samples drawn in R and
#' made a PSA by [pex_psa()] may have taken more uniforms than are skipped (see
#' its `seed`): the draws are then independent of them only with a seed other
#' than theirs. A standard error itself varies by about 2% with the draws.
#'
#' @param psa A `pex_psa` object from [pex_run_psa()] or [pex_psa()].
#' @param wtp Willingness-to-pay threshold; defaults to the model setting.
#' @param parameters Names of the parameters, one EVPPI each; or a list
#'   whose elements are a parameter's name or the names of a group of
#'   parameters, labeled by the list's names (an unnamed group by its
#'   parameters joined with " + "). By default every parameter with a
#'   distribution, then every usable group of the model's
#'   `parameter_groups` that the PSA has enough samples for.
#' @inheritParams pex_evpi
#' @param seed Random seed of the draws of the standard errors; by default
#'   the PSA's. `NULL` continues the session's random numbers.
#' @param se Whether to estimate the standard error of each EVPPI: `TRUE` or
#'   `FALSE`.
#' @param method `"regression"` (the default, above), `"linear"`, a linear
#'   regression of the incremental net benefit on the parameters of each
#'   group, fast but blind to curvature and interactions, `"binning"`, for
#'   single parameters, Strong and Oakley's (2013) estimate: the samples
#'   sorted by the parameter and cut into `bins` groups of equal size, each
#'   group's mean net benefit taking the place of the regression's fitted
#'   values (items 171), or one of three other regressions (item 148):
#'   `"mars"`, multivariate adaptive regression splines (Friedman 1991), with
#'   hinge functions of the parameters and their pairwise products chosen by
#'   generalized cross-validation; `"bart"`, Bayesian additive regression trees
#'   (Chipman, George and McCulloch 2010), the posterior mean of a sum of 50
#'   trees after 250 draws of burn-in and 500 kept, from the first 3,000
#'   samples, its draws from `seed`; and `"inla"`, the INLA-SPDE approach of
#'   Heath, Manolopoulou and Baio (2016), suited to large groups: the
#'   parameters projected onto two dimensions by principal fitted components,
#'   then a Gaussian random field of Matern smoothness fitted as an SPDE on a
#'   grid, with its hyperparameters at their highest marginal likelihood. None
#'   of these gives standard errors.
#' @param bins For `method = "binning"`, the number of groups; by default
#'   the square root of the number of samples, rounded.
#'
#' A name in `parameters` can also be a calculation that does not change over
#' the cycles, such as a relative effect built from several parameters: its
#' value in each sample is computed from the sample's parameters, and its
#' EVPPI is the value of learning it, whatever the parameters behind it
#' (item 173).
#'
#' @return A data frame with `parameter` (the parameter or the group's
#'   label), `description` (a group's parameters), `n_parameters`, `evppi`
#'   (per person times `population`) and, with `se = TRUE`, `se` (its
#'   standard error, times `population`; `NA` for a group of five or more),
#'   the largest EVPPI first, with attributes `wtp`, `evpi` (the EVPI at the
#'   same threshold, times `population`) and `population`.
#' @references Strong M, Oakley JE, Brennan A. Estimating multiparameter
#'   partial expected value of perfect information from a probabilistic
#'   sensitivity analysis sample: a nonparametric regression approach. Med
#'   Decis Making. 2014;34(3):311-326. \doi{10.1177/0272989X13505910}
#'
#'   Strong M, Oakley JE. An efficient method for computing single-parameter
#'   partial expected value of perfect information. Med Decis Making.
#'   2013;33(6):755-766. \doi{10.1177/0272989X12465123}
#' @seealso [pex_evpi()], [pex_plot_evppi()]
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 5000, seed = 1)
#' pex_evppi(psa)
#' # A group of parameters, near the ICER, where the decision is uncertain
#' pex_evppi(psa, wtp = 6300,
#'           parameters = list("rr_comb", "c_med_A",
#'                             Costs = c("c_med_A", "c_med_B", "c_med_C")))
#' # With the standard errors of the estimates
#' pex_evppi(psa, wtp = 6300, parameters = c("rr_comb", "c_med_A"), se = TRUE)
pex_evppi <- function(psa, wtp = NULL, parameters = NULL, population = 1, seed = psa$seed,
                      se = FALSE, method = c("regression", "linear", "binning", "mars", "bart",
                                             "inla"), bins = NULL) {
  .pex_assert_psa(psa)
  .pex_check_population(population, "pex_evppi")
  if (!isTRUE(se) && !isFALSE(se)) {
    stop("pex_evppi(): 'se' must be TRUE or FALSE.", call. = FALSE)
  }
  method <- match.arg(method)
  if (method != "regression" && se) {
    stop("pex_evppi(): standard errors come with the regression method only.", call. = FALSE)
  }
  if (!is.null(bins) && !(is.numeric(bins) && length(bins) == 1L && bins >= 2 &&
                          bins == round(bins))) {
    stop("pex_evppi(): 'bins' must be a whole number of groups, 2 or more.", call. = FALSE)
  }
  # Only the standard errors use the seed: the PSA's, which pex_run_psa()
  # takes as set.seed() does, is checked only for them.
  if (se || !missing(seed)) .pex_check_seed(seed, "pex_evppi")
  model <- psa$model
  wtp <- wtp %||% model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp) || wtp < 0) {
    stop("pex_evppi(): 'wtp' must be a number of at least 0.", call. = FALSE)
  }
  n <- nrow(psa$cost)
  if (is.null(parameters)) parameters <- .pex_evppi_targets(model, n)$targets
  if (!is.character(parameters) &&
      !(is.list(parameters) && all(vapply(parameters, is.character, logical(1))))) {
    stop("pex_evppi(): 'parameters' must be parameter names, or a list of names ",
         "and groups of names.", call. = FALSE)
  }
  # A vector of names is one parameter per name, labeled by itself.
  if (is.character(parameters)) parameters <- as.list(unname(parameters))
  groups <- lapply(parameters, unique)
  if (any(lengths(groups) == 0L)) {
    stop("pex_evppi(): every group in 'parameters' needs a parameter.", call. = FALSE)
  }
  p <- model$parameters
  calcs <- intersect(setdiff(unlist(groups), p$name), model$calculations$name)
  unknown <- setdiff(unlist(groups), c(p$name, calcs))
  if (length(unknown) > 0L) {
    stop("pex_evppi(): ", paste(.pex_q(unknown), collapse = ", "),
         if (length(unknown) == 1L) " is not a parameter" else " are not parameters",
         if (.pex_psa_from_samples(psa)) " of the PSA." else " of the model.", call. = FALSE)
  }
  if (method == "binning" && any(lengths(groups) > 1L)) {
    stop("pex_evppi(): the binning method is for single parameters; use another method for ",
         "groups.", call. = FALSE)
  }
  # The samples of the parameters, and the values of the calculations named
  # (item 173).
  inputs <- psa$params
  if (length(calcs) > 0L) inputs <- cbind(inputs, .pex_psa_calculations(psa, calcs, "pex_evppi"))
  labels <- names(parameters) %||% character(length(groups))
  unnamed <- is.na(labels) | !nzchar(labels)
  labels[unnamed] <- vapply(groups[unnamed], paste, "", collapse = " + ")
  nmb <- wtp * psa$qaly - psa$cost
  ic <- match(.pex_comparator(model), psa$strategies)
  inb <- nmb[, -ic, drop = FALSE] - nmb[, ic]
  # With a seed, the draws of each standard error start again from one state,
  # past the PSA's uniforms and the draws of its sets of samples, so that they
  # depend neither on the other estimates nor on the PSA's samples.
  start <- NULL
  if (se && !is.null(seed)) {
    restore <- .pex_keep_random()
    on.exit(restore(), add = TRUE)
    start <- .pex_seed_past(seed, .pex_psa_draws(psa, model))
  }
  if (method == "bart" && !is.null(seed)) {
    restore_bart <- .pex_keep_random()
    on.exit(restore_bart(), add = TRUE)
  }
  values <- vapply(seq_along(groups), function(i) {
    xs <- inputs[, .pex_evppi_varying(inputs, groups[[i]]), drop = FALSE]
    d <- ncol(xs)
    fit <- if (method == "linear") {
      .pex_linear_fit(xs, inb)
    } else if (method == "mars") {
      .pex_mars_fit(xs, inb)
    } else if (method == "bart") {
      # Each group's trees from the same seeded random numbers (item 148).
      if (!is.null(seed)) set.seed(seed)
      .pex_bart_fit(xs, inb)
    } else if (method == "inla") {
      .pex_spde_fit(xs, inb)
    } else if (method == "binning") {
      .pex_binned_fit(if (d == 1L) xs[, 1L] else numeric(n), inb, bins)
    } else if (d <= 1L) {
      .pex_smooth_fit(if (d == 1L) xs[, 1L] else numeric(n), inb, posterior = se)
    } else {
      label <- .pex_q(labels[i])
      if (n < .pex_group_samples(d)) {
        stop("pex_evppi(): the EVPPI of ", label, " (", d, " parameters) needs a PSA of ",
             "at least ", .pex_group_samples(d), " samples",
             if (d > 4L) ", as for a group of four", "; this one has ", n, ".",
             call. = FALSE)
      }
      # The splines need as many distinct values as knots; the Gaussian
      # process does not.
      if (d <= 4L) {
        few <- apply(xs, 2L, \(v) length(unique(v))) < .pex_group_knots(d)
        if (any(few)) {
          stop("pex_evppi(): ", .pex_q(colnames(xs)[few][1L]), " takes fewer than ",
               .pex_group_knots(d), " different values in the PSA, too few for the ",
               "EVPPI of ", label, ".", call. = FALSE)
        }
      }
      tryCatch(if (d <= 4L) .pex_tensor_fit(xs, inb, posterior = se) else .pex_gp_fit(xs, inb),
               error = function(e) {
        stop("pex_evppi(): the EVPPI of ", label, " cannot be estimated: ",
             conditionMessage(e), ".", call. = FALSE)
      })
    }
    # Expected incremental net benefit given the parameters, the comparator's
    # being 0, for each sample of the fit (the first 5,000 for a Gaussian
    # process).
    g <- cbind(0, fit)
    rows <- nrow(g)
    best <- g[cbind(seq_len(rows), max.col(g, ties.method = "first"))]
    # Never negative but for rounding: the mean of the row maxima is at least
    # the largest column mean.
    evppi <- max(sum(best) / rows - max(colSums(g)) / rows, 0)
    # A Gaussian process gives no posterior: its standard error is NA.
    if (!se || is.null(attr(fit, "posterior"))) return(c(evppi, NA_real_))
    if (!is.null(start)) assign(".Random.seed", start, envir = globalenv())
    c(evppi, .pex_voi_se(fit, attr(fit, "posterior")))
  }, numeric(2))
  single <- lengths(groups) == 1L
  description <- vapply(groups, paste, "", collapse = ", ")
  one <- unlist(groups[single])
  description[single] <- ifelse(one %in% p$name, p$description[match(one, p$name)],
                                model$calculations$description[
                                  match(one, model$calculations$name)])
  out <- data.frame(parameter = labels, description = description,
                    n_parameters = lengths(groups), evppi = values[1L, ])
  if (se) out$se <- values[2L, ]
  out <- out[order(-out$evppi), , drop = FALSE]
  rownames(out) <- NULL
  attr(out, "wtp") <- wtp
  attr(out, "evpi") <- pex_evpi(psa, wtp)$evpi
  .pex_voi_population(out, "evppi", population)
}

#' The EVPPI over a range of thresholds
#'
#' Estimates the EVPPI of each parameter or group with [pex_evppi()] at each
#' willingness-to-pay threshold of `wtp` (D246), so that its value at a
#' threshold is the one [pex_evppi()] gives there. The value of learning a
#' parameter is highest where the decision is most uncertain, near the
#' thresholds at which the optimal strategy changes, and it can rank the
#' parameters differently at different thresholds.
#'
#' Each threshold fits the regressions again: with many parameters, groups of
#' five or more (fitted by Gaussian process regression) and many thresholds it
#' can take minutes; give the parameters of interest in `parameters`.
#'
#' @inheritParams pex_evppi
#' @param wtp The thresholds, two or more of at least 0; by default 11 from 0
#'   to three times the model's threshold.
#'
#' @return A data frame of class `pex_evppi_curve` with a row per threshold
#'   and parameter (or group): `wtp`, `parameter`, `description`,
#'   `n_parameters`, `evppi` and, with `se = TRUE`, `se`, as [pex_evppi()]
#'   gives them, with attributes `evpi` (the EVPI at each threshold, as
#'   [pex_evpi()] gives it) and `population`.
#' @seealso [pex_evppi()], [pex_plot_evppi_curve()]
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 1000, seed = 1)
#' curve <- pex_evppi_curve(psa, wtp = seq(0, 15000, 2500),
#'                          parameters = c("rr_comb", "c_med_A", "c_med_C"))
#' head(curve)
#' pex_plot_evppi_curve(curve)
pex_evppi_curve <- function(psa, wtp = NULL, parameters = NULL, population = 1,
                            seed = psa$seed, se = FALSE) {
  .pex_assert_psa(psa)
  if (is.null(wtp)) {
    base <- psa$model$settings$wtp
    if (!is.numeric(base) || length(base) != 1L || !is.finite(base) || base <= 0) {
      stop("pex_evppi_curve(): give the thresholds in 'wtp'.", call. = FALSE)
    }
    wtp <- seq(0, 3 * base, length.out = 11L)
  }
  if (!is.numeric(wtp) || anyNA(wtp) || any(!is.finite(wtp) | wtp < 0) ||
      length(unique(wtp)) < 2L) {
    stop("pex_evppi_curve(): 'wtp' must be two or more thresholds of at least 0.",
         call. = FALSE)
  }
  wtp <- sort(unique(wtp))
  rows <- lapply(wtp, function(w) {
    e <- pex_evppi(psa, w, parameters, population, seed, se)
    data.frame(wtp = w, as.data.frame(unclass(e), stringsAsFactors = FALSE))
  })
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  structure(out, evpi = pex_evpi(psa, wtp, population), population = population,
            class = c("pex_evppi_curve", "data.frame"))
}

# The values in each sample of a PSA of the calculations `names` (item 173),
# computed from the samples' parameters at the first cycle; a calculation
# whose value differs in the second, third, middle or last cycle has no single
# value per sample and is refused.
.pex_psa_calculations <- function(psa, names, fn) {
  model <- psa$model
  P <- psa$params
  values <- as.list(as.data.frame(P[, intersect(colnames(P), model$parameters$name),
                                    drop = FALSE]))
  at <- function(cycle) {
    env <- .pex_base_env(model, cycle, values)
    vapply(names, function(nm) {
      v <- get0(nm, envir = env, inherits = FALSE)
      if (is.null(v) || !is.numeric(v)) {
        stop(fn, "(): the calculation ", .pex_q(nm), " cannot be computed from the PSA's ",
             "samples.", call. = FALSE)
      }
      rep_len(as.numeric(v), nrow(P))
    }, numeric(nrow(P)))
  }
  first <- matrix(at(1L), nrow(P), length(names), dimnames = list(NULL, names))
  if (!identical(model$type, "decision_tree")) {
    last <- max(2L, as.integer(model$settings$n_cycles %||% 2L))
    for (cycle in unique(c(2L, 3L, round(last / 2), last))) {
      later <- matrix(at(cycle), nrow(P), length(names))
      moved <- which(colSums(abs(later - first) > 1e-12 * pmax(1, abs(first))) > 0)
      if (length(moved) > 0L) {
        stop(fn, "(): the calculation ", .pex_q(names[moved[1L]]), " changes over the ",
             "cycles, so it has no single value in each sample.", call. = FALSE)
      }
    }
  }
  first
}

# The EVPPI's fitted values by a linear regression of each column of `y` on
# `xs` (item 171).
.pex_linear_fit <- function(xs, y) {
  X <- cbind(1, as.matrix(xs))
  X <- X[, c(TRUE, apply(X[, -1L, drop = FALSE], 2L, stats::sd) > 0), drop = FALSE]
  fit <- stats::lm.fit(X, as.matrix(y))
  as.matrix(y) - fit$residuals
}

# Strong and Oakley's (2013) single-parameter EVPPI (item 171): the samples
# sorted by `x` and cut into `bins` groups of (nearly) equal size, each
# sample's fitted value its group's mean of each column of `y`.
.pex_binned_fit <- function(x, y, bins = NULL) {
  y <- as.matrix(y)
  n <- length(x)
  bins <- min(bins %||% round(sqrt(n)), n)
  group <- integer(n)
  group[order(x)] <- ceiling(seq_len(n) * bins / n)
  means <- rowsum(y, group) / as.vector(table(group))
  means[match(group, as.integer(rownames(means))), , drop = FALSE]
}

# The parameters of `group` whose samples in `params` (a PSA's) vary: the
# EVPPI is regressed on these alone, so a group of five or more parameters
# of which four or fewer vary has splines, not a Gaussian process.
.pex_evppi_varying <- function(params, group) {
  group[apply(params[, group, drop = FALSE], 2L, \(v) any(v != v[1L]))]
}

# The default targets of pex_evppi(): every parameter with a distribution,
# then the model's usable groups that n PSA samples are enough for.
# `left_out` lists the groups that need more samples.
.pex_evppi_targets <- function(model, n) {
  p <- model$parameters
  groups <- .pex_parameter_groups(model)$groups
  need <- .pex_group_samples(unname(lengths(groups)))
  enough <- n >= need
  list(targets = c(as.list(p$name[p$dist != "fixed"]), groups[enough]),
       left_out = data.frame(group = names(groups)[!enough],
                             parameters = unname(lengths(groups)[!enough]),
                             samples = need[!enough]))
}

#' Expected value of sample information
#'
#' Estimates the expected value of sample information (EVSI) per person: how
#' much a study of a given design would be worth at one willingness-to-pay
#' threshold, for each of several numbers of people in it. A study learns
#' less about its parameters than perfect information would, so its EVSI
#' lies between 0 and the EVPPI of those parameters, which it approaches as
#' the study grows. Times the population, it is the most such a study could
#' be worth: the first step towards choosing its size.
#'
#' The EVSI is estimated from the PSA alone, with no new runs of the model,
#' by the regression of Strong et al. (2015), the default of the voi
#' package's `evsi()`. For each PSA sample, the study's data are simulated
#' from the sample's parameter values and summed up in a statistic that
#' holds all their information; each strategy's incremental net benefit
#' against the comparator is regressed on the statistic as in [pex_evppi()]
#' (on two statistics as on a group of two parameters); and the EVSI is the
#' mean of the largest fitted net benefit (the comparator's being 0) minus
#' the largest mean net benefit. The designs are voi's built-in studies:
#' * `"binary"`: `n` people, each with an event of probability `p` (one
#'   parameter whose PSA values are between 0 and 1); the statistic is the
#'   number with the event, binomial with size `n` and probability `p`.
#' * `"trial_binary"`: two groups of `n` people, with probabilities `p1` and
#'   `p2` (two such parameters); the statistics are the numbers with the
#'   event in each group. The regression on both needs five distinct values
#'   of each, which a small study of a rare event may not give: when the
#'   count with fewer values (the first group's on a tie) takes fewer than
#'   five, the net benefit is regressed on the other count separately for
#'   each of its values.
#' * `"normal_known"`: `n` observations, each normal with mean `theta` (one
#'   parameter) and standard deviation `sd`; the statistic is their mean,
#'   normal with mean `theta` and standard deviation `sd / sqrt(n)`.
#' * `"trial_normal"`: two groups of `n` observations, normal with means
#'   `theta1` and `theta2` (two parameters) and the same standard deviation
#'   `sd`; the statistics are the two means, regressed on as on a group of two
#'   parameters (D247).
#' * `"poisson"`: events at a rate `lambda` per year (one parameter whose PSA
#'   values are at least 0) among `n` people followed for `followup` years
#'   each; the statistic is the number of events, Poisson with mean
#'   `n * followup * lambda`: a study of a rate over person-years, such as of
#'   exacerbations or of an event rare enough that few people leave the study
#'   by having it (D247).
#' * `"gamma_known"`: `n` observations, each gamma with mean `theta` (one
#'   parameter whose PSA values are above 0) and standard deviation `sd`, such
#'   as costs; the statistic is their mean, gamma with shape
#'   `n * theta^2 / sd^2` and rate `n * theta / sd^2` (D247).
#' * `"survival"`: the time to an event of `n` people followed for
#'   `followup` years each, at a constant rate `lambda` per year (one
#'   parameter whose PSA values are above 0); the statistic is the estimated
#'   log rate, normal with mean `log(lambda)` and variance `1 / d`, where
#'   `d = n * (1 - exp(-lambda * followup))` is the number of events expected
#'   (the large-sample distribution of the exponential model's estimate)
#'   (D296).
#' * `"trial_survival"`: a trial of two groups of `n` people followed for
#'   `followup` years, the comparator's group with an event rate `rate` per
#'   year and the other with a hazard ratio `hr` against it (one parameter
#'   whose PSA values are above 0); the statistic is the estimated log hazard
#'   ratio, normal with mean `log(hr)` and variance `1 / d0 + 1 / d1`, with
#'   `d0` and `d1` the events expected in each group (D296). Both survival
#'   designs need some events in each group: with fewer than about ten
#'   expected, the normal approximation is rough.
#'
#' The statistics come from uniform random numbers by inverse CDF,
#' `qbinom(u, n, p)`, `theta + sd / sqrt(n) * qnorm(u)`, `qpois()` and
#' `qgamma()`, with the same uniforms for every `n`, so that the EVSI changes
#' smoothly with the size.
#' The uniforms follow the PSA's own: after `set.seed(seed)`, as many are
#' skipped as the PSA has samples times parameters, plus those that drew the
#' rows of its sets of samples, so the study's data are independent of the
#' parameters' values, and the session's random number state is restored
#' afterwards. With `seed = NULL` they continue the session's random numbers
#' instead. Samples drawn in R and made a PSA by [pex_psa()] may have taken
#' more uniforms (two per draw of [stats::rnorm()], for one): the study's
#' data are then independent of them only with a seed other than theirs.
#'
#' As for the EVPPI, the estimates vary with the samples and tend to be too
#' high, most when few samples change the best strategy or a small study of
#' a rare event gives counts with few values: an estimate can then be far
#' too high, fall as the study grows or exceed the EVPPI, which true values
#' cannot. Use more samples until the EVSI rises with the size of the study
#' and stays below the EVPPI. With 5,000 samples of `pex_example("thr")`
#' (seed 12345) at 2,200 per QALY, a binary study of 25 people of `omrPTHR`,
#' a risk of 2% on average, gives 1.12 per person; three PSAs of 50,000 give
#' 0.03 to 0.21.
#'
#' With `se = TRUE`, each size's EVSI has a standard error, as voi's
#' `evsi(se = TRUE)` gives for its regressions by mgcv: 1,000 draws of each
#' strategy's regression coefficients from their approximate posterior, as for
#' the EVPPI (see [pex_evppi()]), each giving an EVSI; the standard error is
#' their standard deviation. A trial's fits for each value of one count share
#' one residual variance, as one model would. It shows how precisely the samples
#' determine the regression, not the estimates' bias: in the example above, the
#' study of 25 people gives 1.12 with a standard error of 0.46. The draws of
#' each size start again from the same point of the seeded random numbers, past
#' the study's uniforms.
#'
#' A study of one's own design (item 233) is a function of `inputs`, a data
#' frame of the PSA's samples of every parameter (a row per sample), and `n`,
#' the people in the study, that simulates the study's data for each sample
#' and returns their summary: a number per sample, or a matrix of two
#' columns, such as the events in each group of a trial. Its EVSI is then
#' estimated by the regression of the net benefits on that summary, as for
#' the designs above. The function draws its own random numbers, which start
#' at the same point for every size with a `seed`, so that the EVSI changes
#' smoothly with the size; only the regression method takes it.
#'
#' @param psa A `pex_psa` object from [pex_run_psa()] or [pex_psa()].
#' @param parameters Names of the parameters the study informs: two for
#'   `"trial_binary"` and `"trial_normal"`, one for the other designs given
#'   by name, and one or more for a design of one's own.
#' @param design The study: `"binary"`, `"trial_binary"`, `"normal_known"`,
#'   `"trial_normal"`, `"poisson"`, `"gamma_known"`, `"survival"` or
#'   `"trial_survival"`, or a function of `inputs` and `n` for a study of
#'   one's own design (see Details).
#' @param n Numbers of people in the study (in each group for the two
#'   trials), whole numbers of at least 1.
#' @param sd For `"normal_known"`, `"trial_normal"` and `"gamma_known"`
#'   only: the standard deviation of one observation, a number above 0.
#' @param wtp Willingness-to-pay threshold; defaults to the model setting.
#' @param seed Random seed of the study's data and of the draws of the
#'   standard errors; by default the PSA's. `NULL` continues the session's
#'   random numbers.
#' @param se Whether to estimate the standard error of each size's EVSI:
#'   `TRUE` or `FALSE`.
#' @param followup For `"poisson"`, `"survival"` and `"trial_survival"`
#'   only: the years each person is followed, a number above 0; 1 by default.
#' @param rate For `"trial_survival"` only: the event rate per year in the
#'   comparator's group, a number above 0.
#' @inheritParams pex_evpi
#'
#' @return A data frame with `n` (the distinct numbers of people, in
#'   increasing order), `evsi` (per person times `population`) and, with
#'   `se = TRUE`, `se` (its standard error, times `population`), with
#'   attributes `wtp`, `evpi` and `evppi` (the EVPI and the EVPPI of
#'   `parameters` together, at the same threshold, times `population`),
#'   `population`, `design`, `parameters`, `sd` (`NULL` for the designs
#'   without one), `followup` (`NULL` but for the designs with one), `rate`
#'   (`NULL` but for `"trial_survival"`) and `seed`.
#' @references Strong M, Oakley JE, Brennan A, Breeze P. Estimating the
#'   expected value of sample information using the probabilistic
#'   sensitivity analysis sample: a fast, nonparametric regression-based
#'   method. Med Decis Making. 2015;35(5):570-583.
#'   \doi{10.1177/0272989X15575286}
#' @seealso [pex_evppi()], [pex_plot_evsi()]; [pex_report()] and
#'   [pex_methods()] take the result with the PSA it was estimated from.
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("thr"), n_sim = 2000, seed = 1)
#' # A study of the utility after a successful operation, near the ICER,
#' # where the decision is uncertain
#' ev <- pex_evsi(psa, "u_successP", "normal_known", sd = 0.2, wtp = 2200)
#' ev
#' pex_plot_evsi(ev, currency = "GBP")
pex_evsi <- function(psa, parameters, design = c("binary", "trial_binary", "normal_known",
                                                 "trial_normal", "poisson", "gamma_known",
                                                 "survival", "trial_survival"),
                     n = c(10, 25, 50, 100, 250, 500, 1000), sd = NULL, wtp = NULL,
                     population = 1, seed = psa$seed, se = FALSE, followup = NULL,
                     rate = NULL,
                     method = c("regression", "importance", "gaussian", "moment_matching"),
                     n_datasets = 1000L, q = 30L, n_inner = 1000L) {
  .pex_assert_psa(psa)
  # A study of one's own design (item 233): a function that simulates its
  # data's summary for each sample.
  own_design <- if (is.function(design)) design
  design <- if (is.null(own_design)) .pex_match_arg(design, "design", "pex_evsi") else "own"
  method <- .pex_match_arg(method, "evsi_method", "pex_evsi")
  if (!is.null(own_design) && method != "regression") {
    stop("pex_evsi(): a study of one's own design takes the regression method only.",
         call. = FALSE)
  }
  if (method != "regression" && se) {
    stop("pex_evsi(): standard errors are for the regression method only.", call. = FALSE)
  }
  if (method == "gaussian" && .pex_evsi_groups[[design]] != 1L) {
    stop("pex_evsi(): the Gaussian approximation is for the designs of one parameter.",
         call. = FALSE)
  }
  if (method == "moment_matching" &&
      (.pex_psa_from_samples(psa) || isTRUE(psa$model$type == "des"))) {
    stop("pex_evsi(): moment matching runs the model again, so it needs the PSA of a cohort ",
         "model run by pex_run_psa().", call. = FALSE)
  }
  n_datasets <- .pex_check_n(n_datasets, "n_datasets", max = 1e5)
  q <- .pex_check_n(q, "q", max = 1000)
  n_inner <- .pex_check_n(n_inner, "n_inner", max = 1e5)
  .pex_check_population(population, "pex_evsi")
  if (!isTRUE(se) && !isFALSE(se)) {
    stop("pex_evsi(): 'se' must be TRUE or FALSE.", call. = FALSE)
  }
  model <- psa$model
  wtp <- wtp %||% model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp) || wtp < 0) {
    stop("pex_evsi(): 'wtp' must be a number of at least 0.", call. = FALSE)
  }
  if (!is.numeric(n) || length(n) == 0L || any(!is.finite(n)) || any(n < 1) ||
      any(n != round(n))) {
    stop("pex_evsi(): 'n' must be one or more whole numbers of at least 1.", call. = FALSE)
  }
  n <- sort(unique(as.numeric(n)))
  if (design %in% .pex_evsi_sd_designs) {
    if (!is.numeric(sd) || length(sd) != 1L || !is.finite(sd) || sd <= 0) {
      stop("pex_evsi(): the design ", .pex_q(design), " needs 'sd', the standard deviation ",
           "of one observation, a number above 0.", call. = FALSE)
    }
  } else if (!is.null(sd)) {
    stop("pex_evsi(): 'sd' is only for the designs ", .pex_and(.pex_q(.pex_evsi_sd_designs)),
         ".", call. = FALSE)
  }
  if (design %in% .pex_evsi_followup_designs) {
    followup <- followup %||% 1
    if (!is.numeric(followup) || length(followup) != 1L || !is.finite(followup) ||
        followup <= 0) {
      stop("pex_evsi(): 'followup' must be the years each person is followed, a number ",
           "above 0.", call. = FALSE)
    }
  } else if (!is.null(followup)) {
    stop("pex_evsi(): 'followup' is only for the designs ",
         .pex_and(.pex_q(.pex_evsi_followup_designs)), ".", call. = FALSE)
  }
  if (design == "trial_survival") {
    if (!is.numeric(rate) || length(rate) != 1L || !is.finite(rate) || rate <= 0) {
      stop("pex_evsi(): the design 'trial_survival' needs 'rate', the event rate per year ",
           "in the comparator's group, a number above 0.", call. = FALSE)
    }
  } else if (!is.null(rate)) {
    stop("pex_evsi(): 'rate' is only for the design 'trial_survival'.", call. = FALSE)
  }
  .pex_check_seed(seed, "pex_evsi")
  if (!is.character(parameters)) {
    stop("pex_evsi(): 'parameters' must be parameter names.", call. = FALSE)
  }
  m <- if (design == "own") max(1L, length(parameters)) else .pex_evsi_groups[[design]]
  if (length(parameters) != m) {
    stop("pex_evsi(): the design ", .pex_q(design), " informs ",
         if (m == 1L) "one parameter" else "two parameters", "; 'parameters' has ",
         length(parameters), ".", call. = FALSE)
  }
  unknown <- setdiff(parameters, model$parameters$name)
  if (length(unknown) > 0L) {
    stop("pex_evsi(): ", .pex_q(unknown[1L]), " is not a parameter of the ",
         if (.pex_psa_from_samples(psa)) "PSA." else "model.", call. = FALSE)
  }
  if (anyDuplicated(parameters)) {
    one_group <- c(trial_binary = "binary", trial_normal = "normal_known")[[design]]
    stop("pex_evsi(): the two groups of the design ", .pex_q(design), " need different ",
         "parameters (for one parameter, use ", .pex_q(one_group), " with twice the people).",
         call. = FALSE)
  }
  n_sim <- nrow(psa$params)
  if (m == 2L && design != "own" && n_sim < .pex_group_samples(2L)) {
    stop("pex_evsi(): the design ", .pex_q(design), " needs a PSA of at least ",
         .pex_group_samples(2L), " samples; this one has ", n_sim, ".", call. = FALSE)
  }
  x <- psa$params[, parameters, drop = FALSE]
  for (j in seq_len(m)) {
    if (all(x[, j] == x[1L, j])) {
      stop("pex_evsi(): ", .pex_q(parameters[j]), " does not vary in the PSA, so a study ",
           "of it would change nothing.", call. = FALSE)
    }
    if (design %in% c("binary", "trial_binary") && any(x[, j] < 0 | x[, j] > 1)) {
      stop("pex_evsi(): the design ", .pex_q(design), " needs a probability, but ",
           .pex_q(parameters[j]), " takes values outside 0 to 1 in the PSA.", call. = FALSE)
    }
    if (design == "poisson" && any(x[, j] < 0)) {
      stop("pex_evsi(): the design 'poisson' needs a rate, but ", .pex_q(parameters[j]),
           " takes values below 0 in the PSA.", call. = FALSE)
    }
    if (design == "gamma_known" && any(x[, j] <= 0)) {
      stop("pex_evsi(): the design 'gamma_known' needs a mean above 0, but ",
           .pex_q(parameters[j]), " takes values of 0 or less in the PSA.", call. = FALSE)
    }
    if (design %in% c("survival", "trial_survival") && any(x[, j] <= 0)) {
      stop("pex_evsi(): the design ", .pex_q(design), " needs ",
           if (design == "survival") "a rate" else "a hazard ratio", " above 0, but ",
           .pex_q(parameters[j]), " takes values of 0 or less in the PSA.", call. = FALSE)
    }
  }
  # The EVPPI of the study's parameters, which the EVSI approaches as the
  # study grows, comes first, so that a failure stops before the study's fits.
  # Its regressions draw no random numbers.
  ev <- tryCatch(pex_evppi(psa, wtp, parameters = list(parameters)), error = function(e) {
    stop("pex_evsi(): the EVPPI of the study's parameters cannot be estimated (",
         sub("^pex_evppi\\(\\): ", "", conditionMessage(e)), ").", call. = FALSE)
  })
  if (!is.null(seed)) {
    restore <- .pex_keep_random()
    on.exit(restore(), add = TRUE)
    # The PSA drew one uniform per sample and uncertain parameter, and the
    # draws of its sets of samples; skipping as many leaves the study's
    # uniforms independent of the parameters' values.
    .pex_seed_past(seed, .pex_psa_draws(psa, model))
  }
  u <- matrix(stats::runif(n_sim * m), n_sim, m)
  # The draws of the standard errors start here again for each size, past the
  # study's uniforms, as do the draws of a study of one's own design.
  start <- if ((se || design == "own") && !is.null(seed)) {
    get(".Random.seed", envir = globalenv())
  }
  inputs <- if (design == "own") as.data.frame(psa$params)
  nmb <- wtp * psa$qaly - psa$cost
  ic <- match(.pex_comparator(model), psa$strategies)
  inb <- nmb[, -ic, drop = FALSE] - nmb[, ic]
  # The model of moment matching (item 142), its prior draws of every
  # parameter shared by its datasets and sizes, and the regression of the net
  # benefits on the study's parameters that it rescales.
  mm <- if (method == "moment_matching") {
    .pex_evsi_mm_setup(psa, x, inb, n_sim, q, n_inner, wtp, ic)
  }
  values <- vapply(n, function(size) {
    if (design == "own") {
      if (!is.null(start)) assign(".Random.seed", start, envir = globalenv())
      stat <- .pex_evsi_own_statistic(own_design, inputs, size, n_sim)
    } else {
      stat <- .pex_evsi_statistic(design, size, x, u, sd, followup, rate)
    }
    fit <- switch(method,
      regression = if (design == "own") .pex_evsi_own_fit(stat, inb, se, size, n_sim) else
        .pex_evsi_fit(design, stat, inb, se, size, n_sim),
      importance = .pex_evsi_importance(design, size, x, u, inb, sd, followup, rate,
                                        n_datasets),
      gaussian = .pex_evsi_gaussian(design, size, x, inb, sd, followup, rate),
      moment_matching = .pex_evsi_mm(mm, design, size, x, u, inb, sd, followup, rate))
    # As for the EVPPI: the mean of the row maxima minus the largest column
    # mean, never negative but for rounding.
    g <- cbind(0, fit)
    rows <- nrow(g)
    best <- g[cbind(seq_len(rows), max.col(g, ties.method = "first"))]
    evsi <- max(sum(best) / rows - max(colSums(g)) / rows, 0)
    if (!se) return(c(evsi, NA_real_))
    if (!is.null(start)) assign(".Random.seed", start, envir = globalenv())
    c(evsi, .pex_voi_se(fit, attr(fit, "posterior")))
  }, numeric(2))
  out <- data.frame(n = n, evsi = values[1L, ])
  if (se) out$se <- values[2L, ]
  attr(out, "wtp") <- wtp
  attr(out, "evpi") <- attr(ev, "evpi")
  attr(out, "evppi") <- ev$evppi
  attr(out, "design") <- design
  attr(out, "parameters") <- parameters
  attr(out, "sd") <- sd
  attr(out, "followup") <- followup
  attr(out, "rate") <- rate
  attr(out, "seed") <- seed
  attr(out, "method") <- method
  .pex_voi_population(out, "evsi", population)
}

# The designs of pex_evsi() (D106, D247, D296): the number of parameters each
# informs, its groups of n people (a survival trial's two groups inform one
# hazard ratio), those whose observations have a known standard deviation and
# those that follow people for a time.
.pex_evsi_groups <- c(binary = 1L, trial_binary = 2L, normal_known = 1L, trial_normal = 2L,
                      poisson = 1L, gamma_known = 1L, survival = 1L, trial_survival = 1L)
.pex_evsi_arms <- c(.pex_evsi_groups[setdiff(names(.pex_evsi_groups), "trial_survival")],
                    trial_survival = 2L, own = 1L)

# The summary of a study of one's own design (item 233) for `size` people: a
# number per sample, or two columns, checked.
.pex_evsi_own_statistic <- function(fun, inputs, size, n_sim) {
  refuse <- function(...) stop("pex_evsi(): ", ..., call. = FALSE)
  stat <- tryCatch(fun(inputs, size), error = function(e) {
    refuse("the study's function fails for ", size, " people: ", conditionMessage(e))
  })
  if (is.data.frame(stat)) stat <- as.matrix(stat)
  if (is.logical(stat)) stat <- stat + 0
  ok <- is.numeric(stat) && if (is.matrix(stat)) {
    nrow(stat) == n_sim && ncol(stat) %in% 1:2
  } else length(stat) == n_sim
  if (!ok) {
    refuse("the study's function must return a number per sample of the PSA (", n_sim,
           "), or a matrix of two columns with a row per sample.")
  }
  if (any(!is.finite(stat))) {
    refuse("the study's function returns values that are not finite numbers for ", size,
           " people.")
  }
  if (is.matrix(stat) && ncol(stat) == 1L) stat <- stat[, 1L]
  stat
}

# The regression of the net benefits on the summary of a study of one's own
# design: a smooth of one statistic, a tensor product of two.
.pex_evsi_own_fit <- function(stat, inb, se, size, n_sim) {
  constant <- if (is.matrix(stat)) any(apply(stat, 2L, \(v) all(v == v[1L]))) else
    all(stat == stat[1L])
  if (constant) {
    stop("pex_evsi(): the summary of the study of ", size, " people is the same in every ",
         "sample, so it can change no decision.", call. = FALSE)
  }
  if (!is.matrix(stat)) return(.pex_smooth_fit(stat, inb, posterior = se))
  if (n_sim < .pex_group_samples(2L)) {
    stop("pex_evsi(): a summary of two numbers needs a PSA of at least ",
         .pex_group_samples(2L), " samples; this one has ", n_sim, ".", call. = FALSE)
  }
  tryCatch(.pex_tensor_fit(stat, inb, posterior = se), error = function(e) {
    stop("pex_evsi(): the regression on the two numbers of the study of ", size, " people ",
         "cannot be fitted: ", conditionMessage(e), call. = FALSE)
  })
}
.pex_evsi_sd_designs <- c("normal_known", "trial_normal", "gamma_known")
.pex_evsi_followup_designs <- c("poisson", "survival", "trial_survival")

# The study's statistic for `size` people from the uniforms `u` and the
# parameters' values `x` (a PSA's, one column per parameter): a vector, or a
# matrix of the two groups' statistics (D106, D247, D296).
.pex_evsi_statistic <- function(design, size, x, u, sd, followup, rate) {
  switch(design,
    binary = stats::qbinom(u[, 1L], size, x[, 1L]),
    normal_known = x[, 1L] + sd / sqrt(size) * stats::qnorm(u[, 1L]),
    poisson = stats::qpois(u[, 1L], size * followup * x[, 1L]),
    gamma_known = stats::qgamma(u[, 1L], shape = size * x[, 1L]^2 / sd^2,
                                rate = size * x[, 1L] / sd^2),
    # The estimated log rate and log hazard ratio, normal with the variance of
    # the exponential model's estimates for the events expected (D296).
    survival = {
      d <- size * (1 - exp(-x[, 1L] * followup))
      log(x[, 1L]) + stats::qnorm(u[, 1L]) / sqrt(d)
    },
    trial_survival = {
      d0 <- size * (1 - exp(-rate * followup))
      d1 <- size * (1 - exp(-rate * x[, 1L] * followup))
      log(x[, 1L]) + sqrt(1 / d0 + 1 / d1) * stats::qnorm(u[, 1L])
    },
    trial_normal = x + sd / sqrt(size) * stats::qnorm(u),
    trial_binary = cbind(stats::qbinom(u[, 1L], size, x[, 1L]),
                         stats::qbinom(u[, 2L], size, x[, 2L])))
}

# The regression of the net benefits `inb` on the statistic (Strong et al.
# 2015): a smooth of one statistic, a tensor product of two; a two-group
# binary trial whose count with fewer values takes fewer than five, a smooth
# of the other count for each of its values.
.pex_evsi_fit <- function(design, stat, inb, se, size, n_sim) {
  if (!is.matrix(stat)) return(.pex_smooth_fit(stat, inb, posterior = se))
  if (design == "trial_normal") {
    return(tryCatch(.pex_tensor_fit(stat, inb, posterior = se), error = function(e) {
      stop("pex_evsi(): the regression on the means of two groups of ", size,
           " people failed (", conditionMessage(e), ").", call. = FALSE)
    }))
  }
  counts <- stat
  distinct <- apply(counts, 2L, \(v) length(unique(v)))
  if (min(distinct) >= .pex_group_knots(2L)) {
    return(tryCatch(.pex_tensor_fit(counts, inb, posterior = se), error = function(e) {
      stop("pex_evsi(): the regression on the counts of two groups of ", size,
           " people failed (", conditionMessage(e), ").", call. = FALSE)
    }))
  }
  # The count with few values as a category: a regression on the other count
  # for each of its values, whose posteriors are blocks of its rows.
  level <- which.min(distinct)
  by_level <- inb
  blocks <- rep(list(list()), ncol(inb))
  residual <- 0
  for (rows in split(seq_len(n_sim), counts[, level])) {
    # With se, each fit's posterior is for a residual variance of 1, scaled
    # below.
    f <- .pex_smooth_fit(counts[rows, 3L - level], inb[rows, , drop = FALSE],
                         posterior = se, sigma2 = if (se) rep(1, ncol(inb)))
    by_level[rows, ] <- f
    if (se) {
      residual <- residual + attr(f, "residual")
      for (j in seq_along(blocks)) {
        blocks[[j]] <- c(blocks[[j]], lapply(attr(f, "posterior")[[j]], function(b) {
          b$rows <- if (is.null(b$rows)) rows else rows[b$rows]
          b
        }))
      }
    }
  }
  if (se) {
    # One residual variance for the fits of all values, as one model with a
    # fit for each value has: a value with as many values of the other count
    # as samples leaves no residual of its own.
    scale <- unname(sqrt(residual["rss", ] / residual["df", ]))
    attr(by_level, "posterior") <- lapply(seq_along(blocks), function(j) {
      lapply(blocks[[j]], function(b) {
        b$L <- b$L * scale[j]
        b
      })
    })
  }
  by_level
}

# The log-likelihood of each dataset's statistic `stat` (a vector, or a matrix
# of two groups' statistics, a row per dataset) under each PSA sample's
# parameters `x`: a matrix with a row per dataset and a column per sample
# (item 142).
.pex_evsi_loglik <- function(design, stat, x, size, sd, followup, rate) {
  one <- function(s, f) outer(s, seq_len(nrow(x)), f)
  switch(design,
    binary = one(stat, \(s, j) stats::dbinom(s, size, x[j, 1L], log = TRUE)),
    normal_known = one(stat, \(s, j) stats::dnorm(s, x[j, 1L], sd / sqrt(size), log = TRUE)),
    poisson = one(stat, \(s, j) stats::dpois(s, size * followup * x[j, 1L], log = TRUE)),
    gamma_known = one(stat, \(s, j) stats::dgamma(s, shape = size * x[j, 1L]^2 / sd^2,
                                                  rate = size * x[j, 1L] / sd^2, log = TRUE)),
    survival = one(stat, function(s, j) {
      d <- size * (1 - exp(-x[j, 1L] * followup))
      stats::dnorm(s, log(x[j, 1L]), 1 / sqrt(d), log = TRUE)
    }),
    trial_survival = one(stat, function(s, j) {
      d0 <- size * (1 - exp(-rate * followup))
      d1 <- size * (1 - exp(-rate * x[j, 1L] * followup))
      stats::dnorm(s, log(x[j, 1L]), sqrt(1 / d0 + 1 / d1), log = TRUE)
    }),
    trial_normal = outer(stat[, 1L], x[, 1L], \(s, m) stats::dnorm(s, m, sd / sqrt(size),
                                                                    log = TRUE)) +
      outer(stat[, 2L], x[, 2L], \(s, m) stats::dnorm(s, m, sd / sqrt(size), log = TRUE)),
    trial_binary = outer(stat[, 1L], x[, 1L], \(s, p) stats::dbinom(s, size, p, log = TRUE)) +
      outer(stat[, 2L], x[, 2L], \(s, p) stats::dbinom(s, size, p, log = TRUE)))
}

# Importance sampling (Menzies 2016, item 142): each of the first
# `n_datasets` samples' study gives the posterior mean of the net benefits as
# the PSA samples' mean weighted by the study's likelihood under each, in
# blocks of 100 datasets; a matrix with a row per dataset.
.pex_evsi_importance <- function(design, size, x, u, inb, sd, followup, rate, n_datasets) {
  k <- min(n_datasets, nrow(x))
  stat <- .pex_evsi_statistic(design, size, x[seq_len(k), , drop = FALSE],
                              u[seq_len(k), , drop = FALSE], sd, followup, rate)
  out <- matrix(0, k, ncol(inb))
  for (rows in split(seq_len(k), ceiling(seq_len(k) / 100))) {
    st <- if (is.matrix(stat)) stat[rows, , drop = FALSE] else stat[rows]
    ll <- .pex_evsi_loglik(design, st, x, size, sd, followup, rate)
    ll <- ll - apply(ll, 1L, max)
    w <- exp(ll)
    out[rows, ] <- (w %*% inb) / rowSums(w)
  }
  out
}

# The Gaussian approximation (Jalal and Alarid-Escudero 2018, item 142): the
# study's posterior mean of the parameter, on the scale of its statistic (the
# log for the survival designs), is the prior mean plus sqrt(k) times each
# sample's distance from it, k the share of the posterior's precision that
# the study gives (its data's variance against the PSA's); the regression of
# the net benefits on the parameter, read at those values, gives their
# posterior means.
.pex_evsi_gaussian <- function(design, size, x, inb, sd, followup, rate) {
  log_scale <- design %in% c("survival", "trial_survival")
  theta <- if (log_scale) log(x[, 1L]) else x[, 1L]
  mu <- mean(theta)
  v <- stats::var(theta)
  m <- mean(x[, 1L])
  data_var <- switch(design,
    binary = m * (1 - m) / size,
    normal_known = ,
    gamma_known = sd^2 / size,
    poisson = m / (size * followup),
    survival = 1 / (size * (1 - exp(-m * followup))),
    trial_survival = 1 / (size * (1 - exp(-rate * followup))) +
      1 / (size * (1 - exp(-rate * m * followup))))
  k <- v / (v + data_var)
  shrunk <- mu + sqrt(k) * (theta - mu)
  fit <- .pex_smooth_fit(theta, inb)
  o <- order(theta)
  vapply(seq_len(ncol(inb)), function(j) {
    stats::approx(theta[o], fit[o, j], xout = shrunk, rule = 2, ties = mean)$y
  }, numeric(length(shrunk)))
}

# Moment matching (Heath, Manolopoulou and Baio 2018, item 142): the
# regression of the net benefits on the study's parameters (their EVPPI's),
# the datasets' samples (`q` samples evenly spread over the first
# parameter's values) and, for each dataset, prior draws of every parameter
# of its own, shared by the sizes: draws shared by the datasets too would
# give every dataset's posterior variance the same error.
.pex_evsi_mm_setup <- function(psa, x, inb, n_sim, q, n_inner, wtp, ic) {
  run_model <- .pex_psa_begin(psa$model, psa$scenario)$model
  fit <- if (ncol(x) == 1L) .pex_smooth_fit(x[, 1L], inb) else .pex_tensor_fit(x, inb)
  pick <- order(x[, 1L])[unique(round(seq(1, n_sim, length.out = min(q, n_sim))))]
  priors <- lapply(seq_along(pick), \(k) pex_sample_parameters(run_model, n_inner, seed = NULL))
  list(model = run_model, prep = .pex_prepare(run_model), fit = fit, pick = pick,
       priors = priors, wtp = wtp, ic = ic)
}

# For each dataset at `size`, the posterior of the study's parameters by
# sampling-importance-resampling of the PSA's values (weights the study's
# likelihood), the model run on the dataset's prior draws with those values,
# and the variance of the net benefits; their mean is the expected posterior
# variance. The regression's values are rescaled to the variance the study
# leaves to learn, the PSA's less that mean, which cannot exceed the
# regression's own (the EVSI is at most the EVPPI): with S the regression's
# covariance, the rescaling is S^-1/2 M^1/2 S^1/2, M = S^-1/2 T S^-1/2 for the
# target T, its eigenvalues kept within 0 to 1.
.pex_evsi_mm <- function(mm, design, size, x, u, inb, sd, followup, rate) {
  pars <- colnames(x)
  k <- ncol(inb)
  post <- matrix(0, k, k)
  for (h in seq_along(mm$pick)) {
    i <- mm$pick[h]
    stat <- .pex_evsi_statistic(design, size, x[i, , drop = FALSE], u[i, , drop = FALSE], sd,
                                followup, rate)
    ll <- drop(.pex_evsi_loglik(design, stat, x, size, sd, followup, rate))
    w <- exp(ll - max(ll))
    pm <- mm$priors[[h]]
    draws <- sample.int(nrow(x), nrow(pm), replace = TRUE, prob = w)
    pm[, pars] <- x[draws, , drop = FALSE]
    out <- .pex_engine(mm$prep, pm, run_labels = \(r) paste("EVSI moment matching run", r))
    nmb <- mm$wtp * out$qaly - out$cost
    g <- nmb[, -mm$ic, drop = FALSE] - nmb[, mm$ic]
    post <- post + stats::cov(g)
  }
  post <- post / length(mm$pick)
  root <- function(m, inverse = FALSE, cap = Inf) {
    e <- eigen((m + t(m)) / 2, symmetric = TRUE)
    val <- pmin(pmax(e$values, 0), cap)
    if (inverse) val <- ifelse(val > 1e-12 * max(val, 1e-300), 1 / val, 0)
    e$vectors %*% diag(sqrt(val), length(val)) %*% t(e$vectors)
  }
  fit <- mm$fit
  s_fit <- stats::cov(fit)
  s_inv <- root(s_fit, inverse = TRUE)
  m_root <- root(s_inv %*% (stats::cov(inb) - post) %*% s_inv, cap = 1)
  centre <- colMeans(fit)
  scaled <- sweep(fit, 2L, centre) %*% (s_inv %*% m_root %*% root(s_fit))
  sweep(scaled, 2L, centre, "+")
}

# The studies of pex_evsi() in words, as the app's card and the methods name
# them.
.pex_evsi_labels <- c(binary = "People with an event",
                      trial_binary = "People with an event in two groups",
                      normal_known = "Mean of a measurement",
                      trial_normal = "Mean of a measurement in two groups",
                      poisson = "Events over people's follow-up",
                      gamma_known = "Mean of a cost or other positive measurement",
                      survival = "Time to an event (its rate)",
                      trial_survival = "Time to an event in two groups (hazard ratio)",
                      own = "A study of one's own design")

# Whether a result of pex_evsi() or pex_enbs() (attribute `design`) has the
# standard deviation and the follow-up its design needs.
.pex_evsi_design_ok <- function(x) {
  one <- \(a) is.numeric(a) && length(a) == 1L && is.finite(a) && a > 0
  design <- attr(x, "design")
  (if (design %in% .pex_evsi_sd_designs) one(attr(x, "sd")) else TRUE) &&
    (if (design %in% .pex_evsi_followup_designs) one(attr(x, "followup")) else TRUE) &&
    (if (design == "trial_survival") one(attr(x, "rate")) else TRUE)
}

#' Expected net benefit of sampling
#'
#' Weighs the value of a study against its cost for each number of people in
#' it: the expected net benefit of sampling (ENBS) is the population EVSI,
#' from [pex_evsi()], minus the study's cost. A study is worth running only if
#' its ENBS is above 0, and the size with the highest ENBS is the best of
#' those estimated.
#'
#' The study's cost is the setup cost plus the cost per person times the
#' people in it: `n`, or `2 * n` for a trial of two groups of `n` people
#' (`"trial_binary"`). The population EVSI is the EVSI per person times the
#' number of people the decision affects, usually summed over the years it
#' applies with discounting, as by [pex_population()].
#'
#' The ENBS of each size is as in the voi package's `enbs()` without
#' smoothing: the best size is the best of those given, so a finer grid of
#' sizes gives a finer answer. As the EVSI estimates are noisy, the sizes
#' whose ENBS is within 5% of the highest (voi's `pcut`) are given too: they
#' are nearly as good, and another PSA could make one of them the best.
#' To reproduce voi's ENBS of a trial, give half its cost per participant,
#' which it multiplies by `n`, the size of each group, and its population,
#' which it discounts continuously (`pex_population(continuous = TRUE)`).
#'
#' With `smooth = TRUE`, the ENBS is smoothed over the sizes, which needs
#' four sizes or more, as voi's `enbs(smooth = TRUE)` does: a penalized
#' cubic regression spline of the ENBS on the logarithm of the size, with at
#' most six knots (one fewer than the sizes) at evenly spaced sizes and its
#' penalty chosen by generalized cross-validation. The best size is then the
#' whole number of people, from the smallest size to the largest, with the
#' highest smoothed ENBS, and the sizes near it are read off the same curve:
#' smoothing finds a best size between those estimated and through the noise
#' of their estimates. (voi fits a thin plate spline of the ENBS on the size
#' itself, with mgcv, so its smoothed best size differs a little.)
#'
#' A cost is known unless given a 95% interval (`setup_cost_range`,
#' `cost_per_person_range`). With known costs, an EVSI with standard errors
#' (`pex_evsi(se = TRUE)`) gives the ENBS's. An uncertain cost is taken as
#' normal, with a standard deviation of its interval's width over 2 x 1.96
#' (voi divides by 4, which makes it 2% smaller), and the costs as
#' independent of each other and of the EVSI's estimate. Only an interval's
#' width is used, the cost being the mean, so an interval that is far from
#' symmetric about its cost is not reproduced. The standard
#' deviation of the ENBS of a size is then the square root of the sum of the
#' squares of those of the setup cost, of the cost of the people in the study
#' and of the population EVSI (its standard error, where there is one), and
#' the probability that a study of that size is worth its cost is that of an
#' ENBS above 0 under a normal distribution with that standard deviation, as
#' voi's `enbs()` works them out.
#'
#' An EVSI estimated elsewhere, such as by voi's `evsi()` with its moment
#' matching or importance sampling, which [pex_evsi()] does not offer, is
#' given as a data frame of the sizes `n` and the EVSI per person `evsi`,
#' with standard errors `se` if known, together with `wtp`, the threshold
#' it was estimated at, and `groups`, the number of groups of `n` people in
#' the study (voi's `n` is the size of each group). voi's result at several
#' thresholds has their column `k`, whose rows at `wtp` are taken. Such an
#' ENBS has the design `"given"`, without the EVSI's EVPI and EVPPI, so
#' [pex_report()] and [pex_methods()], which check an ENBS against their
#' PSA, do not take it.
#'
#' @param evsi A result of [pex_evsi()], or an EVSI estimated elsewhere: a
#'   data frame of the sizes `n`, the EVSI per person `evsi` and, if known,
#'   its standard errors `se` (see Details).
#' @param setup_cost The cost of setting up the study, whatever its size: a
#'   number of 0 or more.
#' @param cost_per_person The cost of each person in the study (in both
#'   groups of a trial): a number of 0 or more.
#' @param population Number of people the decision affects, e.g. from
#'   [pex_population()]. By default, the population the EVSI was estimated
#'   for, which must then not be 1 (a value per person); a population given
#'   with an EVSI for another population rescales it.
#' @param setup_cost_range,cost_per_person_range Optional 95% intervals of
#'   the costs, when they are uncertain: each the lower and upper ends, two
#'   numbers of 0 or more that hold the cost, which stays the estimate.
#'   `NULL` (the default) for a known cost.
#' @param smooth `TRUE` to smooth the ENBS over the sizes and read the best
#'   size off the smoothed curve (four sizes or more); `FALSE`, the default,
#'   takes the best of the sizes estimated.
#' @param wtp,groups Only for an EVSI estimated elsewhere: the threshold it
#'   was estimated at (by default the single value of its column `k`, if it
#'   has one), and the number of groups of `n` people in the study, 1 by
#'   default (2 for a trial of two groups of `n` each).
#'
#' @return A data frame of class `pex_enbs` with one row per size, in the
#'   EVSI's order: `n` (as in the EVSI), `people` (`n`, or `2 * n` for a
#'   trial), `evsi` (for the population), `cost`, `enbs` and, when the EVSI
#'   has standard errors (`pex_evsi(se = TRUE)`), `se`: the standard error of
#'   the population EVSI (and of the ENBS, when the costs are known). With an
#'   interval of a cost, also `cost_sd`, the standard deviation of the
#'   study's cost; `enbs_sd`, that of the ENBS; and `p_worth`, the
#'   probability that a study of that size is worth its cost (both `NA`
#'   where the EVSI's standard error is). With `smooth = TRUE`, also
#'   `enbs_smooth`, the smoothed ENBS of each size. Its attributes are
#'   `best_n` (the size with the highest ENBS, the smallest of tied sizes, or
#'   the whole number with the highest smoothed ENBS), `best_enbs` (its ENBS,
#'   smoothed if smoothed), `near` (the smallest and largest sizes whose ENBS
#'   is within 5% of the highest), `smooth` (with `smooth = TRUE`: the
#'   smoothed curve as its knots, logarithms of sizes, and its values there,
#'   which `stats::splinefun(knots, values, method = "natural")` joins),
#'   `population`, `setup_cost`, `cost_per_person`, the intervals
#'   given (`setup_cost_range`, `cost_per_person_range`), and the EVSI's
#'   `wtp`, `evpi` and `evppi` (both for the population; `NA` for an EVSI
#'   estimated elsewhere, whose design is `"given"`, with `groups`), `design`,
#'   `parameters`, `sd` and `seed`.
#' @references Ades AE, Lu G, Claxton K. Expected value of sample information
#'   calculations in medical decision modeling. Med Decis Making.
#'   2004;24(2):207-227. \doi{10.1177/0272989X04263162}
#' @seealso [pex_evsi()], [pex_plot_enbs()]
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("thr"), n_sim = 2000, seed = 1)
#' ev <- pex_evsi(psa, "u_successP", "normal_known", sd = 0.2, wtp = 2200)
#' # 40,000 operations a year for 10 years, discounted at 3.5% a year
#' en <- pex_enbs(ev, setup_cost = 100000, cost_per_person = 500,
#'                population = pex_population(40000, years = 10))
#' en
#' pex_plot_enbs(en, currency = "GBP")
#' # The same costs, uncertain: the probability that each size is worth its
#' # cost, with bands around the cost and the ENBS
#' unsure <- pex_enbs(ev, setup_cost = 100000, cost_per_person = 500,
#'                    population = pex_population(40000, years = 10),
#'                    setup_cost_range = c(60000, 140000),
#'                    cost_per_person_range = c(300, 700))
#' unsure
#' pex_plot_enbs(unsure, currency = "GBP")
#' # Smoothed over the sizes: the best size between those estimated
#' pex_enbs(ev, setup_cost = 100000, cost_per_person = 500,
#'          population = pex_population(40000, years = 10), smooth = TRUE)
#' # An EVSI estimated elsewhere, as voi's evsi() gives it (made-up values,
#' # per person), of trials of two groups of n people each
#' given <- data.frame(n = c(50, 100, 200, 400), evsi = c(0.8, 1.2, 1.5, 1.6))
#' pex_enbs(given, setup_cost = 100000, cost_per_person = 500,
#'          population = pex_population(40000, years = 10), wtp = 20000,
#'          groups = 2)
pex_enbs <- function(evsi, setup_cost, cost_per_person, population = NULL,
                     setup_cost_range = NULL, cost_per_person_range = NULL,
                     smooth = FALSE, wtp = NULL, groups = NULL) {
  if (.pex_is_evsi(evsi)) {
    if (!is.null(wtp) || !is.null(groups)) {
      stop("pex_enbs(): 'wtp' and 'groups' are for an EVSI estimated elsewhere, given as a ",
           "data frame; a result of pex_evsi() has its own.", call. = FALSE)
    }
  } else if (is.data.frame(evsi) && is.null(attr(evsi, "design"))) {
    evsi <- .pex_given_evsi(evsi, wtp, groups)
  } else {
    stop("pex_enbs(): 'evsi' must be the result of pex_evsi(), or an EVSI estimated ",
         "elsewhere: a data frame of the sizes 'n' and the EVSI per person 'evsi'.",
         call. = FALSE)
  }
  cost_ok <- \(x) is.numeric(x) && length(x) == 1L && is.finite(x) && x >= 0
  if (!cost_ok(setup_cost)) {
    stop("pex_enbs(): 'setup_cost' must be a number of 0 or more.", call. = FALSE)
  }
  if (!cost_ok(cost_per_person)) {
    stop("pex_enbs(): 'cost_per_person' must be a number of 0 or more.", call. = FALSE)
  }
  if (!is.null(setup_cost_range) && !.pex_cost_range_ok(setup_cost_range, setup_cost)) {
    stop("pex_enbs(): 'setup_cost_range' must be NULL or two numbers of 0 or more, the lower ",
         "and upper ends of a 95% interval that holds 'setup_cost'.", call. = FALSE)
  }
  if (!is.null(cost_per_person_range) &&
      !.pex_cost_range_ok(cost_per_person_range, cost_per_person)) {
    stop("pex_enbs(): 'cost_per_person_range' must be NULL or two numbers of 0 or more, the ",
         "lower and upper ends of a 95% interval that holds 'cost_per_person'.", call. = FALSE)
  }
  if (!is.null(population) && !(is.numeric(population) && length(population) == 1L &&
                                is.finite(population) && population > 0)) {
    stop("pex_enbs(): 'population' must be a number above 0.", call. = FALSE)
  }
  if (!isTRUE(smooth) && !isFALSE(smooth)) {
    stop("pex_enbs(): 'smooth' must be TRUE or FALSE.", call. = FALSE)
  }
  if (smooth && length(unique(evsi$n)) < 4L) {
    stop("pex_enbs(): smoothing needs the EVSI of four sizes of study or more.", call. = FALSE)
  }
  own <- attr(evsi, "population")
  if (own == 0) {
    stop("pex_enbs(): 'evsi' was estimated for a population of 0, which keeps no values per ",
         "person; estimate it again with population = 1.", call. = FALSE)
  }
  if (is.null(population)) {
    if (own == 1) {
      stop("pex_enbs(): 'evsi' is per person; give the 'population' the decision affects ",
           "(see pex_population()).", call. = FALSE)
    }
    population <- own
  }
  scale <- population / own
  design <- attr(evsi, "design")
  people <- .pex_study_groups(evsi) * evsi$n
  value <- evsi$evsi * scale
  cost <- setup_cost + cost_per_person * people
  out <- data.frame(n = evsi$n, people = people, evsi = value, cost = cost,
                    enbs = value - cost)
  if (!is.null(evsi[["se"]])) out$se <- evsi[["se"]] * scale
  if (!is.null(setup_cost_range) || !is.null(cost_per_person_range)) {
    # A cost's 95% interval is taken as a normal distribution's (D109), whose
    # standard deviation is the width over 2 x 1.96. The ENBS's standard
    # deviation adds the population EVSI's standard error, where there is
    # one, and the probability that a study is worth its cost is that of an
    # ENBS above 0: as voi's enbs() works them out, by the same operations.
    sd_of <- \(range) if (is.null(range)) 0 else diff(range) / (2 * stats::qnorm(0.975))
    out$cost_sd <- sqrt(sd_of(setup_cost_range)^2 + people^2 * sd_of(cost_per_person_range)^2)
    se <- if (is.null(out[["se"]])) 0 else out$se
    out$enbs_sd <- sqrt(se^2 + out$cost_sd^2)
    out$p_worth <- stats::pnorm(0, out$enbs, out$enbs_sd, lower.tail = FALSE)
  }
  curve <- NULL
  if (smooth) {
    curve <- .pex_enbs_smooth(out$n, out$enbs)
    out$enbs_smooth <- .pex_enbs_smooth_at(curve, out$n)
    best <- .pex_enbs_smooth_best(curve, out$n)
  } else {
    best <- .pex_enbs_best(out$n, out$enbs)
  }
  structure(out, class = c("pex_enbs", "data.frame"), best_n = best$n,
            best_enbs = best$enbs, near = best$near, smooth = curve, population = population,
            setup_cost = setup_cost, cost_per_person = cost_per_person,
            setup_cost_range = if (!is.null(setup_cost_range)) as.numeric(setup_cost_range),
            cost_per_person_range = if (!is.null(cost_per_person_range)) {
              as.numeric(cost_per_person_range)
            },
            wtp = attr(evsi, "wtp"), evpi = attr(evsi, "evpi") * scale,
            evppi = attr(evsi, "evppi") * scale, design = design,
            groups = attr(evsi, "groups"), parameters = attr(evsi, "parameters"),
            sd = attr(evsi, "sd"), followup = attr(evsi, "followup"), rate = attr(evsi, "rate"),
            seed = attr(evsi, "seed"))
}

# An EVSI estimated elsewhere (D221), such as by voi's evsi(): a data frame
# of the sizes `n` and the EVSI per person `evsi`, with standard errors `se`
# if known and, as voi gives several thresholds, `k`, whose rows at `wtp` are
# kept. Returned in the form of pex_evsi()'s result for a population of 1,
# with the design "given", `groups` groups of n people and no EVPI or EVPPI.
.pex_given_evsi <- function(evsi, wtp, groups) {
  fail <- \(...) stop("pex_enbs(): ", ..., call. = FALSE)
  one <- \(x) is.numeric(x) && length(x) == 1L && is.finite(x)
  if (!all(c("n", "evsi") %in% names(evsi))) {
    fail("'evsi' must be the result of pex_evsi(), or an EVSI estimated elsewhere: a data ",
         "frame of the sizes 'n' and the EVSI per person 'evsi'.")
  }
  if (!is.null(wtp) && !(one(wtp) && wtp >= 0)) fail("'wtp' must be a number of at least 0.")
  k <- evsi[["k"]]
  if (!is.null(k)) {
    if (!is.numeric(k) || anyNA(k)) fail("the thresholds 'k' of 'evsi' must be numbers.")
    thresholds <- unique(k)
    if (is.null(wtp)) {
      if (length(thresholds) > 1L) {
        fail("'evsi' holds the EVSI at ", length(thresholds), " thresholds (its column 'k'); ",
             "choose one with 'wtp'.")
      }
      wtp <- thresholds
    }
    keep <- abs(k - wtp) <= 1e-9 * max(1, abs(wtp))
    if (!any(keep)) fail("'evsi' has no rows at the threshold ", wtp, " in its column 'k'.")
    evsi <- evsi[keep, , drop = FALSE]
  }
  if (is.null(wtp)) fail("give 'wtp', the threshold at which 'evsi' was estimated.")
  groups <- groups %||% 1
  if (!(one(groups) && groups >= 1 && groups == round(groups))) {
    fail("'groups' must be a whole number of at least 1: the number of groups of n people in ",
         "the study.")
  }
  n <- evsi$n
  if (nrow(evsi) == 0L || !is.numeric(n) || !all(is.finite(n) & n >= 1)) {
    fail("the sizes 'n' of 'evsi' must be numbers of at least 1.")
  }
  if (anyDuplicated(n)) {
    fail("'evsi' has more than one row for the size ", n[duplicated(n)][1L], ".")
  }
  if (!is.numeric(evsi$evsi) || !all(is.finite(evsi$evsi))) {
    fail("the EVSI of each size (column 'evsi') must be a number.")
  }
  if (!.pex_se_ok(evsi[["se"]])) {
    fail("the standard errors 'se' of 'evsi' must be numbers of 0 or more, or NA.")
  }
  out <- data.frame(n = as.numeric(n), evsi = as.numeric(evsi$evsi))
  if (!is.null(evsi[["se"]])) out$se <- as.numeric(evsi$se)
  structure(out, wtp = as.numeric(wtp), evpi = NA_real_, evppi = NA_real_, population = 1,
            design = "given", groups = groups)
}

# The number of groups of n people in the study of an EVSI or an ENBS: two
# in a trial, as many as given for an EVSI estimated elsewhere (D221), else
# one.
.pex_study_groups <- function(x) {
  design <- attr(x, "design")
  if (identical(design, "given")) attr(x, "groups") else unname(.pex_evsi_arms[design])
}

# The size with the highest ENBS (the smallest of tied sizes), that ENBS, and
# the smallest and largest sizes whose ENBS is within 5% of it, voi's 'pcut';
# a size at that bound counts, so the best size is always in the range.
.pex_enbs_best <- function(n, enbs) {
  best <- max(enbs)
  list(n = min(n[enbs == best]), enbs = best,
       near = range(n[enbs >= best - abs(0.05 * best)]))
}

# The ENBS `y` smoothed over the sizes `n` (D213), as voi's enbs(smooth =
# TRUE): a penalized cubic regression spline of y on log(n), mgcv's "cr"
# smooth (.pex_cr_basis()), with min(6, sizes - 1) knots at evenly spaced
# distinct sizes and its penalty chosen by generalized cross-validation. The
# spline is set by its values at the knots, so it is returned as those, on
# the log scale: list(knots, values), joined by a natural cubic spline.
.pex_enbs_smooth <- function(n, y) {
  x <- log(n)
  ux <- sort(unique(x))
  K <- min(6L, length(ux) - 1L)
  knots <- ux[unique(round(seq(1, length(ux), length.out = K)))]
  # Knots far closer together than others would make .pex_cr_basis() build
  # the spline on the ranks of the sizes, which the knots cannot redraw.
  if (max(diff(knots)) > 1e6 * min(diff(knots))) {
    stop("pex_enbs(): the sizes are too unevenly spread to smooth the ENBS over them.",
         call. = FALSE)
  }
  basis <- .pex_cr_basis(x, K)
  X <- basis$X
  # As in .pex_smooth_fit(): with X'X = R'R and R'^-1 S R^-1 = U diag(ev) U',
  # the coefficients for penalty lambda are R^-1 U diag(1 / (1 + lambda ev)) z,
  # z = U'R'^-1 X'y, and the GCV score picks lambda (mgcv's, without its
  # factor on the degrees of freedom).
  Ri <- backsolve(chol(crossprod(X)), diag(K))
  eg <- eigen(crossprod(Ri, basis$S %*% Ri), symmetric = TRUE)
  ev <- c(pmax(eg$values[seq_len(K - 2L)], 0), 0, 0)
  RiU <- Ri %*% eg$vectors
  z <- drop(crossprod(RiU, crossprod(X, y)))
  rss_unpenalized <- sum((y - X %*% (RiU %*% z))^2)
  lambda <- c(0, 10^seq(log10(1e-3 / max(ev)), log10(1e3 / min(ev[ev > 0])), by = 0.001))
  shrink <- 1 / (1 + outer(lambda, ev))
  edf <- rowSums(shrink)
  m <- length(y)
  gcv <- m * (drop((1 - shrink)^2 %*% z^2) + rss_unpenalized) / (m - edf)^2
  gcv[m - edf <= 0] <- Inf
  best <- which.min(gcv)
  list(knots = knots, values = drop(RiU %*% (shrink[best, ] * z)))
}

# The smoothed ENBS of a curve from .pex_enbs_smooth() at the sizes `n`.
.pex_enbs_smooth_at <- function(curve, n) {
  stats::splinefun(curve$knots, curve$values, method = "natural")(log(n))
}

# The best size of a smoothed ENBS, as voi reads it: the whole number of
# people from the smallest size `n` to the largest (in steps of more than 1
# only past a million of them) with the highest smoothed ENBS, as
# .pex_enbs_best() reads the sizes estimated.
.pex_enbs_smooth_best <- function(curve, n) {
  lo <- min(n)
  hi <- max(n)
  grid <- unique(c(seq(lo, hi, by = max(1, ceiling((hi - lo) / 1e6))), hi))
  .pex_enbs_best(grid, .pex_enbs_smooth_at(curve, grid))
}

# Whether `range` is the 95% interval of a cost (D109): two finite numbers of
# 0 or more, in order, that hold `cost`.
.pex_cost_range_ok <- function(range, cost) {
  is.numeric(range) && length(range) == 2L && all(is.finite(range)) && range[1L] >= 0 &&
    range[1L] <= cost && cost <= range[2L]
}

# Whether `x` is a whole result of pex_enbs(): its columns with finite values
# (standard errors of 0 or more, or NA), sizes of at least 1 (for the plot's
# log axis) and valid attributes for its print and plot. The columns of
# uncertain costs (D109) come together, with at least one cost's interval,
# and an interval only with them. Changed values print as a data frame.
.pex_is_enbs <- function(x) {
  columns <- c("n", "evsi", "cost", "enbs")
  one <- \(a) is.numeric(a) && length(a) == 1L && is.finite(a)
  design <- attr(x, "design")
  parameters <- attr(x, "parameters")
  if (!inherits(x, "pex_enbs") || !is.data.frame(x) || nrow(x) == 0L ||
      !all(columns %in% names(x)) ||
      !all(vapply(x[columns], \(v) is.numeric(v) && all(is.finite(v)), logical(1))) ||
      !all(x$n >= 1) ||
      !isTRUE(design %in% c(names(.pex_evsi_groups), "given", "own")) ||
      !.pex_se_ok(x[["se"]])) {
    return(FALSE)
  }
  k <- if (design == "given") 1L else if (design == "own") max(1L, length(parameters)) else
    .pex_evsi_groups[[design]]
  groups <- attr(x, "groups")
  # An EVSI estimated elsewhere (D221) names no parameters but its groups.
  study_ok <- if (design == "given") {
    is.null(parameters) && one(groups) && groups >= 1 && groups == round(groups)
  } else {
    is.character(parameters) && length(parameters) == k
  }
  if (!(study_ok &&
        one(attr(x, "wtp")) && one(attr(x, "population")) && attr(x, "population") > 0 &&
        one(attr(x, "setup_cost")) && attr(x, "setup_cost") >= 0 &&
        one(attr(x, "cost_per_person")) && attr(x, "cost_per_person") >= 0 &&
        (design == "given" || .pex_evsi_design_ok(x)))) {
    return(FALSE)
  }
  costs <- c("setup_cost", "cost_per_person")
  given <- vapply(costs, \(a) !is.null(attr(x, paste0(a, "_range"))), logical(1))
  for (a in costs[given]) {
    if (!.pex_cost_range_ok(attr(x, paste0(a, "_range")), attr(x, a))) return(FALSE)
  }
  # A smoothed ENBS (D213): its column with its curve, knots in order and a
  # finite value at each, spanning the sizes.
  curve <- attr(x, "smooth")
  if (is.null(curve) != is.null(x[["enbs_smooth"]])) return(FALSE)
  if (!is.null(curve)) {
    knots <- curve$knots
    if (!(is.list(curve) && is.numeric(knots) && length(knots) >= 3L &&
          all(is.finite(knots)) && all(diff(knots) > 0) && is.numeric(curve$values) &&
          length(curve$values) == length(knots) && all(is.finite(curve$values)) &&
          is.numeric(x$enbs_smooth) && all(is.finite(x$enbs_smooth)) &&
          isTRUE(all.equal(range(knots), log(range(x$n)))))) {
      return(FALSE)
    }
  }
  spread <- c("cost_sd", "enbs_sd", "p_worth") %in% names(x)
  if (!any(spread)) return(!any(given))
  p <- x[["p_worth"]]
  all(spread) && any(given) && is.numeric(x$cost_sd) && all(is.finite(x$cost_sd)) &&
    all(x$cost_sd >= 0) && is.numeric(x$enbs_sd) && .pex_se_ok(x$enbs_sd) &&
    is.numeric(p) && all(is.na(p) | (p >= 0 & p <= 1))
}

#' @export
print.pex_enbs <- function(x, ...) {
  # The best size is worked out from the rows shown, which a change to the
  # values after pex_enbs() would leave out of step with the attributes.
  if (!.pex_is_enbs(x)) return(NextMethod())
  cat("Expected net benefit of sampling (ENBS) at ", .pex_num_label(attr(x, "wtp"), 6),
      " per QALY\nStudy: ", .pex_evsi_study(x), "\nPopulation ",
      .pex_report_num(attr(x, "population")), "; the study costs ",
      .pex_enbs_cost(x, "setup_cost", .pex_report_num), " to set up and ",
      .pex_enbs_cost(x, "cost_per_person", .pex_report_num), " per person",
      .pex_study_groups_text(x), "\n\n", sep = "")
  print(.pex_enbs_table(x), row.names = FALSE, right = TRUE)
  cat("\n", paste(.pex_enbs_best_text(x, \(v) .pex_fmt(v, 0)), collapse = "\n"), "\n", sep = "")
  invisible(x)
}

# Rows or columns of a result of pex_enbs() are plain data: its best size and
# the sizes near it may not be among them.
#' @export
`[.pex_enbs` <- function(x, ...) {
  out <- NextMethod()
  if (!is.data.frame(out)) return(out)
  for (a in setdiff(names(attributes(out)), c("names", "row.names", "class"))) {
    attr(out, a) <- NULL
  }
  class(out) <- "data.frame"
  out
}

#' Convergence of a probabilistic sensitivity analysis
#'
#' Shows whether a PSA has enough samples. PSA results are averages over
#' random samples, so they carry Monte Carlo error, which shrinks as more
#' samples are drawn. For each strategy other than the comparator, this
#' gives the mean incremental net monetary benefit (INMB) of the first 1, 2,
#' ..., n samples with its 95% Monte Carlo interval: the mean plus or minus
#' 1.96 times the standard deviation of those samples divided by the square
#' root of their number. When the mean no longer drifts and the interval is
#' narrow compared with it (or clearly on one side of 0), more samples would
#' not change the conclusion. The interval describes the precision of the
#' mean only, not the uncertainty in the parameters, which the
#' cost-effectiveness plane and the acceptability curves show.
#'
#' The INMB is used rather than the ICER: it is an average, so its Monte
#' Carlo error is known, whereas an ICER jumps when the mean incremental
#' QALYs come near 0.
#'
#' @param psa A `pex_psa` object from [pex_run_psa()] or [pex_psa()].
#' @param wtp Willingness-to-pay threshold; defaults to the model setting.
#' @param comparator Strategy the others are compared with; defaults to the
#'   model's comparator.
#'
#' @return A data frame with one row per number of samples `n` and strategy
#'   other than the comparator: `strategy`, `inmb` (the mean INMB of the
#'   first `n` samples), `lower` and `upper` (its 95% Monte Carlo interval,
#'   `NA` for one sample), with attributes `wtp`, `comparator` and
#'   `strategies` (all strategies, in order). With one strategy it has no
#'   rows.
#' @seealso [pex_plot_convergence()]
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 1000, seed = 1)
#' conv <- pex_convergence(psa)
#' conv[c(100, 500, 1000), ]
#' pex_plot_convergence(conv, currency = "GBP")
pex_convergence <- function(psa, wtp = NULL, comparator = NULL) {
  .pex_assert_psa(psa)
  model <- psa$model
  wtp <- wtp %||% model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp) || wtp < 0) {
    stop("pex_convergence(): 'wtp' must be a number of at least 0.", call. = FALSE)
  }
  comparator <- .pex_comparator(model, comparator)
  .pex_assert_strategy(comparator, psa$strategies, "pex_convergence", "comparator")
  ic <- match(comparator, psa$strategies)
  n <- seq_len(nrow(psa$cost))
  z <- stats::qnorm(0.975)
  nmb <- wtp * psa$qaly - psa$cost
  parts <- lapply(setdiff(seq_along(psa$strategies), ic), function(k) {
    x <- nmb[, k] - nmb[, ic]
    # Sums of the INMB minus its overall mean keep the sums of squares
    # accurate when the mean is large compared with the spread.
    center <- mean(x)
    s1 <- cumsum(x - center)
    s2 <- cumsum((x - center)^2)
    se <- sqrt(pmax(s2 - s1^2 / n, 0) / (n - 1) / n)
    se[1L] <- NA
    inmb <- center + s1 / n
    data.frame(n = n, strategy = psa$strategies[k], inmb = inmb,
               lower = inmb - z * se, upper = inmb + z * se)
  })
  out <- if (length(parts) > 0L) do.call(rbind, parts) else
    data.frame(n = integer(0), strategy = character(0), inmb = numeric(0),
               lower = numeric(0), upper = numeric(0))
  attr(out, "wtp") <- wtp
  attr(out, "comparator") <- comparator
  attr(out, "strategies") <- psa$strategies
  out
}

# The "cr" basis of mgcv (Wood 2017, section 5.3.1) for x, with K knots at
# evenly spaced distinct values of x (x has at least K): the n x K basis X
# and the K x K penalty S, the integral of the squared second derivative.
# Knots more than a million times closer together than others (a parameter
# spread over many orders of magnitude) leave too few accurate digits: the
# basis is then built on the ranks of x, whose knots are evenly spread.
.pex_cr_basis <- function(x, K) {
  ux <- sort(unique(x))
  knot_at <- unique(round(seq(1, length(ux), length.out = K)))
  v <- x
  knots <- ux[knot_at]
  if (max(diff(knots)) > 1e6 * min(diff(knots))) {
    v <- rank(x)
    knots <- sort(unique(v))[knot_at]
  }
  # The spline is built on v scaled to [0, 1]; each knot is a value of v, so
  # its row of the basis is a row of the identity and the basis has full rank.
  vs <- (v - knots[1L]) / (knots[K] - knots[1L])
  ks <- (knots - knots[1L]) / (knots[K] - knots[1L])
  h <- diff(ks)
  # A natural cubic spline is set by its values beta at the knots: its second
  # derivatives there are F2 beta, and the integral of its squared second
  # derivative is beta' S beta. Between knots j and j + 1, with weights a and
  # b = 1 - a, it is a beta_j + b beta_j+1 plus the second-derivative terms.
  D <- matrix(0, K - 2L, K)
  B <- matrix(0, K - 2L, K - 2L)
  for (i in seq_len(K - 2L)) {
    D[i, i:(i + 2L)] <- c(1 / h[i], -1 / h[i] - 1 / h[i + 1L], 1 / h[i + 1L])
    B[i, i] <- (h[i] + h[i + 1L]) / 3
    if (i > 1L) B[i, i - 1L] <- B[i - 1L, i] <- h[i] / 6
  }
  BD <- solve(B, D)
  F2 <- rbind(0, BD, 0)
  j <- findInterval(vs, ks, rightmost.closed = TRUE, all.inside = TRUE)
  a <- (ks[j + 1L] - vs) / h[j]
  b <- 1 - a
  id <- diag(K)
  X <- a * id[j, ] + b * id[j + 1L, ] + (a^3 - a) * h[j]^2 / 6 * F2[j, ] +
    (b^3 - b) * h[j]^2 / 6 * F2[j + 1L, ]
  list(X = X, S = crossprod(D, BD))
}

# Expected value of each column of the matrix y given x: a penalized cubic
# regression spline, the "cr" smooth of mgcv (Wood 2017, section 5.3.1), with
# 10 knots at evenly spaced distinct values of x and one basis for all
# columns, or the straight line, whichever has the lower generalized
# cross-validation (GCV) score. The score has a factor of 1.4 on the degrees
# of freedom so the fit does not follow noise, and it also chooses each
# column's penalty, from none to large. With fewer than four distinct values
# of x, the mean of y at each value.
#
# With `posterior = TRUE`, the fit has the attribute "posterior": for each
# column of y, a list of blocks list(rows, X, L), rows NULL for all rows, such
# that X L z, z standard normal, is a draw from the posterior of the fitted
# values less the fit (.pex_voi_se()): L L' is the covariance of the
# coefficients, mgcv's vcov() for the fit's penalty, with the residual
# variance RSS / (n - effective degrees of freedom), or `sigma2` (one per
# column) if given. The attribute "residual" then has each column's RSS and
# residual degrees of freedom (rows "rss" and "df"), for a variance pooled
# over several fits.
.pex_smooth_fit <- function(x, y, posterior = FALSE, sigma2 = NULL) {
  gamma <- 1.4
  n <- nrow(y)
  ux <- sort(unique(x))
  if (length(ux) < 4L) {
    fit <- y
    for (d in seq_len(ncol(y))) fit[, d] <- stats::ave(y[, d], x)
    if (posterior) {
      # The means are independent, each with the residual variance over its
      # number of samples; with as many values as samples, the variance is
      # unknown (NaN).
      group <- match(x, ux)
      indicators <- outer(group, seq_along(ux), "==") * 1
      size <- tabulate(group, length(ux))
      residual <- rbind(rss = colSums((y - fit)^2), df = n - length(ux))
      s2 <- unname(sigma2 %||% (residual["rss", ] / residual["df", ]))
      attr(fit, "posterior") <- lapply(s2, function(v) {
        list(list(rows = NULL, X = indicators, L = diag(sqrt(v / size), length(ux))))
      })
      attr(fit, "residual") <- residual
    }
    return(fit)
  }
  K <- min(10L, length(ux))
  basis <- .pex_cr_basis(x, K)
  X <- basis$X
  S <- basis$S
  # With X'X = R'R (X'X is at least the identity, so R is accurate) and
  # R'^-1 S R^-1 = U diag(ev) U', the coefficients for penalty lambda are
  # R^-1 U diag(1 / (1 + lambda ev)) z, with z = U'R'^-1 X'y. The two smallest
  # eigenvalues are 0 (the straight lines, which the penalty leaves alone);
  # rounding can make others 0 too, which then stay unpenalized.
  Ri <- backsolve(chol(crossprod(X)), diag(K))
  eg <- eigen(crossprod(Ri, S %*% Ri), symmetric = TRUE)
  ev <- c(pmax(eg$values[seq_len(K - 2L)], 0), 0, 0)
  RiU <- Ri %*% eg$vectors
  z <- crossprod(RiU, crossprod(X, y))
  rss_unpenalized <- colSums((y - X %*% (RiU %*% z))^2)
  lambda <- c(0, 10^seq(log10(1e-3 / max(ev)), log10(1e3 / min(ev[ev > 0])), by = 0.001))
  shrink <- 1 / (1 + outer(lambda, ev))
  edf <- rowSums(shrink)
  rss <- (1 - shrink)^2 %*% z^2 + rep(rss_unpenalized, each = length(lambda))
  gcv <- n * rss / (n - gamma * edf)^2
  gcv[n - gamma * edf <= 0, ] <- Inf
  best <- apply(gcv, 2L, which.min)
  fit <- X %*% (RiU %*% (t(shrink[best, , drop = FALSE]) * z))
  # The straight line is the spline's limit for a large penalty; fitting it
  # directly makes it exact, also when the spline is built on the ranks.
  xc <- x - mean(x)
  line <- rep(colMeans(y), each = n) + outer(xc, drop(crossprod(xc, y)) / sum(xc^2))
  rss_line <- colSums((y - line)^2)
  use_line <- n * rss_line / (n - gamma * 2)^2 <= gcv[cbind(best, seq_along(best))]
  fit[, use_line] <- line[, use_line]
  if (posterior) {
    # The line's intercept (the mean) and slope are independent. The spline's
    # coefficients for penalty lambda have covariance sigma^2 (X'X + lambda
    # S)^-1 = sigma^2 R^-1 U diag(1 / (1 + lambda ev)) U' R'^-1.
    line_x <- cbind(1, xc)
    residual <- rbind(rss = ifelse(use_line, rss_line, rss[cbind(best, seq_along(best))]),
                      df = ifelse(use_line, n - 2, n - edf[best]))
    s2 <- unname(sigma2 %||% (residual["rss", ] / residual["df", ]))
    attr(fit, "posterior") <- lapply(seq_len(ncol(y)), function(d) {
      if (use_line[d]) {
        list(list(rows = NULL, X = line_x, L = diag(sqrt(s2[d] / c(n, sum(xc^2))))))
      } else {
        list(list(rows = NULL, X = X, L = RiU * rep(sqrt(s2[d] * shrink[best[d], ]), each = K)))
      }
    })
    attr(fit, "residual") <- residual
  }
  fit
}

# Knots per parameter of the regression of a group, as in the voi package:
# mgcv's five for two or three parameters, four for four.
.pex_group_knots <- function(d) ifelse(d >= 4, 4L, 5L)

# PSA samples a group of d parameters needs: twice the number of
# coefficients of its regression (50, 250 and 512), and 512 for a Gaussian
# process of five or more, as a larger group never needs fewer.
.pex_group_samples <- function(d) {
  d <- pmin(d, 4)
  2 * .pex_group_knots(d)^d
}

# Expected value of each column of the matrix y given the two to four
# columns of xs (a group of parameters): the tensor product of the
# parameters' cubic regression splines, mgcv's te(..., bs = "cr"), with one
# penalty per parameter. The product is constrained to have mean 0, so it is
# orthogonal to the intercept, which is the mean of y. The penalties are
# chosen for each column of y by GCV with the factor 1.4 of .pex_smooth_fit(),
# between 1e-5 and 1e7 times the mean diagonal of X'X. At the upper end the
# fit is the penalties' limit, the products of straight lines in each
# parameter, to a negligible difference; past it, rounding in the penalties
# (about 1e-16 of their size) would start to penalize those products too.
# Smaller penalties would make M too close to singular to factorize where the
# samples barely determine some coefficients, as in the corners of the
# parameters' range. With `posterior = TRUE`, the attribute "posterior" is as
# in .pex_smooth_fit(), with two blocks per column: the intercept and the
# product, whose coefficients are independent as the product is centered.
.pex_tensor_fit <- function(xs, y, posterior = FALSE) {
  gamma <- 1.4
  n <- nrow(y)
  d <- ncol(xs)
  k <- .pex_group_knots(d)
  X <- matrix(1, n, 1L)
  S <- list()
  for (j in seq_len(d)) {
    m <- .pex_cr_basis(xs[, j], k)
    # Each parameter's penalty is scaled to a largest eigenvalue of 1, as in
    # mgcv. Row by row, X becomes the Kronecker product of X and the new basis,
    # so the index of an earlier parameter changes slowest, as does the first
    # factor's in kronecker().
    Sj <- m$S / max(eigen(m$S, symmetric = TRUE, only.values = TRUE)$values)
    p <- ncol(X)
    X <- X[, rep(seq_len(p), each = k), drop = FALSE] * m$X[, rep(seq_len(k), p), drop = FALSE]
    S <- c(lapply(S, \(s) s %x% diag(k)), list(diag(p) %x% Sj))
  }
  # The columns of X Z sum to 0: Z spans the directions orthogonal to the
  # column sums of X.
  Z <- qr.Q(qr(colSums(X)), complete = TRUE)[, -1L, drop = FALSE]
  X <- X %*% Z
  S <- lapply(S, \(s) crossprod(Z, s %*% Z))
  mu <- colMeans(y)
  yc <- y - rep(mu, each = n)
  G <- crossprod(X)
  Xy <- crossprod(X, yc)
  scale <- mean(diag(G))
  lower <- log(1e-5 * scale)
  upper <- log(1e7 * scale)
  penalized <- function(rho) {
    M <- G
    for (j in seq_len(d)) M <- M + exp(rho[j]) * S[[j]]
    M
  }
  # Larger penalties only add to M, so if M is positive definite at the lower
  # bound, it is at every penalty searched.
  if (inherits(try(chol(penalized(rep(lower, d))), silent = TRUE), "try-error")) {
    stop("its parameters are too closely related in the PSA samples", call. = FALSE)
  }
  coefficients <- function(R, col) {
    backsolve(R, forwardsolve(R, Xy[, col], upper.tri = TRUE, transpose = TRUE))
  }
  score <- function(rho, col) {
    R <- chol(penalized(rho))
    edf <- 1 + sum(chol2inv(R) * G)
    rss <- sum((yc[, col] - X %*% coefficients(R, col))^2)
    n * rss / (n - gamma * edf)^2
  }
  # The search, on the logs of the penalties: the best common penalty on a
  # grid, then L-BFGS-B. The GCV score often has several local minima, so each
  # penalty alone is then tried over the grid, and L-BFGS-B starts again from
  # any better point, until no penalty alone improves the score.
  grid <- seq(lower, upper, length.out = 13L)
  fit <- matrix(mu, n, ncol(y), byrow = TRUE)
  blocks <- vector("list", ncol(y))
  ones <- matrix(1, n, 1L)
  for (col in seq_len(ncol(y))) {
    f <- function(rho) score(rho, col)
    common <- vapply(grid, \(r) f(rep(r, d)), numeric(1))
    rho <- rep(grid[which.min(common)], d)
    repeat {
      opt <- stats::optim(rho, f, method = "L-BFGS-B", lower = lower, upper = upper)
      rho <- opt$par
      best <- opt$value
      moved <- FALSE
      for (j in seq_len(d)) {
        trial <- vapply(grid, \(r) f(replace(rho, j, r)), numeric(1))
        if (min(trial) < best * (1 - 1e-9)) {
          rho[j] <- grid[which.min(trial)]
          best <- min(trial)
          moved <- TRUE
        }
      }
      if (!moved) break
    }
    R <- chol(penalized(rho))
    product <- X %*% coefficients(R, col)
    fit[, col] <- fit[, col] + product
    if (posterior) {
      # The residual variance over n less the effective degrees of freedom,
      # those of the intercept and of the product; the product's coefficients
      # have covariance sigma^2 M^-1 = sigma^2 R^-1 R'^-1.
      s2 <- sum((yc[, col] - product)^2) / (n - 1 - sum(chol2inv(R) * G))
      blocks[[col]] <- list(list(rows = NULL, X = ones, L = matrix(sqrt(s2 / n))),
                            list(rows = NULL, X = X,
                                 L = sqrt(s2) * backsolve(R, diag(ncol(X)))))
    }
  }
  if (posterior) attr(fit, "posterior") <- blocks
  fit
}

# Standard error of a value of information (EVPPI or EVSI) estimated from
# `fit`, the fitted incremental net benefits of each strategy but the
# comparator, as voi's se = TRUE: the standard deviation of the values of
# `draws` draws of the fitted values from their posterior, the blocks of
# .pex_smooth_fit() and .pex_tensor_fit() for each column. Each value is the
# mean of the largest fitted value (the comparator's being 0) minus the
# largest mean, which only rounding could take below 0; as in voi, it is not
# floored at 0. NA when a residual variance is unknown.
.pex_voi_se <- function(fit, posterior, draws = 1000L) {
  blocks <- unlist(posterior, recursive = FALSE)
  if (!all(vapply(blocks, \(b) all(is.finite(b$L)), logical(1)))) return(NA_real_)
  n <- nrow(fit)
  k <- ncol(fit)
  # The normals of every column and block first, in order, so that they do
  # not depend on the chunks: L z for each, ncol(L) x draws.
  lz <- lapply(posterior, function(column) {
    lapply(column, \(b) b$L %*% matrix(stats::rnorm(ncol(b$L) * draws), ncol(b$L)))
  })
  # A million fitted values at a time, of which a few matrices are kept at
  # once: about 40 MB.
  chunk <- max(1L, min(draws, floor(1e6 / n)))
  values <- numeric(draws)
  for (first in seq(1L, draws, by = chunk)) {
    idx <- first:min(draws, first + chunk - 1L)
    best <- matrix(0, n, length(idx))
    means <- matrix(0, k + 1L, length(idx))
    for (j in seq_len(k)) {
      g <- matrix(fit[, j], n, length(idx))
      for (b in seq_along(posterior[[j]])) {
        rows <- posterior[[j]][[b]]$rows
        add <- posterior[[j]][[b]]$X %*% lz[[j]][[b]][, idx, drop = FALSE]
        if (is.null(rows)) g <- g + add else g[rows, ] <- g[rows, ] + add
      }
      best <- pmax(best, g)
      means[j + 1L, ] <- colMeans(g)
    }
    values[idx] <- colMeans(best) - apply(means, 2L, max)
  }
  stats::sd(values)
}

# Expected value of each column of the matrix y given the five or more
# columns of xs (a group of parameters), by Gaussian process regression
# (Strong, Oakley and Brennan 2014) as in voi's gp(): on the first max_n
# samples, each parameter rescaled to 0 to 1 over them, with the
# hyperparameters of each column of y from its first min(30 x parameters,
# 250) samples.
.pex_gp_fit <- function(xs, y, max_n = 5000L) {
  n <- min(nrow(xs), max_n)
  x <- xs[seq_len(n), , drop = FALSE]
  # A parameter constant over these samples changes nothing (as a fixed one)
  # and has no range to rescale by.
  x <- x[, apply(x, 2L, \(v) any(v != v[1L])), drop = FALSE]
  if (ncol(x) == 0L) {
    stop("its parameters take a single value over the first ", n, " samples",
         call. = FALSE)
  }
  # From 111 parameters voi's prior, a product of densities, is 0 even at
  # the starting point.
  if (ncol(x) > 100L) {
    stop("a Gaussian process is fitted for up to 100 parameters; this group has ",
         ncol(x), call. = FALSE)
  }
  lo <- apply(x, 2L, min)
  x <- sweep(sweep(x, 2L, lo), 2L, apply(x, 2L, max) - lo, "/")
  y <- y[seq_len(n), , drop = FALSE]
  d <- ncol(x)
  first <- seq_len(min(30L * d, 250L, n))
  for (j in seq_len(ncol(y))) {
    hyper <- .pex_gp_hyper(x[first, , drop = FALSE], y[first, j])
    y[, j] <- .pex_gp_fitted(x, y[, j], hyper[seq_len(d)], hyper[d + 1L])
  }
  y
}

# Correlation lengths and nugget of a Gaussian process of the vector y on
# the rows of x, at their posterior mode, as voi's estimate.hyperparameters():
# Nelder-Mead from log values of 0, started again from its last solution
# until they move less than 0.05 in total, which voi repeats without a limit.
.pex_gp_hyper <- function(x, y) {
  d <- ncol(x)
  sq <- lapply(seq_len(d), \(k) outer(x[, k], x[, k], "-")^2)
  H <- cbind(1, x)
  theta <- numeric(d + 1L)
  for (run in 1:50) {
    new <- stats::optim(theta, .pex_gp_log_post, sq = sq, y = y, H = H,
                        method = "Nelder-Mead",
                        control = list(fnscale = -1, maxit = 10000L))$par
    settled <- sum(abs(new - theta)) < 0.05
    theta <- new
    if (settled) return(exp(theta))
  }
  stop("the hyperparameters of its Gaussian process did not settle in 50 runs of ",
       "the optimizer", call. = FALSE)
}

# Log posterior density of theta, the logs of the correlation lengths delta
# and of the nugget nu, given the vector y at the rows of H = (1, x), whose
# squared differences are the list sq, one matrix per parameter: voi's
# post.density(). The correlation of two rows is exp(-sum_k ((x_k - x'_k) /
# delta_k)^2); beta (flat prior) and sigma^2 (inverse gamma(0.001, 0.001))
# are integrated out, with a ridge of 1e-7 on H' S^-1 H; log delta_k ~
# N(0, 10^5) and nu ~ inverse gamma(0.001, 1). The prior is the product of
# the densities, as in voi, so it underflows to 0 for a small nugget (below
# 1/712 for five parameters, 1/410 for 50): the mode never has such a
# nugget, which keeps S well conditioned. A correlation matrix that cannot
# be factored gives -Inf too.
.pex_gp_log_post <- function(theta, sq, y, H) {
  d <- length(sq)
  delta <- exp(theta[seq_len(d)])
  nu <- exp(theta[d + 1L])
  D <- sq[[1L]] / delta[1L]^2
  for (k in seq_len(d)[-1L]) D <- D + sq[[k]] / delta[k]^2
  S <- exp(-D)
  diag(S) <- diag(S) + nu
  R <- tryCatch(chol(S), error = \(e) NULL)
  if (is.null(R)) return(-Inf)
  z <- backsolve(R, y, transpose = TRUE)
  h <- backsolve(R, H, transpose = TRUE)
  M <- crossprod(h) + 1e-7 * diag(ncol(H))
  hz <- crossprod(h, z)
  rss <- sum(z^2) - sum(hz * solve(M, hz))
  prior <- prod(stats::dnorm(theta[seq_len(d)], 0, sqrt(1e5))) *
    (1 / gamma(0.001) * nu^-1.001 * exp(-1 / nu))
  -sum(log(diag(R))) - sum(log(diag(chol(M)))) -
    (nrow(H) - ncol(H) + 0.002) / 2 * log(rss / 2 + 0.001) + log(prior)
}

# Fitted values of the vector y given the rows of x, for correlation lengths
# delta and nugget nu: the posterior mean H beta + A S^-1 (y - H beta), with
# A the correlations, S = A + nu I, H = (1, x) and beta = (H' S^-1 H +
# 1e-7 I)^-1 H' S^-1 y, written y - nu S^-1 (y - H beta) as A = S - nu I. S
# is built a column at a time and solved with its Cholesky factor, so at
# most two n x n matrices are held at once (400 MB for 5,000 samples).
.pex_gp_fitted <- function(x, y, delta, nu) {
  n <- nrow(x)
  xt <- t(x)
  S <- matrix(0, n, n)
  for (j in seq_len(n)) {
    s <- exp(-colSums(((xt - xt[, j]) / delta)^2))
    s[j] <- s[j] + nu
    S[, j] <- s
  }
  R <- chol(S)
  rm(S)
  H <- cbind(1, x)
  z <- backsolve(R, y, transpose = TRUE)
  h <- backsolve(R, H, transpose = TRUE)
  beta <- solve(crossprod(h) + 1e-7 * diag(ncol(H)), crossprod(h, z))
  r <- y - H %*% beta
  c(y - nu * backsolve(R, backsolve(R, r, transpose = TRUE)))
}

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
#'   because no formula uses them. Use [pex_tornado()].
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
  if (nr > 0L) {
    out <- .pex_engine(.pex_prepare(model), pm, run_labels = labels)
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
    }
  }
  b <- chk$out
  base_df <- data.frame(strategy = model$strategies$name, cost = unname(b$cost[1L, ]),
                        qaly = unname(b$qaly[1L, ]), ly = unname(b$ly[1L, ]),
                        stringsAsFactors = FALSE)
  structure(list(model = model, base = base_df, runs = runs, unused = unused), class = "pex_dsa")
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
#'   `"icer"`, `"inc_cost"` or `"inc_qaly"`. ICERs are `NA` when the
#'   incremental QALYs are 0, and an ICER tornado can mislead when the
#'   incremental QALYs change sign.
#' @param wtp Threshold for the INMB; defaults to the model setting.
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
                        outcome = c("inmb", "icer", "inc_cost", "inc_qaly"),
                        wtp = NULL) {
  if (!inherits(dsa, "pex_dsa")) {
    stop("'dsa' must be a pex_dsa object from pex_run_dsa().", call. = FALSE)
  }
  outcome <- match.arg(outcome)
  model <- dsa$model
  comparator <- .pex_comparator(model, comparator)
  wtp <- wtp %||% model$settings$wtp
  strategies <- model$strategies$name
  .pex_assert_strategy(intervention, strategies, "pex_tornado", "intervention")
  .pex_assert_strategy(comparator, strategies, "pex_tornado", "comparator")
  if (identical(intervention, comparator)) {
    stop("pex_tornado(): the intervention must differ from the comparator ('",
         comparator, "').", call. = FALSE)
  }
  metric <- function(ci, qi, cc, qc) {
    dc <- ci - cc
    dq <- qi - qc
    switch(outcome,
           inmb = wtp * dq - dc,
           icer = ifelse(dq == 0, NA_real_, dc / dq),
           inc_cost = dc,
           inc_qaly = dq)
  }
  b <- dsa$base
  base_result <- metric(b$cost[b$strategy == intervention], b$qaly[b$strategy == intervention],
                        b$cost[b$strategy == comparator], b$qaly[b$strategy == comparator])
  r <- dsa$runs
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
  out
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
  # Neighboring regions on the same side are merged before they are named.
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
#' between two neighboring values, the value at which the two strategies' net
#' monetary benefits are equal is found with [stats::uniroot()] to 1e-14 of
#' the range. A strategy that is optimal only between two neighboring values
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
#'   `strategy` and the discounted `cost`, `qaly` and `ly`, and `checks`, the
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
                 costs_at_start = costs_at_start),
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
#'
#' @return A data frame with one row per strategy and scenario, the base case
#'   first: `scenario`, `strategy`, `comparator`, `inc_cost`, `inc_qaly`,
#'   `icer`, `inmb`, `inmb_change` (the INMB minus that of the base case),
#'   `quadrant` and `cost_effective`.
#' @seealso [pex_plot_scenarios()]
#' @export
#'
#' @examples
#' sc <- pex_run_scenarios(pex_example("hiv"))
#' pex_compare_scenarios(sc, wtp = 10000)
pex_compare_scenarios <- function(x, intervention = NULL, comparator = NULL,
                                  wtp = NULL) {
  if (!inherits(x, "pex_scenarios")) {
    stop("'x' must be a pex_scenarios object from pex_run_scenarios().", call. = FALSE)
  }
  model <- x$model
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
  out <- out[order(match(out$strategy, intervention), match(out$scenario, labels)),
             c("scenario", "strategy", "comparator", "inc_cost", "inc_qaly", "icer",
               "inmb", "inmb_change", "quadrant", "cost_effective"), drop = FALSE]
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
#' The weight comes from the base case only.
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

#' People eligible for a budget impact
#'
#' The number of people eligible to start a strategy in each year (D268),
#' from a population and the fractions of it that are eligible, such as the
#' prevalence, the share diagnosed and the share treated, each year's
#' population growing by `growth`: for [pex_set_budget()]'s `eligible`.
#'
#' @param population The population in year 1.
#' @param fractions The fractions from 0 to 1 applied one after another, such
#'   as `c(prevalence = 0.01, diagnosed = 0.6, treated = 0.8)`.
#' @param years The number of years.
#' @param growth The yearly growth of the population, such as 0.005 for 0.5%.
#'
#' @return A numeric vector of the people eligible in each year.
#' @seealso [pex_set_budget()], [pex_uptake()]
#' @export
#'
#' @examples
#' pex_eligible(1e6, c(prevalence = 0.01, diagnosed = 0.6, treated = 0.8),
#'              years = 5, growth = 0.005)
pex_eligible <- function(population, fractions = 1, years = 5, growth = 0) {
  fn <- "pex_eligible(): "
  if (!is.numeric(population) || length(population) != 1L || !is.finite(population) ||
      population < 0) {
    stop(fn, "'population' must be a number of people, 0 or more.", call. = FALSE)
  }
  if (!is.numeric(fractions) || length(fractions) == 0L || any(!is.finite(fractions)) ||
      any(fractions < 0 | fractions > 1)) {
    stop(fn, "'fractions' must be fractions from 0 to 1.", call. = FALSE)
  }
  years <- .pex_check_num(years, "years", "pex_eligible", lower = 1)
  if (length(years) != 1L || years != round(years)) {
    stop(fn, "'years' must be a whole number of years.", call. = FALSE)
  }
  if (!is.numeric(growth) || length(growth) != 1L || !is.finite(growth) || growth <= -1) {
    stop(fn, "'growth' must be a yearly growth above -1 (-100%).", call. = FALSE)
  }
  population * prod(fractions) * (1 + growth)^(seq_len(years) - 1L)
}

#' Market uptake of a new technology
#'
#' The share of the market that a new technology takes in each year (D268),
#' rising from `start` to `peak` over `years_to_peak` years and staying there:
#' in a straight line, along an S-shaped curve (slow, then fast, then slow:
#' \eqn{start + (peak - start) (1 - \cos(\pi t / T)) / 2} in year \eqn{t}
#' for \eqn{T} years to the peak), or at the peak from year 1. For
#' [pex_set_budget()]'s `uptake`.
#'
#' @param years The number of years.
#' @param peak The share at the peak, from 0 to 1.
#' @param years_to_peak The years taken to reach the peak.
#' @param shape `"s"`, `"linear"` or `"constant"`.
#' @param start The share before year 1, from 0 to 1.
#'
#' @return A numeric vector of the shares in each year.
#' @seealso [pex_set_budget()], [pex_eligible()]
#' @export
#'
#' @examples
#' pex_uptake(5, peak = 0.6, years_to_peak = 4)
#' pex_uptake(5, peak = 0.6, years_to_peak = 4, shape = "linear")
pex_uptake <- function(years, peak, years_to_peak = years, shape = "s", start = 0) {
  fn <- "pex_uptake(): "
  ok <- \(v) is.numeric(v) && length(v) == 1L && is.finite(v)
  if (!ok(years) || years < 1 || years != round(years)) {
    stop(fn, "'years' must be a whole number of years.", call. = FALSE)
  }
  if (!ok(peak) || !ok(start) || peak < 0 || peak > 1 || start < 0 || start > 1) {
    stop(fn, "'peak' and 'start' must be shares from 0 to 1.", call. = FALSE)
  }
  if (!ok(years_to_peak) || years_to_peak <= 0) {
    stop(fn, "'years_to_peak' must be a number of years above 0.", call. = FALSE)
  }
  if (!is.character(shape) || length(shape) != 1L || !shape %in% c("s", "linear", "constant")) {
    stop(fn, "'shape' must be \"s\", \"linear\" or \"constant\".", call. = FALSE)
  }
  f <- pmin(seq_len(years) / years_to_peak, 1)
  f <- switch(shape, s = (1 - cos(pi * f)) / 2, linear = f, constant = rep(1, years))
  start + (peak - start) * f
}

#' Which inputs drive the uncertainty
#'
#' Regresses each sample's result of a probabilistic analysis on the sampled
#' parameters (D294): the incremental net monetary benefit of a strategy
#' against the comparator (or its incremental cost or QALYs). It gives each
#' parameter's standardized coefficient (the change in the result, in its
#' standard deviations, for one standard deviation of the parameter), the
#' share of the result's variance it explains alone (its squared
#' correlation), and the share lost when it is left out of the regression (its
#' partial R squared), which accounts for correlated parameters.
#'
#' @param psa The result of [pex_run_psa()].
#' @param strategy,comparator The strategies; by default the model's
#'   comparator and the first other strategy.
#' @param outcome `"inmb"`, `"cost"` or `"qaly"` (incremental).
#' @param wtp The willingness to pay of the INMB; by default the model's.
#' @param calculations Names of calculations that do not change over the
#'   cycles, regressed on beside the parameters, their values computed from
#'   each sample's parameters (item 173).
#'
#' @return A data frame with `parameter`, `coefficient` (standardized),
#'   `r2_alone` and `r2_partial`, ordered by the size of the coefficient, with
#'   the attribute `r2`, the share of variance the parameters explain together.
#' @seealso [pex_run_psa()], [pex_evppi()]
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 300)
#' head(pex_psa_drivers(psa))
pex_psa_drivers <- function(psa, strategy = NULL, comparator = NULL,
                            outcome = c("inmb", "cost", "qaly"), wtp = NULL,
                            calculations = NULL) {
  fn <- "pex_psa_drivers"
  if (!inherits(psa, "pex_psa")) stop(fn, "(): 'psa' must be the result of pex_run_psa().",
                                      call. = FALSE)
  outcome <- match.arg(outcome)
  model <- psa$model
  strategies <- psa$strategies
  comparator <- .pex_comparator(model, comparator)
  .pex_assert_strategy(comparator, strategies, fn, "comparator")
  strategy <- strategy %||% setdiff(strategies, comparator)[1L]
  .pex_assert_strategy(strategy, strategies, fn, "strategy")
  wtp <- wtp %||% model$settings$wtp
  i <- match(strategy, strategies)
  k <- match(comparator, strategies)
  dc <- psa$cost[, i] - psa$cost[, k]
  dq <- psa$qaly[, i] - psa$qaly[, k]
  y <- switch(outcome, inmb = wtp * dq - dc, cost = dc, qaly = dq)
  x <- as.matrix(psa$params)
  # Calculations as inputs beside the parameters (item 173).
  if (!is.null(calculations)) {
    unknown <- setdiff(calculations, model$calculations$name)
    if (!is.character(calculations) || length(unknown) > 0L) {
      stop(fn, "(): ", .pex_q(as.character(unknown)[1L]), " is not a calculation of the model.",
           call. = FALSE)
    }
    x <- cbind(x, .pex_psa_calculations(psa, calculations, fn))
  }
  vary <- apply(x, 2L, stats::sd) > 0
  x <- x[, vary, drop = FALSE]
  if (ncol(x) == 0L || stats::sd(y) == 0) {
    stop(fn, "(): no parameter varies, or the result does not, in this PSA.", call. = FALSE)
  }
  if (nrow(x) <= ncol(x) + 1L) {
    stop(fn, "(): the PSA needs more samples than parameters.", call. = FALSE)
  }
  z <- scale(x)
  zy <- (y - mean(y)) / stats::sd(y)
  fit <- stats::lm.fit(cbind(1, z), zy)
  r2 <- 1 - sum(fit$residuals^2) / sum(zy^2)
  r2_without <- vapply(seq_len(ncol(z)), function(j) {
    f <- stats::lm.fit(cbind(1, z[, -j, drop = FALSE]), zy)
    1 - sum(f$residuals^2) / sum(zy^2)
  }, 0)
  coef <- fit$coefficients[-1L]
  coef[is.na(coef)] <- 0
  out <- data.frame(parameter = colnames(x), coefficient = unname(coef),
                    r2_alone = as.vector(stats::cor(x, y))^2,
                    r2_partial = pmax(r2 - r2_without, 0), stringsAsFactors = FALSE)
  out <- out[order(-abs(out$coefficient)), ]
  rownames(out) <- NULL
  structure(out, r2 = r2, outcome = outcome, strategies = c(strategy, comparator))
}

#' The value of information of each scenario or subgroup
#'
#' The EVPI, and the EVPPI of chosen parameters, of each scenario of
#' [pex_run_psa_scenarios()] or each subgroup (and the population) of
#' [pex_run_psa_subgroups()] (D295), at one willingness to pay: whether more
#' research is worth more in some settings or groups than in others.
#'
#' @param x The result of [pex_run_psa_scenarios()] or
#'   [pex_run_psa_subgroups()].
#' @param wtp The willingness to pay; by default the model's.
#' @param parameters Parameters (or a list of groups) whose EVPPI to give, as
#'   in [pex_evppi()]; `NULL` for the EVPI only.
#' @param population The number of people the decision concerns.
#'
#' @return A data frame with `run` (the scenario or subgroup), `evpi` and, for
#'   each parameter or group, its EVPPI in a column of its name.
#' @seealso [pex_evpi()], [pex_evppi()]
#' @export
pex_voi_by <- function(x, wtp = NULL, parameters = NULL, population = 1) {
  fn <- "pex_voi_by"
  if (!inherits(x, c("pex_psa_scenarios", "pex_psa_subgroups"))) {
    stop(fn, "(): 'x' must be the result of pex_run_psa_scenarios() or ",
         "pex_run_psa_subgroups().", call. = FALSE)
  }
  wtp <- wtp %||% x$model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp)) {
    stop(fn, "(): 'wtp' must be one number.", call. = FALSE)
  }
  rows <- lapply(names(x$runs), function(nm) {
    psa <- x$runs[[nm]]
    out <- data.frame(run = nm, evpi = pex_evpi(psa, wtp, population)$evpi,
                      stringsAsFactors = FALSE)
    if (!is.null(parameters)) {
      ev <- pex_evppi(psa, wtp, parameters, population)
      for (k in seq_len(nrow(ev))) out[[ev$parameter[k]]] <- ev$evppi[k]
    }
    out
  })
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  structure(out, wtp = wtp, population = population)
}

#' Structural uncertainty: scenarios averaged inside the PSA
#'
#' Treats the base case and scenarios of [pex_run_psa_scenarios()] as rival
#' model structures with weights, such as experts' beliefs in each (D297).
#' Each sample of the result takes its costs, effects and parameters from one
#' structure, each structure getting its weight's share of the samples in an
#' order drawn with `seed`, so that the summaries, acceptability curves and
#' EVPI of the result include the uncertainty about the structure (the
#' parameter approach of Bojke et al. 2009). The runs share the parameters'
#' draws, so a sample's structure is all that its choice changes.
#'
#' The value of knowing which structure is right comes from all the
#' structures' samples, not only those drawn: the weighted mean of each
#' structure's largest expected net benefit minus the largest weighted mean
#' net benefit.
#'
#' @param x The result of [pex_run_psa_scenarios()].
#' @param weights The structures' weights, named by the runs of `x` (the base
#'   case's name and the scenarios'); runs left out are not used. They are
#'   scaled to add up to 1. By default, equal weights for every run.
#' @param wtp The willingness to pay of the value of knowing the structure; by
#'   default the model's. Several values give one row each.
#' @param seed The seed of the order of the structures among the samples.
#'
#' @return A PSA, as from [pex_run_psa()], with the field `structure` (each
#'   sample's structure) and the attributes `structures` (a data frame of
#'   `structure` and `weight`) and `structure_value` (a data frame of `wtp`
#'   and `value`, per person).
#' @references Bojke L, Claxton K, Sculpher M, Palmer S. Characterizing
#'   structural uncertainty in decision analytic models: a review and
#'   application of methods. Value Health. 2009;12(5):739-749.
#' @seealso [pex_run_psa_scenarios()], [pex_evpi()]
#' @export
#'
#' @examples
#' m <- pex_add_discount_scenarios(pex_example("hiv"))
#' x <- pex_run_psa_scenarios(m, n_sim = 200, seed = 1)
#' w <- c("Base case" = 0.6, "Time horizon 10 years" = 0.4)
#' s <- pex_structural_psa(x, w)
#' attr(s, "structure_value")
pex_structural_psa <- function(x, weights = NULL, wtp = NULL, seed = 12345L) {
  fn <- "pex_structural_psa"
  if (!inherits(x, "pex_psa_scenarios")) {
    stop(fn, "(): 'x' must be the result of pex_run_psa_scenarios().", call. = FALSE)
  }
  runs <- names(x$runs)
  weights <- weights %||% stats::setNames(rep(1, length(runs)), runs)
  if (!is.numeric(weights) || is.null(names(weights)) || any(!is.finite(weights)) ||
      any(weights < 0) || sum(weights) <= 0 || anyDuplicated(names(weights))) {
    stop(fn, "(): 'weights' must be numbers of at least 0 named by the runs of 'x', ",
         "with a sum above 0.", call. = FALSE)
  }
  unknown <- setdiff(names(weights), runs)
  if (length(unknown) > 0L) {
    stop(fn, "(): ", .pex_q(unknown[1L]), " is not a run of 'x' (", .pex_and(.pex_q(runs)),
         ").", call. = FALSE)
  }
  weights <- weights[weights > 0] / sum(weights)
  if (length(weights) < 2L) {
    stop(fn, "(): give at least two structures a weight above 0.", call. = FALSE)
  }
  wtp <- wtp %||% x$model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) == 0L || any(!is.finite(wtp)) || any(wtp < 0)) {
    stop(fn, "(): 'wtp' must be numbers of at least 0.", call. = FALSE)
  }
  .pex_check_seed(seed, fn)
  psas <- x$runs[names(weights)]
  n <- nrow(psas[[1L]]$cost)
  # Each structure's share of the samples, the remainders to the largest
  # fractions, in an order drawn with the seed.
  counts <- floor(weights * n)
  extra <- n - sum(counts)
  if (extra > 0) {
    top <- order(-(weights * n - counts))[seq_len(extra)]
    counts[top] <- counts[top] + 1
  }
  if (!is.null(seed)) {
    restore <- .pex_keep_random()
    on.exit(restore(), add = TRUE)
    set.seed(seed)
  }
  drawn <- sample(rep(seq_along(weights), counts))
  out <- psas[[1L]]
  for (f in names(out)) {
    v <- out[[f]]
    if (is.data.frame(v) && nrow(v) == n) {
      for (k in seq_along(psas)[-1L]) {
        rows <- which(drawn == k)
        v[rows, ] <- psas[[k]][[f]][rows, , drop = FALSE]
      }
      out[[f]] <- v
    } else if ((is.matrix(v) || is.array(v)) && dim(v)[1L] == n) {
      mixed <- matrix(v, n)
      for (k in seq_along(psas)[-1L]) {
        rows <- which(drawn == k)
        mixed[rows, ] <- matrix(psas[[k]][[f]], n)[rows, , drop = FALSE]
      }
      out[[f]] <- array(mixed, dim(v), dimnames(v))
    }
  }
  out["scenario"] <- list(NULL)
  out$checks <- unique(do.call(rbind, lapply(psas, `[[`, "checks")))
  out$structure <- names(weights)[drawn]
  values <- vapply(wtp, function(w) {
    nb <- vapply(psas, \(p) colMeans(w * p$qaly - p$cost), numeric(ncol(out$cost)))
    max(sum(weights * apply(nb, 2L, max)) - max(nb %*% weights), 0)
  }, numeric(1))
  attr(out, "structures") <- data.frame(structure = names(weights), weight = unname(weights),
                                        stringsAsFactors = FALSE)
  attr(out, "structure_value") <- data.frame(wtp = wtp, value = values)
  out
}
