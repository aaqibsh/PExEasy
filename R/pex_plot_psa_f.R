# More plots of the probabilistic and one-way analyses (items 93, 97, 101 and
# 102 of the master list, from the tools survey): the distribution of a PSA
# outcome, a PSA input against an outcome, every strategy's expected net
# benefit across thresholds, and a spider diagram of one-way analyses.

#' More plots of the probabilistic and one-way analyses
#'
#' `pex_plot_psa_distribution()` draws how an outcome is spread over the
#' samples of a probabilistic sensitivity analysis (PSA): a histogram of the
#' incremental net monetary benefit (INMB), cost or QALYs of one strategy
#' against another, with the share of samples above 0, or the density of each
#' strategy's cost or QALYs. `pex_plot_psa_scatter()` draws one sampled input
#' against an incremental outcome, with a smoothed line and Spearman's rank
#' correlation, to show which inputs drive the results.
#' `pex_plot_net_benefit()` draws each strategy's expected net monetary
#' benefit across willingness-to-pay thresholds, from a PSA (its means) or
#' from a base case; the strategy with the highest line is the optimal one.
#' `pex_plot_spider()` draws a spider diagram from [pex_oneway()]: the INMB of
#' one strategy against another as each parameter moves over its range, all
#' parameters on one axis of change from their base case values.
#'
#' @param psa A `pex_psa` object from [pex_run_psa()] or [pex_psa()].
#' @param outcome For `pex_plot_psa_distribution()`: `"inmb"` (the default),
#'   `"inc_cost"` or `"inc_qaly"` of `intervention` against `comparator`, or
#'   `"cost"` or `"qaly"` of every strategy. For `pex_plot_psa_scatter()`:
#'   `"inmb"`, `"inc_cost"` or `"inc_qaly"`.
#' @param intervention,comparator The strategies compared: by default the
#'   model's comparator and the first other strategy.
#' @param wtp The willingness to pay per QALY for the INMB, and for
#'   `pex_plot_net_benefit()` the threshold marked on the plot; the model's by
#'   default.
#' @param parameter A sampled input of the PSA (a column of `psa$params`).
#' @param x A `pex_psa` object or a `pex_results` object from [pex_run()].
#' @param range For `pex_plot_net_benefit()`, the lowest and highest
#'   willingness to pay drawn; from 0 to twice `wtp` by default.
#' @param oneway A `pex_oneway` object from [pex_oneway()].
#' @return The plotted data, invisibly.
#' @examples
#' m <- pex_example("hiv")
#' psa <- pex_run_psa(m, n_sim = 200)
#' pex_plot_psa_distribution(psa)
#' pex_plot_psa_distribution(psa, "cost")
#' pex_plot_psa_scatter(psa, "rr_comb")
#' pex_plot_net_benefit(psa)
#' ow <- pex_oneway(m, parameters = c("rr_comb", "c_med_A", "c_med_C"), n = 11)
#' pex_plot_spider(ow)
#' @name pex_psa_plots
NULL

# The intervention and comparator of a plot of `model`'s strategies, checked:
# the model's comparator and the first other strategy by default.
.pex_plot_pair <- function(model, intervention, comparator, fn) {
  strategies <- model$strategies$name
  comparator <- .pex_comparator(model, comparator)
  .pex_assert_strategy(comparator, strategies, fn, "comparator")
  if (is.null(intervention)) intervention <- setdiff(strategies, comparator)[1L]
  .pex_assert_strategy(intervention, strategies, fn, "intervention")
  if (identical(intervention, comparator)) {
    stop(fn, "(): the intervention must differ from the comparator.", call. = FALSE)
  }
  c(intervention = intervention, comparator = comparator)
}

# The INMB, incremental cost or incremental QALYs of a PSA's samples.
.pex_psa_incremental <- function(psa, outcome, pair, wtp) {
  dq <- psa$qaly[, pair[["intervention"]]] - psa$qaly[, pair[["comparator"]]]
  dc <- psa$cost[, pair[["intervention"]]] - psa$cost[, pair[["comparator"]]]
  switch(outcome, inmb = wtp * dq - dc, inc_cost = dc, inc_qaly = dq)
}

