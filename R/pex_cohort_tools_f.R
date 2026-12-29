# Horizons and footprints (items 187, 191) ---------------------------------------------

#' A lifetime horizon from the cohort
#'
#' Finds the time horizon at which nearly everyone has died (item 187): the
#' model runs over `max_years` and the horizon is the first cycle at which
#' the share of the cohort alive is below `threshold` in every strategy, a
#' stopping rule that turns "lifetime" into a number to report. With
#' `set = TRUE` the model is returned with that horizon.
#'
#' @param model A Markov or partitioned survival model.
#' @param threshold The share alive below which the cohort counts as gone:
#'   0.01 (1 per cent) by default.
#' @param max_years The longest horizon tried, in years.
#' @param set `TRUE` returns the model with the horizon in its settings
#'   (`n_cycles`).
#' @param condition A stopping rule of your own (item 220), in place of the
#'   share alive: a formula of the shares in the states (by their names, as
#'   valid names such as `Sick` or `` `Post MI` `` written plainly), `alive`
#'   (the share alive), `time` and `cycle`, such as `"Dead > 0.99"` or
#'   `"Sick + Sicker < 0.001"`; the horizon ends at the first cycle where it
#'   holds in every strategy.
#'
#' @return With `set = FALSE`, a list with `years` and `cycles` (both `NA`
#'   when the share alive is still above `threshold` at `max_years`),
#'   `threshold`, and `alive`, a data frame of the time of each cycle and each
#'   strategy's share alive then; with `set = TRUE`, the model, unchanged with
#'   a warning when no horizon up to `max_years` is long enough.
#' @seealso [pex_settings()]
#' @export
#'
#' @examples
#' h <- pex_lifetime_horizon(pex_example("hiv"))
#' h$years
pex_lifetime_horizon <- function(model, threshold = 0.01, max_years = 100, set = FALSE,
                                 condition = NULL) {
  fn <- "pex_lifetime_horizon"
  model <- .pex_read_model(model, fn)
  .pex_assert_cohort(model, fn, "it reads the share of a cohort alive at each cycle")
  .pex_assert_not_tree(model, fn, "a decision tree has no time")
  if (!(is.numeric(threshold) && length(threshold) == 1L && threshold > 0 && threshold < 1)) {
    stop(fn, "(): 'threshold' must be a share between 0 and 1.", call. = FALSE)
  }
  if (!(is.numeric(max_years) && length(max_years) == 1L && is.finite(max_years) &&
        max_years > 0)) {
    stop(fn, "(): 'max_years' must be a number of years above 0.", call. = FALSE)
  }
  dead <- model$states$dead
  if (!any(dead) && is.null(condition)) {
    stop(fn, "(): the model has no state of death.", call. = FALSE)
  }
  rule <- NULL
  if (!is.null(condition)) {
    where <- paste0(fn, "(), 'condition'")
    rule <- .pex_parse(condition, where)
    state_names <- make.names(model$states$name)
    .pex_check_ast(rule, c(state_names, "alive", "time", "cycle"), character(0), where)
  }
  # Enough cycles to reach max_years, whatever the cycles' lengths.
  long <- model
  n <- max(1L, model$settings$n_cycles)
  repeat {
    long$settings$n_cycles <- n
    times <- .pex_cycle_times(long$settings)
    if (max(times) >= max_years || n > 1e5) break
    n <- n * 2L
  }
  n <- max(1L, which(times >= max_years)[1L] - 1L)
  long$settings$n_cycles <- n
  times <- .pex_cycle_times(long$settings)
  run <- pex_run(long)
  alive <- vapply(run$trace, \(tr) rowSums(tr[, !dead, drop = FALSE]) / rowSums(tr),
                  numeric(n + 1L))
  alive <- matrix(alive, n + 1L, length(run$trace), dimnames = list(NULL, names(run$trace)))
  below <- if (is.null(rule)) {
    which(apply(alive, 1L, max) < threshold)
  } else {
    # The rule in each strategy at each cycle boundary: the shares by state.
    holds <- vapply(names(run$trace), function(st) {
      tr <- run$trace[[st]]
      env <- new.env(parent = .pex_sandbox())
      shares <- tr / rowSums(tr)
      for (j in seq_len(ncol(tr))) assign(make.names(colnames(tr)[j]), shares[, j], envir = env)
      env$alive <- alive[, st]
      env$time <- times
      env$cycle <- seq_len(n + 1L) - 1L
      v <- .pex_eval(rule, env, n + 1L, paste0(fn, "(), 'condition'"))
      v != 0
    }, logical(n + 1L))
    which(apply(matrix(holds, n + 1L), 1L, all))
  }
  k <- if (length(below) > 0L) below[1L] else NA_integer_
  if (isTRUE(set)) {
    if (is.na(k)) {
      warning(fn, "(): ", if (is.null(rule)) {
        paste0("more than ", format(threshold * 100), "% are still alive")
      } else {
        "the condition does not hold in every strategy"
      }, " after ", format(max_years), " years; the horizon is unchanged.", call. = FALSE)
      return(model)
    }
    model$settings$n_cycles <- as.integer(k - 1L)
    return(model)
  }
  list(years = if (is.na(k)) NA_real_ else times[k],
       cycles = if (is.na(k)) NA_integer_ else as.integer(k - 1L), threshold = threshold,
       alive = data.frame(time = times, alive, check.names = FALSE))
}

