# Adjustment for treatment switching by two-stage estimation (L44).

#' Adjustment for treatment switching by two-stage estimation
#'
#' The simplified two-stage method (Latimer et al. 2017), one of the methods
#' of NICE DSU Technical Support Document 16, for a trial whose control
#' patients may switch to the experimental treatment at or soon after a
#' secondary baseline, such as disease progression (L44). In the control
#' arm, the survival after the secondary baseline of the patients who
#' reached it is fitted by an accelerated failure time model
#' ([pex_fit_survival()]) with switching as a covariate: switching
#' multiplies the time after the secondary baseline by the time ratio
#' \eqn{e^{\beta}}{exp(beta)}. Each switcher's survival without the switch
#' is then \eqn{S + (T - S) e^{-\beta}}{S + (T - S) exp(-beta)}, from their
#' time \eqn{T} and secondary baseline \eqn{S}. With each patient's
#' administrative censoring time \eqn{C}, the counterfactual times of every
#' control patient who reached the secondary baseline are recensored at
#' \eqn{S + (C - S) \min(1, e^{-\beta})}{S + (C - S) min(1, exp(-beta))}, so
#' that censoring does not depend on switching. The control arm's
#' counterfactual times, with the experimental arm's observed ones, are the
#' data for its curve without switching: fit them with [pex_fit_survival()].
#'
#' The method assumes that switching happens at the secondary baseline, that
#' there are no unmeasured confounders at that time (give the prognostic
#' characteristics measured then as `covariates`) and that the treatment
#' effect of switching is the same for all switchers. The time ratio's
#' interval is the fit's; the interval of a hazard ratio estimated from the
#' adjusted data should be bootstrapped, repeating both stages.
#'
#' @param data A data frame with a row per patient.
#' @param time,event The columns of the observed time and event (1, or 0 if
#'   censored).
#' @param arm The column of the randomised arm, with two values.
#' @param experimental The value of `arm` of the experimental arm.
#' @param secondary_time The column of each patient's time of the secondary
#'   baseline, `NA` for those who did not reach it, at most their time.
#' @param switched The column of whether each control patient switched
#'   (`TRUE` or 1), at their secondary baseline; ignored in the experimental
#'   arm.
#' @param distribution The accelerated failure time model of the first stage:
#'   `"weibull"`, `"lognormal"` or `"llogis"`.
#' @param covariates Names of columns of characteristics at the secondary
#'   baseline, adjusted for in the first stage.
#' @param censor_time Optional column of each patient's administrative
#'   censoring time, at least their time, for recensoring; without it the
#'   times are not recensored.
#'
#' @return A list of class `pex_two_stage`: `time_ratio` (the factor by which
#'   switching multiplies the time after the secondary baseline), `lower` and
#'   `upper` (its 95% interval), `coefficient` and `se` (on the log scale),
#'   `hazard_ratio` (of the experimental arm against the control arm without
#'   switching, from a Cox model of the adjusted data; its interval from
#'   [pex_switching_bootstrap()]), `n_first_stage` (the control patients who
#'   reached the secondary baseline), `switchers`, `fit` (the first stage's
#'   curve) and `data`, the data with the columns `adjusted_time` and
#'   `adjusted_event`.
#' @references Latimer NR, Abrams KR, Lambert PC, et al. Adjusting for
#'   treatment switching in randomised controlled trials: a simulation study
#'   and a simplified two-stage method. Stat Methods Med Res.
#'   2017;26(2):724-751. \doi{10.1177/0962280214557578}
#'
#'   Latimer NR, Abrams KR. NICE DSU Technical Support Document 16: adjusting
#'   survival time estimates in the presence of treatment switching. 2014.
#' @seealso [pex_rpsftm()], [pex_ipcw()], [pex_switching_bootstrap()],
#'   [pex_fit_survival()]
#' @export
#'
#' @examples
#' set.seed(1)
#' n <- 400
#' d <- data.frame(arm = rep(c("control", "new"), each = n / 2))
#' d$progression <- rweibull(n, 1.2, ifelse(d$arm == "new", 2, 1.4))
#' d$switched <- d$arm == "control" & runif(n) < 0.5
#' after <- rweibull(n, 1.1, 1.5) * ifelse(d$switched, 1.6, 1)
#' death <- d$progression + after
#' d$time <- pmin(death, 6)
#' d$event <- as.numeric(death <= 6)
#' d$progression[d$progression >= d$time] <- NA
#' # Only patients seen to progress could switch
#' d$switched <- d$switched & !is.na(d$progression)
#' d$followup <- 6
#' pex_two_stage(d, "time", "event", "arm", "new", "progression", "switched",
#'               censor_time = "followup")
pex_two_stage <- function(data, time, event, arm, experimental, secondary_time, switched,
                          distribution = "weibull", covariates = NULL,
                          censor_time = NULL) {
  fn <- "pex_two_stage"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!is.data.frame(data)) refuse("'data' must be a data frame.")
  column <- function(v, na_ok = FALSE) {
    if (!is.character(v) || length(v) != 1L || !v %in% names(data)) {
      refuse("'data' has no column ", .pex_q(as.character(v)[1L]), ".")
    }
    x <- data[[v]]
    if (!na_ok && anyNA(x)) refuse("row ", which(is.na(x))[1L], " of ", .pex_q(v), " is missing.")
    x
  }
  t <- column(time)
  d <- column(event)
  if (!is.numeric(t) || any(t <= 0)) refuse(.pex_q(time), " must hold times above 0.")
  if (!all(d %in% c(0, 1))) refuse(.pex_q(event), " must hold 1 (event) or 0 (censored).")
  g <- as.character(column(arm))
  if (length(unique(g)) != 2L || !isTRUE(experimental %in% g)) {
    refuse(.pex_q(arm), " must have two values, one of them ", .pex_q(experimental), ".")
  }
  control <- g != experimental
  s <- column(secondary_time, na_ok = TRUE)
  if (!is.numeric(s) || any(s[!is.na(s)] < 0 | s[!is.na(s)] > t[!is.na(s)] * (1 + 1e-9))) {
    refuse(.pex_q(secondary_time), " must hold times of the secondary baseline, from 0 to ",
           "each patient's time, or NA for those who did not reach it.")
  }
  sw <- column(switched)
  if (!(is.logical(sw) || all(sw %in% c(0, 1)))) {
    refuse(.pex_q(switched), " must hold TRUE or FALSE (or 1 or 0).")
  }
  sw <- as.logical(sw) & control
  if (any(sw & is.na(s))) {
    refuse("row ", which(sw & is.na(s))[1L], ": a patient who switched must have a time of ",
           "the secondary baseline in ", .pex_q(secondary_time), ".")
  }
  if (!is.character(distribution) || length(distribution) != 1L ||
      !distribution %in% c("weibull", "lognormal", "llogis")) {
    refuse("'distribution' must be \"weibull\", \"lognormal\" or \"llogis\": accelerated ",
           "failure time models.")
  }
  cens <- if (!is.null(censor_time)) column(censor_time)
  if (!is.null(cens) && (!is.numeric(cens) || any(cens < t * (1 - 1e-9)))) {
    refuse(.pex_q(censor_time), " must hold administrative censoring times, at least each ",
           "patient's time.")
  }
  # The first stage: control patients who reached the secondary baseline,
  # their time after it (a patient who died at it counts a day).
  first <- control & !is.na(s)
  if (sum(sw) == 0L || sum(first & !sw) == 0L) {
    refuse("the first stage needs control patients who reached the secondary baseline both ",
           "with and without switching.")
  }
  stage <- data.frame(post = pmax(t - s, 1 / 365.25)[first], event = d[first],
                      switch = as.numeric(sw[first]))
  for (v in covariates) stage[[v]] <- column(v)[first]
  fits <- pex_fit_survival(stage, "post", "event", distributions = distribution,
                           covariates = c("switch", covariates), name = "stage1")
  x <- fits[[distribution]]
  p <- x$parameters
  k <- match("stage1_switch", p$name)
  beta <- p$value[k]
  se <- p$se[k]
  # The counterfactual times of the switchers, recensored for every control
  # patient who could have switched.
  u <- t
  e <- d
  u[sw] <- s[sw] + (t[sw] - s[sw]) * exp(-beta)
  if (!is.null(cens)) {
    limit <- s + (cens - s) * min(1, exp(-beta))
    over <- first & u > limit
    u[over] <- limit[over]
    e[over] <- 0
  }
  out <- data
  out$adjusted_time <- u
  out$adjusted_event <- e
  structure(list(time_ratio = exp(beta), lower = exp(beta - 1.959964 * se),
                 upper = exp(beta + 1.959964 * se), coefficient = beta, se = se,
                 hazard_ratio = .pex_switch_hr(u, e, !control)$hr,
                 n_first_stage = sum(first), switchers = sum(sw), fit = x, data = out,
                 distribution = distribution,
                 args = list(data = data, time = time, event = event, arm = arm,
                             experimental = experimental, secondary_time = secondary_time,
                             switched = switched, distribution = distribution,
                             covariates = covariates, censor_time = censor_time)),
            class = "pex_two_stage")
}

