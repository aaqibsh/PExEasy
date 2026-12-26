# Stress tests, valid correlation matrices and constrained choices (items 175,
# 176, 182) -------------------------------------------------------------------

#' A stress test at extreme percentiles
#'
#' Runs the model with several parameters at once at an extreme percentile of
#' their PSA distributions (item 175): each parameter at the end that lowers
#' the incremental net monetary benefit of `strategy` against the comparator
#' (the worst case), and at the end that raises it (the best case), the ends
#' found by moving each parameter alone. Where a one-way analysis moves one
#' parameter at a time, this asks how the result holds up when the unlikely
#' happens to several at once.
#'
#' @param model A cohort model or a decision tree.
#' @param parameters The parameters to move; by default every parameter with
#'   a PSA distribution of its own (not fixed, not a Dirichlet group's share
#'   and not drawn from a set of samples).
#' @param percentile The lower percentile, such as 0.025 (the upper is one
#'   minus it).
#' @param strategy,comparator The strategies compared; by default the first
#'   strategy that is not the comparator, and the model's comparator.
#' @param wtp The threshold of the net monetary benefit; by default the
#'   model's.
#' @param x A result of `pex_stress_test()`.
#' @param ... Not used.
#'
#' @return A list of class `pex_stress_test`: `parameters`, a data frame of
#'   each parameter's `base`, `worst` and `best` values with the incremental
#'   net benefit at each end alone; and `cases`, the base, worst and best cases'
#'   incremental cost, QALYs, net monetary benefit and ICER.
#' @seealso [pex_run_dsa()], [pex_run_psa()]
#' @export
#'
#' @examples
#' st <- pex_stress_test(pex_example("hiv"), wtp = 6300)
#' st
pex_stress_test <- function(model, parameters = NULL, percentile = 0.025, strategy = NULL,
                            comparator = NULL, wtp = NULL) {
  fn <- "pex_stress_test"
  model <- .pex_read_model(model, fn, analysis = TRUE)
  if (model$type == "des") {
    stop(fn, "(): a simulation's results move with its random draws; run its scenarios ",
         "instead.", call. = FALSE)
  }
  if (!is.numeric(percentile) || length(percentile) != 1L || !is.finite(percentile) ||
      percentile <= 0 || percentile >= 0.5) {
    stop(fn, "(): 'percentile' must be a number between 0 and 0.5, such as 0.025.",
         call. = FALSE)
  }
  p <- model$parameters
  own <- !p$dist %in% c("fixed", "samples", "dirichlet")
  if (is.null(parameters)) parameters <- p$name[own]
  if (!is.character(parameters) || length(parameters) == 0L) {
    stop(fn, "(): 'parameters' must name parameters.", call. = FALSE)
  }
  k <- match(parameters, p$name)
  if (anyNA(k)) {
    stop(fn, "(): ", .pex_q(parameters[is.na(k)][1L]), " is not a parameter of the model.",
         call. = FALSE)
  }
  if (!all(own[k])) {
    stop(fn, "(): ", .pex_q(parameters[!own[k]][1L]), " has no PSA distribution of its own.",
         call. = FALSE)
  }
  strategies <- model$strategies$name
  comparator <- .pex_comparator(model, comparator)
  strategy <- strategy %||% setdiff(strategies, comparator)[1L]
  .pex_assert_strategy(strategy, strategies, fn, "strategy")
  wtp <- wtp %||% model$settings$wtp
  ends <- vapply(k, function(j) {
    .pex_quantile(as.list(p[j, c("dist", "value", "se", "min", "max")]),
                  c(percentile, 1 - percentile))
  }, numeric(2))
  base <- .pex_base_values(model)
  m <- length(k)
  # The base case, each parameter alone at each end.
  pm <- matrix(base, 1L + 2L * m, length(base), byrow = TRUE, dimnames = list(NULL, names(base)))
  for (i in seq_len(m)) pm[1L + 2L * i - 1:0, parameters[i]] <- ends[, i]
  labels <- c("the base case", paste0("the stress test with ", rep(parameters, each = 2L),
                                      " at its ", c("low", "high"), " end"))
  prep <- .pex_prepare(model)
  out <- .pex_engine(prep, pm, run_labels = labels)
  i_s <- match(strategy, strategies)
  i_c <- match(comparator, strategies)
  inmb <- wtp * (out$qaly[, i_s] - out$qaly[, i_c]) - (out$cost[, i_s] - out$cost[, i_c])
  low <- inmb[1L + 2L * seq_len(m) - 1L]
  high <- inmb[1L + 2L * seq_len(m)]
  worst_is_low <- low <= high
  worst <- ifelse(worst_is_low, ends[1L, ], ends[2L, ])
  best <- ifelse(worst_is_low, ends[2L, ], ends[1L, ])
  pm2 <- matrix(base, 2L, length(base), byrow = TRUE, dimnames = list(NULL, names(base)))
  pm2[1L, parameters] <- worst
  pm2[2L, parameters] <- best
  out2 <- .pex_engine(prep, pm2, run_labels = c("the worst case", "the best case"))
  case <- function(cost, qaly, row) {
    dc <- unname(cost[row, i_s] - cost[row, i_c])
    dq <- unname(qaly[row, i_s] - qaly[row, i_c])
    c(inc_cost = dc, inc_qaly = dq, inmb = wtp * dq - dc, icer = if (dq != 0) dc / dq else NA)
  }
  cases <- rbind(case(out$cost, out$qaly, 1L), case(out2$cost, out2$qaly, 1L),
                 case(out2$cost, out2$qaly, 2L))
  cases <- data.frame(case = c("Base case", "Worst case", "Best case"), cases, row.names = NULL)
  table <- data.frame(parameter = parameters, base = unname(base[parameters]), worst = worst,
                      best = best, inmb_worst = pmin(low, high), inmb_best = pmax(low, high),
                      row.names = NULL)
  structure(list(parameters = table, cases = cases, percentile = percentile,
                 strategy = strategy, comparator = comparator, wtp = wtp),
            class = "pex_stress_test")
}

