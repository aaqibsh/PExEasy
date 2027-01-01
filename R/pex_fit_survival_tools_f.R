# PExEasy fitted curves: methods, averages, tests and reports ------------------

#' @rdname pex_fit_survival
#' @export
summary.pex_survival_fits <- function(object, ...) {
  table <- attr(object, "table")
  table <- table[order(is.na(table$aic), table$aic), , drop = FALSE]
  row.names(table) <- NULL
  table
}

#' @export
print.pex_survival_fits <- function(x, ...) {
  dat <- attr(x, "data")
  cure <- if (is.null(dat$cure)) "none" else dat$cure
  kind <- c(none = "Survival curves", mixture = "Mixture cure curves",
            non_mixture = "Non-mixture cure curves")[[cure]]
  cat(kind, " fitted to ", .pex_fit_data_text(length(dat$time), sum(dat$event),
                                               !is.null(dat$entry)),
      ", times in ", dat$unit, "\n", sep = "")
  if (!is.null(dat$levels)) {
    cat("Groups (", dat$group_name, "): ", paste(dat$levels, collapse = ", "),
        "; a group changes each curve's ", if (cure != "none") "cure fraction and ",
        "location parameter\n", sep = "")
  }
  tab <- summary(x)
  number <- function(v) ifelse(is.na(v), "", format(round(v, 2), nsmall = 2))
  shown <- data.frame(distribution = format(tab$label), parameters = tab$parameters,
                      "log-likelihood" = number(tab$log_likelihood), AIC = number(tab$aic),
                      "BIC (people)" = number(tab$bic),
                      "BIC (events)" = number(tab$bic_events), check.names = FALSE)
  if (!all(tab$converged)) shown$note <- tab$note
  cat("\n")
  print(shown, row.names = FALSE)
  if (any(tab$converged)) {
    cat("\nLowest AIC: ", tab$label[which.min(tab$aic)], "; lowest BIC: ",
        tab$label[which.min(tab$bic)], " counting people, ",
        tab$label[which.min(tab$bic_events)], " counting events\n", sep = "")
    cat("Each curve, such as x$", tab$distribution[1L], ", goes into a model with ",
        "pex_add_survival_fit().\n", sep = "")
  }
  invisible(x)
}

#' @rdname pex_fit_survival
#' @export
plot.pex_survival_fits <- function(x, distributions = names(x), max_time = NULL,
                                   type = "survival", at_risk = TRUE, smooth = FALSE,
                                   bandwidth = NULL, fitted = FALSE, average = NULL,
                                   general = NULL, ...) {
  refuse <- function(...) stop("plot(): ", ..., call. = FALSE)
  # The general population's survival (item 160), from pex_general_survival().
  if (!is.null(general) && is.null(attr(general, "country"))) {
    refuse("'general' must be the result of pex_general_survival().")
  }
  if (!is.null(general) && !type %in% c("survival", "hazard")) {
    refuse("'general' is drawn on the survival and hazard plots.")
  }
  if (!is.null(average) && !(inherits(average, "pex_survival_fit") &&
                             !is.null(average$weights))) {
    refuse("'average' must be a curve from pex_average_curves().")
  }
  if (!is.character(type) || length(type) != 1L ||
      !type %in% c("survival", "hazard", "cloglog", "residuals", "hazard_ratio")) {
    refuse("'type' must be \"survival\", \"hazard\", \"cloglog\", \"residuals\" or ",
           "\"hazard_ratio\".")
  }
  if (!isTRUE(at_risk) && !isFALSE(at_risk)) refuse("'at_risk' must be TRUE or FALSE.")
  if (!isTRUE(smooth) && !isFALSE(smooth)) refuse("'smooth' must be TRUE or FALSE.")
  if (!isTRUE(fitted) && !isFALSE(fitted)) refuse("'fitted' must be TRUE or FALSE.")
  if (!is.null(bandwidth) && !(is.numeric(bandwidth) && length(bandwidth) == 1L &&
                               is.finite(bandwidth) && bandwidth > 0)) {
    refuse("'bandwidth' must be NULL or a number above 0.")
  }
  # The log(-log) plot draws the data alone.
  if (length(x) == 0L) {
    if (type != "cloglog") {
      refuse("no curve converged, so there is none to draw (summary() gives the reasons); ",
             "type = \"cloglog\" draws the data alone.")
    }
  } else {
    if (!is.character(distributions) || length(distributions) == 0L) {
      refuse("'distributions' must name one or more of the fitted curves: ",
             paste(.pex_q(names(x)), collapse = ", "), ".")
    }
    missing <- setdiff(distributions, names(x))
    if (length(missing) > 0L) {
      refuse(.pex_q(missing[1L]), " was not fitted, or did not converge; the curves are ",
             paste(.pex_q(names(x)), collapse = ", "), ".")
    }
  }
  dat <- attr(x, "data")
  if (is.null(max_time)) max_time <- max(dat$time)
  if (!is.numeric(max_time) || length(max_time) != 1L || !is.finite(max_time) ||
      max_time <= 0) {
    refuse("'max_time' must be a number above 0.")
  }
  op <- .pex_par()
  on.exit(graphics::par(op))
  if (type == "residuals") {
    .pex_plot_fit_residuals(x, distributions)
    return(invisible(x))
  }
  if (type == "hazard_ratio") {
    .pex_plot_fit_hazard_ratio(x, distributions, max_time)
    return(invisible(x))
  }
  cloglog <- type == "cloglog"
  if (cloglog && !(fitted && length(x) > 0L)) {
    .pex_plot_cloglog(dat)
    return(invisible(x))
  }
  times <- seq(0, max_time, length.out = 201L)
  # Some hazards are infinite at time 0.
  if (type == "hazard") times <- times[-1L]
  if (cloglog) {
    # From the first event, on a log scale.
    first <- min(dat$time[dat$event == 1 & dat$time > 0], max_time)
    times <- exp(seq(log(first), log(max(max_time, first)), length.out = 201L))
  }
  years <- times / .pex_unit_per_year[[dat$unit]]
  value <- switch(type, survival = .pex_fit_survival_values, hazard = .pex_fit_hazard_values,
                  cloglog = function(curve, row, time) {
                    H <- -log(.pex_fit_survival_values(curve, row, time))
                    # A log axis takes positive, finite values only.
                    H[!(H > 0 & is.finite(H))] <- NA
                    H
                  })
  # Each curve keeps its colour and line type whichever curves are drawn: past
  # eight, the colours repeat with dashed and then dotted lines.
  k <- match(distributions, c(names(.pex_mle_dists), .pex_spline_fits))
  smooth <- smooth && type == "hazard"
  labels <- c(if (type != "hazard") "Kaplan-Meier" else if (smooth) "Data (smoothed)" else
                "Data (events / time at risk)",
              vapply(x[distributions], \(cv) cv$curve$label, ""),
              if (!is.null(average)) "Average of the curves",
              if (!is.null(general)) "General population")
  # The average (D253): its hazard from its survival, -d log S / dt, by a
  # small step, as it is no single distribution's.
  average_values <- function(g) {
    if (type != "hazard") return(value(average, g, years))
    step <- 1e-5 * max(years)
    s0 <- .pex_fit_survival_values(average, g, years)
    s1 <- .pex_fit_survival_values(average, g, years + step)
    (log(s0) - log(s1)) / (step * .pex_unit_per_year[[dat$unit]])
  }
  G <- max(1L, length(dat$levels))
  nc <- min(G, 3L)
  lg <- .pex_legend_grid(labels)
  # The numbers at risk take a line under the axis title.
  risk <- at_risk && type == "survival"
  op2 <- graphics::par(mfrow = c(ceiling(G / nc), nc), oma = c(1.8 + 1.2 * lg$nrow, 0, 0, 0),
                       mar = graphics::par("mar") + c(if (risk) 1.3 else 0, 0, 0, 0))
  on.exit(graphics::par(op2), add = TRUE, after = FALSE)
  # Panels in one row are tall enough for text at full size, which mfrow
  # shrinks to 66% with three panels.
  if (G <= nc) graphics::par(cex = 1)
  xlab <- paste0("Time (", dat$unit, ")")
  for (g in seq_len(G)) {
    rows <- if (is.null(dat$group)) seq_along(dat$time) else which(dat$group == g)
    main <- if (G > 1L) dat$levels[g] else ""
    curves <- lapply(distributions, \(d) value(x[[d]], g, years))
    if (!is.null(average)) curves <- c(curves, list(average_values(g)))
    if (type == "survival") {
      .pex_frame(c(0, max_time), c(0, 1), main, xlab, "Survival", ypct = TRUE)
    } else if (cloglog) {
      km <- .pex_kaplan_meier(dat$time[rows], dat$event[rows], dat$weights[rows],
                              dat$entry[rows])
      above <- km$survival > 0
      steps <- list(x = km$time[above], y = -log(km$survival[above]))
      last <- max(dat$time[rows])
      if (all(above) && last > km$time[length(km$time)]) {
        steps <- list(x = c(steps$x, last), y = c(steps$y, steps$y[length(steps$y)]))
      }
      positive <- steps$y[steps$y > 0]
      if (length(positive) == 0L) positive <- c(0.01, 1)
      .pex_frame(range(times), c(min(positive) / 2, 4 * max(positive)), main,
                 paste0("Time (", dat$unit, ", log scale)"), "Cumulative hazard (log scale)",
                 xlog = TRUE, ylog = TRUE)
    } else {
      if (smooth) {
        # To the last time at which 10 people are at risk, where the estimate
        # still rests on several people.
        tg <- dat$time[rows]
        end <- if (length(tg) >= 20L) sort(tg, decreasing = TRUE)[10L] else max(tg)
        at <- seq(0, end, length.out = 201L)
        steps <- list(x = at, y = .pex_smooth_hazard(tg, dat$event[rows], at, bandwidth,
                                                     dat$weights[rows], dat$entry[rows]))
        top <- max(steps$y)
      } else {
        steps <- .pex_data_hazard(dat$time[rows], dat$event[rows], dat$weights[rows],
                                  dat$entry[rows])
        top <- max(steps$hazard)
      }
      # Up to twice the data's largest hazard, so that the data stay readable
      # when a curve rises far above them (or is infinite at time 0); such a
      # curve leaves the top of the plot.
      .pex_frame(c(0, max_time), c(0, 2 * top), main, xlab,
                 paste("Hazard per", sub("s$", "", dat$unit)))
    }
    for (i in seq_along(distributions)) {
      graphics::lines(times, curves[[i]], col = .pex_series_col(k[i]), lty = .pex_series_lty(k[i]),
                      lwd = 2)
    }
    if (!is.null(average)) {
      graphics::lines(times, curves[[length(curves)]], col = .pex_ink[["primary"]], lty = 2,
                      lwd = 2.5)
    }
    general_values <- NULL
    if (!is.null(general)) {
      lt <- .pex_life_tables()
      gv <- .pex_general_values(lt, .pex_life_table_column(lt, attr(general, "country"), "plot"),
                                attr(general, "age"), attr(general, "male_share"), years)
      general_values <- if (type == "survival") gv$survival else
        gv$hazard / .pex_unit_per_year[[dat$unit]]
      graphics::lines(times, general_values, col = .pex_ink[["secondary"]], lty = 3, lwd = 2)
    }
    # The data on top, to the group's last time.
    if (type == "survival") {
      km <- .pex_kaplan_meier(dat$time[rows], dat$event[rows], dat$weights[rows],
                              dat$entry[rows])
      surv <- c(1, km$survival)
      data <- list(x = c(0, km$time, max(dat$time[rows])), y = c(surv, surv[length(surv)]))
    } else if (smooth || cloglog) {
      data <- steps
    } else {
      last <- nrow(steps)
      data <- list(x = c(steps$start, steps$end[last]), y = c(steps$hazard, steps$hazard[last]))
    }
    graphics::lines(data$x, data$y, type = if (smooth) "l" else "s", col = .pex_ink[["primary"]],
                    lwd = 1.5)
    if (risk) {
      at <- pretty(c(0, max_time))
      at <- at[at <= max_time]
      # People count from their entry time (item 122), and are counted once
      # whatever their weight.
      entered <- if (is.null(dat$entry)) rep(0, length(rows)) else dat$entry[rows]
      n <- vapply(at, \(t) sum(dat$time[rows] >= t & entered <= t), 0L)
      n <- prettyNum(n, big.mark = ",")
      cex <- 0.85 * graphics::par("cex")
      graphics::mtext(n, side = 1, line = 3.9, at = at, cex = cex, col = .pex_ink[["secondary"]])
      # The label ends a space before the first number.
      gap <- graphics::strwidth(paste0(n[1L], "  "), cex = cex) / 2
      graphics::mtext("At risk", side = 1, line = 3.9, at = at[1L] - gap, adj = 1, cex = cex,
                      col = .pex_ink[["secondary"]])
    }
    .pex_readout_panel(c(list(list(name = labels[[1L]], x = data$x, y = data$y, step = !smooth)),
                         lapply(seq_along(curves), function(i) {
                           list(name = labels[[i + 1L]], x = times, y = curves[[i]])
                         }),
                         if (!is.null(general_values)) {
                           list(list(name = "General population", x = times, y = general_values))
                         }),
                       \(x) paste("At", .pex_readout_n(x, sub("s$", "", dat$unit), dat$unit)),
                       if (type == "survival") "percent" else "number", name = main)
  }
  graphics::par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE)
  graphics::plot.new()
  avg <- !is.null(average)
  gen <- !is.null(general)
  .pex_legend(legend = labels, col = c(.pex_ink[["primary"]], .pex_series_col(k),
                                       if (avg) .pex_ink[["primary"]],
                                       if (gen) .pex_ink[["secondary"]]),
              lty = c(1, .pex_series_lty(k), if (avg) 2, if (gen) 3),
              lwd = c(1.5, rep(2, length(k)), if (avg) 2.5, if (gen) 2), ncol = lg$ncol)
  invisible(x)
}