#' @rdname pex_two_stage
#' @param x A `pex_two_stage` object.
#' @param ... Not used.
#' @export
print.pex_two_stage <- function(x, ...) {
  f <- \(v) format(signif(v, 4))
  cat("Two-stage adjustment for treatment switching (", x$distribution, " first stage, ",
      x$n_first_stage, " control patients after the secondary baseline, ", x$switchers,
      " switchers)\n", sep = "")
  cat("Switching multiplies the time after the secondary baseline by ", f(x$time_ratio),
      " (95% interval ", f(x$lower), " to ", f(x$upper), ")\n", sep = "")
  cat("Hazard ratio of the experimental arm against the control arm without switching: ",
      f(x$hazard_ratio), " (its interval: pex_switching_bootstrap())\n", sep = "")
  invisible(x)
}

# A Cox model by Newton-Raphson, in base R (L44): Breslow's handling of tied
# times, case weights, and (start, stop] rows, for people counted from an
# entry time or whose weights change over time. `x` is a matrix of
# covariates. The robust covariance sums each person's weighted score
# residuals over their rows (`cluster`), as survival::coxph() does with
# cluster(). Returns `converged = FALSE` where the coefficients do not settle,
# such as when every event is in one group.
.pex_cox <- function(stop, event, x, start = NULL, weights = NULL, cluster = NULL) {
  n <- length(stop)
  x <- as.matrix(x)
  p <- ncol(x)
  if (is.null(start)) start <- rep(-Inf, n)
  w <- if (is.null(weights)) rep(1, n) else weights
  if (is.null(cluster)) cluster <- seq_len(n)
  # Centred covariates give the same coefficients and keep exp() in range.
  x <- x - rep(colMeans(x), each = n)
  ev <- which(event == 1 & w > 0)
  ut <- sort(unique(stop[ev]))
  if (length(ut) == 0L) return(list(converged = FALSE))
  j_ev <- match(stop[ev], ut)
  d <- as.vector(rowsum(w[ev], j_ev, reorder = TRUE))
  w_ev_x <- colSums(w[ev] * x[ev, , drop = FALSE])
  # The sums over each event time's risk set (start < t <= stop): those of
  # the rows with stop >= t less those with start >= t.
  o_stop <- order(stop)
  o_start <- order(start)
  k_stop <- findInterval(ut, stop[o_stop], left.open = TRUE) + 1L
  k_start <- findInterval(ut, start[o_start], left.open = TRUE) + 1L
  tail_sums <- function(a, o, k) {
    cs <- apply(a[o, , drop = FALSE], 2L, \(v) rev(cumsum(rev(v))))
    rbind(matrix(cs, ncol = ncol(a)), 0)[k, , drop = FALSE]
  }
  at_risk <- function(a) {
    a <- as.matrix(a)
    tail_sums(a, o_stop, k_stop) - tail_sums(a, o_start, k_start)
  }
  pairs <- which(upper.tri(diag(p), diag = TRUE), arr.ind = TRUE)
  moments <- function(beta) {
    eta <- drop(x %*% beta)
    r <- w * exp(eta)
    s0 <- drop(at_risk(r))
    xbar <- at_risk(r * x) / s0
    s2 <- at_risk(r * x[, pairs[, 1L], drop = FALSE] * x[, pairs[, 2L], drop = FALSE]) / s0
    info <- matrix(0, p, p)
    info[pairs] <- colSums(d * (s2 - xbar[, pairs[, 1L], drop = FALSE] *
                                  xbar[, pairs[, 2L], drop = FALSE]))
    info[pairs[, 2:1, drop = FALSE]] <- info[pairs]
    list(eta = eta, s0 = s0, xbar = xbar, info = info,
         score = w_ev_x - colSums(d * xbar),
         loglik = sum(w[ev] * eta[ev]) - sum(d * log(s0)))
  }
  beta <- numeric(p)
  m <- moments(beta)
  converged <- FALSE
  for (it in seq_len(50L)) {
    step <- tryCatch(solve(m$info, m$score), error = \(e) NULL)
    if (is.null(step) || any(!is.finite(step))) break
    for (half in 0:30) {
      m_new <- moments(beta + step)
      if (is.finite(m_new$loglik) && m_new$loglik >= m$loglik - 1e-10 * abs(m$loglik)) break
      step <- step / 2
    }
    beta <- beta + step
    m <- m_new
    if (max(abs(step)) < 1e-10) {
      converged <- TRUE
      break
    }
  }
  if (!converged || any(abs(beta) > 30)) return(list(converged = FALSE))
  vinv <- solve(m$info)
  # Each row's score residual: its event term less its share of the expected
  # events over the event times it was at risk for.
  dlam <- d / m$s0
  c0 <- c(0, cumsum(dlam))
  c1 <- rbind(0, apply(m$xbar * dlam, 2L, cumsum))
  c1 <- matrix(c1, ncol = p)
  ks <- findInterval(stop, ut) + 1L
  k0 <- findInterval(start, ut) + 1L
  resid <- -exp(m$eta) * (x * (c0[ks] - c0[k0]) - (c1[ks, , drop = FALSE] - c1[k0, , drop = FALSE]))
  resid[ev, ] <- resid[ev, ] + x[ev, , drop = FALSE] - m$xbar[j_ev, , drop = FALSE]
  by_person <- rowsum(w * resid, cluster)
  list(converged = TRUE, coefficients = beta, var = vinv,
       robust_var = vinv %*% crossprod(by_person) %*% vinv, loglik = m$loglik)
}

