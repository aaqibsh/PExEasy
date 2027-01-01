# Outcomes counted in their own units (D255) -------------------------------------

#' Outcomes counted in their own units
#'
#' Each strategy's total of each outcome that a model counts in its own units
#' (`natural_outcomes` of [pex_model()]), such as strokes or cases detected,
#' with the cost of each one avoided or gained: the incremental analysis of
#' [pex_icer()] with the outcome as the effect, its total for an outcome that
#' is better when there are more, and its total with the sign changed for one
#' that is better when there are fewer. From a probabilistic analysis, each
#' strategy's mean total with its 95% interval.
#'
#' A decision tree counts each outcome once at each node, weighted by the
#' share of the cohort that reaches it. A model with cycles counts an outcome
#' as it counts costs: in each state per cycle or per year (`unit`), on
#' entering a state and at the start, discounted at the effects' rate when
#' its `discount` is `TRUE`. A simulation compares its outcomes of kind
#' `"other"` whose column `better` (of the `outcomes` section) is `"fewer"`
#' or `"more"`, as the simulation counts them, in its base case and in each
#' PSA sample (L34). [pex_tornado()] and [pex_compare_scenarios()] give the
#' one-way and scenario analyses of an outcome's difference and of the cost of
#' each one avoided or gained, for every model type.
#'
#' @param x A `pex_results` object from [pex_run()] or a `pex_psa` object from
#'   [pex_run_psa()].
#' @param comparator Name of the strategy the differences are from; by default
#'   the model's comparator.
#'
#' @return A data frame with a row for each outcome and strategy: `outcome`,
#'   `strategy` and `better`, then
#'   * from a base case: `value` (the total as the outcome counts it),
#'     `value_undisc` (without discounting), `difference` (from the
#'     comparator), and from the incremental analysis `status`,
#'     `compared_to`, `inc_cost`, `inc_effect` (the number avoided, or
#'     gained, compared with the strategy before it on the frontier) and
#'     `icer` (the cost of each one avoided or gained);
#'   * from a probabilistic analysis: `mean`, `lower` and `upper` (the 2.5%
#'     and 97.5% quantiles over the samples) of the total, and
#'     `difference`, `difference_lower` and `difference_upper` of its
#'     difference from the comparator.
#' @seealso [pex_icer()], [pex_run()]
#' @export
#'
#' @examples
#' res <- pex_run(pex_example("tegaderm_tree"))
#' pex_outcomes(res)
pex_outcomes <- function(x, comparator = NULL) {
  fn <- "pex_outcomes"
  if (!inherits(x, c("pex_results", "pex_psa"))) {
    stop(fn, "(): 'x' must be results from pex_run() or pex_run_psa().", call. = FALSE)
  }
  model <- x$model
  if (model$type == "des") {
    # A simulation compares its outcomes of kind "other" whose column
    # `better` says fewer or more are better (L34), in its base case or each
    # PSA sample.
    no <- .pex_natural_list(model)
    if (nrow(no) == 0L) {
      stop(fn, "(): the simulation compares none of its outcomes in their own units: set ",
           "'better' (fewer or more) for its outcomes of kind \"other\".", call. = FALSE)
    }
    if (!inherits(x, "pex_psa")) {
      x$natural_outcomes <- data.frame(outcome = x$outcomes$variable,
                                       strategy = x$outcomes$strategy,
                                       value = x$outcomes$value,
                                       value_undisc = x$outcomes$value_undisc,
                                       stringsAsFactors = FALSE)
    }
  } else {
    no <- model$natural_outcomes
  }
  if (is.null(no) || nrow(no) == 0L) {
    stop(fn, "(): the model counts no outcomes in their own units; add them to its ",
         "natural_outcomes.", call. = FALSE)
  }
  strategies <- model$strategies$name
  comp <- .pex_comparator(model, comparator)
  .pex_assert_strategy(comp, strategies, fn, "comparator")
  k_comp <- match(comp, strategies)
  if (inherits(x, "pex_psa")) {
    oc <- x$natural_outcomes
    if (is.null(oc)) {
      stop(fn, "(): this PSA kept no outcomes counted in their own units; run it again.",
           call. = FALSE)
    }
    q <- function(m, p) apply(m, 2L, stats::quantile, probs = p, names = FALSE)
    rows <- lapply(seq_len(nrow(no)), function(o) {
      v <- matrix(oc[, o, ], nrow = dim(oc)[1L])
      d <- v - v[, k_comp]
      data.frame(outcome = no$name[o], strategy = strategies, better = no$better[o],
                 mean = colMeans(v), lower = q(v, 0.025), upper = q(v, 0.975),
                 difference = colMeans(d), difference_lower = q(d, 0.025),
                 difference_upper = q(d, 0.975), stringsAsFactors = FALSE)
    })
  } else {
    tab <- x$natural_outcomes
    cost <- x$summary$cost[match(strategies, x$summary$strategy)]
    rows <- lapply(seq_len(nrow(no)), function(o) {
      t_o <- tab[tab$outcome == no$name[o], , drop = FALSE]
      t_o <- t_o[match(strategies, t_o$strategy), , drop = FALSE]
      sign <- if (no$better[o] == "more") 1 else -1
      ic <- pex_icer(cost, sign * t_o$value, strategies)
      ic <- ic[match(strategies, ic$strategy), , drop = FALSE]
      data.frame(outcome = no$name[o], strategy = strategies, better = no$better[o],
                 value = t_o$value, value_undisc = t_o$value_undisc,
                 difference = t_o$value - t_o$value[k_comp], status = ic$status,
                 compared_to = ic$compared_to, inc_cost = ic$inc_cost,
                 inc_effect = ic$inc_effect, icer = ic$icer, stringsAsFactors = FALSE)
    })
  }
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  out
}