# The Kaplan-Meier cumulative hazard, -log S, of each group against time, both
# on log scales, in one panel: steps at the event times where S is above 0,
# to the group's last time when S stays above 0. A colour per group, with a
# legend when there are groups.
.pex_plot_cloglog <- function(dat) {
  G <- max(1L, length(dat$levels))
  steps <- lapply(seq_len(G), function(g) {
    rows <- if (is.null(dat$group)) seq_along(dat$time) else which(dat$group == g)
    km <- .pex_kaplan_meier(dat$time[rows], dat$event[rows], dat$weights[rows],
                            dat$entry[rows])
    above <- km$survival > 0
    time <- km$time[above]
    H <- -log(km$survival[above])
    last <- max(dat$time[rows])
    if (all(above) && last > km$time[length(km$time)]) {
      time <- c(time, last)
      H <- c(H, H[length(H)])
    }
    list(time = time, H = H)
  })
  all_time <- unlist(lapply(steps, `[[`, "time"))
  if (length(all_time) == 0L) {
    stop("plot(): the Kaplan-Meier curves fall to 0 at their first event, so there is no ",
         "cumulative hazard to show.", call. = FALSE)
  }
  col <- if (G > 1L) .pex_series_col(seq_len(G)) else .pex_ink[["primary"]]
  if (G > 1L) {
    lg <- .pex_legend_grid(dat$levels)
    op <- graphics::par(oma = c(1.8 + 1.2 * lg$nrow, 0, 0, 0))
    on.exit(graphics::par(op))
  }
  .pex_frame(range(all_time), range(unlist(lapply(steps, `[[`, "H"))), "",
             paste0("Time (", dat$unit, ", log scale)"), "Cumulative hazard (log scale)",
             xlog = TRUE, ylog = TRUE)
  for (g in seq_len(G)) {
    graphics::lines(steps[[g]]$time, steps[[g]]$H, type = "s", col = col[g], lwd = 1.5)
  }
  .pex_readout_panel(lapply(seq_len(G), function(g) {
    list(name = if (G > 1L) dat$levels[g] else "Cumulative hazard", x = steps[[g]]$time,
         y = steps[[g]]$H, step = TRUE)
  }), \(x) paste("At", .pex_readout_n(x, sub("s$", "", dat$unit), dat$unit)), "number")
  if (G > 1L) {
    graphics::par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE)
    graphics::plot.new()
    .pex_legend(legend = dat$levels, col = col, lwd = 1.5, ncol = lg$ncol)
  }
}

# A curve's survival formula for covariate pattern `row` at `time` (the model's
# years), with each parameter at its value and the Kaplan-Meier tables of a
# curve from pex_km_tail(), evaluated as the engine evaluates formulas.
.pex_fit_survival_values <- function(curve, row, time) {
  env <- new.env(parent = .pex_sandbox())
  p <- curve$parameters
  for (j in seq_len(nrow(p))) assign(p$name[j], p$value[j], envir = env)
  tb <- curve$tables
  for (nm in unique(tb$name)) {
    assign(nm, .pex_table(tb$x[tb$name == nm], tb$y[tb$name == nm], nm,
                          by = tb$by[tb$name == nm]), envir = env)
  }
  env$time <- env$time_in_state <- time
  .pex_eval(.pex_parse(curve$formulas$survival[row], "plot"), env, length(time), "plot")
}