# The hazard ratio of the experimental arm in adjusted data (L44), from a Cox
# model; NA where it does not converge.
.pex_switch_hr <- function(time, event, treated, start = NULL, weights = NULL, cluster = NULL) {
  fit <- .pex_cox(time, event, cbind(as.numeric(treated)), start = start, weights = weights,
                  cluster = cluster)
  if (!isTRUE(fit$converged)) return(list(hr = NA_real_, coef = NA_real_, se = NA_real_))
  list(hr = exp(fit$coefficients), coef = fit$coefficients, se = sqrt(fit$robust_var[1L, 1L]))
}

#' Adjustment for treatment switching by inverse probability of censoring
#' weights
#'
#' Inverse probability of censoring weights (IPCW; Robins and Finkelstein
#' 2000), one of the methods of NICE DSU Technical Support Document 16, for a
#' trial whose control patients may switch to the experimental treatment
#' (L44). Each control patient is censored when they switch; those who have
#' not switched yet are weighted by the inverse of their probability of not
#' having switched, given their characteristics, so that they also stand for
#' the switchers like them. The follow-up of each control patient is cut into
#' periods (every `interval`, at the times of `visits`, at `eligible_time` and
#' at the switch). The end of each period is a time they could switch: the
#' probability of switching then is a logistic regression on time (a natural
#' spline with `time_df` degrees of freedom), the characteristics at the start
#' (`covariates`) and those measured by then (`visits`). With
#' `eligible_time`, switching at the moment of becoming eligible (such as at
#' progression) and switching later are two regressions, as many switch as
#' soon as they may. Stabilised weights are multiplied by the share of
#' control patients who had not switched by then (Kaplan-Meier), the same for
#' all at a time. The weighted data give the hazard ratio of the experimental
#' arm against the control arm without switching, from a weighted Cox model
#' (Breslow's method for tied times), and the control arm's curve without
#' switching: fit `data` with [pex_fit_survival()], its columns `ipcw_stop`
#' and `ipcw_event`, with `entry = "ipcw_start"` and
#' `weights = "ipcw_weight"`.
#'
#' The method assumes that every characteristic that affects both switching
#' and survival is measured (no unmeasured confounders), and that each
#' patient could switch or not at each time they were eligible. A weight
#' holds over a period, so the periods should be short enough that few
#' patients switch in any one: a warning says when more than 10% do in many
#' periods. The interval of the hazard ratio is from the robust (sandwich)
#' variance, which treats the weights as known; [pex_switching_bootstrap()]
#' repeats the whole method on resampled patients for a better one. The fits'
#' standard errors from `data` count each period as a person: bootstrap for
#' intervals.
#'
#' @inheritParams pex_two_stage
#' @param switch_time The column of the time each control patient switched,
#'   `NA` for those who did not; ignored in the experimental arm.
#' @param covariates Names of columns of `data` of characteristics at the
#'   start, in the models of switching.
#' @param visits Optional data frame of characteristics measured during
#'   follow-up: a column of the patients' identifiers named as `id`, a column
#'   `time`, and a column for each characteristic, whose value holds from its
#'   time to the next measurement. Each control patient needs a measurement at
#'   time 0.
#' @param id The column of `data` of the patients' identifiers, needed with
#'   `visits`; by default the row numbers.
#' @param interval The length of the periods the follow-up is cut into, in
#'   the unit of `time`, besides the times of `visits`; needed without
#'   `visits`.
#' @param eligible_time Optional column of the time from which each control
#'   patient could switch, such as their time of progression (`NA` for never);
#'   before it, their probability of switching is 0. By default every control
#'   patient could switch from the start.
#' @param time_df Degrees of freedom of the natural spline of time in the
#'   models of switching: 0 for none, 1 for a straight line.
#' @param stabilise `TRUE` for stabilised weights.
#' @param truncate Optional share, such as 0.99: the weights above that
#'   quantile, and below 1 minus it, are set to it.
#'
#' @return A list of class `pex_ipcw`: `hazard_ratio`, `lower` and `upper`
#'   (its 95% interval from the robust variance), `coefficient` and `se`,
#'   `switchers`, `weights` (the smallest, mean and largest weight of the
#'   control periods), `switch_model` (the coefficients of the regressions of
#'   switching), and `data`, a row per period of a control patient and one
#'   per experimental patient, with the columns of `data` and `ipcw_start`,
#'   `ipcw_stop`, `ipcw_event` and `ipcw_weight`.
#' @references Robins JM, Finkelstein DM. Correcting for noncompliance and
#'   dependent censoring in an AIDS clinical trial with inverse probability of
#'   censoring weighted (IPCW) log-rank tests. Biometrics. 2000;56(3):779-788.
#'
#'   Latimer NR, Abrams KR. NICE DSU Technical Support Document 16: adjusting
#'   survival time estimates in the presence of treatment switching. 2014.
#' @seealso [pex_rpsftm()], [pex_two_stage()], [pex_switching_bootstrap()]
#' @export
#'
#' @examples
#' set.seed(2)
#' n <- 600
#' d <- data.frame(arm = rep(c("control", "new"), each = n / 2),
#'                 frail = rbinom(n, 1, 0.4))
#' death <- rexp(n, 0.3 * exp(0.8 * d$frail) * ifelse(d$arm == "new", 0.6, 1))
#' # Frail control patients switch sooner, and switching extends survival.
#' switch <- rexp(n, 0.4 * exp(1.2 * d$frail))
#' gone <- d$arm == "control" & switch < death
#' death[gone] <- switch[gone] + (death[gone] - switch[gone]) / 0.6
#' d$time <- pmin(death, 5)
#' d$event <- as.numeric(death <= 5)
#' d$switched_at <- ifelse(gone & switch < d$time, switch, NA)
#' pex_ipcw(d, "time", "event", "arm", "new", "switched_at",
#'          covariates = "frail", interval = 0.25)
pex_ipcw <- function(data, time, event, arm, experimental, switch_time, covariates = NULL,
                     visits = NULL, id = NULL, interval = NULL, eligible_time = NULL,
                     time_df = 3L, stabilise = TRUE, truncate = NULL) {
  fn <- "pex_ipcw"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!is.data.frame(data)) refuse("'data' must be a data frame.")
  column <- function(v, na_ok = FALSE, from = data, what = "'data'") {
    if (!is.character(v) || length(v) != 1L || !v %in% names(from)) {
      refuse(what, " has no column ", .pex_q(as.character(v)[1L]), ".")
    }
    x <- from[[v]]
    if (!na_ok && anyNA(x)) refuse("row ", which(is.na(x))[1L], " of ", .pex_q(v), " is missing.")
    x
  }
  t <- column(time)
  d <- column(event)
  if (!is.numeric(t) || any(t <= 0)) refuse(.pex_q(time), " must hold times above 0.")
  if (!all(d %in% c(0, 1))) refuse(.pex_q(event), " must hold 1 (event) or 0 (censored).")
  g <- as.character(column(arm))
  if (length(unique(g)) != 2L || !isTRUE(experimental %in% g)) {
    refuse(.pex_q(arm), " must have two values, one of them ", .pex_q(experimental), ".")
  }
  control <- g != experimental
  s <- column(switch_time, na_ok = TRUE)
  if (!is.numeric(s)) refuse(.pex_q(switch_time), " must hold times or NA.")
  s[!control] <- NA
  bad <- which(!is.na(s) & (s <= 0 | s > t * (1 + 1e-9)))
  if (length(bad) > 0L) {
    refuse("row ", bad[1L], ": the time of switching in ", .pex_q(switch_time), " must be above ",
           "0 and at most the patient's time.")
  }
  switched <- !is.na(s)
  # A patient whose event is at the time they switch had it first.
  switched[switched & d == 1 & s >= t * (1 - 1e-9)] <- FALSE
  if (sum(switched) == 0L) refuse("no control patient switched.")
  ids <- if (is.null(id)) seq_len(nrow(data)) else column(id)
  if (anyDuplicated(ids)) refuse(.pex_q(id), " must hold a different identifier for each patient.")
  for (v in covariates) column(v)
  el <- if (!is.null(eligible_time)) column(eligible_time, na_ok = TRUE) else rep(0, nrow(data))
  if (!is.numeric(el) || any(el[!is.na(el)] < 0)) {
    refuse(.pex_q(eligible_time), " must hold times of at least 0, or NA.")
  }
  bad <- which(switched & (is.na(el) | el > s * (1 + 1e-9)))
  if (length(bad) > 0L) {
    refuse("row ", bad[1L], ": a patient who switched must have been eligible by then (",
           .pex_q(eligible_time), ").")
  }
  vis_cols <- character(0)
  if (!is.null(visits)) {
    if (is.null(id)) refuse("give 'id', the column of the patients' identifiers, with 'visits'.")
    if (!is.data.frame(visits)) refuse("'visits' must be a data frame.")
    vid <- column(id, from = visits, what = "'visits'")
    vt <- column("time", from = visits, what = "'visits'")
    if (!is.numeric(vt) || any(vt < 0)) {
      refuse("the column \"time\" of 'visits' must hold times of at least 0.")
    }
    vis_cols <- setdiff(names(visits), c(id, "time"))
    if (length(vis_cols) == 0L) {
      refuse("'visits' has no characteristics besides ", .pex_q(id), " and \"time\".")
    }
    for (v in vis_cols) column(v, from = visits, what = "'visits'")
    if (any(vis_cols %in% covariates)) {
      refuse(.pex_q(intersect(vis_cols, covariates)[1L]), " is both in 'covariates' and in ",
             "'visits'.")
    }
    first <- tapply(vt, factor(vid, levels = unique(vid)), min)
    no_base <- ids[control][!(as.character(ids[control]) %in% names(first)[first <= 0])]
    if (length(no_base) > 0L) {
      refuse("control patient ", .pex_q(as.character(no_base[1L])), " has no measurement in ",
             "'visits' at time 0.")
    }
  }
  if (is.null(visits) && is.null(interval)) {
    refuse("give 'visits' or 'interval', the length of the periods in which switching is ",
           "modelled.")
  }
  if (!is.null(interval) && (!is.numeric(interval) || length(interval) != 1L ||
                             !is.finite(interval) || interval <= 0)) {
    refuse("'interval' must be a number above 0.")
  }
  if (!is.numeric(time_df) || length(time_df) != 1L || !time_df %in% 0:10) {
    refuse("'time_df' must be a whole number from 0 to 10.")
  }
  if (!isTRUE(stabilise) && !isFALSE(stabilise)) refuse("'stabilise' must be TRUE or FALSE.")
  if (!is.null(truncate) && (!is.numeric(truncate) || length(truncate) != 1L ||
                             !(truncate > 0.5 && truncate < 1))) {
    refuse("'truncate' must be a share between 0.5 and 1, such as 0.99.")
  }

  # The periods of each control patient, up to their switch or their time.
  # The end of each period is a time they could switch, with the
  # characteristics measured by then; the last period of a patient who did
  # not switch ends their follow-up instead.
  end <- ifelse(switched, s, t)
  grid <- if (!is.null(interval)) seq(interval, max(end), by = interval) else numeric(0)
  rows_c <- which(control)
  vis_of <- if (!is.null(visits)) split(seq_len(nrow(visits)), as.character(vid))
  breaks <- lapply(rows_c, function(i) {
    cuts <- c(grid, el[i])
    if (!is.null(visits)) cuts <- c(cuts, vt[vis_of[[as.character(ids[i])]]])
    sort(unique(c(0, cuts[!is.na(cuts) & cuts > 0 & cuts < end[i]], end[i])))
  })
  k <- lengths(breaks) - 1L
  row <- rep(rows_c, k)
  start <- unlist(lapply(breaks, \(b) b[-length(b)]), use.names = FALSE)
  stop <- unlist(lapply(breaks, \(b) b[-1L]), use.names = FALSE)
  last <- cumsum(k)
  is_last <- seq_along(row) %in% last
  y <- as.numeric(is_last & switched[row])
  out_event <- ifelse(is_last & !switched[row], d[row], 0)
  can <- (!is_last | switched[row]) & !is.na(el[row]) & stop >= el[row] * (1 - 1e-9)
  if (sum(y[can]) == 0L) refuse("no switch falls in a period the model of switching can use.")
  # The characteristics at the end of each period it models.
  base <- if (length(covariates) > 0L) data[row[can], covariates, drop = FALSE]
  during <- NULL
  if (!is.null(visits)) {
    at <- unlist(lapply(seq_along(rows_c), function(j) {
      v <- vis_of[[as.character(ids[rows_c[j]])]]
      v <- v[order(vt[v])]
      v[findInterval(breaks[[j]][-1L], vt[v])]
    }), use.names = FALSE)
    during <- visits[at[can], vis_cols, drop = FALSE]
  }
  # Switching at the moment a patient becomes eligible, such as at
  # progression, and switching later are modelled apart: many switch as soon
  # as they may. A group without switches has a probability of 0.
  at_el <- !is.null(eligible_time) & abs(stop - el[row]) <= 1e-9 * pmax(1, stop)
  at_el[is.na(at_el)] <- FALSE
  cov_can <- do.call(cbind, Filter(Negate(is.null), list(base, during)))
  p_den <- numeric(length(row))
  fits <- list()
  for (grp in c("at eligibility", "later")) {
    rows_g <- which(can)[if (grp == "later") !at_el[can] else at_el[can]]
    if (length(rows_g) == 0L || sum(y[rows_g]) == 0L) next
    sel <- match(rows_g, which(can))
    parts <- list()
    # A natural cubic spline of time with knots at its quantiles, in the basis
    # of the Royston-Parmar fits (the web version has no splines package).
    knots <- if (time_df >= 2L) {
      unique(stats::quantile(stop[rows_g], seq(0, 1, length.out = time_df + 1L), names = FALSE))
    }
    if (length(knots) >= 3L) {
      scale <- max(knots)
      tt <- .pex_spline_basis(stop[rows_g] / scale, knots / scale)$B[, -1L, drop = FALSE]
      colnames(tt) <- paste0("time_", seq_len(ncol(tt)))
      parts$time <- tt
    } else if (time_df >= 1L && length(unique(stop[rows_g])) > 2L) {
      parts$time <- cbind(time = stop[rows_g])
    }
    if (!is.null(cov_can)) parts$cov <- cov_can[sel, , drop = FALSE]
    X <- if (length(parts) == 0L) {
      matrix(1, length(rows_g), 1L, dimnames = list(NULL, "(Intercept)"))
    } else {
      frame <- do.call(cbind, lapply(parts, \(x) as.data.frame(x, row.names = NULL)))
      names(frame) <- make.unique(unlist(lapply(parts, colnames), use.names = FALSE))
      stats::model.matrix(~ ., frame)
    }
    fit <- withCallingHandlers(stats::glm.fit(X, y[rows_g], family = stats::binomial()),
                               warning = function(w) invokeRestart("muffleWarning"))
    if (!isTRUE(fit$converged)) {
      refuse("the model of switching ", grp, " does not converge: give fewer characteristics ",
             "or a lower 'time_df'.")
    }
    p_den[rows_g] <- fit$fitted.values
    fits[[grp]] <- data.frame(term = colnames(X), estimate = unname(fit$coefficients),
                              row.names = NULL)
  }
  if (any(p_den >= 1 - 1e-12)) {
    refuse("the model of switching predicts certain switching in some periods: give fewer ",
           "characteristics, or set 'eligible_time'.")
  }
  # The weights hold over each period, so a period in which many switch
  # follows the switching coarsely.
  if (!is.null(interval)) {
    on_grid <- can & !at_el & abs(stop / interval - round(stop / interval)) < 1e-8
    if (any(on_grid) && stats::quantile(p_den[on_grid], 0.9) > 0.1) {
      warning(fn, "(): in many periods more than 10% of the patients switch: a shorter ",
              "'interval' gives weights that follow the switching more closely.", call. = FALSE)
    }
  }
  # Each period's weight: the inverse of the probability of not having
  # switched at the ends of the periods before it. Stabilised, it is
  # multiplied by the share of control patients who had not switched by the
  # period's start (Kaplan-Meier, switching as the event), the same for every
  # patient at a time.
  log_keep <- log1p(-p_den)
  wt <- exp(-stats::ave(log_keep, row, FUN = \(v) cumsum(v) - v))
  if (stabilise) {
    u <- sort(unique(s[switched]))
    end_c <- sort(end[control])
    at_risk <- length(end_c) - findInterval(u, end_c, left.open = TRUE)
    n_sw <- tabulate(match(s[switched], u), length(u))
    share <- c(1, cumprod(1 - n_sw / at_risk))
    wt <- wt * share[findInterval(start, u) + 1L]
  }
  if (!is.null(truncate)) {
    lim <- stats::quantile(wt, c(1 - truncate, truncate), names = FALSE)
    wt <- pmin(pmax(wt, lim[1L]), lim[2L])
  }
  rows_e <- which(!control)
  all_rows <- c(rows_e, row)
  out <- data[all_rows, , drop = FALSE]
  rownames(out) <- NULL
  out$ipcw_start <- c(rep(0, length(rows_e)), start)
  out$ipcw_stop <- c(t[rows_e], stop)
  out$ipcw_event <- c(d[rows_e], out_event)
  out$ipcw_weight <- c(rep(1, length(rows_e)), wt)
  hr <- .pex_switch_hr(out$ipcw_stop, out$ipcw_event, !control[all_rows],
                       start = out$ipcw_start, weights = out$ipcw_weight, cluster = all_rows)
  if (is.na(hr$hr)) refuse("the weighted Cox model of the hazard ratio does not converge.")
  structure(list(hazard_ratio = hr$hr, lower = exp(hr$coef - 1.959964 * hr$se),
                 upper = exp(hr$coef + 1.959964 * hr$se), coefficient = hr$coef, se = hr$se,
                 switchers = sum(switched),
                 weights = c(min = min(wt), mean = mean(wt), max = max(wt)),
                 switch_model = fits,
                 data = out, stabilise = stabilise,
                 args = list(data = data, time = time, event = event, arm = arm,
                             experimental = experimental, switch_time = switch_time,
                             covariates = covariates, visits = visits, id = id,
                             interval = interval, eligible_time = eligible_time,
                             time_df = time_df, stabilise = stabilise, truncate = truncate)),
            class = "pex_ipcw")
}