# The outcome of a plot, one of `choices`: the first when none is given.
.pex_plot_outcome <- function(outcome, choices, fn) {
  if (identical(outcome, choices)) return(choices[1L])
  if (!is.character(outcome) || length(outcome) != 1L || !outcome %in% choices) {
    stop(fn, "(): 'outcome' must be one of ", paste(.pex_q(choices), collapse = ", "), ".",
         call. = FALSE)
  }
  outcome
}

.pex_check_wtp_arg <- function(wtp, fn) {
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp) || wtp < 0) {
    stop(fn, "(): 'wtp' must be a number of at least 0.", call. = FALSE)
  }
  wtp
}

.pex_outcome_labels <- c(inmb = "Incremental net monetary benefit",
                         inc_cost = "Incremental cost", inc_qaly = "Incremental QALYs",
                         cost = "Cost", qaly = "QALYs")

#' @rdname pex_psa_plots
#' @export
pex_plot_psa_distribution <- function(psa, outcome = c("inmb", "inc_cost", "inc_qaly",
                                                        "cost", "qaly"),
                                      intervention = NULL, comparator = NULL, wtp = NULL) {
  fn <- "pex_plot_psa_distribution"
  .pex_assert_psa(psa)
  outcome <- .pex_plot_outcome(outcome, c("inmb", "inc_cost", "inc_qaly", "cost", "qaly"), fn)
  model <- psa$model
  cur <- model$settings$currency
  wtp <- .pex_check_wtp_arg(wtp %||% model$settings$wtp, fn)
  money <- outcome %in% c("inmb", "inc_cost", "cost")
  kind <- if (money) "money" else "qaly"
  xlab <- paste0(.pex_outcome_labels[[outcome]], if (money) paste0(" (", cur, ")"))
  if (outcome %in% c("cost", "qaly")) {
    m <- if (outcome == "cost") psa$cost else psa$qaly
    series <- stats::setNames(lapply(seq_along(psa$strategies), \(k) m[, k]), psa$strategies)
    main <- paste(.pex_outcome_labels[[outcome]], "of each strategy over",
                  .pex_readout_n(nrow(m), "PSA sample", "PSA samples", 15))
  } else {
    pair <- .pex_plot_pair(model, intervention, comparator, fn)
    series <- stats::setNames(list(.pex_psa_incremental(psa, outcome, pair, wtp)),
                              paste(pair[["intervention"]], "versus", pair[["comparator"]]))
    main <- names(series)
  }
  # A density needs two different values; a constant outcome is drawn as a
  # line at its value.
  dens <- lapply(series, function(v) {
    if (length(v) < 2L || stats::sd(v) == 0) return(NULL)
    stats::density(v, n = 512L)
  })
  # An incremental outcome is one series, drawn as a histogram with its
  # density and the line at 0; the strategies' costs or QALYs are a density
  # each.
  one <- !outcome %in% c("cost", "qaly")
  h <- if (one && !is.null(dens[[1L]])) {
    graphics::hist(series[[1L]], breaks = "FD", plot = FALSE)
  }
  # The histogram counts samples; its density curve is scaled to the counts
  # (the density times the number of samples and the width of a bar).
  if (!is.null(h)) {
    scale <- length(series[[1L]]) * diff(h$breaks[1:2])
    dens[[1L]]$y <- dens[[1L]]$y * scale
  }
  xlim <- range(unlist(series), unlist(lapply(dens, `[[`, "x")), if (one) 0)
  ytop <- max(c(unlist(lapply(dens, \(d) max(d$y))), if (!is.null(h)) max(h$counts)), 0)
  keys <- c(if (one) "PSA samples (histogram)", if (one) "Density" else names(series),
            "Mean", if (one) "Zero")
  lg <- .pex_legend_grid(keys)
  op <- .pex_par(c(4.3 + 1.2 * lg$nrow, if (is.null(h)) 6.5 else 5, 2.5, 1))
  on.exit(graphics::par(op))
  .pex_frame(xlim, c(0, if (ytop > 0) ytop * 1.08 else 1), main, xlab,
             if (is.null(h)) "Density" else "Number of samples")
  means <- vapply(series, mean, numeric(1))
  if (one) {
    if (!is.null(h)) {
      graphics::rect(h$breaks[-length(h$breaks)], 0, h$breaks[-1L], h$counts, border = "white",
                     col = grDevices::adjustcolor(.pex_palette()[1L], alpha.f = 0.35))
    }
    graphics::abline(v = 0, lty = 3, lwd = 1.5, col = .pex_ink[["secondary"]])
  }
  for (k in seq_along(series)) {
    col <- if (one) .pex_ink[["primary"]] else .pex_series_col(k)
    if (!is.null(dens[[k]])) {
      graphics::lines(dens[[k]]$x, dens[[k]]$y, col = col, lwd = 2,
                      lty = if (one) 1 else .pex_series_lty(k))
    }
    graphics::abline(v = means[[k]], lty = 2, lwd = 1.5, col = col)
  }
  if (one && outcome == "inmb") {
    above <- .pex_pct(mean(series[[1L]] > 0), TRUE)
    graphics::mtext(paste(above, "of samples have an INMB above 0 at",
                          .pex_money(wtp, cur), "per QALY"),
                    side = 3, line = 0.1, cex = 0.8, col = .pex_ink[["secondary"]])
  }
  curves <- lapply(seq_along(series), function(k) {
    if (is.null(dens[[k]])) return(NULL)
    list(name = names(series)[k], x = dens[[k]]$x, y = dens[[k]]$y)
  })
  .pex_readout_panel(Filter(Negate(is.null), curves),
                     \(x) paste("At", .pex_readout_value(x, kind)), "number")
  .pex_readout_items(function(k) {
    paste0("Mean of ", names(series)[k], ": ", .pex_readout_value(means[[k]], kind))
  }, x = means, radius = 0.05)
  cols <- if (one) .pex_ink[["primary"]] else .pex_series_col(seq_along(series))
  .pex_legend(legend = keys,
              col = c(if (one) grDevices::adjustcolor(.pex_palette()[1L], alpha.f = 0.35),
                      cols, .pex_ink[["secondary"]], if (one) .pex_ink[["secondary"]]),
              lty = c(if (one) NA, if (one) 1 else .pex_series_lty(seq_along(series)), 2,
                      if (one) 3),
              pch = c(if (one) 15, rep(NA, length(cols)), NA, if (one) NA),
              pt.cex = c(if (one) 2, rep(1, length(cols)), 1, if (one) 1),
              lwd = c(if (one) NA, rep(2, length(cols)), 1.5, if (one) 1.5), ncol = lg$ncol)
  invisible(data.frame(sample = rep(seq_along(series[[1L]]), length(series)),
                       series = rep(names(series), each = length(series[[1L]])),
                       value = unlist(series, use.names = FALSE), stringsAsFactors = FALSE))
}

