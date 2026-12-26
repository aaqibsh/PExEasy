# A decision variable optimized (item 139) ------------------------------------------

#' The best value of a decision variable
#'
#' Finds the values of one to three parameters that are choices, such as a
#' screening interval, a dose or a price, that maximize a strategy's net
#' monetary benefit or QALYs, or minimize its cost, within bounds and,
#' optionally, a budget (item 139). The model runs on a grid of the values
#' in one pass of the engine, and the best point of the grid is then refined
#' (Brent's method for one variable, L-BFGS-B for more), so a best value
#' between the grid's points is found; a best value on a bound is kept there.
#' The other parameters stay at their base values.
#'
#' @param model A `pex_model`: a Markov or partitioned survival model or a
#'   decision tree.
#' @param parameters The names of one to three parameters to choose.
#' @param lower,upper Their bounds, one number per parameter.
#' @param strategy The strategy whose results are the objective; by default
#'   the first strategy that is not the comparator.
#' @param objective `"nmb"` (the net monetary benefit at `wtp`, the default),
#'   `"qaly"` (most QALYs) or `"cost"` (least cost).
#' @param wtp The willingness to pay per QALY; by default the model's.
#' @param limits Limits on the strategy's outputs beside the budget (item 213):
#'   a named list of `c(lowest, highest)` for `cost`, `qaly` or `ly`, or the
#'   increments against the comparator, `inc_cost`, `inc_qaly` and `inc_nmb`
#'   (at `wtp`), such as `list(qaly = c(8, Inf), inc_cost = c(-Inf, 10000))`;
#'   values that break one are not chosen.
#' @param max_cost The most the strategy may cost (discounted); values that
#'   cost more are not chosen.
#' @param psa For the expected objective over the uncertainty (item 181): a
#'   number of PSA samples to draw, or a PSA from [pex_run_psa()] whose
#'   samples are used; each value of the decision variables is then run with
#'   every sample (the decision variables at that value) and the objective is
#'   the mean over the samples, which differs from the objective at the mean
#'   when the model is not linear in the uncertain parameters. Each value takes
#'   as many runs as samples.
#' @param seed The seed of the PSA samples drawn with a number in `psa`.
#' @param n_grid Points of the grid per parameter; by default 41, 15 or 7
#'   for one, two or three parameters.
#'
#' @return An object of class `pex_optimum` (`plot(x, type = "tradeoff")` draws
#'   the cost against the QALYs of every value of the grid with their
#'   trade-off curve): `frontier`, the values of the grid that no other makes
#'   cheaper and more effective at once (item 181); `best` (the values),
#'   `value` (the
#'   objective there), `cost` and `qaly` there, `grid` (a data frame of the
#'   grid's values, cost, QALYs, objective and `feasible`), and the settings.
#'   `plot()` draws the objective over one parameter, or a map over two.
#' @export
#' @examples
#' m <- pex_example("hiv")
#' opt <- pex_optimize(m, "c_lami", lower = 0, upper = 5000, objective = "qaly",
#'                     max_cost = 52000)
#' opt
pex_optimize <- function(model, parameters, lower, upper, strategy = NULL,
                         objective = c("nmb", "qaly", "cost"), wtp = NULL, max_cost = Inf,
                         n_grid = NULL, psa = NULL, seed = 1L, limits = NULL) {
  fn <- "pex_optimize(): "
  model <- .pex_read_model(model, "pex_optimize", analysis = TRUE)
  objective <- match.arg(objective)
  fail <- function(...) stop(fn, ..., call. = FALSE)
  if (model$type == "des") {
    fail("a simulation's results vary with its random draws; optimize a cohort model or a tree.")
  }
  p <- model$parameters
  if (!is.character(parameters) || length(parameters) < 1L || length(parameters) > 3L ||
      anyDuplicated(parameters) || !all(parameters %in% p$name)) {
    fail("'parameters' must name one to three different parameters of the model.")
  }
  d <- length(parameters)
  num <- function(x) is.numeric(x) && length(x) == d && all(is.finite(x))
  if (!num(lower) || !num(upper) || any(lower >= upper)) {
    fail("'lower' and 'upper' must be one finite number per parameter, each lower below upper.")
  }
  strategies <- model$strategies$name
  comp <- .pex_comparator(model)
  strategy <- strategy %||% c(setdiff(strategies, comp), comp)[1L]
  if (!(is.character(strategy) && length(strategy) == 1L && strategy %in% strategies)) {
    fail("'strategy' must name a strategy of the model.")
  }
  wtp <- wtp %||% model$settings$wtp
  if (!(is.numeric(wtp) && length(wtp) == 1L && is.finite(wtp) && wtp >= 0)) {
    fail("'wtp' must be a number, 0 or more.")
  }
  if (!(is.numeric(max_cost) && length(max_cost) == 1L && !is.na(max_cost))) {
    fail("'max_cost' must be a number, or Inf for no budget.")
  }
  # Limits on the outputs (item 213): a named list of c(lowest, highest) for
  # the strategy's cost, qaly or ly, or its incremental cost, QALYs or net
  # benefit against the comparator (inc_cost, inc_qaly, inc_nmb).
  limit_names <- c("cost", "qaly", "ly", "inc_cost", "inc_qaly", "inc_nmb")
  if (!is.null(limits)) {
    ok <- is.list(limits) && length(limits) > 0L && !is.null(names(limits)) &&
      all(names(limits) %in% limit_names) && !anyDuplicated(names(limits)) &&
      all(vapply(limits, \(l) is.numeric(l) && length(l) == 2L && !anyNA(l) && l[1L] <= l[2L],
                 logical(1)))
    if (!ok) {
      fail("'limits' must be a named list of c(lowest, highest), the names among ",
           .pex_and(.pex_q(limit_names)), ", such as list(qaly = c(5, Inf)).")
    }
  }
  n_grid <- n_grid %||% c(41L, 15L, 7L)[d]
  if (!(is.numeric(n_grid) && length(n_grid) == 1L && n_grid >= 3 && n_grid <= 201)) {
    fail("'n_grid' must be a number of points from 3 to 201.")
  }
  .pex_stop_on_errors(.pex_check_structure(model))
  prep <- .pex_prepare(model)
  base <- .pex_base_values(model)
  k <- match(strategy, strategies)
  # The PSA's samples (item 181): each value is run with every sample.
  samples <- NULL
  if (!is.null(psa)) {
    samples <- if (inherits(psa, "pex_psa")) {
      psa$params
    } else if (is.numeric(psa) && length(psa) == 1L && psa >= 2 && psa == round(psa)) {
      pex_sample_parameters(model, as.integer(psa), seed)
    } else {
      fail("'psa' must be a number of samples, 2 or more, or a PSA from pex_run_psa().")
    }
    samples <- samples[, names(base), drop = FALSE]
  }
  # The objective of runs (rows of values of the parameters), with the cost
  # and QALYs: values that cost more than max_cost get -Inf. With samples,
  # the mean cost and QALYs over them.
  evaluate <- function(vals) {
    vals <- matrix(vals, ncol = d)
    if (is.null(samples)) {
      pm <- matrix(base, nrow(vals), length(base), byrow = TRUE,
                   dimnames = list(NULL, names(base)))
      pm[, parameters] <- vals
    } else {
      S <- nrow(samples)
      pm <- samples[rep(seq_len(S), nrow(vals)), , drop = FALSE]
      pm[, parameters] <- vals[rep(seq_len(nrow(vals)), each = S), , drop = FALSE]
    }
    out <- .pex_engine(prep, pm, run_labels = "a value of the decision variable")
    cj <- match(comp, strategies)
    outputs <- list(cost = out$cost[, k], qaly = out$qaly[, k], ly = out$ly[, k],
                    inc_cost = out$cost[, k] - out$cost[, cj],
                    inc_qaly = out$qaly[, k] - out$qaly[, cj])
    outputs$inc_nmb <- wtp * outputs$inc_qaly - outputs$inc_cost
    outputs <- lapply(outputs, unname)
    if (!is.null(samples)) {
      run <- rep(seq_len(nrow(vals)), each = nrow(samples))
      outputs <- lapply(outputs, \(v) as.vector(tapply(v, run, mean)))
    }
    cost <- outputs$cost
    qaly <- outputs$qaly
    obj <- switch(objective, nmb = wtp * qaly - cost, qaly = qaly, cost = -cost)
    feasible <- cost <= max_cost * (1 + 1e-12)
    for (nm in names(limits)) {
      v <- outputs[[nm]]
      tol <- 1e-12 * max(1, abs(limits[[nm]][is.finite(limits[[nm]])]))
      feasible <- feasible & v >= limits[[nm]][1L] - tol & v <= limits[[nm]][2L] + tol
    }
    obj[!feasible] <- -Inf
    list(obj = obj, cost = cost, qaly = qaly, feasible = feasible)
  }
  axes <- lapply(seq_len(d), \(j) seq(lower[j], upper[j], length.out = n_grid))
  grid <- as.matrix(expand.grid(axes, KEEP.OUT.ATTRS = FALSE))
  colnames(grid) <- parameters
  g <- evaluate(grid)
  if (!any(g$feasible)) {
    fail("no value within the bounds keeps the cost of ", .pex_q(strategy), " at most ",
         format(max_cost, big.mark = ","),
         if (!is.null(limits)) " and its outputs within the limits", ".")
  }
  best_i <- which.max(g$obj)
  start <- grid[best_i, ]
  one <- function(v) evaluate(rbind(v))$obj
  if (d == 1L) {
    step <- (upper - lower) / (n_grid - 1)
    lo <- max(lower, start - step)
    hi <- min(upper, start + step)
    ref <- stats::optimize(\(v) -one(v), c(lo, hi), tol = 1e-8 * max(1, abs(hi - lo)))
    cand <- ref$minimum
  } else {
    ref <- tryCatch(stats::optim(start, \(v) {
      o <- one(v)
      if (is.finite(o)) -o else 1e300
    }, method = "L-BFGS-B", lower = lower, upper = upper,
    control = list(parscale = upper - lower)), error = \(e) NULL)
    cand <- if (is.null(ref)) start else ref$par
  }
  # The refined value is kept only if it is no worse than the grid's best.
  e_cand <- evaluate(rbind(cand))
  if (!(is.finite(e_cand$obj) && e_cand$obj >= g$obj[best_i])) {
    cand <- start
    e_cand <- evaluate(rbind(cand))
  }
  names(cand) <- parameters
  grid_df <- data.frame(grid, cost = g$cost, qaly = g$qaly,
                        objective = ifelse(g$feasible, g$obj, NA_real_),
                        feasible = g$feasible, check.names = FALSE)
  if (objective == "cost") grid_df$objective <- -grid_df$objective
  value <- if (objective == "cost") -e_cand$obj else e_cand$obj
  # The trade-off between cost and QALYs over the grid (item 181): the values
  # that no other makes cheaper and more effective at once, by cost.
  ord <- order(grid_df$cost, -grid_df$qaly)
  front <- ord[grid_df$qaly[ord] > cummax(c(-Inf, grid_df$qaly[ord][-length(ord)]))]
  structure(list(best = cand, value = value, cost = e_cand$cost, qaly = e_cand$qaly,
                 grid = grid_df, frontier = grid_df[front, , drop = FALSE],
                 parameters = parameters, lower = lower, upper = upper,
                 strategy = strategy, objective = objective, wtp = wtp, max_cost = max_cost,
                 limits = limits,
                 currency = model$settings$currency, n_samples = nrow(samples) %||% 0L),
            class = "pex_optimum")
}