#' @rdname pex_stress_test
#' @export
print.pex_stress_test <- function(x, ...) {
  cat("Stress test of ", .pex_q(x$strategy), " against ", .pex_q(x$comparator),
      ": ", length(x$parameters$parameter), " parameters at their ",
      format(100 * x$percentile), "th or ", format(100 * (1 - x$percentile)),
      "th percentiles at once (WTP ", format(x$wtp, big.mark = ","), ")\n", sep = "")
  shown <- x$cases
  shown[-1L] <- lapply(shown[-1L], \(v) signif(v, 5))
  print(shown, row.names = FALSE)
  invisible(x)
}

#' The nearest valid correlation matrix
#'
#' The correlation matrix nearest to one that no set of parameters can have
#' at once, such as correlations gathered from several sources (item 176):
#' Higham's (2002) alternating projections, which keep the diagonal at 1 and
#' make the matrix positive definite, changing the correlations as little as
#' possible in the least-squares sense. [pex_set_covariance()] refuses a
#' matrix that is not positive definite; this makes one that it takes.
#'
#' @param matrix A symmetric matrix with 1 on its diagonal.
#' @param min_eigen The smallest eigenvalue kept, so that the result is
#'   positive definite and not only semi-definite.
#'
#' @return The nearest valid correlation matrix, with the names of `matrix`
#'   and the attribute `changed`, the largest change of a correlation.
#' @references Higham NJ. Computing the nearest correlation matrix: a problem
#'   from finance. IMA J Numer Anal. 2002;22(3):329-343.
#' @seealso [pex_set_covariance()]
#' @export
#'
#' @examples
#' r <- matrix(c(1, 0.9, 0.7, 0.9, 1, -0.3, 0.7, -0.3, 1), 3)
#' eigen(r)$values
#' fixed <- pex_nearest_correlation(r)
#' round(fixed, 3)
pex_nearest_correlation <- function(matrix, min_eigen = 1e-6) {
  fn <- "pex_nearest_correlation"
  if (is.data.frame(matrix)) matrix <- as.matrix(matrix)
  if (!is.matrix(matrix) || !is.numeric(matrix) || nrow(matrix) != ncol(matrix) ||
      !all(is.finite(matrix)) || max(abs(matrix - t(matrix))) > 1e-8 ||
      max(abs(diag(matrix) - 1)) > 1e-8) {
    stop(fn, "(): 'matrix' must be a symmetric matrix with 1 on its diagonal.", call. = FALSE)
  }
  x <- (matrix + t(matrix)) / 2
  y <- x
  ds <- 0 * x
  for (iter in seq_len(500L)) {
    r <- y - ds
    e <- eigen(r, symmetric = TRUE)
    xk <- e$vectors %*% (pmax(e$values, min_eigen) * t(e$vectors))
    ds <- xk - r
    y_new <- xk
    diag(y_new) <- 1
    if (max(abs(y_new - y)) < 1e-12) {
      y <- y_new
      break
    }
    y <- y_new
  }
  # A last projection keeps it positive definite with the unit diagonal.
  e <- eigen(y, symmetric = TRUE)
  if (min(e$values) < min_eigen) {
    y <- e$vectors %*% (pmax(e$values, min_eigen) * t(e$vectors))
    d <- sqrt(diag(y))
    y <- y / outer(d, d)
  }
  dimnames(y) <- dimnames(matrix)
  structure(y, changed = max(abs(y - matrix)))
}