# A curve's hazard for covariate pattern `row` at `time` (the model's years),
# per unit of the data's times. The curve's call surv_<distribution>(t, ...),
# the survival formula itself or, in a cure model's, the first call of a
# surv_*() helper in it, gives t and the distribution's parameters, its
# arguments evaluated as the engine evaluates them; the hazard is in closed
# form, or exp(log f - log S) with log densities and log upper tails, so that
# no 0 / 0 arises in the tails. A cure model's hazard (D111), with theta its
# cure fraction and h_u, S_u the distribution's hazard and survival, is
# (1 - theta) h_u S_u / (theta + (1 - theta) S_u) (mixture) or
# -log(theta) h_u S_u (non-mixture).
.pex_fit_hazard_values <- function(curve, row, time) {
  # A distribution of one's own (item 210): -d log S / dt by central
  # differences of its survival formula.
  if (!is.null(curve$curve$custom)) {
    e <- 1e-5 * pmax(time, 1e-6)
    up <- .pex_fit_survival_values(curve, row, time + e)
    down <- .pex_fit_survival_values(curve, row, pmax(time - e, 0))
    per_year <- c(years = 1, months = 12, weeks = 365.25 / 7, days = 365.25)[[curve$curve$unit]]
    return((log(down) - log(up)) / (time + e - pmax(time - e, 0)) / per_year)
  }
  env <- new.env(parent = .pex_sandbox())
  p <- curve$parameters
  for (j in seq_len(nrow(p))) assign(p$name[j], p$value[j], envir = env)
  env$time <- env$time_in_state <- time
  value <- function(e) .pex_eval(e, env, length(time), "plot")
  surv_call <- function(e) {
    if (!is.call(e)) return(NULL)
    if (is.name(e[[1L]]) && startsWith(as.character(e[[1L]]), "surv_")) return(e)
    for (arg in as.list(e)[-1L]) {
      found <- surv_call(arg)
      if (!is.null(found)) return(found)
    }
    NULL
  }
  call <- surv_call(.pex_parse(curve$formulas$survival[row], "plot"))
  fun <- as.character(call[[1L]])
  # A spline's coefficients and knots, a column per element of their c()
  # (D112): h = s'(x) / t times e^s, plogis(s) or phi(s) / Phi(-s).
  if (startsWith(fun, "surv_spline")) {
    m <- match.call(get(fun, mode = "function"), call)
    elements <- function(e) {
      matrix(vapply(as.list(e)[-1L], value, numeric(length(time))), nrow = length(time))
    }
    t <- value(m$time)
    gamma <- elements(m$gamma)
    basis <- .pex_spline_basis(log(t), elements(m$knots)[1L, ])
    s <- rowSums(basis$B * gamma)
    ds <- rowSums(basis$D * gamma)
    return(ds / t * switch(fun, surv_spline = exp(s), surv_spline_odds = stats::plogis(s),
                           surv_spline_normal = exp(stats::dnorm(s, log = TRUE) -
                                                      stats::pnorm(s, lower.tail = FALSE,
                                                                   log.p = TRUE))))
  }
  a <- lapply(as.list(call)[-1L], value)
  t <- a[[1L]]
  h <- switch(sub("^surv_", "", fun),
              exponential = a[[2L]],
              weibull = a[[2L]] / a[[3L]] * (t / a[[3L]])^(a[[2L]] - 1),
              gompertz = a[[3L]] * exp(a[[2L]] * t),
              loglogistic = a[[2L]] / a[[3L]] * (t / a[[3L]])^(a[[2L]] - 1) /
                (1 + (t / a[[3L]])^a[[2L]]),
              lognormal = exp(stats::dlnorm(t, a[[2L]], a[[3L]], log = TRUE) -
                                stats::plnorm(t, a[[2L]], a[[3L]], lower.tail = FALSE,
                                              log.p = TRUE)),
              gamma = exp(stats::dgamma(t, a[[2L]], a[[3L]], log = TRUE) -
                            stats::pgamma(t, a[[2L]], a[[3L]], lower.tail = FALSE, log.p = TRUE)),
              gengamma = exp(.pex_gengamma_logf(t, a[[2L]], a[[3L]], a[[4L]]) -
                               .pex_gengamma_logS(t, a[[2L]], a[[3L]], a[[4L]])),
              genf = exp(.pex_genf_logf(t, a[[2L]], a[[3L]], a[[4L]], a[[5L]]) -
                           .pex_genf_logS(t, a[[2L]], a[[3L]], a[[4L]], a[[5L]])),
              polyweibull = a[[2L]] / a[[3L]] * (t / a[[3L]])^(a[[2L]] - 1) +
                a[[4L]] / a[[5L]] * (t / a[[5L]])^(a[[4L]] - 1))
  cure <- curve$curve$cure
  if (is.null(cure)) return(h)
  theta <- value(.pex_parse(curve$formulas$cure_fraction[row], "plot"))
  s_u <- value(call)
  if (cure == "mixture") (1 - theta) * h * s_u / (theta + (1 - theta) * s_u) else
    -log(theta) * h * s_u
}

#' Average fitted survival curves
#'
#' Combines curves of [pex_fit_survival()] into one curve whose survival at
#' each time is their weighted mean (D253),
#' \deqn{\bar S(t) = \sum_k w_k S_k(t),}{S(t) = sum of w_k S_k(t),}
#' a way to carry the uncertainty about which distribution extrapolates best
#' into the model (Jackson, Sharples and Thompson 2010; NICE DSU TSD 21). By
#' default the weights are Akaike weights, \eqn{w_k \propto \exp(-\Delta_k /
#' 2)} with \eqn{\Delta_k} a curve's AIC less the lowest; `"bic"` uses the
#' BIC counting people, `"best"` gives the curve with the lowest AIC all the
#' weight, and numbers give the weights themselves. With
#' [pex_add_curve_scenarios()], a scenario for each curve alone then shows
#' how the results depend on the extrapolation, as HTA bodies ask (D254).
#'
#' The curve keeps the parameters of every curve it averages, renamed with
#' the distribution after the curve's name (`rfs_shape` of the Weibull curve
#' becomes `rfs_weibull_shape`) so that they do not clash, with their
#' distributions and correlations, so the PSA varies each curve as its fit
#' does; the weights are fixed parameters (`rfs_w_weibull`), which a scenario
#' can change. Its per-cycle probability is
#' \eqn{1 - \bar S(t + h) / \bar S(t)}, and 1 where \eqn{\bar S(t)} is 0. Add
#' it to a model with [pex_add_survival_fit()].
#'
#' @param fits A `pex_survival_fits` object from [pex_fit_survival()].
#' @param distributions The distributions to average, two or more of
#'   `names(fits)`; by default all.
#' @param weights `"aic"` (the default), `"bic"`, `"best"`, or the weights,
#'   numbers of at least 0 in the order of `distributions` (they are made to
#'   add up to 1).
#'
#' @return A `pex_survival_fit` whose `formulas` give the averaged survival
#'   and probability of each group and whose `weights` is a data frame of the
#'   distributions, their AIC and BIC and their weights.
#' @references
#' Jackson CH, Sharples LD, Thompson SG. Structural and parameter
#' uncertainty in Bayesian cost-effectiveness models. *Journal of the Royal
#' Statistical Society: Series C*. 2010;59(2):233-253.
#'
#' Rutherford MJ, Lambert PC, Sweeting MJ, et al. *NICE DSU Technical Support
#' Document 21: flexible methods for survival analysis*. 2020.
#' @seealso [pex_fit_survival()], [pex_add_survival_fit()],
#'   [pex_add_curve_scenarios()]
#' @export
#'
#' @examplesIf requireNamespace("flexsurv", quietly = TRUE)
#' fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs",
#'                          group = "group",
#'                          distributions = c("weibull", "lognormal", "loglogistic"))
#' avg <- pex_average_curves(fits)
#' avg$weights
#' avg$formulas$survival[1]
pex_average_curves <- function(fits, distributions = NULL, weights = "aic") {
  fn <- "pex_average_curves(): "
  if (!inherits(fits, "pex_survival_fits")) {
    stop(fn, "'fits' must be the result of pex_fit_survival().", call. = FALSE)
  }
  distributions <- distributions %||% names(fits)
  if (!is.character(distributions) || anyNA(distributions) || anyDuplicated(distributions) ||
      length(distributions) < 2L || !all(distributions %in% names(fits))) {
    stop(fn, "'distributions' must be two or more of the fitted curves: ",
         paste(.pex_q(names(fits)), collapse = ", "), ".", call. = FALSE)
  }
  curves <- fits[distributions]
  stat <- \(what) vapply(curves, \(x) x$statistics[[what]], numeric(1))
  w <- if (identical(weights, "best")) {
    as.numeric(seq_along(curves) == which.min(stat("aic")))
  } else if (is.character(weights) && length(weights) == 1L && weights %in% c("aic", "bic")) {
    criterion <- stat(weights)
    exp(-(criterion - min(criterion)) / 2)
  } else if (is.numeric(weights) && length(weights) == length(distributions) &&
             all(is.finite(weights) & weights >= 0) && sum(weights) > 0) {
    weights
  } else {
    stop(fn, "'weights' must be \"aic\", \"bic\", \"best\" or a weight of at least 0 ",
         "for each distribution, not all 0.", call. = FALSE)
  }
  w <- unname(w / sum(w))
  first <- curves[[1L]]$curve
  name <- first$name
  time_symbol <- if (identical(first$clock, "time_in_state")) "time_in_state" else "time"
  # Each curve's parameters renamed with its distribution, in its formulas
  # and correlations too.
  parts <- lapply(seq_along(curves), function(k) {
    x <- curves[[k]]
    old <- x$parameters$name
    new <- sub(paste0("^", name, "_"), paste0(name, "_", distributions[k], "_"), old)
    map <- stats::setNames(new, old)
    p <- x$parameters
    p$name <- new
    p$description <- paste0(p$description, " (in the average)")
    cr <- x$correlations
    if (nrow(cr) > 0L) {
      cr$parameter_1 <- unname(map[cr$parameter_1])
      cr$parameter_2 <- unname(map[cr$parameter_2])
    }
    list(parameters = p, correlations = cr,
         survival = vapply(x$formulas$survival, .pex_rename_symbols, "", map = map,
                           USE.NAMES = FALSE))
  })
  weight_names <- paste0(name, "_w_", distributions)
  labels <- vapply(curves, \(x) x$curve$label, "")
  weight_pars <- data.frame(
    name = weight_names,
    description = paste0("Weight of the ", labels, " curve in the average of ", name,
                         if (is.character(weights)) {
                           paste0(" (", c(aic = "AIC", bic = "BIC",
                                          best = "the lowest AIC")[[weights]], ")")
                         }),
    value = w, dist = "fixed", se = NA_real_, min = NA_real_, max = NA_real_,
    dsa_low = NA_real_, dsa_high = NA_real_, source = "", unit = "", confidential = FALSE,
    stringsAsFactors = FALSE)
  # The weighted sum of the curves' survival of each group, at time t and at
  # t + h (the formulas' time symbol shifted by the cycle length).
  shift <- function(text) {
    e <- do.call("substitute", list(str2lang(text),
                                    stats::setNames(list(str2lang(paste(time_symbol,
                                                                         "+ cycle_length"))),
                                                    time_symbol)))
    paste(deparse(e, width.cutoff = 500L), collapse = " ")
  }
  # A formula for each group of the curves (D415: their groups' column keeps
  # the name of the data's, and curves fitted without groups have one row).
  fm1 <- curves[[1L]]$formulas
  labels_cols <- setdiff(names(fm1), c("survival", "probability", "cure_fraction"))
  sums <- lapply(seq_len(nrow(fm1)), function(g) {
    now <- vapply(parts, \(pt) pt$survival[g], "")
    terms <- paste0(weight_names, " * (", now, ")")
    later <- paste0(weight_names, " * (", vapply(now, shift, "", USE.NAMES = FALSE), ")")
    c(now = paste(terms, collapse = " + "), later = paste(later, collapse = " + "))
  })
  survival <- vapply(sums, \(s) s[["now"]], "")
  probability <- vapply(sums, function(s) {
    paste0("ifelse(", s[["now"]], " > 0, 1 - (", s[["later"]], ") / (", s[["now"]], "), 1)")
  }, "")
  curve <- first
  curve$distribution <- "average"
  curve$label <- paste("Average of", .pex_and(labels))
  structure(
    list(parameters = do.call(rbind, c(lapply(parts, `[[`, "parameters"), list(weight_pars))),
         correlations = do.call(rbind, lapply(parts, `[[`, "correlations")),
         formulas = cbind(fm1[labels_cols],
                          data.frame(survival = survival, probability = probability,
                                     stringsAsFactors = FALSE)),
         curve = curve, statistics = NULL,
         weights = data.frame(distribution = distributions, label = unname(labels),
                              aic = unname(stat("aic")), bic = unname(stat("bic")), weight = w,
                              stringsAsFactors = FALSE)),
    class = "pex_survival_fit")
}

