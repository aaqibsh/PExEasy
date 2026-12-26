# Diagnostics of fitted survival curves (items 119 and 134; survey E45, E34, E43) ------

#' Parameter estimates of fitted survival curves
#'
#' The parameters of curves from [pex_fit_survival()], or of one curve, each
#' with its estimate, standard error and confidence interval from the fit's
#' covariance (item 119). A parameter that must be positive, such as a shape
#' or a scale, is estimated on the log scale: its interval is found there and
#' shown back on its own scale, so it is not symmetric around the estimate.
#'
#' @param fits Curves from [pex_fit_survival()], or one curve (a
#'   `pex_survival_fit`, such as one from [pex_survival_fit()]).
#' @param level The confidence level of the intervals.
#'
#' @return A data frame with a row per parameter of each curve:
#'   `distribution` (the curve's label), `parameter`, `description`,
#'   `estimate`, `se` (on the log scale where `scale` is `"log"`), `lower`,
#'   `upper` and `scale` (`"log"`, `"natural"` or `"fixed"`, a parameter the
#'   fit did not estimate), with the attribute `level`.
#' @seealso [pex_fit_residuals()], [pex_survival_predict()] for the hazard
#'   ratio over time with its interval.
#' @export
#'
#' @examples
#' set.seed(1)
#' d <- data.frame(years = rexp(120, rep(c(0.3, 0.2), each = 60)),
#'                 died = rbinom(120, 1, 0.8),
#'                 arm = rep(c("Standard", "New"), each = 60))
#' fits <- pex_fit_survival(d, "years", "died", "os", group = "arm",
#'                          distributions = c("weibull", "lognormal"))
#' pex_fit_estimates(fits)
pex_fit_estimates <- function(fits, level = 0.95) {
  curves <- .pex_fit_curve_list(fits, "pex_fit_estimates")
  if (!is.numeric(level) || length(level) != 1L || !is.finite(level) || level <= 0 ||
      level >= 1) {
    stop("pex_fit_estimates(): 'level' must be a number between 0 and 1.", call. = FALSE)
  }
  z <- stats::qnorm((1 + level) / 2)
  rows <- lapply(names(curves), function(nm) {
    p <- curves[[nm]]$parameters
    on_log <- p$dist == "lognormal"
    centre <- p$value
    centre[on_log] <- log(p$value[on_log])
    lower <- centre - z * p$se
    upper <- centre + z * p$se
    lower[on_log] <- exp(lower[on_log])
    upper[on_log] <- exp(upper[on_log])
    data.frame(distribution = curves[[nm]]$curve$label %||% nm, parameter = p$name,
               description = p$description, estimate = p$value, se = p$se,
               lower = lower, upper = upper,
               scale = ifelse(on_log, "log", ifelse(p$dist == "fixed", "fixed", "natural")),
               stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  attr(out, "level") <- level
  out
}

# The curves of `fits` as a named list: those of a pex_survival_fits object, or
# one pex_survival_fit named by its distribution.
.pex_fit_curve_list <- function(fits, fn) {
  if (inherits(fits, "pex_survival_fits")) {
    curves <- Filter(\(f) inherits(f, "pex_survival_fit"), unclass(fits))
    if (length(curves) == 0L) stop(fn, "(): no curve of the fit converged.", call. = FALSE)
    return(curves)
  }
  if (inherits(fits, "pex_survival_fit")) {
    return(stats::setNames(list(fits), fits$curve$distribution %||% "curve"))
  }
  stop(fn, "(): 'fits' must be curves from pex_fit_survival() or one curve.", call. = FALSE)
}

#' Residuals of fitted survival curves
#'
#' The Cox-Snell residual of each person in the data of curves from
#' [pex_fit_survival()]: the curve's cumulative hazard at the person's time,
#' -log S(t), from the curve of the person's group (item 119). If a curve
#' suits the data, the residuals behave as censored draws of a standard
#' exponential distribution, so their Nelson-Aalen cumulative hazard follows
#' the line of equality; `plot(fits, type = "residuals")` draws it.
#'
#' @param fits Curves from [pex_fit_survival()] fitted to the data alone or
#'   by group, without covariates or background mortality, so that each
#'   person's curve is their group's.
#' @param distributions The curves, by default all of them.
#'
#' @return A data frame with a row per person and curve: `distribution`,
#'   `group` (`NA` without groups), `time`, `event`, `residual`, and, for a
#'   fit with delayed entry, `entry_residual`, the cumulative hazard at the
#'   person's entry, from which they count (item 122).
#' @seealso [pex_fit_estimates()]
#' @export
#'
#' @examples
#' set.seed(1)
#' d <- data.frame(years = rweibull(150, 1.5, 4), died = rbinom(150, 1, 0.8))
#' fits <- pex_fit_survival(d, "years", "died", "os",
#'                          distributions = c("exponential", "weibull"))
#' head(pex_fit_residuals(fits))
#' plot(fits, type = "residuals")
pex_fit_residuals <- function(fits, distributions = names(fits)) {
  fn <- "pex_fit_residuals(): "
  if (!inherits(fits, "pex_survival_fits")) {
    stop(fn, "'fits' must be curves from pex_fit_survival().", call. = FALSE)
  }
  dat <- attr(fits, "data")
  if (length(dat$covariates) > 0L) {
    stop(fn, "the curves have covariates, so each person has a curve of their own; ",
         "residuals are given for curves fitted to the data alone or by group.", call. = FALSE)
  }
  if (!is.null(dat$background)) {
    stop(fn, "the curves are relative survival curves, whose overall survival differs from ",
         "person to person with their background mortality.", call. = FALSE)
  }
  if (!is.character(distributions) || length(distributions) == 0L ||
      !all(distributions %in% names(fits))) {
    stop(fn, "'distributions' must name fitted curves: ",
         paste(.pex_q(names(fits)), collapse = ", "), ".", call. = FALSE)
  }
  years <- dat$time / .pex_unit_per_year[[dat$unit]]
  groups <- if (is.null(dat$group)) rep(1L, length(years)) else dat$group
  rows <- lapply(distributions, function(nm) {
    r <- numeric(length(years))
    for (g in unique(groups)) {
      w <- which(groups == g)
      s <- .pex_fit_survival_values(fits[[nm]], g, years[w])
      r[w] <- -log(pmax(s, .Machine$double.xmin))
    }
    out <- data.frame(distribution = nm,
                      group = if (is.null(dat$group)) NA_character_ else dat$levels[groups],
                      time = dat$time, event = dat$event, residual = r,
                      stringsAsFactors = FALSE)
    if (!is.null(dat$entry)) {
      re <- numeric(length(years))
      entry_years <- dat$entry / .pex_unit_per_year[[dat$unit]]
      for (g in unique(groups)) {
        w <- which(groups == g & entry_years > 0)
        if (length(w) == 0L) next
        se <- .pex_fit_survival_values(fits[[nm]], g, entry_years[w])
        re[w] <- -log(pmax(se, .Machine$double.xmin))
      }
      out$entry_residual <- re
    }
    out
  })
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  out
}

# The Nelson-Aalen cumulative hazard of right-censored data at each event
# time (ties summed): the events at a time over those still at risk there.
.pex_nelson_aalen <- function(time, event, w = NULL, entry = NULL) {
  t <- sort(time)
  at <- sort(unique(time[event == 1]))
  if (length(at) == 0L) return(data.frame(time = numeric(), cumhaz = numeric()))
  if (is.null(w) && is.null(entry)) {
    d <- tabulate(match(time[event == 1], at), length(at))
    at_risk <- length(t) - findInterval(at, t, left.open = TRUE)
  } else {
    risk <- .pex_risk_sets(time, event, at, w, entry)
    d <- risk$events
    at_risk <- risk$at_risk
  }
  data.frame(time = at, cumhaz = cumsum(ifelse(at_risk > 0, d / at_risk, 0)))
}

# The residual plot of plot.pex_survival_fits(): each curve's Nelson-Aalen
# cumulative hazard of its Cox-Snell residuals against them, with the line of
# equality, in one panel.
.pex_plot_fit_residuals <- function(fits, distributions) {
  res <- tryCatch(pex_fit_residuals(fits, distributions), error = function(e) {
    stop(sub("^pex_fit_residuals\\(\\)", "plot()", conditionMessage(e)), call. = FALSE)
  })
  k <- match(distributions, c(names(.pex_mle_dists), .pex_spline_fits))
  dat <- attr(fits, "data")
  na <- lapply(distributions, function(d) {
    r <- res[res$distribution == d, , drop = FALSE]
    .pex_nelson_aalen(r$residual, r$event, dat$weights, r$entry_residual)
  })
  top <- max(1, unlist(lapply(na, \(z) c(z$time, z$cumhaz))), na.rm = TRUE)
  labels <- c("Line of equality", vapply(fits[distributions], \(cv) cv$curve$label, ""))
  lg <- .pex_legend_grid(labels)
  op <- graphics::par(oma = c(1.8 + 1.2 * lg$nrow, 0, 0, 0))
  on.exit(graphics::par(op))
  .pex_frame(c(0, top), c(0, top), "", "Cox-Snell residual",
             "Cumulative hazard of the residuals")
  graphics::abline(0, 1, col = .pex_ink[["secondary"]], lty = 2, lwd = 1.5)
  for (i in seq_along(distributions)) {
    graphics::lines(c(0, na[[i]]$time), c(0, na[[i]]$cumhaz), type = "s",
                    col = .pex_series_col(k[i]), lty = .pex_series_lty(k[i]), lwd = 2)
  }
  .pex_readout_panel(lapply(seq_along(distributions), function(i) {
    list(name = labels[[i + 1L]], x = c(0, na[[i]]$time), y = c(0, na[[i]]$cumhaz),
         step = TRUE)
  }), \(x) paste("At a residual of", format(signif(x, 3))), "number")
  graphics::par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE)
  graphics::plot.new()
  .pex_legend(legend = labels, col = c(.pex_ink[["secondary"]], .pex_series_col(k)),
              lty = c(2, .pex_series_lty(k)), lwd = c(1.5, rep(2, length(k))), ncol = lg$ncol)
}

# The hazard ratio plot of plot.pex_survival_fits(): a panel for each group
# against the first, with each curve's hazard ratio over time and the data's
# in three intervals with equal numbers of events (events over time at risk),
# on a log scale with the line of no difference.
.pex_plot_fit_hazard_ratio <- function(fits, distributions, max_time) {
  dat <- attr(fits, "data")
  G <- length(dat$levels)
  if (G < 2L) {
    stop("plot(): the hazard ratio needs curves fitted to two groups or more.", call. = FALSE)
  }
  k <- match(distributions, c(names(.pex_mle_dists), .pex_spline_fits))
  times <- seq(max_time / 200, max_time, length.out = 200L)
  years <- times / .pex_unit_per_year[[dat$unit]]
  ev <- dat$time[dat$event == 1]
  cuts <- unique(c(0, stats::quantile(ev, c(1, 2) / 3, names = FALSE), max(dat$time)))
  rate <- function(g) {
    w <- dat$group == g
    vapply(seq_len(length(cuts) - 1L), function(j) {
      lo <- cuts[j]
      hi <- cuts[j + 1L]
      at_risk <- sum(pmax(0, pmin(dat$time[w], hi) - lo))
      events <- sum(dat$event[w] == 1 & dat$time[w] > lo & dat$time[w] <= hi)
      if (at_risk > 0) events / at_risk else NA_real_
    }, numeric(1))
  }
  ref_rate <- rate(1L)
  labels <- c("Data, three intervals", vapply(fits[distributions], \(cv) cv$curve$label, ""))
  nc <- min(G - 1L, 3L)
  lg <- .pex_legend_grid(labels)
  op <- graphics::par(mfrow = c(ceiling((G - 1L) / nc), nc),
                      oma = c(1.8 + 1.2 * lg$nrow, 0, 0, 0))
  on.exit(graphics::par(op))
  if (G - 1L <= nc) graphics::par(cex = 1)
  for (g in 2:G) {
    ratios <- lapply(distributions, function(d) {
      hr <- .pex_fit_hazard_values(fits[[d]], g, years) /
        .pex_fit_hazard_values(fits[[d]], 1L, years)
      hr[!(is.finite(hr) & hr > 0)] <- NA
      hr
    })
    data_hr <- rate(g) / ref_rate
    data_hr[!(is.finite(data_hr) & data_hr > 0)] <- NA
    values <- c(unlist(ratios), data_hr)
    values <- values[is.finite(values)]
    ylim <- if (length(values) > 0L) range(values, 1) * c(0.8, 1.25) else c(0.5, 2)
    ylim <- pmin(pmax(ylim, 1e-3), 1e3)
    main <- paste(dat$levels[g], "against", dat$levels[1L])
    .pex_frame(c(0, max_time), ylim, main, paste0("Time (", dat$unit, ")"),
               "Hazard ratio (log scale)", ylog = TRUE)
    graphics::abline(h = 1, col = .pex_ink[["secondary"]], lty = 2)
    ends <- pmin(cuts, max_time)
    for (j in seq_along(data_hr)) {
      if (is.na(data_hr[j]) || ends[j] >= max_time) next
      graphics::segments(ends[j], data_hr[j], ends[j + 1L], data_hr[j],
                         col = .pex_ink[["primary"]], lwd = 3)
    }
    for (i in seq_along(distributions)) {
      graphics::lines(times, ratios[[i]], col = .pex_series_col(k[i]),
                      lty = .pex_series_lty(k[i]), lwd = 2)
    }
    .pex_readout_panel(lapply(seq_along(distributions), function(i) {
      list(name = labels[[i + 1L]], x = times, y = ratios[[i]])
    }), \(x) paste("At", .pex_readout_n(x, sub("s$", "", dat$unit), dat$unit)), "number",
    name = main)
  }
  graphics::par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE)
  graphics::plot.new()
  .pex_legend(legend = labels, col = c(.pex_ink[["primary"]], .pex_series_col(k)),
              lty = c(1, .pex_series_lty(k)), lwd = c(3, rep(2, length(k))), ncol = lg$ncol)
}
