# Prices: the probability of being cost-effective at each price and the
# value-based price (D264).

# Each PSA sample's costs and QALYs at the prices `p` of parameter `j`, the
# other parameters as sampled (`params`): a list of cost and QALY matrices
# (samples x strategies), one per price, from the engine's preparation `prep`.
.pex_price_runs <- function(prep, params, j, p) {
  lapply(p, function(v) {
    params[, j] <- v
    out <- .pex_engine(prep, params, run_labels = function(i) paste("PSA sample", i))
    list(cost = out$cost, qaly = out$qaly)
  })
}

# The base case's costs on a line in the price `j` and its QALYs (D264),
# checked: QALYs that do not change with the price, and costs on the line
# through the base price and twice it (0 and 1 for a base of 0), between them
# and beyond. A list of the engine's preparation, the base price, the two
# prices, and each strategy's slope, intercept and QALYs.
.pex_price_line <- function(model, j, fn) {
  base <- model$parameters$value[match(j, model$parameters$name)]
  p1 <- if (base == 0) 0 else base
  p2 <- if (base == 0) 1 else 2 * base
  prep <- .pex_prepare(model)
  b <- rbind(.pex_base_values(model))[rep(1L, 4L), , drop = FALSE]
  b[, j] <- c(p1, p2, p1 + 0.37 * (p2 - p1), p2 + 0.63 * (p2 - p1))
  bc <- .pex_engine(prep, b, run_labels = function(i) "the base case at another price")
  if (any(abs(sweep(bc$qaly, 2L, bc$qaly[1L, ])) > 1e-9 * pmax(1, abs(bc$qaly[1L, ])))) {
    stop(fn, "(): the QALYs change with ", .pex_q(j), ", so it is not a price.", call. = FALSE)
  }
  line <- outer(c(0.37, 1.63), bc$cost[2L, ] - bc$cost[1L, ]) +
    matrix(bc$cost[1L, ], 2L, ncol(bc$cost), byrow = TRUE)
  if (any(abs(bc$cost[3:4, ] - line) > 1e-6 * pmax(1, abs(line)))) {
    stop(fn, "(): the costs are not linear in ", .pex_q(j), ", so they cannot be read at ",
         "other prices; is it a price?", call. = FALSE)
  }
  slope <- (bc$cost[2L, ] - bc$cost[1L, ]) / (p2 - p1)
  list(prep = prep, base = base, p = c(p1, p2), slope = slope,
       intercept = bc$cost[1L, ] - slope * p1, qaly = bc$qaly[1L, ])
}

# The strategy priced: the one given, or the only one whose costs change
# with the price (`slope`, each strategy's mean slope).
.pex_priced_strategy <- function(strategy, slope, strategies, j, fn) {
  if (is.null(strategy)) {
    moves <- which(abs(slope) > 0)
    if (length(moves) != 1L) {
      stop(fn, "(): the costs of ", if (length(moves)) "several strategies" else "no strategy",
           " change with ", .pex_q(j), "; choose the 'strategy' priced.", call. = FALSE)
    }
    strategy <- strategies[moves]
  }
  .pex_assert_strategy(strategy, strategies, fn, "strategy")
  strategy
}

# The value-based price of strategy `s` at each threshold in `wtp`, from each
# strategy's QALYs `q`, cost intercepts `a` and slopes `b` in the price:
# against each other strategy whose costs rise more slowly with the price, the
# price at which their net benefits are equal; the lowest of them.
.pex_vbp <- function(wtp, s, q, a, b) {
  vapply(wtp, function(l) {
    roots <- vapply(setdiff(seq_along(q), s), function(k) {
      db <- b[s] - b[k]
      if (!(db > 0)) return(NA_real_)
      (l * (q[s] - q[k]) - (a[s] - a[k])) / db
    }, numeric(1))
    if (all(is.na(roots))) NA_real_ else min(roots, na.rm = TRUE)
  }, numeric(1))
}