#' Scenarios of each curve of an average
#'
#' Adds to a model a scenario for each curve of an average of fitted curves
#' (D254): the scenario gives that curve all the weight and the others none,
#' so that the model uses it alone, as the scenario analyses of the
#' extrapolation that HTA bodies ask for. A curve that the base case already
#' uses alone has none. A scenario of the same name is replaced. With
#' several averages, such as of progression-free and overall survival, it
#' adds a scenario for every combination of their curves (item 167), so that
#' a partitioned survival model runs with each pair; [pex_run_scenarios()]
#' then gives the results of all of them.
#'
#' @param model A `pex_model` to which the curve was added with
#'   [pex_add_survival_fit()].
#' @param curve A curve from [pex_average_curves()].
#' @param ... More curves from [pex_average_curves()], added to the model, for
#'   the scenarios of every combination.
#'
#' @return The model with the scenarios, named after the curve and the
#'   distribution, such as "rfs: Weibull", or after each curve's for a
#'   combination, such as "pfs: Weibull; os: Lognormal".
#' @seealso [pex_average_curves()], [pex_apply_scenario()]
#' @export
#'
#' @examplesIf requireNamespace("flexsurv", quietly = TRUE)
#' fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "pfs",
#'                          distributions = c("weibull", "lognormal",
#'                                            "gompertz"))
#' best <- pex_average_curves(fits, weights = "best")
#' m <- pex_add_survival_fit(pex_example("cancer_psm"), best)
#' m <- pex_add_curve_scenarios(m, best)
#' m$scenarios
pex_add_curve_scenarios <- function(model, curve, ...) {
  fn <- "pex_add_curve_scenarios"
  model <- .pex_read_model(model, fn)
  curves <- c(list(curve), list(...))
  weights <- lapply(curves, function(cv) {
    if (!inherits(cv, "pex_survival_fit") || is.null(cv$weights)) {
      stop(fn, "(): each curve must be a curve from pex_average_curves().", call. = FALSE)
    }
    wt <- cv$weights
    wt$parameter <- paste0(cv$curve$name, "_w_", wt$distribution)
    missing <- setdiff(wt$parameter, model$parameters$name)
    if (length(missing) > 0L) {
      stop(fn, "(): the model has no parameter ", .pex_q(missing[1L]),
           ": add the curve with pex_add_survival_fit() first.", call. = FALSE)
    }
    wt$name <- cv$curve$name
    wt
  })
  names_all <- vapply(weights, \(w) w$name[1L], "")
  if (anyDuplicated(names_all)) {
    stop(fn, "(): two curves have the name ", .pex_q(names_all[duplicated(names_all)][1L]),
         ".", call. = FALSE)
  }
  # Every combination of one curve of each average, but the base case's.
  combos <- as.matrix(expand.grid(lapply(weights, \(w) seq_len(nrow(w)))))
  base <- apply(combos, 1L, function(r) all(vapply(seq_along(r), function(j) {
    weights[[j]]$weight[r[j]] == 1
  }, logical(1))))
  combos <- combos[!base, , drop = FALSE]
  if (nrow(combos) == 0L) return(model)
  inputs <- unlist(lapply(weights, `[[`, "parameter"))
  scenario <- apply(combos, 1L, function(r) {
    paste(vapply(seq_along(r), function(j) {
      paste0(weights[[j]]$name[1L], ": ", weights[[j]]$label[r[j]])
    }, ""), collapse = "; ")
  })
  values <- apply(combos, 1L, function(r) {
    unlist(lapply(seq_along(r), \(j) as.integer(seq_len(nrow(weights[[j]])) == r[j])))
  })
  x <- unclass(model)
  x$scenarios <- rbind(
    x$scenarios[!x$scenarios$scenario %in% scenario, , drop = FALSE],
    data.frame(scenario = rep(scenario, each = length(inputs)),
               input = rep(inputs, length(scenario)),
               value = as.character(as.vector(values))))
  .pex_as_model(x)
}


# Piecewise exponential curves and a test of proportional hazards (D269) -------

# Each interval's events and time at risk for times `t` with events `e`, the
# intervals starting at `cuts` (the first 0), the last for ever.
.pex_pw_split <- function(t, e, cuts) {
  ends <- c(cuts[-1L], Inf)
  at_risk <- pmax(outer(t, ends, pmin) - matrix(cuts, length(t), length(cuts), byrow = TRUE), 0)
  hit <- outer(t, cuts, `>`) & outer(t, ends, `<=`) & (e == 1)
  list(d = colSums(hit), E = colSums(at_risk))
}

# The columns time, event and group of `data`, checked, for `fn`.
.pex_pw_data <- function(data, time, event, group, fn) {
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!is.data.frame(data)) refuse("'data' must be a data frame.")
  for (arg in c("time", "event", if (!is.null(group)) "group")) {
    v <- get(arg)
    if (!is.character(v) || length(v) != 1L || !v %in% names(data)) {
      refuse("'", arg, "' must be the name of a column of 'data'.")
    }
  }
  t <- data[[time]]
  e <- data[[event]]
  if (!is.numeric(t) || any(!is.finite(t) | t < 0)) {
    refuse("the times must be numbers of 0 or more.")
  }
  if (!all(e %in% c(0, 1))) refuse("the events must be 1 (event) or 0 (censored).")
  g <- if (is.null(group)) rep("all", length(t)) else as.character(data[[group]])
  if (anyNA(g)) refuse("each person needs a group.")
  list(t = t, e = e, g = g)
}

# The cuts of the intervals: 0 and the times given within the data, checked.
.pex_pw_cuts <- function(cuts, t, fn) {
  if (!is.numeric(cuts) || any(!is.finite(cuts)) || any(cuts <= 0)) {
    stop(fn, "(): 'cuts' must be times above 0, where a new hazard starts.", call. = FALSE)
  }
  c(0, sort(unique(cuts[cuts < max(t)])))
}