#' @rdname pex_psa_plots
#' @export
pex_plot_psa_scatter <- function(psa, parameter, outcome = c("inmb", "inc_cost", "inc_qaly"),
                                 intervention = NULL, comparator = NULL, wtp = NULL) {
  fn <- "pex_plot_psa_scatter"
  .pex_assert_psa(psa)
  outcome <- .pex_plot_outcome(outcome, c("inmb", "inc_cost", "inc_qaly"), fn)
  params <- psa$params
  if (is.null(params) || NCOL(params) == 0L) {
    stop(fn, "(): this PSA has no sampled inputs.", call. = FALSE)
  }
  if (!is.character(parameter) || length(parameter) != 1L ||
      !parameter %in% colnames(params)) {
    stop(fn, "(): 'parameter' must be one of the PSA's sampled inputs.", call. = FALSE)
  }
  model <- psa$model
  cur <- model$settings$currency
  wtp <- .pex_check_wtp_arg(wtp %||% model$settings$wtp, fn)
  pair <- .pex_plot_pair(model, intervention, comparator, fn)
  x <- as.numeric(params[, parameter])
  y <- .pex_psa_incremental(psa, outcome, pair, wtp)
  varies <- length(unique(x)) > 1L && length(unique(y)) > 1L
  rho <- if (varies) stats::cor(x, y, method = "spearman") else NA_real_
  money <- outcome != "inc_qaly"
  kind <- if (money) "money" else "qaly"
  keys <- c("PSA samples", if (varies) "Smoothed line (lowess)")
  lg <- .pex_legend_grid(keys)
  op <- .pex_par(c(4.3 + 1.2 * lg$nrow, 5, 2.5, 1))
  on.exit(graphics::par(op))
  .pex_frame(range(x), range(c(y, 0)),
             paste(pair[["intervention"]], "versus", pair[["comparator"]]), parameter,
             paste0(.pex_outcome_labels[[outcome]], if (money) paste0(" (", cur, ")")))
  graphics::abline(h = 0, col = .pex_ink[["axis"]], lwd = 1)
  graphics::points(x, y, pch = 16, cex = 0.6,
                   col = grDevices::adjustcolor(.pex_palette()[1L], alpha.f = 0.35))
  if (varies) {
    s <- stats::lowess(x, y)
    graphics::lines(s$x, s$y, col = .pex_ink[["primary"]], lwd = 2)
    graphics::mtext(paste("Spearman's rank correlation", .pex_num_label(rho, 2)), side = 3,
                    line = 0.1, cex = 0.8, col = .pex_ink[["secondary"]])
  }
  .pex_readout_items(function(i) {
    paste0("Sample ", i, ": ", parameter, " ", .pex_num_label(x[i], 4), "; ",
           tolower(.pex_outcome_labels[[outcome]]), " ", .pex_readout_value(y[i], kind))
  }, x, y, radius = 0.15, idle = "Point at a sample to read its values.")
  .pex_legend(legend = keys,
              col = c(.pex_palette()[1L], if (varies) .pex_ink[["primary"]]),
              pch = c(16, if (varies) NA), lty = c(NA, if (varies) 1),
              lwd = c(NA, if (varies) 2), ncol = lg$ncol)
  out <- data.frame(x, y)
  names(out) <- c(parameter, outcome)
  invisible(structure(out, spearman = rho))
}