# The outcomes that a model counts in their own units, with whether fewer or
# more of each are better (D255, L34): those of a Markov or partitioned
# survival model or a tree (`natural_outcomes`), or a simulation's outcomes of
# kind "other" whose column `better` says fewer or more. A data frame with
# `name` and `better`, with no rows where there are none.
.pex_natural_list <- function(model) {
  if (identical(model$type, "des")) {
    oc <- model$outcomes
    better <- oc$better %||% rep("", nrow(oc))
    better[is.na(better)] <- ""
    sel <- oc$kind == "other" & better %in% c("fewer", "more")
    return(data.frame(name = oc$variable[sel], better = better[sel], stringsAsFactors = FALSE))
  }
  no <- model$natural_outcomes
  if (is.null(no) || nrow(no) == 0L) {
    return(data.frame(name = character(0), better = character(0), stringsAsFactors = FALSE))
  }
  data.frame(name = no$name, better = no$better, stringsAsFactors = FALSE)
}

# Each run's totals of the outcomes counted in their own units, as they are
# counted (D255; the engine's discounted totals are undiscounted for an
# outcome counted as it is), for the one-way and scenario analyses (L34): a
# matrix with a row per run and strategy, the strategies fastest as in the
# analyses' tables, and a column per outcome; NULL without such outcomes.
.pex_counted_outcomes <- function(out, model) {
  no <- .pex_natural_list(model)
  if (nrow(no) == 0L || is.null(out$oc_disc)) return(NULL)
  oc <- out$oc_disc
  d <- dim(oc)
  m <- matrix(aperm(oc, c(3L, 1L, 2L)), d[1L] * d[3L], d[2L])
  colnames(m) <- no$name
  m
}

# The cost-consequence table of a base case (D255): each strategy's costs (by
# category when there are several), QALYs and life years and each outcome
# counted in its own units, formatted for the app and the report.
.pex_cost_consequence_table <- function(res) {
  s <- res$summary
  strategies <- s$strategy
  pick <- function(df, key, col, k) {
    rows <- df[df[[key]] == k, , drop = FALSE]
    rows[[col]][match(strategies, rows$strategy)]
  }
  cats <- res$model$cost_categories$name
  cols <- list(Strategy = strategies)
  if (length(cats) > 1L) {
    for (k in cats) {
      cols[[paste("Cost:", k)]] <- .pex_fmt_cost(pick(res$costs_by_category, "category", "cost", k))
    }
  }
  cols[["Total cost"]] <- .pex_fmt_cost(s$cost)
  cols[["QALYs"]] <- .pex_fmt_small(s$qaly)
  cols[["Life years"]] <- .pex_fmt_small(s$ly)
  for (k in res$model$natural_outcomes$name) {
    cols[[k]] <- .pex_fmt_small(pick(res$natural_outcomes, "outcome", "value", k))
  }
  data.frame(cols, check.names = FALSE, stringsAsFactors = FALSE)
}

# One outcome's totals and incremental analysis (pex_outcomes() of a base
# case), formatted for the app and the report.
.pex_outcome_table <- function(tab, outcome) {
  t_o <- tab[tab$outcome == outcome, , drop = FALSE]
  fewer <- t_o$better[1L] == "fewer"
  out <- data.frame(Strategy = t_o$strategy, Total = .pex_fmt_small(t_o$value),
                    Difference = .pex_fmt_small(t_o$difference), Status = t_o$status,
                    `Compared with` = ifelse(is.na(t_o$compared_to), "", t_o$compared_to),
                    `Inc. cost` = .pex_fmt_cost(t_o$inc_cost),
                    check.names = FALSE, stringsAsFactors = FALSE)
  out[[if (fewer) "Avoided" else "Gained"]] <- .pex_fmt_small(t_o$inc_effect)
  out[[if (fewer) "Cost per one avoided" else "Cost per one gained"]] <- .pex_fmt(t_o$icer, 0)
  out
}

# The caption of one outcome's table: its name, its description and how it
# is counted.
.pex_outcome_caption <- function(model, outcome, comparator) {
  no <- model$natural_outcomes
  k <- match(outcome, no$name)
  desc <- no$description[k]
  counted <- if (model$type == "decision_tree" || !no$discount[k]) "not discounted" else
    "discounted at the effects' rate"
  paste0(outcome, if (nzchar(desc)) paste0(" (", desc, ")"), ": ",
         if (no$better[k] == "fewer") "fewer are better" else "more are better", ", ",
         counted, "; differences from ", comparator)
}

# The report's section of the outcomes counted in their own units (D255):
# the cost-consequence table, then each outcome's incremental analysis.
.pex_report_outcomes <- function(res) {
  if (res$model$type == "des") {
    tab <- tryCatch(pex_outcomes(res), error = \(e) NULL)
    if (is.null(tab)) return(NULL)
    comp <- .pex_comparator(res$model)
    oc <- res$model$outcomes
    return(c("<h3>Outcomes in their own units</h3>", unlist(lapply(unique(tab$outcome), function(k) {
      desc <- oc$description[match(k, oc$variable)]
      cap <- paste0(k, if (!is.na(desc) && nzchar(desc)) paste0(" (", desc, ")"), ": ",
                    if (tab$better[tab$outcome == k][1L] == "fewer") "fewer" else "more",
                    " are better, discounted at the effects' rate; differences from ",
                    comp)
      .pex_html_table(.pex_outcome_table(tab, k), "lrrllrrr", caption = cap)
    }))))
  }
  no <- res$model$natural_outcomes
  if (is.null(no) || nrow(no) == 0L || is.null(res$natural_outcomes)) return(NULL)
  tab <- pex_outcomes(res)
  comp <- .pex_comparator(res$model)
  cc <- .pex_cost_consequence_table(res)
  c("<h3>Outcomes in their own units</h3>",
    .pex_html_table(cc, paste0("l", strrep("r", ncol(cc) - 1L)),
                    caption = "Costs and consequences"),
    unlist(lapply(no$name, function(k) {
      .pex_html_table(.pex_outcome_table(tab, k), "lrrllrrr",
                      caption = .pex_outcome_caption(res$model, k, comp))
    })))
}