#' Fit a piecewise exponential curve
#'
#' Fits a survival curve whose hazard is constant between chosen times (D269):
#' each interval's hazard is its events divided by its time at risk, the
#' maximum likelihood estimate, with a gamma distribution (shape the events,
#' rate the time at risk) for the probabilistic analysis. The curve, in a
#' group of the data or each group, uses [surv_pwexp()] and [tp_pwexp()] and
#' is added to a model with [pex_add_survival_fit()]. With groups, the result
#' also has [pex_ph_test()]'s test of proportional hazards over the same
#' intervals.
#'
#' @inheritParams pex_fit_survival
#' @param cuts The times, in the unit of the data, at which a new hazard
#'   starts after time 0; those beyond the last time are left out.
#'
#' @return A `pex_survival_fit` object, as [pex_fit_survival()] gives, with the
#'   distribution `"piecewise"`, the `cuts` in `curve`, and with groups
#'   `ph_test`. An interval without events has a hazard of 0, fixed.
#' @seealso [pex_ph_test()], [pex_add_survival_fit()]
#' @export
#'
#' @examples
#' set.seed(1)
#' d <- data.frame(time = rexp(200, 0.1), event = rbinom(200, 1, 0.8),
#'                 arm = rep(c("A", "B"), 100))
#' fit <- pex_fit_piecewise(d, "time", "event", "os", cuts = c(5, 10),
#'                          group = "arm")
#' fit
pex_fit_piecewise <- function(data, time, event, name, cuts, group = NULL, unit = "years",
                              clock = "time") {
  fn <- "pex_fit_piecewise"
  .pex_check_curve_args(name, unit, clock, fn)
  x <- .pex_pw_data(data, time, event, group, fn)
  cuts <- .pex_pw_cuts(cuts, x$t, fn)
  groups <- unique(x$g)
  per_year <- c(years = "", months = " * 12", weeks = " * 365.25 / 7", days = " * 365.25")[[unit]]
  rows <- lapply(groups, function(g) {
    k <- x$g == g
    s <- .pex_pw_split(x$t[k], x$e[k], cuts)
    stem <- if (is.null(group)) name else paste0(name, "_", make.names(g))
    pn <- paste0(stem, "_rate", seq_along(cuts))
    rate <- ifelse(s$E > 0, s$d / s$E, 0)
    p <- data.frame(name = pn, description = paste0("Hazard per ", sub("s$", "", unit), " from ",
                                                    .pex_num_text(cuts), if (!is.null(group)) {
                                                      paste0(" (", g, ")")
                                                    }),
                    value = rate, dist = ifelse(s$d > 0, "gamma", "fixed"),
                    se = ifelse(s$d > 0, sqrt(s$d) / s$E, NA_real_), min = NA_real_,
                    max = NA_real_, dsa_low = NA_real_, dsa_high = NA_real_, source = "",
                    unit = "", confidential = FALSE, stringsAsFactors = FALSE)
    args <- paste0("c(", paste(.pex_num_text(cuts), collapse = ", "), "), c(",
                   paste(pn, collapse = ", "), ")")
    list(parameters = p, ll = sum(ifelse(s$d > 0, s$d * log(rate), 0) - rate * s$E),
         survival = paste0("surv_pwexp(", clock, per_year, ", ", args, ")"),
         probability = paste0("tp_pwexp(", clock, per_year, ", cycle_length", per_year, ", ",
                              args, ")"), n = sum(k), events = sum(x$e[k]))
  })
  parameters <- do.call(rbind, lapply(rows, `[[`, "parameters"))
  formulas <- data.frame(survival = vapply(rows, `[[`, "", "survival"),
                         probability = vapply(rows, `[[`, "", "probability"),
                         stringsAsFactors = FALSE)
  if (!is.null(group)) formulas <- cbind(stats::setNames(data.frame(groups), group), formulas)
  ll <- sum(vapply(rows, `[[`, 0, "ll"))
  k_par <- nrow(parameters)
  n <- length(x$t)
  events <- sum(x$e)
  structure(list(parameters = parameters,
                 correlations = .pex_df(NULL, "correlations"),
                 formulas = formulas,
                 curve = list(name = name, distribution = "piecewise",
                              label = "Piecewise exponential", unit = unit, clock = clock,
                              cuts = cuts),
                 statistics = list(n = n, events = events, log_likelihood = ll,
                                   aic = -2 * ll + 2 * k_par, bic = -2 * ll + log(n) * k_par,
                                   bic_events = -2 * ll + log(max(events, 1)) * k_par),
                 ph_test = if (length(groups) > 1L) {
                   pex_ph_test(data, time, event, group, cuts = cuts[-1L])
                 }),
            class = "pex_survival_fit")
}

#' Test of proportional hazards
#'
#' Tests whether the hazard ratio between groups stays the same over time, as
#' a model with one hazard ratio for the whole time assumes (D269): with each
#' group's hazard constant within intervals, a likelihood ratio test of the
#' model with one hazard ratio per interval against the model with one for
#' all (Poisson regressions of the events with the time at risk as offset,
#' which is the piecewise exponential model). A small p-value says the hazard
#' ratio changes: fit the groups separately or let the ratio vary. Read it
#' with the log cumulative hazard plot (`plot(fits, type = "cloglog")` of
#' [pex_fit_survival()]), whose curves are parallel under proportional
#' hazards.
#'
#' @inheritParams pex_fit_survival
#' @param group The name of the column of groups, two or more; the first group
#'   in the data is the reference.
#' @param cuts The times at which a new interval starts after 0; by default the
#'   tertiles of the times of the events, three intervals.
#'
#' @return An object of class `pex_ph_test`: `intervals` (each interval's
#'   start, events per group and the hazard ratio of each group against the
#'   reference with its 95% interval), `overall` (the one hazard ratio of each
#'   group with its 95% interval), `statistic`, `df` and `p_value`.
#' @seealso [pex_fit_piecewise()], [pex_fit_survival()]
#' @export
#'
#' @examples
#' set.seed(1)
#' d <- data.frame(time = rexp(200, 0.1), event = 1, arm = rep(c("A", "B"), 100))
#' pex_ph_test(d, "time", "event", "arm")
pex_ph_test <- function(data, time, event, group, cuts = NULL) {
  fn <- "pex_ph_test"
  x <- .pex_pw_data(data, time, event, group, fn)
  groups <- unique(x$g)
  if (length(groups) < 2L) stop(fn, "(): 'group' needs two groups or more.", call. = FALSE)
  if (is.null(cuts)) {
    et <- x$t[x$e == 1]
    cuts <- unique(stats::quantile(et, c(1, 2) / 3, names = FALSE))
  }
  cuts <- .pex_pw_cuts(cuts, x$t, fn)
  cells <- do.call(rbind, lapply(groups, function(g) {
    k <- x$g == g
    s <- .pex_pw_split(x$t[k], x$e[k], cuts)
    data.frame(group = g, interval = seq_along(cuts), d = s$d, E = s$E)
  }))
  cells <- cells[cells$E > 0, , drop = FALSE]
  cells$group <- factor(cells$group, levels = groups)
  cells$interval <- factor(cells$interval)
  pois <- stats::poisson()
  ph <- stats::glm(d ~ interval + group, family = pois, data = cells, offset = log(cells$E))
  nph <- stats::glm(d ~ interval * group, family = pois, data = cells, offset = log(cells$E))
  statistic <- max(ph$deviance - nph$deviance, 0)
  df <- ph$df.residual - nph$df.residual
  others <- groups[-1L]
  co <- stats::coef(summary(ph))
  overall <- do.call(rbind, lapply(others, function(g) {
    r <- co[paste0("group", g), ]
    data.frame(group = g, hr = exp(r[[1L]]), lower = exp(r[[1L]] - 1.96 * r[[2L]]),
               upper = exp(r[[1L]] + 1.96 * r[[2L]]))
  }))
  # Each interval's hazard ratio from its events and time at risk.
  intervals <- do.call(rbind, lapply(seq_along(cuts), function(j) {
    ref <- cells[cells$interval == j & cells$group == groups[1L], ]
    do.call(rbind, lapply(others, function(g) {
      oth <- cells[cells$interval == j & cells$group == g, ]
      ok <- nrow(ref) == 1L && nrow(oth) == 1L && ref$d > 0 && oth$d > 0
      hr <- if (ok) (oth$d / oth$E) / (ref$d / ref$E) else NA_real_
      se <- if (ok) sqrt(1 / oth$d + 1 / ref$d) else NA_real_
      data.frame(start = cuts[j], group = g,
                 events = if (nrow(oth)) oth$d else 0,
                 events_reference = if (nrow(ref)) ref$d else 0,
                 hr = hr, lower = hr * exp(-1.96 * se), upper = hr * exp(1.96 * se))
    }))
  }))
  structure(list(intervals = intervals, overall = overall, statistic = statistic, df = df,
                 p_value = stats::pchisq(statistic, df, lower.tail = FALSE),
                 reference = groups[1L], cuts = cuts),
            class = "pex_ph_test")
}

#' @rdname pex_ph_test
#' @param x A `pex_ph_test` object.
#' @param ... Not used.
#' @export
print.pex_ph_test <- function(x, ...) {
  f <- \(v) format(signif(v, 3), trim = TRUE)
  cat("Test of proportional hazards against ", .pex_q(x$reference), ": chi-squared ",
      f(x$statistic), " on ", x$df, " df, p = ", format.pval(x$p_value, digits = 3), "\n",
      sep = "")
  o <- x$overall
  cat(paste0("  One hazard ratio of ", o$group, ": ", f(o$hr), " (", f(o$lower), " to ",
             f(o$upper), ")"), sep = "\n")
  cat("By interval:\n")
  i <- x$intervals
  print(data.frame(from = i$start, group = i$group, events = i$events, hr = signif(i$hr, 3),
                   lower = signif(i$lower, 3), upper = signif(i$upper, 3)), row.names = FALSE)
  invisible(x)
}

# A survival model selection report (D272) ------------------------------------