#' @rdname pex_psa_plots
#' @export
pex_plot_net_benefit <- function(x, wtp = NULL, range = NULL) {
  fn <- "pex_plot_net_benefit"
  if (inherits(x, "pex_psa")) {
    model <- x$model
    strategies <- x$strategies
    cost <- colMeans(x$cost)
    qaly <- colMeans(x$qaly)
    what <- paste("Mean of", .pex_readout_n(nrow(x$cost), "PSA sample", "PSA samples", 15))
  } else if (inherits(x, "pex_results")) {
    model <- x$model
    strategies <- x$summary$strategy
    cost <- x$summary$cost
    qaly <- x$summary$qaly
    what <- "Base case"
  } else {
    stop(fn, "(): 'x' must be a pex_psa object or a pex_results object.", call. = FALSE)
  }
  cur <- model$settings$currency
  wtp <- .pex_check_wtp_arg(wtp %||% model$settings$wtp, fn)
  range <- range %||% c(0, if (wtp > 0) 2 * wtp else 100000)
  if (!is.numeric(range) || length(range) != 2L || !all(is.finite(range)) ||
      range[1L] < 0 || range[1L] >= range[2L]) {
    stop(fn, "(): 'range' must be two numbers of at least 0, the lower one first.",
         call. = FALSE)
  }
  lambda <- seq(range[1L], range[2L], length.out = 201L)
  nb <- outer(lambda, qaly) - matrix(cost, length(lambda), length(cost), byrow = TRUE)
  best <- max.col(nb, ties.method = "first")
  K <- length(strategies)
  keys <- c(strategies, "Optimal", paste("Threshold", .pex_money(wtp, cur), "per QALY"))
  lg <- .pex_legend_grid(keys)
  op <- .pex_par(c(4.3 + 1.2 * lg$nrow, 5.5, 2.5, 1))
  on.exit(graphics::par(op))
  .pex_frame(range, range(nb), paste(what, ": expected net monetary benefit", sep = ""),
             paste0("Willingness to pay per QALY (", cur, ")"),
             paste0("Net monetary benefit (", cur, ")"))
  graphics::lines(lambda, nb[cbind(seq_along(lambda), best)], col = .pex_ink[["grid"]],
                  lwd = 9)
  for (k in seq_len(K)) {
    graphics::lines(lambda, nb[, k], col = .pex_series_col(k), lty = .pex_series_lty(k),
                    lwd = 2)
  }
  if (wtp >= range[1L] && wtp <= range[2L]) {
    graphics::abline(v = wtp, lty = 2, lwd = 1.5, col = .pex_ink[["secondary"]])
  }
  .pex_readout_panel(lapply(seq_len(K), function(k) {
    list(name = strategies[k], x = lambda, y = nb[, k], mark = best == k)
  }), \(v) paste("At", .pex_wtp_label(v, cur), "per QALY"), "money", mark_text = "optimal")
  .pex_legend(legend = keys,
              col = c(.pex_series_col(seq_len(K)), .pex_ink[["grid"]], .pex_ink[["secondary"]]),
              lty = c(.pex_series_lty(seq_len(K)), 1, 2), lwd = c(rep(2, K), 9, 1.5),
              ncol = lg$ncol)
  invisible(data.frame(wtp = rep(lambda, K), strategy = rep(strategies, each = length(lambda)),
                       nmb = as.vector(nb), optimal = as.vector(outer(best, seq_len(K), `==`)),
                       stringsAsFactors = FALSE))
}