# The objective's name, for printing and plots.
.pex_optimum_label <- function(x) {
  switch(x$objective, nmb = paste0("Net monetary benefit at ", format(x$wtp, big.mark = ","),
                                   " per QALY"),
         qaly = "QALYs", cost = "Cost")
}

#' @export
print.pex_optimum <- function(x, ...) {
  goal <- switch(x$objective, nmb = "most net monetary benefit", qaly = "most QALYs",
                 cost = "least cost")
  cat("The best values for the ", goal, " of ", x$strategy,
      if (is.finite(x$max_cost)) paste0(", costing at most ", format(x$max_cost,
                                                                     big.mark = ",")),
      ":\n", sep = "")
  for (j in seq_along(x$best)) {
    at_bound <- isTRUE(all.equal(x$best[[j]], x$lower[j])) ||
      isTRUE(all.equal(x$best[[j]], x$upper[j]))
    cat("  ", names(x$best)[j], " = ", format(signif(x$best[[j]], 6)),
        if (at_bound) " (on a bound: the best may lie beyond it)", "\n", sep = "")
  }
  cat(.pex_optimum_label(x), ": ", format(signif(x$value, 6)), "; cost ",
      format(signif(x$cost, 6), big.mark = ","), ", QALYs ", format(signif(x$qaly, 6)), "\n",
      sep = "")
  invisible(x)
}