#' A report to choose among fitted survival curves
#'
#' Writes the evidence for choosing a curve as NICE's Decision Support Unit
#' technical support document 14 asks for it (D272): each curve's fit
#' statistics (log-likelihood, AIC, BIC), the curves over the Kaplan-Meier
#' curve, their hazards and log cumulative hazards, and the plausibility of
#' what they say beyond the data: survival at chosen years, beside the
#' Kaplan-Meier estimate where the data reach them, and mean survival.
#'
#' @param fits Curves from [pex_fit_survival()].
#' @param file A file to write, `.html` or `.docx`; `NULL` returns the report.
#' @param format `"html"` or `"docx"`; by default from `file`'s extension, else
#'   `"html"`.
#' @param times The years at which to give survival.
#' @param horizon The years to which mean survival is counted: the mean is
#'   restricted to it where a curve still has people alive then.
#'
#' @return The report as HTML text or the bytes of a Word document,
#'   invisibly; with the attribute `table`, a data frame of each curve's
#'   (and group's) survival at `times` and mean survival.
#' @references Latimer N (2011). NICE DSU Technical Support Document 14:
#'   survival analysis for economic evaluations alongside clinical trials -
#'   extrapolation with patient-level data.
#' @seealso [pex_fit_survival()]
#' @export
#'
#' @examples
#' \donttest{
#' set.seed(1)
#' d <- data.frame(time = rweibull(150, 1.3, 4), event = rbinom(150, 1, 0.8))
#' fits <- pex_fit_survival(d, "time", "event", "os",
#'                          distributions = c("exponential", "weibull"))
#' report <- pex_survival_report(fits)
#' attr(report, "table")
#' }
pex_survival_report <- function(fits, file = NULL, format = NULL, times = c(5, 10, 20),
                                horizon = 100) {
  fn <- "pex_survival_report"
  if (!inherits(fits, "pex_survival_fits") || length(fits) == 0L) {
    stop(fn, "(): 'fits' must be curves from pex_fit_survival().", call. = FALSE)
  }
  format <- .pex_doc_format(format, file, c("html", "docx"), "html", fn)
  if (!is.numeric(times) || length(times) == 0L || any(!is.finite(times) | times <= 0)) {
    stop(fn, "(): 'times' must be years above 0.", call. = FALSE)
  }
  if (!is.numeric(horizon) || length(horizon) != 1L || !is.finite(horizon) || horizon <= 0) {
    stop(fn, "(): 'horizon' must be a number of years above 0.", call. = FALSE)
  }
  .pex_need("jsonlite", fn)
  dat <- attr(fits, "data")
  per_year <- .pex_unit_per_year[[dat$unit]]
  groups <- dat$levels %||% "All"
  grid <- seq(0, horizon, length.out = 4001L)
  # Each curve's survival at `times` and mean survival, in each group.
  rows <- do.call(rbind, lapply(names(fits), function(d) {
    curve <- fits[[d]]
    do.call(rbind, lapply(seq_along(groups), function(g) {
      s <- .pex_fit_survival_values(curve, g, c(times, grid))
      at <- s[seq_along(times)]
      sg <- s[-seq_along(times)]
      mean <- sum(diff(grid) * (sg[-1L] + sg[-length(sg)]) / 2)
      data.frame(distribution = curve$curve$label, group = groups[g],
                 t(stats::setNames(at, paste0("survival_", times))), mean = mean,
                 restricted = sg[length(sg)] > 1e-3, check.names = FALSE)
    }))
  }))
  # The Kaplan-Meier estimate at the years the data reach.
  km <- do.call(rbind, lapply(seq_along(groups), function(g) {
    k <- if (is.null(dat$group)) rep(TRUE, length(dat$time)) else dat$group == g
    # With the fit's case weights and entry times, as its plots (D417).
    est <- .pex_kaplan_meier(dat$time[k], dat$event[k], dat$weights[k], dat$entry[k])
    last <- max(dat$time[k]) / per_year
    v <- vapply(times, function(t) {
      if (t > last) return(NA_real_)
      j <- findInterval(t * per_year, est$time)
      if (j == 0L) 1 else est$survival[j]
    }, numeric(1))
    data.frame(distribution = "Kaplan-Meier", group = groups[g],
               t(stats::setNames(v, paste0("survival_", times))), mean = NA_real_,
               restricted = FALSE, check.names = FALSE)
  }))
  table <- rbind(km, rows)
  pct <- \(v) ifelse(is.na(v), "", paste0(format(round(100 * v, 1), nsmall = 1), "%"))
  stats_tab <- summary(fits)
  num <- \(v, k = 2) ifelse(is.na(v), "", format(round(v, k), nsmall = k, big.mark = ","))
  best <- min(stats_tab$aic, na.rm = TRUE)
  name <- fits[[1L]]$curve$name
  body <- c(
    paste0("<h1>Choosing a survival curve: ", .pex_xml(name), "</h1>"),
    paste0("<p>", .pex_xml(.pex_fit_data_text(length(dat$time), sum(dat$event),
                                              !is.null(dat$entry))), ", times in ",
           dat$unit, if (!is.null(dat$levels)) {
             paste0(", groups ", .pex_xml(paste(dat$levels, collapse = ", ")))
           }, ". As NICE DSU technical support document 14 asks, the curves are compared by ",
           "their fit statistics, by how they follow the Kaplan-Meier curve and the data's ",
           "hazards, and by whether what they say beyond the data is plausible.</p>"),
    "<h2>Fit statistics</h2>",
    .pex_html_table(data.frame(Curve = stats_tab$label, Parameters = stats_tab$parameters,
                               `Log-likelihood` = num(stats_tab$log_likelihood),
                               AIC = num(stats_tab$aic),
                               `AIC difference` = num(stats_tab$aic - best),
                               `BIC (people)` = num(stats_tab$bic),
                               `BIC (events)` = num(stats_tab$bic_events), check.names = FALSE),
                    "lrrrrrr",
                    caption = "Lower AIC and BIC fit better; a difference of AIC below 2 is small"),
    "<h2>The curves and the data</h2>",
    .pex_html_plot(function() plot(fits, type = "survival"),
                   "The fitted curves over the Kaplan-Meier curve"),
    .pex_html_plot(function() plot(fits, type = "hazard", smooth = TRUE),
                   "The curves' hazards and the data's"),
    .pex_html_plot(function() plot(fits, type = "cloglog", fitted = TRUE),
                   "Log cumulative hazards against log time"),
    "<h2>Beyond the data</h2>",
    paste0("<p>Survival at ", paste(times, collapse = ", "), " years and mean survival in years",
           " (restricted to ", horizon, " years where marked *). The Kaplan-Meier estimate is ",
           "given where the data reach that year; compare the curves with external data, such ",
           "as registries or the general population's survival.</p>"),
    .pex_html_table(cbind(data.frame(Curve = table$distribution, Group = table$group),
                          stats::setNames(lapply(paste0("survival_", times),
                                                 \(k) pct(table[[k]])),
                                          paste(times, "years")),
                          data.frame(Mean = ifelse(is.na(table$mean), "",
                                                   paste0(num(table$mean), ifelse(table$restricted,
                                                                                  " *", ""))))),
                    paste0("ll", strrep("r", length(times) + 1L)),
                    caption = "Survival at chosen years and mean survival"))
  out <- .pex_report_write(body, paste("Choosing a survival curve:", name), "report", format,
                           file)
  attr(out, "table") <- table
  invisible(out)
}

#' A state-transition model from a partitioned survival model's patient data
#'
#' Builds the three-state model that NICE DSU Technical Support Document 19
#' recommends as a check of a partitioned survival model (D293): from each
#' patient's times of progression-free and overall survival, it fits the
#' moves from progression-free to progressed, from progression-free to death
#' (deaths before progression), and from progressed to death, the last on the
#' time since progression (a semi-Markov model). Each move is fitted with
#' [pex_fit_survival()] with the arm as a group, the two ways out of
#' progression-free compete within each cycle ([competing_prob()]), and every
#' alive state has a utility of 1, so that its QALYs are life years to compare
#' with the partitioned survival model's.
#'
#' @param data A data frame with a row per patient.
#' @param arm The column of the arms, which become the strategies.
#' @param pfs_time,pfs_event Columns of the time to progression or death and
#'   whether it was observed (1) or censored (0).
#' @param os_time,os_event Columns of the time to death and whether it was
#'   observed.
#' @param distribution The distribution fitted to every move.
#' @param unit The unit of the times, as in [pex_fit_survival()].
#' @param cycle_length,n_cycles The model's cycle length in years and number
#'   of cycles.
#'
#' @return A Markov model with the states `"Progression-free"`, `"Progressed"`
#'   and `"Dead"`, with the attribute `fits`, the three fits.
#' @references Woods B, Sideris E, Palmer S, Latimer N, Soares M (2017). NICE
#'   DSU Technical Support Document 19: partitioned survival analysis for
#'   decision modelling in health care.
#' @seealso [pex_fit_survival()], [pex_compare_psm()]
#' @export
pex_psm_to_stm <- function(data, arm, pfs_time, pfs_event, os_time, os_event,
                           distribution = "weibull", unit = "years", cycle_length = 1 / 12,
                           n_cycles = 240L) {
  fn <- "pex_psm_to_stm"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  cols <- c(arm, pfs_time, pfs_event, os_time, os_event)
  if (!is.data.frame(data) || !is.character(cols) || length(cols) != 5L ||
      !all(cols %in% names(data))) {
    refuse("name the columns of 'data' for the arm, the times and the events.")
  }
  pt <- data[[pfs_time]]
  ot <- data[[os_time]]
  pe <- data[[pfs_event]] %in% c(1, TRUE)
  oe <- data[[os_event]] %in% c(1, TRUE)
  if (!is.numeric(pt) || !is.numeric(ot) || any(!is.finite(pt) | !is.finite(ot) | pt < 0) ||
      any(pt > ot + 1e-9)) {
    refuse("times must be numbers of 0 or more, each progression-free time at most the ",
           "overall survival time.")
  }
  died_first <- pe & oe & ot <= pt + 1e-9
  progressed <- pe & !died_first
  arms <- data[[arm]]
  d1 <- data.frame(time = pt, event = as.integer(progressed), arm = arms)
  d2 <- data.frame(time = pt, event = as.integer(died_first), arm = arms)
  d3 <- data.frame(time = pmax(ot - pt, 1e-6), event = as.integer(oe), arm = arms)[progressed, ]
  if (sum(d1$event) == 0L || sum(d3$event) == 0L) {
    refuse("the data need progressions and deaths after progression.")
  }
  fit <- function(d, name, clock) {
    f <- pex_fit_survival(d, "time", "event", name, group = "arm",
                          distributions = distribution, unit = unit, clock = clock)
    f[[distribution]]
  }
  f_prog <- fit(d1, "prog", "time")
  f_post <- fit(d3, "postdeath", "time_in_state")
  # Deaths before progression may be too few to fit: a constant rate of 0 then.
  f_pre <- if (sum(d2$event) > 0L) fit(d2, "predeath", "time")
  groups <- as.character(f_prog$formulas$arm)
  prob <- function(f, g) if (is.null(f)) "0" else f$formulas$probability[f$formulas$arm == g]
  tr <- do.call(rbind, lapply(groups, function(g) {
    p1 <- prob(f_prog, g)
    p2 <- prob(f_pre, g)
    data.frame(strategy = g,
               from = c("Progression-free", "Progression-free", "Progression-free",
                        "Progressed", "Progressed", "Dead"),
               to = c("Progressed", "Dead", "Progression-free", "Dead", "Progressed", "Dead"),
               expression = c(paste0("competing_prob(", p1, ", ", p2, ")"),
                              paste0("competing_prob(", p2, ", ", p1, ")"), "C",
                              prob(f_post, g), "C", "1"))
  }))
  m <- pex_model(
    name = "State-transition check of a partitioned survival model",
    strategies = data.frame(name = groups),
    states = data.frame(name = c("Progression-free", "Progressed", "Dead"),
                        initial = c(1, 0, 0), dead = c(FALSE, FALSE, TRUE)),
    transitions = tr,
    state_values = data.frame(strategy = "", state = c("Progression-free", "Progressed"),
                              value = "utility", expression = "1"),
    settings = pex_settings(cycle_length = cycle_length, n_cycles = n_cycles,
                            discount_costs = 0, discount_effects = 0))
  for (f in Filter(Negate(is.null), list(f_prog, f_pre, f_post))) m <- pex_add_survival_fit(m, f)
  structure(m, fits = list(progression = f_prog, death_before = f_pre, death_after = f_post))
}