#' A carbon footprint from the costs
#'
#' Turns each strategy's costs into greenhouse gas emissions (item 191), as
#' environmentally extended input-output analysis does: each cost category's
#' spending times its emission factor, in kilograms of carbon dioxide
#' equivalent (kg CO2e) per unit of currency, such as the factors a national
#' health service publishes for its spending. Emissions are not discounted by
#' default, as they are reported as totals.
#'
#' @param model A model, or the results of [pex_run()].
#' @param factors The emission factors, kg CO2e per unit of currency: one
#'   number for every cost category, or numbers named by category (a category
#'   not named counts 0).
#' @param discounted `TRUE` uses the discounted costs.
#'
#' @return A data frame with a row per strategy: `co2e` (kg) and, by
#'   category, `co2e_<category>`, and `difference`, the difference from the
#'   model's comparator (or the first strategy).
#' @seealso [pex_run()]
#' @export
#'
#' @examples
#' pex_carbon_footprint(pex_example("hiv"), c(drug = 0.15, medical = 0.3))
pex_carbon_footprint <- function(model, factors, discounted = FALSE) {
  fn <- "pex_carbon_footprint"
  res <- if (inherits(model, "pex_results")) model else pex_run(.pex_read_model(model, fn))
  cbc <- res$costs_by_category
  cats <- unique(cbc$category)
  if (!is.numeric(factors) || length(factors) == 0L || anyNA(factors) || any(factors < 0)) {
    stop(fn, "(): 'factors' must be numbers of 0 or more.", call. = FALSE)
  }
  if (is.null(names(factors))) {
    if (length(factors) != 1L) {
      stop(fn, "(): give one factor for every category, or factors named by category.",
           call. = FALSE)
    }
    factors <- stats::setNames(rep(factors, length(cats)), cats)
  }
  unknown <- setdiff(names(factors), cats)
  if (length(unknown) > 0L) {
    stop(fn, "(): the model has no cost category ", .pex_q(unknown[1L]), "; its categories are ",
         paste(.pex_q(cats), collapse = ", "), ".", call. = FALSE)
  }
  f <- unname(factors[cbc$category])
  f[is.na(f)] <- 0
  cost <- if (isTRUE(discounted)) cbc$cost else cbc$cost_undisc
  strategies <- res$summary$strategy
  out <- data.frame(strategy = strategies, co2e = vapply(strategies, function(s) {
    sum((cost * f)[cbc$strategy == s])
  }, numeric(1)), stringsAsFactors = FALSE)
  for (cat in cats) {
    out[[paste0("co2e_", cat)]] <- vapply(strategies, function(s) {
      k <- cbc$strategy == s & cbc$category == cat
      sum(cost[k] * f[k])
    }, numeric(1))
  }
  comparator <- res$model$settings$comparator
  ref <- if (length(comparator) == 1L && comparator %in% strategies) comparator else strategies[1L]
  out$difference <- out$co2e - out$co2e[match(ref, strategies)]
  rownames(out) <- NULL
  out
}