#' @rdname pex_psa_plots
#' @export
pex_plot_spider <- function(oneway, intervention = NULL, comparator = NULL) {
  fn <- "pex_plot_spider"
  if (!inherits(oneway, "pex_oneway")) {
    stop(fn, "(): 'oneway' must be the result of pex_oneway().", call. = FALSE)
  }
  model <- oneway$model
  cur <- model$settings$currency
  pair <- .pex_plot_pair(model, intervention, comparator, fn)
  pars <- oneway$parameters
  d <- oneway$curve
  # Each parameter's INMB at each of its values: the intervention's net
  # benefit less the comparator's, in the order of the values.
  lines_of <- lapply(seq_len(nrow(pars)), function(i) {
    e <- d[d$parameter == pars$parameter[i], , drop = FALSE]
    a <- e[e$strategy == pair[["intervention"]], , drop = FALSE]
    b <- e[e$strategy == pair[["comparator"]], , drop = FALSE]
    list(value = a$value, inmb = a$nmb - b$nmb[match(a$value, b$value)])
  })
  # The change from the base case value, as a share of it; or, when a base
  # case value is 0 or missing, the position in the range, from 0 (low) to 1
  # (high), which needs no base.
  by_change <- all(is.finite(pars$base) & pars$base != 0)
  xs <- lapply(seq_len(nrow(pars)), function(i) {
    v <- lines_of[[i]]$value
    if (by_change) (v - pars$base[i]) / abs(pars$base[i]) else
      (v - pars$low[i]) / (pars$high[i] - pars$low[i])
  })
  base_inmb <- oneway$base$nmb[[pair[["intervention"]]]] - oneway$base$nmb[[pair[["comparator"]]]]
  K <- nrow(pars)
  keys <- c(pars$parameter, "Base case")
  lg <- .pex_legend_grid(keys)
  op <- .pex_par(c(4.3 + 1.2 * lg$nrow, 5.5, 2.5, 1))
  on.exit(graphics::par(op))
  .pex_frame(range(unlist(xs), if (by_change) 0), range(c(unlist(lapply(lines_of, `[[`, "inmb")),
                                                          base_inmb)),
             paste("Spider diagram:", pair[["intervention"]], "versus", pair[["comparator"]]),
             if (by_change) "Change from the base case value" else
               "Position in the parameter's range (low to high)",
             paste0("INMB at ", .pex_money(oneway$wtp, cur), " per QALY (", cur, ")"),
             xpct = TRUE)
  graphics::abline(h = base_inmb, lty = 2, lwd = 1.5, col = .pex_ink[["secondary"]])
  if (by_change) graphics::abline(v = 0, col = .pex_ink[["axis"]], lwd = 1)
  graphics::abline(h = 0, col = .pex_ink[["axis"]], lwd = 1)
  for (i in seq_len(K)) {
    graphics::lines(xs[[i]], lines_of[[i]]$inmb, col = .pex_series_col(i),
                    lty = .pex_series_lty(i), lwd = 2)
  }
  .pex_readout_panel(lapply(seq_len(K), function(i) {
    o <- order(xs[[i]])
    list(name = pars$parameter[i], x = xs[[i]][o], y = lines_of[[i]]$inmb[o])
  }), \(v) paste0("At ", .pex_readout_value(v, "percent"),
                  if (by_change) " change" else " of the range"), "money")
  .pex_legend(legend = keys, col = c(.pex_series_col(seq_len(K)), .pex_ink[["secondary"]]),
              lty = c(.pex_series_lty(seq_len(K)), 2), lwd = c(rep(2, K), 1.5),
              ncol = lg$ncol)
  invisible(data.frame(parameter = rep(pars$parameter, lengths(xs)),
                       value = unlist(lapply(lines_of, `[[`, "value")),
                       change = unlist(xs),
                       inmb = unlist(lapply(lines_of, `[[`, "inmb")),
                       stringsAsFactors = FALSE))
}