#' Number needed to treat
#'
#' The absolute risk reduction (ARR) of each strategy against the comparator
#' and the number needed to treat (NNT) at chosen years (D263): the risk is
#' the share of the cohort in `states` at each year, as the model's trace has
#' it, by default the dead states, so the share who have died by then. The
#' ARR is the comparator's risk minus the strategy's, and the NNT is
#' \eqn{1 / ARR}: how many people the strategy must treat instead of the
#' comparator for one fewer to be in those states at that year. A negative
#' ARR is a risk increase, whose inverse is the number needed to harm (NNH).
#' Between the ends of cycles the trace is read by linear interpolation.
#'
#' With `outcome`, an outcome counted in its own units (D255), such as
#' infections, the risk is its undiscounted total per person over the time
#' horizon: the probability of the event when it happens once at most. This
#' is the way for a decision tree, which has no time.
#'
#' @param x Results of a base case ([pex_run()]) of a Markov, partitioned
#'   survival or decision tree model.
#' @param years The years at which to compare; by default 1, 5, 10 and 20
#'   that are within the time horizon, and the time horizon.
#' @param states The states whose share is the risk; by default the dead
#'   states.
#' @param outcome The name of an outcome counted in its own units, instead of
#'   states.
#' @param comparator The strategy compared with; by default the model's.
#'
#' @return A data frame with `strategy`, `compared_to`, `year` (`NA` for an
#'   outcome), `risk`, `risk_comparator`, `arr` (the comparator's risk less
#'   the strategy's; for an outcome of which more are better, the strategy's
#'   less the comparator's), `nnt` (\eqn{1 / |ARR|}, `Inf` when the risks are
#'   equal) and `effect` (`"treat"` where the strategy does better, `"harm"`
#'   where it does worse, `"none"`), for each strategy but the comparator.
#' @seealso [pex_outcomes()]
#' @export
#'
#' @examples
#' pex_nnt(pex_run(pex_example("hiv")), years = c(5, 10))
pex_nnt <- function(x, years = NULL, states = NULL, outcome = NULL, comparator = NULL) {
  fn <- "pex_nnt"
  if (!inherits(x, "pex_results")) {
    stop(fn, "(): 'x' must be results of a base case from pex_run().", call. = FALSE)
  }
  model <- x$model
  strategies <- model$strategies$name
  comp <- .pex_comparator(model, comparator)
  .pex_assert_strategy(comp, strategies, fn, "comparator")
  others <- setdiff(strategies, comp)
  if (!is.null(outcome)) {
    tab <- x$natural_outcomes
    if (!is.character(outcome) || length(outcome) != 1L || is.null(tab) ||
        !outcome %in% tab$outcome) {
      stop(fn, "(): 'outcome' must be the name of one of the model's outcomes counted in ",
           "their own units.", call. = FALSE)
    }
    t_o <- tab[tab$outcome == outcome, , drop = FALSE]
    risk <- stats::setNames(t_o$value_undisc, t_o$strategy)
    # An outcome of which more are better gains where the others lose (D417).
    no <- .pex_natural_list(model)
    more <- identical(no$better[match(outcome, no$name)], "more")
    return(.pex_nnt_rows(others, comp, NA_real_, rbind(risk), more))
  }
  if (model$type %in% c("des", "decision_tree") || is.null(x$trace)) {
    stop(fn, "(): a decision tree or simulation has no cohort trace; give an 'outcome' ",
         "counted in its own units.", call. = FALSE)
  }
  st <- model$states
  states <- states %||% st$name[st$dead]
  if (!is.character(states) || length(states) == 0L || !all(states %in% st$name)) {
    stop(fn, "(): 'states' must name states of the model", if (!any(st$dead)) {
      ", which has no dead state to use by default"
    }, ".", call. = FALSE)
  }
  horizon <- .pex_horizon_years(model$settings)
  if (is.null(years)) years <- unique(c(c(1, 5, 10, 20)[c(1, 5, 10, 20) < horizon], horizon))
  if (!is.numeric(years) || length(years) == 0L || anyNA(years) || any(years < 0) ||
      any(years > horizon + 1e-9)) {
    stop(fn, "(): 'years' must be numbers from 0 to the time horizon (",
         .pex_num_label(horizon, 6), " years).", call. = FALSE)
  }
  times <- .pex_cycle_times(model$settings)
  risk <- vapply(strategies, function(s) {
    share <- rowSums(x$trace[[s]][, states, drop = FALSE])
    stats::approx(times, share, xout = years, rule = 2)$y
  }, numeric(length(years)))
  risk <- matrix(risk, nrow = length(years), dimnames = list(NULL, strategies))
  .pex_nnt_rows(others, comp, years, risk)
}

# The rows of pex_nnt(): for each strategy and year (a row of `risk`, a
# matrix of years x strategies), its risk, the comparator's, the ARR and the
# NNT or NNH. `more`: more of the outcome is better, so the difference is the
# other way round.
.pex_nnt_rows <- function(others, comp, years, risk, more = FALSE) {
  out <- do.call(rbind, lapply(others, function(s) {
    arr <- (risk[, comp] - risk[, s]) * (if (more) -1 else 1)
    data.frame(strategy = s, compared_to = comp, year = years, risk = unname(risk[, s]),
               risk_comparator = unname(risk[, comp]), arr = unname(arr),
               nnt = 1 / abs(unname(arr)),
               effect = ifelse(abs(arr) < 1e-12, "none", ifelse(arr > 0, "treat", "harm")),
               stringsAsFactors = FALSE)
  }))
  out$nnt[out$effect == "none"] <- Inf
  rownames(out) <- NULL
  if (more) attr(out, "more") <- TRUE
  out
}