#' The best strategy under constraints
#'
#' The strategy with the highest net monetary benefit at a threshold among
#' those that meet constraints beside it (item 182): a cost of at most
#' `max_cost` (a budget per person) and QALYs of at least `min_qaly` (a
#' minimum effect), in the base case and in each sample of a PSA.
#'
#' @param x The results of [pex_run()], or a PSA from [pex_run_psa()].
#' @param wtp The threshold; by default the model's.
#' @param max_cost The highest cost per person allowed.
#' @param min_qaly The fewest QALYs per person allowed.
#'
#' @return A data frame with a row per strategy: `cost`, `qaly`, `nmb`,
#'   whether it is `allowed` and whether it is `best` (base case); for a PSA,
#'   the share of samples in which it is allowed and in which it is the best
#'   allowed (`share_allowed`, `share_best`), and the share with no strategy
#'   allowed as the attribute `none`.
#' @seealso [pex_plot_frontier()], [pex_ceac()]
#' @export
#'
#' @examples
#' res <- pex_run(pex_example("hiv"))
#' pex_best_strategy(res, wtp = 20000, max_cost = 50000)
pex_best_strategy <- function(x, wtp = NULL, max_cost = Inf, min_qaly = -Inf) {
  fn <- "pex_best_strategy"
  for (arg in c("max_cost", "min_qaly")) {
    v <- get(arg)
    if (!is.numeric(v) || length(v) != 1L || is.na(v)) {
      stop(fn, "(): '", arg, "' must be one number.", call. = FALSE)
    }
  }
  if (inherits(x, "pex_psa")) {
    wtp <- wtp %||% x$model$settings$wtp
    nmb <- wtp * x$qaly - x$cost
    ok <- x$cost <= max_cost & x$qaly >= min_qaly
    nmb[!ok] <- -Inf
    any_ok <- rowSums(ok) > 0
    best <- max.col(nmb, ties.method = "first")
    best[!any_ok] <- NA
    out <- data.frame(strategy = x$strategies, share_allowed = colMeans(ok),
                      share_best = tabulate(best[!is.na(best)], length(x$strategies)) /
                        nrow(nmb), row.names = NULL)
    return(structure(out, none = mean(!any_ok), wtp = wtp))
  }
  if (!inherits(x, "pex_results")) {
    stop(fn, "(): 'x' must be the results of pex_run() or a PSA.", call. = FALSE)
  }
  s <- x$summary
  wtp <- wtp %||% x$model$settings$wtp
  nmb <- wtp * s$qaly - s$cost
  allowed <- s$cost <= max_cost & s$qaly >= min_qaly
  best <- rep(FALSE, nrow(s))
  if (any(allowed)) best[which(allowed)[which.max(nmb[allowed])]] <- TRUE
  data.frame(strategy = s$strategy, cost = s$cost, qaly = s$qaly, nmb = nmb, allowed = allowed,
             best = best, row.names = NULL)
}