#' Inputs behind the most extreme PSA results
#'
#' Which inputs drive the PSA's most extreme results (item 124): the samples
#' with the highest (or lowest) incremental net monetary benefit, cost or
#' QALYs of a strategy against the comparator, a share of them such as the
#' top 10%, are compared with all the samples, input by input. An input whose
#' values in those samples sit far from its values in all of them is one the
#' extreme results depend on.
#'
#' @param psa The result of [pex_run_psa()].
#' @param outcome `"inmb"` (incremental net monetary benefit at `wtp`),
#'   `"inc_cost"` or `"inc_qaly"`.
#' @param intervention,comparator The strategies compared: the model's
#'   comparator and the first other strategy by default.
#' @param wtp The threshold of the net benefit, the model's by default.
#' @param share The share of the samples that are extreme, between 0 and 0.5.
#' @param side `"upper"` for the highest results, `"lower"` for the lowest.
#'
#' @return A data frame with a row per input that varies in the PSA, the most
#'   different first: `parameter`, `mean_all` and `mean_extreme` (its mean
#'   over all the samples and over the extreme ones), `difference` (their
#'   difference in standard deviations of all the samples) and
#'   `share_above_median` (the share of the extreme samples where it is above
#'   its median over all of them, 0.5 when it does not matter), with the
#'   attributes `n_extreme` and `cutoff` (the outcome's value that bounds the
#'   extreme samples). `plot()` draws the differences.
#' @seealso [pex_plot_psa_scatter()]
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 300, seed = 1)
#' ex <- pex_psa_extremes(psa, share = 0.1)
#' head(ex)
#' plot(ex)
pex_psa_extremes <- function(psa, outcome = c("inmb", "inc_cost", "inc_qaly"),
                             intervention = NULL, comparator = NULL, wtp = NULL, share = 0.1,
                             side = c("upper", "lower")) {
  fn <- "pex_psa_extremes"
  .pex_assert_psa(psa)
  outcome <- .pex_plot_outcome(outcome, c("inmb", "inc_cost", "inc_qaly"), fn)
  side <- .pex_match_arg(side, "side", fn)
  if (!is.numeric(share) || length(share) != 1L || !is.finite(share) || share <= 0 ||
      share > 0.5) {
    stop(fn, "(): 'share' must be a number above 0 and at most 0.5.", call. = FALSE)
  }
  params <- psa$params
  if (is.null(params) || NCOL(params) == 0L) {
    stop(fn, "(): this PSA has no sampled inputs.", call. = FALSE)
  }
  model <- psa$model
  wtp <- .pex_check_wtp_arg(wtp %||% model$settings$wtp, fn)
  pair <- .pex_plot_pair(model, intervention, comparator, fn)
  y <- .pex_psa_incremental(psa, outcome, pair, wtp)
  n <- length(y)
  k <- max(1L, round(share * n))
  ord <- order(y, decreasing = side == "upper")
  pick <- ord[seq_len(k)]
  varies <- apply(params, 2L, \(v) length(unique(v)) > 1L)
  if (!any(varies)) stop(fn, "(): no input varies in this PSA.", call. = FALSE)
  x <- params[, varies, drop = FALSE]
  mean_all <- colMeans(x)
  sd_all <- apply(x, 2L, stats::sd)
  mean_extreme <- colMeans(x[pick, , drop = FALSE])
  median_all <- apply(x, 2L, stats::median)
  above <- colMeans(sweep(x[pick, , drop = FALSE], 2L, median_all, ">"))
  out <- data.frame(parameter = colnames(x), mean_all = unname(mean_all),
                    mean_extreme = unname(mean_extreme),
                    difference = unname((mean_extreme - mean_all) / sd_all),
                    share_above_median = unname(above), stringsAsFactors = FALSE)
  out <- out[order(-abs(out$difference)), , drop = FALSE]
  rownames(out) <- NULL
  structure(out, class = c("pex_psa_extremes", "data.frame"), n_extreme = k,
            cutoff = y[pick[k]], outcome = outcome, side = side, share = share,
            pair = pair)
}

