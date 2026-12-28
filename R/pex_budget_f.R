# Budget impact: the table, its people, costs, outcomes and scenarios ----------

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