#' The probability of being cost-effective at each price
#'
#' Prices a strategy from a probabilistic analysis (D264): with the price, a
#' parameter of the model, set to each value in `prices` in every sample of
#' `psa` (the other parameters as they were sampled), the probability that
#' the strategy has the highest net monetary benefit at each threshold in
#' `wtp`, and the value-based price at each threshold: the price at which
#' the strategy's expected net benefit equals the best of the others'.
#'
#' The samples are run again at two prices, the base case's and twice it (or
#' 0 and 1 for a base price of 0), and each sample's costs at any other price
#' are read on the line through them: costs are linear in a price, as in
#' \eqn{C = a + b p}. A run of the base case at a third price checks that
#' the model's costs are linear in this parameter, and the QALYs must not
#' change with it.
#'
#' @param psa A probabilistic analysis of a Markov, partitioned survival or
#'   decision tree model ([pex_run_psa()]).
#' @param parameter The name of the parameter that is the price.
#' @param prices The prices to show; by default 51 from 0 to twice the base
#'   case's price, or to the highest value-based price if that is higher.
#' @param wtp One or more thresholds per QALY; by default the model's.
#' @param strategy The strategy priced; by default the only one whose costs
#'   change with the price.
#'
#' @return An object of class `pex_price_curve`: `curve` (a data frame of
#'   `wtp`, `price` and `probability`), `vbp` (a data frame of `wtp`,
#'   `value_based_price`, the expected net benefit's, and `price_50`, the
#'   price at which the probability is 50%, `NA` where the curve does not
#'   cross it), `parameter`, `strategy`, `base_price` and `currency`.
#' @seealso [pex_run_psa()], [pex_threshold()]
#' @export
#'
#' @examples
#' \donttest{
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1)
#' x <- pex_price_curve(psa, "c_lami", wtp = c(20000, 30000))
#' x$vbp
#' plot(x)
#' }
pex_price_curve <- function(psa, parameter, prices = NULL, wtp = NULL, strategy = NULL) {
  fn <- "pex_price_curve"
  if (!inherits(psa, "pex_psa")) {
    stop(fn, "(): 'psa' must be a probabilistic analysis from pex_run_psa().", call. = FALSE)
  }
  model <- psa$model
  if (model$type == "des") {
    stop(fn, "(): a simulation's probabilistic analysis runs its patients again for each ",
         "sample; price a Markov, partitioned survival or decision tree model.",
         call. = FALSE)
  }
  pars <- colnames(psa$params)
  if (!is.character(parameter) || length(parameter) != 1L || !parameter %in% pars) {
    stop(fn, "(): 'parameter' must be the name of one of the model's parameters.",
         call. = FALSE)
  }
  wtp <- wtp %||% model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) == 0L || any(!is.finite(wtp) | wtp < 0)) {
    stop(fn, "(): 'wtp' must be one or more thresholds of at least 0.", call. = FALSE)
  }
  run_model <- if (is.null(psa$scenario)) model else {
    .pex_apply_changes(model, .pex_scenario_rows(model, psa$scenario, fn))
  }
  ln <- .pex_price_line(run_model, parameter, fn)
  base <- ln$base
  runs <- .pex_price_runs(ln$prep, psa$params, parameter, ln$p)
  slope <- (runs[[2L]]$cost - runs[[1L]]$cost) / diff(ln$p)
  intercept <- runs[[1L]]$cost - slope * ln$p[1L]
  strategies <- psa$strategies
  strategy <- .pex_priced_strategy(strategy, colMeans(slope), strategies, parameter, fn)
  s <- match(strategy, strategies)
  q <- runs[[1L]]$qaly
  vbp <- .pex_vbp(wtp, s, colMeans(q), colMeans(intercept), colMeans(slope))
  if (is.null(prices)) {
    top <- max(2 * base, vbp[is.finite(vbp)] * 1.25, 1)
    prices <- seq(0, top, length.out = 51L)
  }
  if (!is.numeric(prices) || length(prices) == 0L || any(!is.finite(prices))) {
    stop(fn, "(): 'prices' must be numbers.", call. = FALSE)
  }
  curve <- do.call(rbind, lapply(wtp, function(l) {
    prob <- vapply(prices, function(p) {
      nmb <- l * q - (intercept + slope * p)
      mean(nmb[, s] >= apply(nmb[, -s, drop = FALSE], 1L, max))
    }, numeric(1))
    data.frame(wtp = l, price = prices, probability = prob)
  }))
  price_50 <- vapply(wtp, function(l) {
    c_l <- curve[curve$wtp == l, ]
    cross <- which(diff(sign(c_l$probability - 0.5)) != 0)
    if (length(cross) == 0L) return(NA_real_)
    k <- cross[1L]
    stats::approx(c_l$probability[k + 0:1], c_l$price[k + 0:1], 0.5, ties = mean)$y
  }, numeric(1))
  structure(list(curve = curve, vbp = data.frame(wtp = wtp, value_based_price = vbp,
                                                 price_50 = price_50),
                 parameter = parameter, strategy = strategy, base_price = base,
                 currency = model$settings$currency),
            class = "pex_price_curve")
}

#' @rdname pex_price_curve
#' @param x A `pex_price_curve` object.
#' @param ... Not used.
#' @export
print.pex_price_curve <- function(x, ...) {
  f <- \(v) ifelse(is.na(v), "none", format(signif(v, 6), big.mark = ",", scientific = FALSE,
                                             trim = TRUE))
  cat("Prices of ", .pex_q(x$strategy), " (parameter ", .pex_q(x$parameter),
      ", base case ", f(x$base_price), "):\n", sep = "")
  v <- x$vbp
  cat(paste0("  At ", f(v$wtp), " per QALY: value-based price ", f(v$value_based_price),
             "; probability of being cost-effective 50% at ", f(v$price_50)), sep = "\n")
  invisible(x)
}