#' @export
plot.pex_psa_extremes <- function(x, n = 15L, ...) {
  d <- as.data.frame(x)[seq_len(min(n, nrow(x))), , drop = FALSE]
  d <- d[rev(seq_len(nrow(d))), , drop = FALSE]
  pair <- attr(x, "pair")
  side <- if (attr(x, "side") == "upper") "highest" else "lowest"
  op <- .pex_par(c(4.5, max(6, 0.55 * max(nchar(d$parameter))), 3, 1))
  on.exit(graphics::par(op))
  lim <- max(abs(d$difference), 0.1) * 1.1
  .pex_frame(c(-lim, lim), c(0.5, nrow(d) + 0.5),
             paste0("Inputs of the ", side, " ", round(100 * attr(x, "share")), "% of ",
                    tolower(.pex_outcome_labels[[attr(x, "outcome")]]), ", ",
                    pair[["intervention"]], " versus ", pair[["comparator"]]),
             "Difference from all samples (standard deviations)", "")
  graphics::abline(v = 0, col = .pex_ink[["axis"]])
  cols <- ifelse(d$difference >= 0, .pex_palette()[1L], .pex_palette()[2L])
  graphics::rect(pmin(0, d$difference), seq_len(nrow(d)) - 0.35, pmax(0, d$difference),
                 seq_len(nrow(d)) + 0.35, col = cols, border = NA)
  graphics::axis(2, at = seq_len(nrow(d)), labels = d$parameter, las = 1, tick = FALSE,
                 cex.axis = 0.85)
  .pex_readout_items(function(i) {
    paste0(d$parameter[i], ": mean ", .pex_num_label(d$mean_extreme[i], 4), " in those samples, ",
           .pex_num_label(d$mean_all[i], 4), " in all (", .pex_num_label(d$difference[i], 2),
           " SD)")
  }, y = seq_len(nrow(d)), idle = "Point at a bar to read it.")
  invisible(x)
}