# The table of pex_nnt() in the report and the app: the year, the risks in
# per cent, the ARR in percentage points and the NNT or NNH, rounded up.
.pex_nnt_table <- function(tab, what) {
  pct <- \(v) paste0(format(round(100 * v, 2), nsmall = 2, trim = TRUE), "%")
  n <- ifelse(is.finite(tab$nnt), format(ceiling(tab$nnt), big.mark = ",", trim = TRUE), "")
  data.frame(Strategy = tab$strategy,
             Year = if (all(is.na(tab$year))) "Time horizon" else .pex_num_label(tab$year, 6),
             Risk = pct(tab$risk), `Risk of the comparator` = pct(tab$risk_comparator),
             `Absolute risk reduction` = pct(tab$arr),
             `Number needed` = ifelse(tab$effect == "none", "",
                                      paste(ifelse(tab$effect == "treat", "to treat:",
                                                   "to harm:"), n)),
             check.names = FALSE) |>
    stats::setNames(c("Strategy", "Year", "Risk", "Risk of the comparator",
                      if (isTRUE(attr(tab, "more"))) "Absolute increase" else
                        "Absolute risk reduction", "Number needed"))
}

# The report's section of the number needed to treat to avoid being in the
# dead states (D263): cohort models with a dead state and two strategies or
# more.
.pex_report_nnt <- function(res) {
  m <- res$model
  if (!m$type %in% c("markov", "psm") || !any(m$states$dead) || nrow(m$strategies) < 2L ||
      is.null(res$trace)) {
    return(NULL)
  }
  tab <- tryCatch(pex_nnt(res), error = function(e) NULL)
  if (is.null(tab)) return(NULL)
  c("<h3>Number needed to treat</h3>",
    paste0("<p>The risk is the share of the cohort that has died (is in ",
           .pex_xml(paste(.pex_q(m$states$name[m$states$dead]), collapse = ", ")),
           ") by each year; the number needed to treat is 1 / the absolute risk reduction ",
           "against ", .pex_xml(.pex_q(.pex_comparator(m))), ", rounded up.</p>"),
    .pex_html_table(.pex_nnt_table(tab), "lrrrrr", caption = "Number needed to treat"))
}