#' @rdname pex_price_curve
#' @export
plot.pex_price_curve <- function(x, ...) {
  d <- x$curve
  wtp <- unique(d$wtp)
  K <- length(wtp)
  cur <- if (nzchar(x$currency %||% "")) paste0(" (", x$currency, ")") else ""
  keys <- c(paste("At", .pex_wtp_label(wtp, x$currency), "per QALY"), "Base case price")
  lg <- .pex_legend_grid(keys)
  op <- .pex_par(c(4.3 + 1.2 * lg$nrow, 4.5, 2.5, 1))
  on.exit(graphics::par(op))
  .pex_frame(range(d$price), c(0, 1), paste("Prices of", x$strategy),
             paste0("Price: ", x$parameter, cur), "Probability cost-effective", ypct = TRUE)
  graphics::abline(v = x$base_price, col = .pex_ink[["secondary"]], lty = 2, lwd = 1.5)
  curves <- lapply(seq_len(K), function(k) {
    e <- d[d$wtp == wtp[k], , drop = FALSE]
    graphics::lines(e$price, e$probability, col = .pex_series_col(k), lty = .pex_series_lty(k),
                    lwd = 2)
    list(name = keys[k], x = e$price, y = e$probability)
  })
  .pex_legend(legend = keys, col = c(.pex_series_col(seq_len(K)), .pex_ink[["secondary"]]),
              lty = c(.pex_series_lty(seq_len(K)), 2), lwd = c(rep(2, K), 1.5), ncol = lg$ncol)
  .pex_readout_panel(curves, \(v) paste("At a price of", format(signif(v, 4), big.mark = ",")),
                     "percent")
  invisible(x)
}

#' Headroom: the highest price that could be cost-effective
#'
#' For early health technology assessment (D265), the value-based price of a
#' strategy as the model has it and its headroom: the value-based price if the
#' strategy worked as well as it possibly could, with the parameters in
#' `best` set to their best values, such as a hazard ratio of 0 or a cure
#' rate of 1 (Cosh et al. 2007). No price above the headroom can be
#' cost-effective at that threshold, whatever the evidence later shows. Both
#' come from the base case: the price that makes the strategy's net monetary
#' benefit equal to the best of the others', with costs linear in the price
#' (checked as in [pex_price_curve()]).
#'
#' @param model A Markov, partitioned survival or decision tree model.
#' @param parameter The name of the parameter that is the price.
#' @param best A named numeric vector of the parameters' best values, for the
#'   headroom; `NULL` gives the value-based price only.
#' @param strategy The strategy priced; by default the only one whose costs
#'   change with the price.
#' @param wtp One or more thresholds per QALY; by default the model's.
#'
#' @return A data frame with `wtp`, `value_based_price`, `headroom` (`NA`
#'   without `best`), `qaly_gain` and `qaly_gain_best` (the strategy's QALYs
#'   minus the best of the others' as the model has it, and with `best`).
#' @references Cosh E, Girling A, Lilford R, McAteer H, Young T (2007).
#'   Investing in new medical technologies: a decision framework. *Journal of
#'   Commercial Biotechnology* 13: 263-271.
#' @seealso [pex_price_curve()]
#' @export
#'
#' @examples
#' pex_headroom(pex_example("hiv"), "c_lami", best = c(rr_comb = 0),
#'              wtp = c(20000, 30000))
pex_headroom <- function(model, parameter, best = NULL, strategy = NULL, wtp = NULL) {
  fn <- "pex_headroom"
  model <- .pex_read_model(model, fn)
  if (model$type == "des") {
    stop(fn, "(): price a Markov, partitioned survival or decision tree model.",
         call. = FALSE)
  }
  pars <- model$parameters$name
  if (!is.character(parameter) || length(parameter) != 1L || !parameter %in% pars) {
    stop(fn, "(): 'parameter' must be the name of one of the model's parameters.",
         call. = FALSE)
  }
  if (!is.null(best) && (!is.numeric(best) || is.null(names(best)) ||
                         !all(names(best) %in% setdiff(pars, parameter)) || anyNA(best))) {
    stop(fn, "(): 'best' must be numbers named by the model's parameters other than the ",
         "price.", call. = FALSE)
  }
  wtp <- wtp %||% model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) == 0L || any(!is.finite(wtp) | wtp < 0)) {
    stop(fn, "(): 'wtp' must be one or more thresholds of at least 0.", call. = FALSE)
  }
  strategies <- model$strategies$name
  ln <- .pex_price_line(model, parameter, fn)
  strategy <- .pex_priced_strategy(strategy, ln$slope, strategies, parameter, fn)
  s <- match(strategy, strategies)
  gain <- \(q) unname(q[s] - max(q[-s]))
  out <- data.frame(wtp = wtp, value_based_price = .pex_vbp(wtp, s, ln$qaly, ln$intercept,
                                                            ln$slope),
                    headroom = NA_real_, qaly_gain = gain(ln$qaly), qaly_gain_best = NA_real_)
  if (!is.null(best)) {
    m <- model
    m$parameters$value[match(names(best), pars)] <- unname(best)
    m <- .pex_as_model(unclass(m))
    lb <- .pex_price_line(m, parameter, fn)
    out$headroom <- .pex_vbp(wtp, s, lb$qaly, lb$intercept, lb$slope)
    out$qaly_gain_best <- gain(lb$qaly)
  }
  out
}
