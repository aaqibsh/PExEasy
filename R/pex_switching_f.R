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
#' @param arm The column of the randomized arm, with two values.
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
#'   `n_first_stage` (the control patients who reached the secondary
#'   baseline), `switchers`, `fit` (the first stage's curve) and `data`, the
#'   data with the columns `adjusted_time` and `adjusted_event`.
#' @references Latimer NR, Abrams KR, Lambert PC, et al. Adjusting for
#'   treatment switching in randomised controlled trials: a simulation study
#'   and a simplified two-stage method. Stat Methods Med Res.
#'   2017;26(2):724-751. \doi{10.1177/0962280214557578}
#'
#'   Latimer NR, Abrams KR. NICE DSU Technical Support Document 16: adjusting
#'   survival time estimates in the presence of treatment switching. 2014.
#' @seealso [pex_rpsftm()], [pex_fit_survival()]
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
                 n_first_stage = sum(first), switchers = sum(sw), fit = x, data = out,
                 distribution = distribution),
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
  invisible(x)
}