#' The value of implementation
#'
#' What getting everyone onto the best strategy is worth (D266): the expected
#' value of perfect implementation, the net monetary benefit of the strategy
#' that is best on average minus that of the strategies as they are used now,
#' in the shares `shares` (Fenwick, Claxton and Sculpher 2008). Given a
#' probabilistic analysis, the expected value of perfect information is
#' beside it, so that the value of acting on what is known can be weighed
#' against the value of learning more.
#'
#' @param x Results of a base case ([pex_run()]) or a probabilistic analysis
#'   ([pex_run_psa()]), whose mean costs and QALYs are used.
#' @param shares The shares of the strategies in use now, named by the
#'   strategies and adding up to 1; strategies left out have none.
#' @param wtp One or more thresholds per QALY; by default the model's.
#' @param population The number of people, such as from [pex_population()];
#'   the default 1 gives values per person.
#'
#' @return A data frame with `wtp`, `optimal` (the strategy best on average),
#'   `share_optimal` (its share now), `nmb_optimal` and `nmb_current` (per
#'   person), `implementation` (their difference times the population) and
#'   `evpi` (times the population, `NA` without a probabilistic analysis),
#'   with the attributes `shares` (every strategy's), `population`, `n_sim`
#'   (the samples of the probabilistic analysis, `NULL` for a base case) and
#'   `currency`.
#' @references Fenwick E, Claxton K, Sculpher M (2008). The value of
#'   implementation and the value of information: combined and uneven
#'   development. *Medical Decision Making* 28(1): 21-32.
#' @seealso [pex_evpi()], [pex_population()]
#' @export
#'
#' @examples
#' r <- pex_run(pex_example("hiv"))
#' pex_implementation(r, c(Monotherapy = 0.6, Combination = 0.4), wtp = 30000)
pex_implementation <- function(x, shares, wtp = NULL, population = 1) {
  fn <- "pex_implementation"
  if (!inherits(x, c("pex_results", "pex_psa"))) {
    stop(fn, "(): 'x' must be results from pex_run() or pex_run_psa().", call. = FALSE)
  }
  model <- x$model
  strategies <- model$strategies$name
  if (!is.numeric(shares) || is.null(names(shares)) || !all(names(shares) %in% strategies) ||
      anyDuplicated(names(shares)) || any(!is.finite(shares) | shares < 0) ||
      abs(sum(shares) - 1) > 1e-6) {
    stop(fn, "(): 'shares' must be shares of at least 0 named by the strategies, adding up ",
         "to 1.", call. = FALSE)
  }
  wtp <- wtp %||% model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) == 0L || any(!is.finite(wtp) | wtp < 0)) {
    stop(fn, "(): 'wtp' must be one or more thresholds of at least 0.", call. = FALSE)
  }
  .pex_check_population(population, fn)
  share <- stats::setNames(numeric(length(strategies)), strategies)
  share[names(shares)] <- shares
  psa <- inherits(x, "pex_psa")
  if (psa) {
    cost <- colMeans(x$cost)
    qaly <- colMeans(x$qaly)
    names(cost) <- names(qaly) <- x$strategies
  } else {
    s <- x$summary
    cost <- stats::setNames(s$cost, s$strategy)
    qaly <- stats::setNames(s$qaly, s$strategy)
  }
  cost <- cost[strategies]
  qaly <- qaly[strategies]
  rows <- lapply(wtp, function(l) {
    nmb <- l * qaly - cost
    k <- which.max(nmb)
    data.frame(wtp = l, optimal = strategies[k], share_optimal = unname(share[k]),
               nmb_optimal = unname(nmb[k]), nmb_current = sum(share * nmb),
               stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows)
  out$implementation <- (out$nmb_optimal - out$nmb_current) * population
  out$evpi <- if (psa) pex_evpi(x, wtp, population)$evpi else NA_real_
  # The inputs, for the report and methods (D235).
  attr(out, "shares") <- share
  attr(out, "population") <- population
  attr(out, "n_sim") <- if (psa) nrow(x$cost)
  attr(out, "currency") <- model$settings$currency
  out
}

#' Health displaced by the budget impact
#'
#' The health that a budget impact displaces elsewhere in the health system
#' (D267): each year's net budget impact divided by `k`, the cost at which
#' the system produces a QALY with the money it would have spent otherwise,
#' beside the QALYs the new mix gains that year, and their difference, the net
#' health effect. NICE's budget impact test asks for a commercial discussion
#' when the net budget impact is more than 20 million pounds in any of the
#' first three years; the result says whether it is (for budgets in GBP).
#'
#' @param budget A budget impact from [pex_budget_impact()].
#' @param k The cost per QALY of the health that the budget displaces; by
#'   default the model's willingness to pay. Estimates for the NHS in England
#'   are about 15,000 pounds (Claxton et al. 2015).
#'
#' @return A data frame with `year`, `impact`, `qaly_gained` (the new mix's
#'   undiscounted QALYs minus the current mix's), `displaced` (`impact / k`)
#'   and `net_health`, with the attribute `nice_test`: a list of the largest
#'   impact in the first three years and whether it is above 20 million
#'   (`NA` for a budget in another currency).
#' @references Claxton K, Martin S, Soares M, et al. (2015). Methods for the
#'   estimation of the National Institute for Health and Care Excellence
#'   cost-effectiveness threshold. *Health Technology Assessment* 19(14).
#' @seealso [pex_budget_impact()]
#' @export
#'
#' @examples
#' b <- pex_budget_impact(pex_run(pex_example("hiv")))
#' pex_health_displaced(b, k = 15000)
pex_health_displaced <- function(budget, k = NULL) {
  fn <- "pex_health_displaced"
  if (!inherits(budget, "pex_budget_impact")) {
    stop(fn, "(): 'budget' must be a budget impact from pex_budget_impact().", call. = FALSE)
  }
  if (!is.null(attr(budget, "n_sim")) || "scenario" %in% names(budget$years)) {
    stop(fn, "(): 'budget' must be the budget impact of a base case.", call. = FALSE)
  }
  k <- k %||% attr(budget, "wtp")
  if (!is.numeric(k) || length(k) != 1L || !is.finite(k) || k <= 0) {
    stop(fn, "(): 'k' must be a cost per QALY above 0.", call. = FALSE)
  }
  y <- budget$years
  o <- budget$outcomes
  gained <- if (is.null(o)) NA_real_ else o$qaly_difference[match(y$year, o$year)]
  out <- data.frame(year = y$year, impact = y$impact, qaly_gained = gained,
                    displaced = y$impact / k)
  out$net_health <- out$qaly_gained - out$displaced
  first <- y$impact[y$year <= 3]
  top <- if (length(first)) max(first) else NA_real_
  gbp <- identical(toupper(attr(budget, "currency") %||% ""), "GBP")
  attr(out, "nice_test") <- list(max_impact = top,
                                 exceeded = if (gbp) isTRUE(top > 2e7) else NA)
  attr(out, "k") <- k
  out
}

# The health displaced as a table of the report and the app (D267), with the
# sentence on NICE's budget impact test for a budget in GBP.
.pex_displaced_table <- function(d) {
  f <- \(v, digits = 1) format(round(v, digits), big.mark = ",", nsmall = digits, trim = TRUE)
  data.frame(Year = d$year, `Budget impact` = f(d$impact, 0), `QALYs gained` = f(d$qaly_gained),
             `QALYs displaced` = f(d$displaced), `Net health effect` = f(d$net_health),
             check.names = FALSE)
}

.pex_displaced_text <- function(d, currency) {
  t <- attr(d, "nice_test")
  k <- format(attr(d, "k"), big.mark = ",", scientific = FALSE, trim = TRUE)
  paste0("The QALYs displaced are each year's budget impact divided by ", k, " ", currency,
         " per QALY.", if (!is.na(t$exceeded)) {
           paste0(" NICE's budget impact test: the net budget impact in the first three years ",
                  "is at most ", format(round(t$max_impact), big.mark = ",", trim = TRUE),
                  " GBP, ", if (t$exceeded) "above" else "not above", " 20 million.")
         })
}

#' Where each input of a model is used
#'
#' Maps each parameter, calculation and lookup table of a model to the
#' formulas that use it (D271): directly, or through the calculations that use
#' it, which are named in `via`. Inputs that no formula uses are listed too,
#' as the attribute `unused`: an input that feeds nothing changes no result.
#'
#' @param model A `pex_model`.
#' @param input Names of inputs to map; by default all.
#'
#' @return A data frame with `input`, `kind` (`"parameter"`, `"calculation"`
#'   or `"table"`), `section` (the model's section of the formula), `used_in`
#'   (what the formula gives, such as "Transition A to B (Monotherapy)"),
#'   `via` (the calculation through which the input reaches it, `""` when
#'   direct) and `formula`, with the attribute `unused`.
#' @seealso [pex_validate()]
#' @export
#'
#' @examples
#' map <- pex_input_map(pex_example("hiv"))
#' map[map$input == "rr_comb", c("used_in", "via")]
#' attr(map, "unused")
pex_input_map <- function(model, input = NULL) {
  model <- .pex_read_model(model, "pex_input_map")
  pars <- model$parameters$name
  calcs <- model$calculations$name
  tabs <- unique(model$tables$name)
  inputs <- c(pars, calcs, tabs)
  kind <- c(rep("parameter", length(pars)), rep("calculation", length(calcs)),
            rep("table", length(tabs)))
  strat <- \(s) ifelse(nzchar(s), paste0(" (", s, ")"), " (all strategies)")
  # Every formula with what it gives.
  rows <- list()
  add <- function(section, used_in, formula) {
    if (length(formula)) {
      rows[[length(rows) + 1L]] <<- data.frame(section = section, used_in = used_in,
                                               formula = formula, stringsAsFactors = FALSE)
    }
  }
  x <- model$calculations
  add("calculations", paste("Calculation", x$name), x$expression)
  x <- model$transitions
  add("transitions", paste0("Transition ", x$from, " to ", x$to, strat(x$strategy)), x$expression)
  for (sec in c("curves", "initial_shares")) {
    x <- model[[sec]]
    if (!is.null(x) && nrow(x)) {
      what <- if (sec == "curves") "Curve of " else "Share at the start in "
      add(sec, paste0(what, x$state, strat(x$strategy)), x$expression)
    }
  }
  for (sec in c("state_values", "entry_values", "start_values")) {
    x <- model[[sec]]
    if (!is.null(x) && nrow(x)) {
      at <- switch(sec, state_values = " in ", entry_values = " on entering ",
                   start_values = " at the start in ")
      add(sec, paste0(x$value, at, x$state, strat(x$strategy)), x$expression)
    }
  }
  x <- model$node_values
  if (!is.null(x) && nrow(x)) {
    add("node_values", paste0(x$value, " at node ", x$node, strat(x$strategy)), x$expression)
  }
  x <- model$items
  if (!is.null(x) && nrow(x)) add("items", paste("Item", x$name), x$expression)
  x <- model$reactions
  if (!is.null(x) && nrow(x)) {
    add("reactions", paste0("Reaction to ", x$event, strat(x$strategy)), x$expression)
  }
  f <- do.call(rbind, rows)
  f <- f[nzchar(trimws(f$formula)), , drop = FALSE]
  symbols <- lapply(f$formula, function(text) {
    e <- tryCatch(.pex_parse(text, "pex_input_map"), error = function(err) NULL)
    if (is.null(e)) character(0) else intersect(all.names(e), inputs)
  })
  # The calculations that each input reaches, directly or through others.
  calc_rows <- which(f$section == "calculations")
  calc_of <- sub("^Calculation ", "", f$used_in[calc_rows])
  reaches <- lapply(inputs, function(nm) {
    found <- character(0)
    frontier <- nm
    while (length(frontier)) {
      hit <- calc_of[vapply(calc_rows, \(k) any(frontier %in% symbols[[k]]), TRUE)]
      new <- setdiff(hit, c(found, nm))
      found <- c(found, new)
      frontier <- new
    }
    found
  })
  names(reaches) <- inputs
  out <- do.call(rbind, lapply(seq_along(inputs), function(i) {
    nm <- inputs[i]
    direct <- which(vapply(symbols, \(s) nm %in% s, TRUE))
    via_rows <- lapply(reaches[[nm]], function(cl) {
      k <- which(vapply(symbols, \(s) cl %in% s, TRUE))
      if (length(k)) data.frame(k = k, via = cl) else NULL
    })
    via <- do.call(rbind, via_rows)
    if (!is.null(via)) via <- via[!via$k %in% direct & !duplicated(via$k), , drop = FALSE]
    k <- c(direct, via$k)
    if (!length(k)) return(NULL)
    data.frame(input = nm, kind = kind[i], section = f$section[k], used_in = f$used_in[k],
               via = c(rep("", length(direct)), via$via), formula = f$formula[k],
               stringsAsFactors = FALSE)
  }))
  if (is.null(out)) {
    out <- data.frame(input = character(), kind = character(), section = character(),
                      used_in = character(), via = character(), formula = character())
  }
  unused <- setdiff(inputs, out$input)
  if (!is.null(input)) out <- out[out$input %in% input, , drop = FALSE]
  rownames(out) <- NULL
  attr(out, "unused") <- unused
  out
}

#' Add disability-adjusted life years to a model
#'
#' Adds DALYs as an outcome counted in its own units (D279): each year in a
#' state counts its disability weight, and each year after death counts 1, to
#' the end of the time horizon (the years of life lost). [pex_outcomes()] then
#' gives each strategy's DALYs and the cost of each DALY averted. Set the time
#' horizon to the reference life expectancy of the cohort, as the years lost
#' count only up to it.
#'
#' The disability weights of the Global Burden of Disease studies are
#' published by IHME (ghdx.healthdata.org) under a non-commercial user
#' agreement, so they are not included: give the weights that you may use.
#'
#' @param model A Markov or partitioned survival model.
#' @param weights Named numbers from 0 to 1: each living state's disability
#'   weight. A living state not named has 0.
#' @param name The outcome's name.
#' @param discount Whether DALYs are discounted at the effects' rate.
#'
#' @return The model with the outcome and its values in every strategy.
#' @seealso [pex_outcomes()]
#' @export
#'
#' @examples
#' m <- pex_add_dalys(pex_example("hiv"), c("CD4 200-500" = 0.05,
#'                    "CD4 below 200" = 0.2, AIDS = 0.55))
#' pex_outcomes(pex_run(m))[, c("strategy", "value", "icer")]
pex_add_dalys <- function(model, weights, name = "dalys", discount = TRUE) {
  fn <- "pex_add_dalys"
  model <- .pex_read_model(model, fn)
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!model$type %in% c("markov", "psm")) {
    refuse("DALYs count years in states: the model must be Markov or partitioned survival.")
  }
  st <- model$states
  alive <- st$name[!st$dead]
  if (!is.numeric(weights) || is.null(names(weights)) || anyNA(weights) ||
      any(weights < 0 | weights > 1)) {
    refuse("'weights' must be named numbers from 0 to 1.")
  }
  bad <- setdiff(names(weights), alive)
  if (length(bad)) refuse(.pex_q(bad[1L]), " is not a living state of the model.")
  if (!any(st$dead)) refuse("the model has no dead state, so no years of life are lost.")
  if (!is.character(name) || length(name) != 1L || !grepl("^[A-Za-z][A-Za-z0-9_.]*$", name)) {
    refuse("'name' must be a name of letters, digits, dots and underscores.")
  }
  taken <- c(model$natural_outcomes$name, model$cost_categories$name, "utility", "qaly")
  if (name %in% taken) refuse(.pex_q(name), " is already a value of the model.")
  if (!is.logical(discount) || length(discount) != 1L || is.na(discount)) {
    refuse("'discount' must be TRUE or FALSE.")
  }
  w <- stats::setNames(rep(0, length(alive)), alive)
  w[names(weights)] <- weights
  value <- ifelse(st$dead, "1", .pex_num_text(unname(w[st$name])))
  x <- unclass(model)
  x$natural_outcomes <- rbind(x$natural_outcomes, .pex_df(data.frame(
    name = name, description = paste("Disability-adjusted life years: disability weights",
                                     "while alive, 1 per year after death"),
    unit = "year", discount = discount, better = "fewer", stringsAsFactors = FALSE),
    "natural_outcomes"))
  rows <- data.frame(strategy = rep(model$strategies$name, each = nrow(st)),
                     state = rep(st$name, nrow(model$strategies)), value = name,
                     expression = rep(value, nrow(model$strategies)),
                     stringsAsFactors = FALSE)
  x$state_values <- rbind(x$state_values, .pex_df(rows, "state_values"))
  .pex_as_model(x)
}