#' Compare a partitioned survival model with its state-transition check
#'
#' The life years in each state of a partitioned survival model and of the
#' state-transition model of [pex_psm_to_stm()] (D293), by strategy, with
#' their differences; large differences point to the PSM's extrapolation
#' (NICE DSU TSD 19). The states are matched by order: progression-free,
#' progressed.
#'
#' @param psm,stm The results of [pex_run()] for the two models.
#'
#' @return A data frame with `strategy`, `state`, `psm`, `stm` and
#'   `difference` (undiscounted life years).
#' @seealso [pex_psm_to_stm()]
#' @export
pex_compare_psm <- function(psm, stm) {
  if (!inherits(psm, "pex_results") || !inherits(stm, "pex_results")) {
    stop("pex_compare_psm(): give the results of pex_run() for both models.", call. = FALSE)
  }
  alive <- \(r) r$model$states$name[!r$model$states$dead]
  a1 <- alive(psm)
  a2 <- alive(stm)
  k <- min(length(a1), length(a2))
  strategies <- intersect(psm$summary$strategy, stm$summary$strategy)
  if (!length(strategies)) {
    stop("pex_compare_psm(): the two models have no strategy of the same name.", call. = FALSE)
  }
  ly <- \(r, s, st) r$by_state$ly_undisc[r$by_state$strategy == s & r$by_state$state == st]
  rows <- lapply(strategies, function(s) {
    data.frame(strategy = s, state = c(a2[seq_len(k)], "All alive"),
               psm = c(vapply(a1[seq_len(k)], \(st) ly(psm, s, st), 0),
                       psm$summary$ly_undisc[psm$summary$strategy == s]),
               stm = c(vapply(a2[seq_len(k)], \(st) ly(stm, s, st), 0),
                       stm$summary$ly_undisc[stm$summary$strategy == s]))
  })
  out <- do.call(rbind, rows)
  out$difference <- out$stm - out$psm
  rownames(out) <- NULL
  out
}

#' Curve uncertainty by resampling patients
#'
#' The bootstrap of a fitted survival curve (D303): the patients are resampled
#' with replacement, within each group so that the groups keep their sizes,
#' and the curve is fitted again to each resample, beside the normal
#' approximation that [pex_fit_survival()] gives each curve's parameters. The
#' parameters' values over the resamples are a set of samples that a PSA can
#' draw the curve's parameters from together, with whatever shape their joint
#' distribution has: [pex_set_samples()] adds them to a model that holds the
#' curve (from [pex_add_survival_fit()]).
#'
#' @inheritParams pex_fit_survival
#' @param distribution The distribution (or spline) to fit, one of those of
#'   [pex_fit_survival()].
#' @param n_boot The number of resamples.
#' @param seed The seed of the resampling; the session's random numbers are
#'   restored afterwards.
#' @param progress Optional function of the resamples done and their number.
#' @param also Other endpoints of the same patients to refit on each resample
#'   (item 179), such as overall survival beside progression-free survival: a
#'   list of lists, each with `time`, `event`, `name` and `distribution`.
#'   Their parameters join the samples, so that the PSA keeps the correlation
#'   between the endpoints that the shared patients give them.
#' @param ... Other arguments of [pex_fit_survival()], such as `unit`, `clock`,
#'   `cure`, `covariates` or `background`.
#'
#' @return A list of class `pex_bootstrap`: `curve`, the curve fitted to the
#'   data (`curves`, every endpoint's with `also`); `samples`, a matrix of the
#'   parameters' values (named as the curve's
#'   parameters), a row per resample whose fit converged; `failed`, the number
#'   of resamples whose fit did not; and `table`, each parameter's estimate,
#'   its standard error by the normal approximation and its standard deviation
#'   over the resamples, both on the scale of its estimation (log for positive
#'   parameters), with the resamples' 2.5% and 97.5% percentiles.
#' @seealso [pex_fit_survival()], [pex_set_samples()]
#' @export
#'
#' @examples
#' set.seed(1)
#' t <- rweibull(150, 1.2, 4)
#' d <- data.frame(time = pmin(t, 5), event = as.numeric(t <= 5))
#' boot <- pex_bootstrap_fit(d, "time", "event", "os", "weibull", n_boot = 50)
#' boot$table
pex_bootstrap_fit <- function(data, time, event, name, distribution, group = NULL,
                              n_boot = 500L, seed = 1L, progress = NULL, also = NULL, ...) {
  fn <- "pex_bootstrap_fit"
  if (!is.character(distribution) || length(distribution) != 1L) {
    stop(fn, "(): 'distribution' must be one distribution's name.", call. = FALSE)
  }
  n_boot <- .pex_check_n(n_boot, "n_boot", 1e5)
  .pex_check_seed(seed, fn)
  # The endpoints refitted on each resample (item 179).
  endpoints <- c(list(list(time = time, event = event, name = name,
                           distribution = distribution)), also)
  ok_spec <- vapply(endpoints, function(e) {
    is.list(e) && all(c("time", "event", "name", "distribution") %in% names(e))
  }, logical(1))
  if (!all(ok_spec)) {
    stop(fn, "(): each endpoint in 'also' must be a list with time, event, name and ",
         "distribution.", call. = FALSE)
  }
  fit_all <- function(d) {
    lapply(endpoints, function(e) {
      pex_fit_survival(d, e$time, e$event, e$name, group = group,
                       distributions = e$distribution, ...)[[e$distribution]]
    })
  }
  curves <- fit_all(data)
  bad <- which(vapply(curves, is.null, logical(1)))
  if (length(bad) > 0L) {
    stop(fn, "(): the ", endpoints[[bad[1L]]]$distribution, " curve of ",
         .pex_q(endpoints[[bad[1L]]]$name), " does not converge on the data, so it cannot ",
         "be resampled.", call. = FALSE)
  }
  curve <- curves[[1L]]
  par <- do.call(rbind, lapply(curves, `[[`, "parameters"))
  if (anyDuplicated(par$name)) {
    stop(fn, "(): two endpoints have the parameter ", .pex_q(par$name[duplicated(par$name)][1L]),
         ": give them different names.", call. = FALSE)
  }
  strata <- if (is.null(group)) rep(1L, nrow(data)) else as.integer(factor(data[[group]]))
  rows_of <- split(seq_len(nrow(data)), strata)
  if (!is.null(seed)) {
    restore <- .pex_keep_random()
    on.exit(restore(), add = TRUE)
    set.seed(seed)
  }
  values <- matrix(NA_real_, n_boot, nrow(par), dimnames = list(NULL, par$name))
  for (b in seq_len(n_boot)) {
    rows <- unlist(lapply(rows_of, \(r) r[sample.int(length(r), length(r), replace = TRUE)]),
                   use.names = FALSE)
    refit <- tryCatch(suppressWarnings(fit_all(data[rows, , drop = FALSE])),
                      error = \(e) NULL)
    if (!is.null(refit) && !any(vapply(refit, is.null, logical(1)))) {
      refit_par <- do.call(rbind, lapply(refit, `[[`, "parameters"))
      values[b, ] <- refit_par$value[match(par$name, refit_par$name)]
    }
    if (is.function(progress)) progress(b, n_boot)
  }
  ok <- rowSums(!is.finite(values)) == 0L
  if (!any(ok)) {
    stop(fn, "(): the curve did not converge on any resample.", call. = FALSE)
  }
  samples <- values[ok, , drop = FALSE]
  logged <- par$dist == "lognormal"
  on_scale <- samples
  on_scale[, logged] <- log(samples[, logged])
  pct <- apply(samples, 2L, stats::quantile, probs = c(0.025, 0.975), names = FALSE)
  table <- data.frame(parameter = par$name, estimate = par$value,
                      scale = ifelse(logged, "log", "natural"), se_normal = par$se,
                      sd_bootstrap = apply(on_scale, 2L, stats::sd),
                      lower = pct[1L, ], upper = pct[2L, ], stringsAsFactors = FALSE)
  if (sum(!ok) > 0.05 * n_boot) {
    warning(fn, "(): the curve did not converge on ", sum(!ok), " of ", n_boot,
            " resamples, which are left out: the samples may understate the uncertainty.",
            call. = FALSE)
  }
  structure(list(curve = curve, curves = curves, samples = samples, failed = sum(!ok),
                 table = table), class = "pex_bootstrap")
}