#' @param x A result of `pex_optimize()`.
#' @param type For `plot()`, `"objective"` (the objective over the grid) or
#'   `"tradeoff"` (the cost against the QALYs, item 181).
#' @param ... Not used.
#' @rdname pex_optimize
#' @export
plot.pex_optimum <- function(x, type = c("objective", "tradeoff"), ...) {
  type <- match.arg(type)
  op <- .pex_par(c(4.3, 5, 2.5, 1))
  on.exit(graphics::par(op))
  g <- x$grid
  # The cost against the QALYs of every value, the trade-off curve through
  # those no other dominates (item 181).
  if (type == "tradeoff") {
    .pex_frame(range(g$qaly), range(g$cost), paste0("Cost and QALYs of ", x$strategy),
               "QALYs", "Cost")
    graphics::points(g$qaly, g$cost, pch = 16, cex = 0.6,
                     col = grDevices::adjustcolor(.pex_ink[["secondary"]], alpha.f = 0.6))
    f <- x$frontier
    graphics::lines(f$qaly, f$cost, col = .pex_series_col(1L), lwd = 2)
    graphics::points(x$qaly, x$cost, pch = 19, col = .pex_series_col(2L), cex = 1.3)
    return(invisible(x))
  }
  if (length(x$parameters) == 1L) {
    v <- g[[x$parameters]]
    ok <- is.finite(g$objective)
    y <- range(c(g$objective[ok], x$value))
    if (diff(y) == 0) y <- y + c(-1, 1) * max(abs(y[1L]) * 0.1, 0.1)
    .pex_frame(range(v), y, paste0("Best ", x$parameters, " for ", x$strategy),
               x$parameters, .pex_optimum_label(x))
    graphics::lines(v[ok], g$objective[ok], col = .pex_series_col(1L), lwd = 2)
    if (any(!g$feasible)) {
      graphics::rug(v[!g$feasible], col = .pex_series_col(2L))
    }
    graphics::points(x$best, x$value, pch = 19, col = .pex_series_col(2L), cex = 1.3)
  } else {
    a <- x$parameters[1L]
    b <- x$parameters[2L]
    va <- sort(unique(g[[a]]))
    vb <- sort(unique(g[[b]]))
    keep <- if (length(x$parameters) > 2L) {
      third <- x$parameters[3L]
      g[[third]] == g[[third]][which.min(abs(g[[third]] - x$best[[third]]))]
    } else {
      rep(TRUE, nrow(g))
    }
    z <- matrix(NA_real_, length(va), length(vb))
    gi <- g[keep, , drop = FALSE]
    z[cbind(match(gi[[a]], va), match(gi[[b]], vb))] <- gi$objective
    graphics::image(va, vb, z, col = grDevices::hcl.colors(30, "Blues", rev = TRUE),
                    xlab = a, ylab = b, main = paste0(.pex_optimum_label(x), ", ", x$strategy))
    graphics::points(x$best[[a]], x$best[[b]], pch = 19, col = .pex_series_col(2L), cex = 1.3)
  }
  invisible(x)
}