#' Cost-benefit analysis and return on investment
#'
#' Compares each strategy with the comparator in money (D280), as public
#' health programmes are often judged: the investment (the extra costs of the
#' cost categories named as the programme's), the savings (the lower costs of
#' the other categories), the health gained valued in money (the extra QALYs
#' times `value_per_qaly`), the net benefit, the benefit-cost ratio, the
#' return on investment, (benefits - investment) / investment, and the payback
#' year, when the benefits so far first reach the investment so far. With
#' `value_per_qaly = 0` the return is financial only.
#'
#' @param results The results of [pex_run()] for a cohort model or a tree.
#' @param investment The cost categories of the programme.
#' @param value_per_qaly The money value of a QALY.
#' @param comparator The strategy compared with; by default the model's.
#' @param discounted Whether the costs and QALYs are discounted.
#'
#' @return A data frame with a row for each other strategy: `strategy`,
#'   `compared_to`, `investment`, `savings`, `health_value`, `benefits`,
#'   `net_benefit`, `bcr`, `roi` and `payback_year` (years from the start,
#'   `NA` if the benefits never reach the investment or for a tree).
#' @seealso [pex_perspectives()], [pex_headroom()]
#' @export
#'
#' @examples
#' r <- pex_run(pex_example("hiv"))
#' pex_cost_benefit(r, investment = "drug", value_per_qaly = 20000)
pex_cost_benefit <- function(results, investment, value_per_qaly = 0, comparator = NULL,
                             discounted = TRUE) {
  fn <- "pex_cost_benefit"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!inherits(results, "pex_results")) refuse("'results' must be the results of pex_run().")
  model <- results$model
  if (model$type == "des") refuse("a simulation's costs are its outcomes: use a cohort model.")
  cats <- model$cost_categories$name
  if (!is.character(investment) || length(investment) == 0L || !all(investment %in% cats)) {
    refuse("'investment' must name cost categories of the model.")
  }
  if (!is.numeric(value_per_qaly) || length(value_per_qaly) != 1L || !is.finite(value_per_qaly) ||
      value_per_qaly < 0) {
    refuse("'value_per_qaly' must be a number of 0 or more.")
  }
  strategies <- model$strategies$name
  comp <- .pex_comparator(model, comparator)
  .pex_assert_strategy(comp, strategies, fn, "comparator")
  cc <- results$costs_by_category
  col <- if (discounted) "cost" else "cost_undisc"
  qcol <- if (discounted) "qaly" else "qaly_undisc"
  sum_of <- \(s, inv) sum(cc[[col]][cc$strategy == s & (cc$category %in% investment) == inv])
  qaly <- \(s) results$summary[[qcol]][results$summary$strategy == s]
  # Each cycle's investment and benefits, for the payback year.
  by_cycle <- function(s) {
    cy <- results$cycles_by_category
    if (is.null(cy)) return(NULL)
    ccol <- if (discounted) "cost_disc" else "cost"
    d <- cy[cy$strategy == s, , drop = FALSE]
    inv <- tapply(d[[ccol]] * (d$category %in% investment), d$cycle, sum)
    other <- tapply(d[[ccol]] * !(d$category %in% investment), d$cycle, sum)
    q <- results$cycles[[s]][[if (discounted) "qaly_disc" else "qaly"]]
    list(inv = inv, other = other, q = q,
         end = .pex_cycle_times(model$settings)[results$cycles[[s]]$cycle + 1L])
  }
  base <- by_cycle(comp)
  rows <- lapply(setdiff(strategies, comp), function(s) {
    inv <- sum_of(s, TRUE) - sum_of(comp, TRUE)
    savings <- sum_of(comp, FALSE) - sum_of(s, FALSE)
    health <- value_per_qaly * (qaly(s) - qaly(comp))
    benefits <- savings + health
    payback <- NA_real_
    now <- by_cycle(s)
    if (!is.null(now) && !is.null(base)) {
      gain <- cumsum((base$other - now$other) + value_per_qaly * (now$q - base$q))
      spent <- cumsum(now$inv - base$inv)
      hit <- which(gain >= spent & spent > 0)
      if (length(hit)) payback <- now$end[hit[1L]]
    }
    data.frame(strategy = s, compared_to = comp, investment = inv, savings = savings,
               health_value = health, benefits = benefits, net_benefit = benefits - inv,
               bcr = if (inv > 0) benefits / inv else NA_real_,
               roi = if (inv > 0) (benefits - inv) / inv else NA_real_,
               payback_year = payback, stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}

#' Results by year from shorter cycles
#'
#' Adds up each strategy's results by year of the time horizon (D291): costs,
#' QALYs and life years, without and with discounting, from a model whose
#' cycles are shorter than a year, such as weekly cycles that capture early
#' events. Each cycle counts in the year in which it starts, so a cycle that
#' runs over the end of a year counts in the year it began. The share of the
#' cohort in each state is the trace at the end of each year.
#'
#' @param results The results of [pex_run()] for a Markov or partitioned
#'   survival model.
#'
#' @return A data frame with `strategy`, `year`, `cost`, `qaly`, `ly`,
#'   `cost_disc`, `qaly_disc`, `ly_disc`, a column per state and, with the
#'   setting `start_date`, `date`: the date each year starts (item 221).
#' @seealso [pex_run()]
#' @export
#'
#' @examples
#' m <- pex_example("hiv")
#' m$settings$cycle_length <- 1 / 12
#' m$settings$n_cycles <- 240
#' head(pex_by_year(pex_run(m)))
pex_by_year <- function(results) {
  if (!inherits(results, "pex_results") || is.null(results$cycles) ||
      !results$model$type %in% c("markov", "psm")) {
    stop("pex_by_year(): 'results' must be the results of pex_run() for a Markov or ",
         "partitioned survival model.", call. = FALSE)
  }
  h <- results$model$settings$cycle_length
  rows <- lapply(names(results$cycles), function(s) {
    d <- results$cycles[[s]]
    year <- floor(d$time + 1e-9) + 1L
    sums <- vapply(c("cost", "qaly", "ly", "cost_disc", "qaly_disc", "ly_disc"),
                   \(v) tapply(d[[v]], year, sum), numeric(length(unique(year))))
    sums <- matrix(sums, ncol = 6L, dimnames = list(NULL, colnames(sums) %||%
      c("cost", "qaly", "ly", "cost_disc", "qaly_disc", "ly_disc")))
    years <- sort(unique(year))
    tr <- results$trace[[s]]
    # The trace at the end of each year: after the year's last cycle.
    last <- vapply(years, \(y) max(which(year == y)), 1L)
    out <- data.frame(strategy = s, year = years, sums, check.names = FALSE)
    cbind(out, as.data.frame(tr[last + 1L, , drop = FALSE], check.names = FALSE))
  })
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  start <- results$model$settings$start_date
  if (!is.null(start) && !is.na(start)) out$date <- .pex_date_at(start, out$year - 1)
  attr(out, "cycle_length") <- h
  out
}

# The dates `years` after `start` (year-month-day) (item 221): whole years
# by the calendar, the part of a year after them as 365.25 days a year.
.pex_date_at <- function(start, years) {
  d0 <- as.Date(start)
  whole <- floor(years + 1e-9)
  anniversary <- vapply(whole, function(w) {
    if (w <= 0) return(as.numeric(d0))
    as.numeric(seq(d0, by = paste(w, "years"), length.out = 2L)[2L])
  }, numeric(1))
  format(as.Date(anniversary + round((years - whole) * 365.25), origin = "1970-01-01"))
}

#' The spread of outcomes between patients
#'
#' Percentiles of each patient's costs, QALYs and life years in a simulation
#' or a microsimulation (D305), not only their means: how much one patient's
#' outcomes vary around the average, which the mean and its Monte Carlo error
#' do not show.
#'
#' @param x The results of [pex_run()] for a simulation (`type = "des"`), or
#'   of [pex_microsim()].
#' @param probs The percentiles, as probabilities.
#' @param discounted Whether the outcomes are discounted.
#' @return A data frame with a row per strategy and outcome (`cost`, `qaly`,
#'   `ly`): its `mean`, `sd` and a column per percentile.
#' @seealso [pex_plot_histories()], [pex_microsim()]
#' @export
pex_patient_spread <- function(x, probs = c(0.025, 0.25, 0.5, 0.75, 0.975),
                               discounted = TRUE) {
  each <- if (inherits(x, "pex_microsim")) x$people else x$patients
  if (!is.data.frame(each) || nrow(each) == 0L) {
    stop("pex_patient_spread(): 'x' must be the results of a simulation (type \"des\") or of ",
         "pex_microsim().", call. = FALSE)
  }
  if (!is.numeric(probs) || any(!is.finite(probs)) || any(probs < 0 | probs > 1)) {
    stop("pex_patient_spread(): 'probs' must be probabilities.", call. = FALSE)
  }
  cols <- if (isTRUE(discounted)) c("cost", "qaly", "ly") else
    c("cost_undisc", "qaly_undisc", "ly_undisc")
  rows <- list()
  for (s in unique(each$strategy)) {
    for (k in seq_along(cols)) {
      v <- each[[cols[k]]][each$strategy == s]
      q <- stats::quantile(v, probs, names = FALSE)
      rows[[length(rows) + 1L]] <- data.frame(
        strategy = s, outcome = c("cost", "qaly", "ly")[k], mean = mean(v), sd = stats::sd(v),
        t(stats::setNames(q, paste0("p", format(100 * probs, trim = TRUE)))),
        stringsAsFactors = FALSE, check.names = FALSE)
    }
  }
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  out
}