#' @export
print.pex_bootstrap <- function(x, ...) {
  cat("Bootstrap of the curve ", .pex_q(x$curve$curve$name), " (", x$curve$curve$label, "): ",
      nrow(x$samples), " resamples", if (x$failed > 0L) paste0(" (", x$failed, " failed)"),
      "\n", sep = "")
  print(x$table, row.names = FALSE, digits = 4)
  invisible(x)
}

#' Adjustment for treatment switching
#'
#' The rank-preserving structural failure time model (RPSFTM; Robins and
#' Tsiatis, 1991), as NICE DSU Technical Support Document 16 describes it
#' (D304), for a trial whose control patients switch to the experimental
#' treatment. Each patient's survival without the treatment is
#' \eqn{U = T_{off} + e^{\psi} T_{on}}{U = T_off + exp(psi) T_on}, from the
#' times off and on it; \eqn{\psi} is the value at which U does not differ
#' between the randomised arms (the log-rank statistic is 0), found on a grid
#' and refined by bisection, and its 95% interval the values at which the
#' statistic is -1.96 and 1.96. With each patient's administrative censoring
#' time, the counterfactual times are recensored at
#' \eqn{\min(C, C e^{\psi})}{min(C, C exp(psi))}, so that censoring does not
#' depend on treatment. The control arm's counterfactual times, with the
#' experimental arm's observed ones, are the data for its curve without
#' switching: fit them with [pex_fit_survival()].
#'
#' @param data A data frame with a row per patient.
#' @param time,event The columns of the observed time and event (1, or 0 if
#'   censored).
#' @param arm The column of the randomised arm, with two values.
#' @param experimental The value of `arm` of the experimental arm.
#' @param treated_time The column of each patient's time on the experimental
#'   treatment (0 for control patients who did not switch), at most their time.
#' @param censor_time Optional column of each patient's administrative
#'   censoring time (from randomisation to the data cut-off), at least their
#'   time, for recensoring; without it the times are not recensored.
#' @param interval The range of \eqn{\psi} searched.
#'
#' @return A list of class `pex_rpsftm`: `psi`, `acceleration` (exp(psi), the
#'   factor by which the treatment shortens or lengthens time to the event:
#'   below 1 when it extends survival), `lower` and `upper` (the 95% interval
#'   of psi, `NA` outside `interval`), `hazard_ratio` (of the experimental arm
#'   against the control arm without switching, from a Cox model of the
#'   adjusted data; its interval from [pex_switching_bootstrap()]),
#'   `switchers` (control patients with time on treatment) and `data`, the
#'   data with the columns `adjusted_time` and `adjusted_event`.
#' @references Robins JM, Tsiatis AA. Correcting for non-compliance in
#'   randomized trials using rank preserving structural failure time models.
#'   Commun Stat Theory Methods. 1991;20(8):2609-2631.
#'
#'   Latimer NR, Abrams KR. NICE DSU Technical Support Document 16: adjusting
#'   survival time estimates in the presence of treatment switching. 2014.
#' @seealso [pex_two_stage()], [pex_ipcw()], [pex_switching_bootstrap()],
#'   [pex_fit_survival()]
#' @export
pex_rpsftm <- function(data, time, event, arm, experimental, treated_time,
                       censor_time = NULL, interval = c(-3, 3)) {
  fn <- "pex_rpsftm"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!is.data.frame(data)) refuse("'data' must be a data frame.")
  column <- function(v) {
    if (!is.character(v) || length(v) != 1L || !v %in% names(data)) {
      refuse("'data' has no column ", .pex_q(as.character(v)[1L]), ".")
    }
    x <- data[[v]]
    if (anyNA(x)) refuse("row ", which(is.na(x))[1L], " of ", .pex_q(v), " is missing.")
    x
  }
  t <- column(time)
  d <- column(event)
  on <- column(treated_time)
  if (!is.numeric(t) || any(t <= 0)) refuse(.pex_q(time), " must hold times above 0.")
  if (!all(d %in% c(0, 1))) refuse(.pex_q(event), " must hold 1 (event) or 0 (censored).")
  if (!is.numeric(on) || any(on < 0) || any(on > t * (1 + 1e-9))) {
    refuse(.pex_q(treated_time), " must hold times on the treatment, from 0 to each ",
           "patient's time.")
  }
  g <- as.character(column(arm))
  if (length(unique(g)) != 2L || !isTRUE(experimental %in% g)) {
    refuse(.pex_q(arm), " must have two values, one of them ", .pex_q(experimental), ".")
  }
  treated <- g == experimental
  cens <- if (!is.null(censor_time)) column(censor_time)
  if (!is.null(cens) && (!is.numeric(cens) || any(cens < t * (1 - 1e-9)))) {
    refuse(.pex_q(censor_time), " must hold administrative censoring times, at least each ",
           "patient's time.")
  }
  if (!is.numeric(interval) || length(interval) != 2L || !(interval[2L] > interval[1L])) {
    refuse("'interval' must be two numbers, the second above the first.")
  }
  off <- pmax(t - on, 0)
  counterfactual <- function(psi) {
    u <- off + exp(psi) * on
    e <- d
    if (!is.null(cens)) {
      limit <- pmin(cens, cens * exp(psi))
      over <- u > limit
      u[over] <- limit[over]
      e[over] <- 0
    }
    list(u = u, e = e)
  }
  z_of <- function(psi) {
    x <- counterfactual(psi)
    .pex_logrank_z(x$u, x$e, treated)
  }
  grid <- seq(interval[1L], interval[2L], length.out = 601L)
  z <- vapply(grid, z_of, 0)
  # The value where z - target changes sign, refined by bisection; NA if it
  # does not within the interval.
  crossing <- function(target) {
    s <- sign(z - target)
    k <- which(s[-1L] != s[-length(s)] | s[-1L] == 0)
    if (length(k) == 0L) return(NA_real_)
    lo <- grid[k[1L]]
    hi <- grid[k[1L] + 1L]
    s_lo <- s[k[1L]]
    for (i in seq_len(40L)) {
      mid <- (lo + hi) / 2
      if (sign(z_of(mid) - target) == s_lo) lo <- mid else hi <- mid
    }
    (lo + hi) / 2
  }
  psi <- crossing(0)
  if (is.na(psi)) {
    refuse("no value of psi from ", interval[1L], " to ", interval[2L], " balances the arms: ",
           "widen 'interval', or check the times on treatment.")
  }
  # Each end by its side of psi, so that an end outside the interval is NA
  # where it belongs rather than the other end taking its place (D417).
  ends <- c(crossing(1.959964), crossing(-1.959964))
  below <- ends[!is.na(ends) & ends < psi]
  above <- ends[!is.na(ends) & ends > psi]
  bounds <- c(if (length(below) > 0L) min(below) else NA_real_,
              if (length(above) > 0L) max(above) else NA_real_)
  x <- counterfactual(psi)
  out <- data
  out$adjusted_time <- ifelse(treated, t, x$u)
  out$adjusted_event <- ifelse(treated, d, x$e)
  structure(list(psi = psi, acceleration = exp(psi), lower = bounds[1L], upper = bounds[2L],
                 hazard_ratio = .pex_switch_hr(out$adjusted_time, out$adjusted_event, treated)$hr,
                 switchers = sum(!treated & on > 0), recensored = !is.null(cens),
                 data = out,
                 args = list(data = data, time = time, event = event, arm = arm,
                             experimental = experimental, treated_time = treated_time,
                             censor_time = censor_time, interval = interval)),
            class = "pex_rpsftm")
}

#' @export
print.pex_rpsftm <- function(x, ...) {
  # An end outside the interval searched is said to be beyond it (D417).
  iv <- x$args$interval
  end <- function(v, k) {
    if (is.na(v)) paste(c("below", "above")[k], format(signif(iv[k], 4))) else format(signif(v, 4))
  }
  cat("RPSFTM: psi ", format(signif(x$psi, 4)), " (95% interval ",
      end(x$lower, 1L), " to ", end(x$upper, 2L), "), acceleration factor ",
      format(signif(x$acceleration, 4)), "; ", x$switchers, " control patients switched",
      if (!x$recensored) "; not recensored", "\n", sep = "")
  cat("Hazard ratio of the experimental arm against the control arm without switching: ",
      format(signif(x$hazard_ratio, 4)), " (its interval: pex_switching_bootstrap())\n",
      sep = "")
  invisible(x)
}

# The log-rank statistic (observed minus expected events of the group `g`,
# over its standard deviation) of times and events (D304), in base R: at each
# event time, those at risk (times at or after it) and the events.
.pex_logrank_z <- function(time, event, g) {
  ut <- sort(unique(time[event == 1]))
  if (length(ut) == 0L) return(0)
  n <- length(time) - findInterval(ut, sort(time), left.open = TRUE)
  n1 <- sum(g) - findInterval(ut, sort(time[g]), left.open = TRUE)
  dj <- tabulate(match(time[event == 1], ut), length(ut))
  d1 <- tabulate(match(time[event == 1 & g], ut), length(ut))
  p <- n1 / n
  v <- sum(dj * p * (1 - p) * ifelse(n > 1, (n - dj) / (n - 1), 0))
  if (!(v > 0)) return(0)
  (sum(d1) - sum(dj * p)) / sqrt(v)
}