#' @rdname pex_ipcw
#' @param x A `pex_ipcw` object.
#' @param ... Not used.
#' @export
print.pex_ipcw <- function(x, ...) {
  f <- \(v) format(signif(v, 4))
  cat("IPCW adjustment for treatment switching (", x$switchers, " switchers, ",
      if (x$stabilise) "stabilised" else "unstabilised", " weights from ", f(x$weights[["min"]]),
      " to ", f(x$weights[["max"]]), ", mean ", f(x$weights[["mean"]]), ")\n", sep = "")
  cat("Hazard ratio of the experimental arm against the control arm without switching: ",
      f(x$hazard_ratio), " (95% interval ", f(x$lower), " to ", f(x$upper), ", robust)\n",
      sep = "")
  invisible(x)
}

#' Bootstrap of an adjustment for treatment switching
#'
#' Repeats an adjustment for treatment switching ([pex_rpsftm()],
#' [pex_two_stage()] or [pex_ipcw()]) on resamples of the patients, drawn
#' with replacement within each arm, for 95% percentile intervals of the
#' hazard ratio of the experimental arm against the control arm without
#' switching and of the method's own estimate (psi, or the time ratio of
#' switching), as NICE DSU Technical Support Document 16 advises (L44): an
#' interval from one stage alone leaves out the uncertainty of the other.
#'
#' @param x The result of [pex_rpsftm()], [pex_two_stage()] or [pex_ipcw()].
#' @param n Number of resamples.
#' @param seed Seed of the random numbers, or `NULL` to use the current ones.
#' @param progress Optional function of the resample's number and `n`,
#'   called after each resample.
#'
#' @return A list of class `pex_switching_bootstrap`: `method`, `table` (each
#'   quantity's estimate and 95% percentile interval), `samples` (the
#'   resamples' estimates) and `failed` (resamples on which the method did
#'   not run, left out).
#' @seealso [pex_rpsftm()], [pex_two_stage()], [pex_ipcw()]
#' @export
#'
#' @examples
#' set.seed(1)
#' n <- 300
#' d <- data.frame(arm = rep(c("control", "new"), each = n / 2))
#' d$progression <- rweibull(n, 1.2, ifelse(d$arm == "new", 2, 1.4))
#' d$switched <- d$arm == "control" & runif(n) < 0.5
#' death <- d$progression + rweibull(n, 1.1, 1.5) * ifelse(d$switched, 1.6, 1)
#' d$time <- pmin(death, 6)
#' d$event <- as.numeric(death <= 6)
#' d$progression[d$progression >= d$time] <- NA
#' d$switched <- d$switched & !is.na(d$progression)
#' x <- pex_two_stage(d, "time", "event", "arm", "new", "progression",
#'                    "switched")
#' pex_switching_bootstrap(x, n = 50)
pex_switching_bootstrap <- function(x, n = 500L, seed = 12345L, progress = NULL) {
  fn <- "pex_switching_bootstrap"
  method <- class(x)[1L]
  if (!method %in% c("pex_rpsftm", "pex_two_stage", "pex_ipcw") || is.null(x$args)) {
    stop(fn, "(): 'x' must be the result of pex_rpsftm(), pex_two_stage() or pex_ipcw().",
         call. = FALSE)
  }
  n <- .pex_check_n(n, "n", 1e5)
  .pex_check_seed(seed, fn)
  a <- x$args
  data <- a$data
  rows_of <- split(seq_len(nrow(data)), as.character(data[[a$arm]]))
  f <- switch(method, pex_rpsftm = pex_rpsftm, pex_two_stage = pex_two_stage,
              pex_ipcw = pex_ipcw)
  own <- switch(method, pex_rpsftm = c(psi = "psi"), pex_two_stage = c("time ratio" = "time_ratio"),
                pex_ipcw = character(0))
  vis_of <- if (method == "pex_ipcw" && !is.null(a$visits)) {
    split(seq_len(nrow(a$visits)), as.character(a$visits[[a$id]]))
  }
  if (!is.null(seed)) {
    restore <- .pex_keep_random()
    on.exit(restore(), add = TRUE)
    set.seed(seed)
  }
  est <- matrix(NA_real_, n, 1L + length(own))
  for (b in seq_len(n)) {
    rows <- unlist(lapply(rows_of, \(r) r[sample.int(length(r), length(r), replace = TRUE)]),
                   use.names = FALSE)
    args_b <- a
    args_b$data <- data[rows, , drop = FALSE]
    # A patient drawn twice is two patients, each with their visits.
    if (method == "pex_ipcw" && !is.null(a$id)) {
      if (!is.null(vis_of)) {
        take <- vis_of[as.character(data[[a$id]][rows])]
        args_b$visits <- a$visits[unlist(take, use.names = FALSE), , drop = FALSE]
        args_b$visits[[a$id]] <- rep(seq_along(rows), lengths(take))
      }
      args_b$data[[a$id]] <- seq_along(rows)
    }
    r <- tryCatch(suppressWarnings(do.call(f, args_b)), error = \(e) NULL)
    if (!is.null(r)) est[b, ] <- c(r$hazard_ratio, unlist(r[unname(own)]))
    if (is.function(progress)) progress(b, n)
  }
  ok <- rowSums(!is.finite(est)) == 0L
  if (!any(ok)) stop(fn, "(): the adjustment failed on every resample.", call. = FALSE)
  samples <- est[ok, , drop = FALSE]
  colnames(samples) <- c("hazard_ratio", unname(own))
  pct <- matrix(apply(samples, 2L, stats::quantile, probs = c(0.025, 0.975), names = FALSE),
                nrow = 2L)
  table <- data.frame(quantity = c("hazard ratio", names(own)),
                      estimate = c(x$hazard_ratio, unlist(x[unname(own)], use.names = FALSE)),
                      lower = pct[1L, ], upper = pct[2L, ], stringsAsFactors = FALSE)
  if (sum(!ok) > 0.05 * n) {
    warning(fn, "(): the adjustment failed on ", sum(!ok), " of ", n, " resamples, which are ",
            "left out: the intervals may understate the uncertainty.", call. = FALSE)
  }
  structure(list(method = method, table = table, samples = samples, failed = sum(!ok)),
            class = "pex_switching_bootstrap")
}

#' @rdname pex_switching_bootstrap
#' @param ... Not used.
#' @export
print.pex_switching_bootstrap <- function(x, ...) {
  label <- c(pex_rpsftm = "RPSFTM", pex_two_stage = "two-stage", pex_ipcw = "IPCW")[[x$method]]
  cat("Bootstrap of the ", label, " adjustment for treatment switching: ", nrow(x$samples),
      " resamples", if (x$failed > 0L) paste0(" (", x$failed, " failed)"), "\n", sep = "")
  print(x$table, row.names = FALSE, digits = 4)
  invisible(x)
}
