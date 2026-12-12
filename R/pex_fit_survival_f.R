# PEx Easy survival curves fitted to data (D75) --------------------------------
#
# Maximum likelihood in base R, with no survival or flexsurv function, so that
# the web version can fit curves. Each curve has flexsurv's parameters and is
# estimated on flexsurv's scale (the log of each positive parameter), so a
# fitted curve is a pex_survival_fit curve like one read from a flexsurv fit.

# The distributions, in the order of the results: flexsurv's parameters,
# whether flexsurv estimates each on the log scale, and the parameter a group
# acts on (flexsurv's location parameter).
.pex_mle_dists <- list(
  exponential = list(pars = "rate", log_scale = TRUE, location = "rate"),
  weibull = list(pars = c("shape", "scale"), log_scale = c(TRUE, TRUE), location = "scale"),
  gompertz = list(pars = c("shape", "rate"), log_scale = c(FALSE, TRUE), location = "rate"),
  loglogistic = list(pars = c("shape", "scale"), log_scale = c(TRUE, TRUE),
                     location = "scale"),
  lognormal = list(pars = c("meanlog", "sdlog"), log_scale = c(FALSE, TRUE),
                   location = "meanlog"),
  gamma = list(pars = c("shape", "rate"), log_scale = c(TRUE, TRUE), location = "rate"),
  gengamma = list(pars = c("mu", "sigma", "Q"), log_scale = c(FALSE, TRUE, FALSE),
                  location = "mu")
)

# The fits whose estimates start each fit, and an order in which every fit
# comes after them.
.pex_mle_starts <- list(exponential = character(0), weibull = "exponential",
                        gompertz = "exponential", loglogistic = "lognormal",
                        lognormal = "weibull", gamma = "exponential",
                        gengamma = c("weibull", "lognormal", "gamma"))
.pex_mle_fit_order <- c("exponential", "weibull", "gompertz", "gamma", "lognormal",
                        "loglogistic", "gengamma")

# log(1 + exp(x)) without overflow.
.pex_log1pexp <- function(x) pmax(x, 0) + log1p(exp(-abs(x)))

# Log density of the generalized gamma (flexsurv's parametrization, Prentice
# 1974): with w = (log t - mu) / sigma, x = Q w and k = 1 / Q^2,
#   log f = -log(sigma t) + C(Q) - k (exp(x) - 1 - x),
#   C(Q) = log|Q| + k log k - lgamma(k) - k.
# Both terms are differences of large numbers near Q = 0, so C uses Stirling's
# series, -log(2 pi) / 2 - Q^2 / 12 + Q^6 / 360 - Q^10 / 1260, for |Q| < 0.1,
# and k (exp(x) - 1 - x) its power series in x for |x| < 1e-3. At Q = 0 this is
# the lognormal density.
.pex_gengamma_logf <- function(t, mu, sigma, Q) {
  n <- max(length(t), length(mu), length(sigma), length(Q))
  t <- rep_len(t, n)
  sigma <- rep_len(sigma, n)
  Q <- rep_len(Q, n)
  w <- (log(t) - rep_len(mu, n)) / sigma
  x <- Q * w
  C <- numeric(n)
  near <- abs(Q) < 0.1
  q2 <- Q[near]^2
  C[near] <- -0.5 * log(2 * pi) - q2 / 12 + q2^3 / 360 - q2^5 / 1260
  k <- 1 / Q[!near]^2
  C[!near] <- log(abs(Q[!near])) + k * log(k) - lgamma(k) - k
  E <- numeric(n)
  small <- abs(x) < 1e-3
  xs <- x[small]
  E[small] <- w[small]^2 * (1 / 2 + xs / 6 + xs^2 / 24 + xs^3 / 120 + xs^4 / 720)
  E[!small] <- (expm1(x[!small]) - x[!small]) / Q[!small]^2
  -log(sigma * t) + C - E
}

# Log survival of the generalized gamma: an upper gamma tail for Q > 0 and a
# lower one for Q < 0, as flexsurv and surv_gengamma() compute it. For
# |Q| < 1e-5, where pgamma() of shape 1 / Q^2 loses digits, a second-order
# expansion in Q (D75):
#   log S = log Phi(-w) + Q a1 + Q^2 (a2 - a1^2 / 2),
#   a1 = -(w^2 + 2) h / 6, a2 = (w^5 + 2 w^3 + 6 w) h / 72, h = phi(w) / Phi(-w).
# At 1e-5 the two agree within 6e-12.
.pex_gengamma_logS <- function(t, mu, sigma, Q) {
  n <- max(length(t), length(mu), length(sigma), length(Q))
  Q <- rep_len(Q, n)
  w <- (log(rep_len(t, n)) - rep_len(mu, n)) / rep_len(sigma, n)
  out <- numeric(n)
  small <- abs(Q) < 1e-5
  if (any(small)) {
    ws <- w[small]
    q <- Q[small]
    log_s0 <- stats::pnorm(ws, lower.tail = FALSE, log.p = TRUE)
    h <- exp(stats::dnorm(ws, log = TRUE) - log_s0)
    a1 <- -(ws^2 + 2) * h / 6
    a2 <- (ws^5 + 2 * ws^3 + 6 * ws) * h / 72
    out[small] <- log_s0 + q * a1 + q^2 * (a2 - a1^2 / 2)
  }
  k <- 1 / Q^2
  u <- k * exp(Q * w)
  pos <- !small & Q > 0
  neg <- !small & Q < 0
  out[pos] <- stats::pgamma(u[pos], k[pos], lower.tail = FALSE, log.p = TRUE)
  out[neg] <- stats::pgamma(u[neg], k[neg], log.p = TRUE)
  out
}

# Log-likelihoods: the sum of log f(t) over the events and of log S(t) over the
# censored times, with `p` the parameters of each person (vectors as long as
# the data) and `dat` the data (`t`, `lt` = log t, and the rows of the events,
# `ev`, and of the censored times, `ce`). Where log f = log h + log S in closed
# form, log S is summed over everyone.
.pex_mle_loglik <- list(
  exponential = function(p, dat) {
    sum(log(p$rate[dat$ev])) - sum(p$rate * dat$t)
  },
  weibull = function(p, dat) {
    e <- dat$ev
    lz <- dat$lt - log(p$scale)
    sum(log(p$shape[e]) - log(p$scale[e]) + (p$shape[e] - 1) * lz[e]) -
      sum(exp(p$shape * lz))
  },
  gompertz = function(p, dat) {
    e <- dat$ev
    # The cumulative hazard rate * t * (exp(x) - 1) / x, x = shape * t, as in
    # surv_gompertz().
    x <- p$shape * dat$t
    g <- expm1(x) / x
    g[x == 0] <- 1
    sum(log(p$rate[e]) + x[e]) - sum(p$rate * dat$t * g)
  },
  loglogistic = function(p, dat) {
    e <- dat$ev
    lz <- p$shape * (dat$lt - log(p$scale))
    l1 <- .pex_log1pexp(lz)
    sum(log(p$shape[e]) - dat$lt[e] + lz[e] - l1[e]) - sum(l1)
  },
  lognormal = function(p, dat) {
    e <- dat$ev
    ce <- dat$ce
    z <- (dat$lt - p$meanlog) / p$sdlog
    sum(stats::dnorm(z[e], log = TRUE) - log(p$sdlog[e]) - dat$lt[e]) +
      sum(stats::pnorm(z[ce], lower.tail = FALSE, log.p = TRUE))
  },
  gamma = function(p, dat) {
    e <- dat$ev
    ce <- dat$ce
    sum(stats::dgamma(dat$t[e], p$shape[e], p$rate[e], log = TRUE)) +
      sum(stats::pgamma(dat$t[ce], p$shape[ce], p$rate[ce], lower.tail = FALSE, log.p = TRUE))
  },
  gengamma = function(p, dat) {
    e <- dat$ev
    ce <- dat$ce
    sum(.pex_gengamma_logf(dat$t[e], p$mu[e], p$sigma[e], p$Q[e])) +
      sum(.pex_gengamma_logS(dat$t[ce], p$mu[ce], p$sigma[ce], p$Q[ce]))
  }
)

# The gradient of f at x by central differences with steps h.
.pex_num_gradient <- function(f, x, h) {
  vapply(seq_along(x), function(i) {
    e <- numeric(length(x))
    e[i] <- h[i]
    (f(x + e) - f(x - e)) / (2 * h[i])
  }, numeric(1))
}

# The gradient and Hessian of f at x, where f is f0, by central differences.
# Along each axis the step is 1e-3 of 1 / sqrt(curvature), the distance over
# which f changes by about 1/2, so that it suits the parameter however it is
# scaled (a Gompertz shape per day moves f on a scale near 5e-4, where a step
# of 1e-3 would miss the curvature by 1%). Starting from h, the steps are
# rescaled until they are within a factor 2 of that, but never below 1e-8 of
# the parameter (where its digits run out). The gradient uses the five-point
# stencil, whose error falls with the fourth power of the step, so that it is
# exact to well below the estimates' last digits wanted. Returns NULL where a
# curvature is not positive, as f then has no minimum at x.
.pex_num_derivatives <- function(f, x, h, f0) {
  p <- length(x)
  axis <- function(i, step) replace(numeric(p), i, step)
  up <- down <- numeric(p)
  for (pass in 1:4) {
    for (i in seq_len(p)) {
      up[i] <- f(x + axis(i, h[i]))
      down[i] <- f(x - axis(i, h[i]))
    }
    curvature <- (up - 2 * f0 + down) / h^2
    if (!all(is.finite(curvature)) || any(curvature <= 0)) return(NULL)
    h_new <- pmax(1e-3 / sqrt(curvature), 1e-8 * pmax(1, abs(x)))
    if (pass == 4L || all(h_new > h / 2 & h_new < 2 * h)) break
    h <- h_new
  }
  H <- diag(curvature, p)
  g <- numeric(p)
  for (i in seq_len(p)) {
    ei <- axis(i, h[i])
    g[i] <- (8 * (up[i] - down[i]) - f(x + 2 * ei) + f(x - 2 * ei)) / (12 * h[i])
    for (j in seq_len(i - 1L)) {
      ej <- axis(j, h[j])
      H[i, j] <- H[j, i] <- (f(x + ei + ej) - f(x + ei - ej) - f(x - ei + ej) +
                               f(x - ei - ej)) / (4 * h[i] * h[j])
    }
  }
  list(gradient = g, hessian = H, h = h)
}

# Minimizes the negative log-likelihood `nll` from `start`: BFGS with
# central-difference gradients, then Newton steps with finite-difference
# derivatives scaled to each parameter (.pex_num_derivatives()). Once the
# Newton decrement g' H^-1 g (twice what a Newton step could still gain) is
# below 1e-14, one more step polishes the estimates: its gain is below what a
# double can show of the log-likelihood, so it is taken unless the
# log-likelihood falls by more than rounding (1e-12 relative). The fit
# converges when the Hessian is positive definite and the decrement is below
# 1e-8; the covariance of the estimates is then the inverse of the Hessian.
.pex_mle <- function(nll, start) {
  fail <- function(...) list(converged = FALSE, note = paste0("did not converge: ", ...))
  f <- nll(start)
  if (!is.finite(f)) return(fail("the likelihood cannot be computed at the starting values"))
  gr <- function(theta) .pex_num_gradient(nll, theta, 1e-5 * pmax(1, abs(theta)))
  opt <- tryCatch(stats::optim(start, nll, gr, method = "BFGS",
                               control = list(maxit = 1000L, reltol = 1e-12)),
                  error = function(e) NULL)
  if (is.null(opt)) return(fail("the optimizer stopped with an error"))
  theta <- opt$par
  f <- nll(theta)
  rounding <- 1e-12 * max(1, abs(f))
  no_maximum <- fail("the log-likelihood has no maximum where the optimizer stopped (it may ",
                     "grow without end, or the data may be too few for this curve)")
  h <- 1e-3 * pmax(1, abs(theta))
  last <- FALSE
  for (iter in 1:21) {
    d <- .pex_num_derivatives(nll, theta, h, f)
    R <- NULL
    if (!is.null(d) && all(is.finite(d$hessian)) && all(is.finite(d$gradient))) {
      R <- tryCatch(chol(d$hessian), error = function(e) NULL)
    }
    if (is.null(R)) return(no_maximum)
    g <- d$gradient
    h <- d$h
    step <- drop(chol2inv(R) %*% g)
    decrement <- sum(g * step)
    if (last || iter == 21L) break
    last <- decrement < 1e-14
    a <- 1
    repeat {
      f_new <- nll(theta - a * step)
      if (f_new <= f + rounding || a < 1e-8) break
      a <- a / 2
    }
    if (!(f_new <= f + rounding)) break
    theta <- theta - a * step
    f <- f_new
  }
  if (decrement >= 1e-8) {
    return(fail("a Newton step could still raise the log-likelihood by ",
                signif(decrement / 2, 2)))
  }
  list(converged = TRUE, theta = theta, cov = chol2inv(R), log_likelihood = -f, note = "")
}

# Kaplan-Meier estimate at the event times: people censored at an event time
# are at risk at that time, as in survival::survfit().
.pex_kaplan_meier <- function(time, event) {
  times <- sort(unique(time[event == 1]))
  at_risk <- length(time) - findInterval(times, sort(time), left.open = TRUE)
  events <- tabulate(match(time[event == 1], times), length(times))
  data.frame(time = times, at_risk = at_risk, events = events,
             survival = cumprod(1 - events / at_risk))
}

# The data's hazard, constant within intervals that hold equal numbers of
# events: each interval's events divided by its time at risk (the time each
# person was followed within it). E events give k = floor(E / 10) intervals,
# from 1 to 10; interval j < k ends at the time of event round(j E / k), the
# last at the last time, and an event at an end belongs to the interval it
# ends (tied event times can merge two ends).
.pex_data_hazard <- function(time, event) {
  ev <- sort(time[event == 1])
  E <- length(ev)
  k <- max(1L, min(10L, E %/% 10L))
  ends <- unique(c(ev[round(seq_len(k - 1L) * E / k)], max(time)))
  starts <- c(0, ends[-length(ends)])
  at_risk <- vapply(seq_along(ends), \(j) sum(pmax(0, pmin(time, ends[j]) - starts[j])), 1)
  events <- tabulate(findInterval(ev, ends, left.open = TRUE) + 1L, length(ends))
  data.frame(start = starts, end = ends, events = events, time_at_risk = at_risk,
             hazard = events / at_risk)
}

#' Fit survival curves to data
#'
#' Fits the standard parametric survival curves to right-censored times by
#' maximum likelihood: the exponential, Weibull, Gompertz, log-logistic,
#' lognormal, gamma and generalized gamma (NICE DSU TSD 14). Each fit is a
#' curve as from [pex_survival_fit()], with flexsurv's parameters, the
#' standard errors and correlations of the estimates, and the formulas of the
#' curve for each group, so [pex_add_survival_fit()] adds it to a model. The
#' log-likelihood, AIC and BIC of each fit, and the plots of the fitted
#' curves and their hazards over the data's, help choose among them.
#'
#' Each curve is estimated on the scale flexsurv estimates it on: the log of
#' each parameter above 0, and the others as they are. The estimates agree
#' with those of flexsurv's `flexsurvreg()`. With `group`, each group other
#' than the first has a coefficient on the curve's location parameter, as
#' flexsurv's `~ group`: the rate of the exponential, Gompertz and gamma, the
#' scale of the Weibull and log-logistic, the `meanlog` of the lognormal and
#' the `mu` of the generalized gamma. This is a hazard ratio for the
#' Gompertz, a time ratio for the log-logistic, lognormal, gamma and
#' generalized gamma, and both for the exponential and Weibull. For separate
#' curves per group, fit each group's rows on their own.
#'
#' The fits start from simpler ones (the Weibull, Gompertz and gamma from the
#' exponential, the generalized gamma from the best of the Weibull, lognormal
#' and gamma, which it contains), so a curve fits at least as well as those
#' it contains. A curve whose likelihood has no maximum, which happens with
#' few events or with a distribution that does not suit the data, is listed
#' in the summary as not converged and has no curve. The BIC uses the number
#' of people, as flexsurv's `BIC()` does.
#'
#' @param data A data frame with one row per person.
#' @param time,event Names of the columns of `data` with each person's time
#'   (above 0) and whether it ended with the event (1 or `TRUE`) or was
#'   censored (0 or `FALSE`).
#' @param name Prefix of the parameter names, as in [pex_survival_fit()].
#' @param group Name of a column of `data` whose values are groups, such as
#'   treatment arms, or `NULL` for one curve. The first group (the first
#'   level of a factor, otherwise the first value in sorted order) is the
#'   reference. Each group needs at least one event.
#' @param distributions Distributions to fit: any of `"exponential"`,
#'   `"weibull"`, `"gompertz"`, `"loglogistic"`, `"lognormal"`, `"gamma"` and
#'   `"gengamma"` (all of them by default). In `plot()`, the fitted curves to
#'   draw (all of them by default).
#' @param unit Unit of the times in `data`: `"years"`, `"months"`, `"weeks"`
#'   or `"days"`. The formulas convert the model's years to it.
#' @param clock The curves' clock, as in [pex_survival_fit()].
#' @param x,object Curves from `pex_fit_survival()`.
#' @param max_time Longest time of the plot, in the unit of the data; by
#'   default the longest time in the data.
#' @param type The plot: `"survival"`, the fitted curves over the Kaplan-Meier
#'   curve; `"hazard"`, the hazard of each fitted curve (per unit of the data's
#'   times) over the data's hazard, the events divided by the time at risk in
#'   intervals with equal numbers of events (an interval per 10 events, from 1
#'   to 10 intervals); or `"cloglog"`, the Kaplan-Meier cumulative hazard of
#'   each group against time, both on log scales, as survival's
#'   `plot.survfit(fun = "cloglog")`. The shape of a curve's hazard carries on
#'   beyond the data and decides the extrapolation. On the log cumulative hazard
#'   plot, parallel lines suggest that one curve with a group effect suits the
#'   groups, and straight lines suggest a Weibull curve (NICE DSU TSD 14); it
#'   shows the data only, so `max_time` is not used. The vertical axis of the
#'   hazard plot runs to twice the data's largest hazard: a curve whose hazard
#'   rises higher, or is infinite at time 0 (a shape below 1), leaves the top
#'   of the plot.
#' @param ... Not used.
#'
#' @return `pex_fit_survival()` returns a `pex_survival_fits` object: a list of
#'   the curves that converged, named by distribution, each a
#'   `pex_survival_fit` (see [pex_survival_fit()]) whose `statistics` hold the
#'   number of people and events, the log-likelihood, the AIC and the BIC.
#'   `summary()` returns a data frame with a row per distribution, sorted by
#'   AIC with the curves that did not converge last. `plot()` draws a panel
#'   per group with its Kaplan-Meier curve and the fitted curves, or their
#'   hazards, or one panel of the groups' log cumulative hazards, and returns
#'   `x` invisibly.
#' @seealso [pex_survival_fit()] for curves fitted with flexsurv,
#'   [pex_add_survival_fit()], [pex_compare_observed()].
#' @references
#' Latimer N. *NICE DSU Technical Support Document 14: survival analysis for
#' economic evaluations alongside clinical trials - extrapolation with
#' patient-level data*. 2011 (updated 2013).
#'
#' Jackson C. flexsurv: a platform for parametric survival modeling in R.
#' *Journal of Statistical Software*. 2016;70(8):1-33.
#' @export
#'
#' @examples
#' # Recurrence-free survival of 686 women with breast cancer, by prognostic
#' # group
#' fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs",
#'                          group = "group")
#' fits
#' plot(fits, distributions = c("weibull", "lognormal", "gengamma"),
#'      max_time = 15)
#' plot(fits, distributions = c("weibull", "lognormal", "gengamma"),
#'      max_time = 15, type = "hazard")
#' plot(fits, type = "cloglog")
#' fits$weibull$formulas
pex_fit_survival <- function(data, time, event, name, group = NULL,
                             distributions = names(.pex_mle_dists), unit = "years",
                             clock = "time") {
  fn <- "pex_fit_survival"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!is.data.frame(data)) refuse("'data' must be a data frame.")
  .pex_check_curve_args(name, unit, clock, fn)
  column <- function(arg, value) {
    if (!is.character(value) || length(value) != 1L || is.na(value)) {
      refuse("'", arg, "' must be the name of a column of 'data'.")
    }
    if (!value %in% names(data)) refuse("'data' has no column ", .pex_q(value), ".")
    x <- data[[value]]
    if (anyNA(x)) refuse("row ", which(is.na(x))[1L], " of ", .pex_q(value), " is missing.")
    x
  }
  t <- column("time", time)
  if (!is.numeric(t)) refuse(.pex_q(time), " must hold numbers.")
  bad <- which(!is.finite(t) | t <= 0)
  if (length(bad) > 0L) {
    refuse("row ", bad[1L], " of ", .pex_q(time), " is ", format(t[bad[1L]]),
           ", but times must be numbers above 0.")
  }
  d <- column("event", event)
  if (is.logical(d)) d <- as.numeric(d)
  if (!is.numeric(d)) {
    refuse(.pex_q(event), " must hold 1 (event) or 0 (censored), or TRUE and FALSE.")
  }
  bad <- which(d != 0 & d != 1)
  if (length(bad) > 0L) {
    refuse("row ", bad[1L], " of ", .pex_q(event), " is ", format(d[bad[1L]]),
           ", but events must be 1 (event) or 0 (censored).")
  }
  if (!any(d == 1)) refuse(.pex_q(event), " has no events, so no curve can be fitted.")
  n <- length(t)
  levels <- NULL
  gi <- rep(1L, n)
  if (!is.null(group)) {
    g <- column("group", group)
    levels <- if (is.factor(g)) levels(droplevels(g)) else levels(factor(g))
    if (length(levels) < 2L) {
      refuse(.pex_q(group), " has only one value: a group column needs at least two.")
    }
    gi <- match(as.character(g), levels)
    no_events <- which(tabulate(gi[d == 1], length(levels)) == 0L)
    if (length(no_events) > 0L) {
      refuse("the group ", .pex_q(levels[no_events[1L]]), " of ", .pex_q(group),
             " has no events, so its curve cannot be fitted.")
    }
  }
  if (!is.character(distributions) || length(distributions) == 0L || anyNA(distributions)) {
    refuse("'distributions' must name one or more of ",
           paste(.pex_q(names(.pex_mle_dists)), collapse = ", "), ".")
  }
  unknown <- setdiff(distributions, names(.pex_mle_dists))
  if (length(unknown) > 0L) {
    refuse(.pex_q(unknown[1L]), " is not a distribution pex_fit_survival() fits: use ",
           paste(.pex_q(names(.pex_mle_dists)), collapse = ", "), ".")
  }
  twice <- distributions[duplicated(distributions)]
  if (length(twice) > 0L) refuse(.pex_q(twice[1L]), " is listed twice in 'distributions'.")
  distributions <- intersect(names(.pex_mle_dists), distributions)

  dat <- list(t = t, lt = log(t), ev = which(d == 1), ce = which(d == 0))
  coefs <- if (is.null(levels)) character(0) else paste0(group, levels[-1L])
  # The fits that start the requested ones are fitted too.
  needed <- distributions
  repeat {
    more <- setdiff(unlist(.pex_mle_starts[needed]), needed)
    if (length(more) == 0L) break
    needed <- c(needed, more)
  }
  fits <- list()
  for (dist in intersect(.pex_mle_fit_order, needed)) {
    spec <- .pex_mle_dists[[dist]]
    k <- length(spec$pars)
    loc <- match(spec$location, spec$pars)
    loglik <- .pex_mle_loglik[[dist]]
    nll <- function(theta) {
      lin <- lapply(theta[seq_len(k)], rep_len, n)
      # The reference group has no coefficient.
      lin[[loc]] <- lin[[loc]] + c(0, theta[-seq_len(k)])[gi]
      p <- lapply(seq_len(k), function(j) if (spec$log_scale[j]) exp(lin[[j]]) else lin[[j]])
      names(p) <- spec$pars
      # Values the optimizer tries far from the maximum can make pgamma() and
      # others warn; they give an infinite value, which the optimizer avoids.
      v <- -suppressWarnings(loglik(p, dat))
      if (is.finite(v)) v else Inf
    }
    fits[[dist]] <- .pex_mle(nll, .pex_mle_start(dist, fits, t, d, gi, length(coefs)))
  }

  per_curve <- lapply(distributions, function(dist) {
    fit <- fits[[dist]]
    spec <- .pex_mle_dists[[dist]]
    k <- length(spec$pars) + length(coefs)
    row <- data.frame(distribution = dist, label = .pex_fit_labels[[dist]], parameters = k,
                      log_likelihood = NA_real_, aic = NA_real_, bic = NA_real_,
                      converged = fit$converged, note = fit$note)
    if (!fit$converged) return(list(row = row, curve = NULL))
    ll <- fit$log_likelihood
    statistics <- list(n = n, events = length(dat$ev), log_likelihood = ll, aic = -2 * ll + 2 * k,
                       bic = -2 * ll + k * log(n))
    row[c("log_likelihood", "aic", "bic")] <- statistics[c("log_likelihood", "aic", "bic")]
    patterns <- list(labels = data.frame(row.names = 1L), design = matrix(0, 1L, 0L),
                     owner = character(0), column = character(0))
    if (!is.null(levels)) {
      patterns <- list(labels = stats::setNames(data.frame(levels), group),
                       design = diag(length(levels))[, -1L, drop = FALSE],
                       owner = rep(spec$location, length(coefs)), column = coefs)
    }
    curve <- .pex_fit_curve(list(helper = dist, pars = spec$pars, log_scale = spec$log_scale,
                                 estimates = fit$theta, opt = seq_len(k), cov = fit$cov,
                                 coefs = coefs, patterns = patterns, knots = NULL,
                                 statistics = statistics),
                            name, unit, clock, fn)
    list(row = row, curve = curve)
  })
  table <- do.call(rbind, lapply(per_curve, `[[`, "row"))
  curves <- stats::setNames(lapply(per_curve, `[[`, "curve"), distributions)
  structure(curves[!vapply(curves, is.null, logical(1))], class = "pex_survival_fits",
            table = table,
            data = list(time = t, event = d, group = if (is.null(levels)) NULL else gi,
                        group_name = group, levels = levels, unit = unit))
}

# Starting values of a fit (D75), on the estimation scale: the base
# parameters, then the coefficients of the groups after the first.
.pex_mle_start <- function(dist, fits, t, d, gi, n_coef) {
  theta_of <- function(name) if (isTRUE(fits[[name]]$converged)) fits[[name]]$theta
  base <- function(theta, k) theta[seq_len(k)]
  coef <- function(theta, k) theta[-seq_len(k)]
  lt <- log(t)
  spread <- if (length(t) > 1L && stats::sd(lt) > 0) stats::sd(lt) else 1
  # The exponential's maximum likelihood estimates, in closed form: events
  # over time at risk in each group.
  log_rate <- log(tapply(d, gi, sum) / tapply(t, gi, sum))
  exponential <- unname(c(log_rate[1L], log_rate[-1L] - log_rate[1L]))
  switch(
    dist,
    exponential = exponential,
    weibull = ,
    gompertz = ,
    gamma = {
      e <- theta_of("exponential")
      if (is.null(e)) e <- exponential
      # Shape 1 (Weibull, gamma) or 0 (Gompertz) is the exponential; a Weibull
      # scale is 1 / rate.
      if (dist == "weibull") c(0, -e) else c(0, e)
    },
    lognormal = {
      w <- theta_of("weibull")
      if (is.null(w)) return(c(mean(lt), log(spread), rep(0, n_coef)))
      # log T of the Weibull: log(scale) plus a Gumbel (minimum) variable over
      # the shape, with mean -0.5772 and standard deviation pi / sqrt(6).
      shape <- exp(w[1L])
      c(w[2L] - 0.5772157 / shape, log(pi / sqrt(6) / shape), coef(w, 2L))
    },
    loglogistic = {
      l <- theta_of("lognormal")
      if (is.null(l)) return(c(0, mean(lt), rep(0, n_coef)))
      # The logistic with the lognormal's standard deviation.
      c(log(pi / sqrt(3)) - l[2L], l[1L], coef(l, 2L))
    },
    gengamma = {
      # The generalized gamma is the Weibull at Q = 1, the lognormal at Q = 0
      # and the gamma at Q = sigma; it starts from the best of them.
      starts <- list()
      ll <- numeric(0)
      w <- theta_of("weibull")
      if (!is.null(w)) {
        starts$weibull <- c(w[2L], -w[1L], 1, coef(w, 2L))
        ll[["weibull"]] <- fits$weibull$log_likelihood
      }
      l <- theta_of("lognormal")
      if (!is.null(l)) {
        starts$lognormal <- c(l[1L], l[2L], 0, coef(l, 2L))
        ll[["lognormal"]] <- fits$lognormal$log_likelihood
      }
      g <- theta_of("gamma")
      if (!is.null(g)) {
        starts$gamma <- c(g[1L] - g[2L], -g[1L] / 2, exp(-g[1L] / 2), -coef(g, 2L))
        ll[["gamma"]] <- fits$gamma$log_likelihood
      }
      if (length(starts) == 0L) return(c(mean(lt), log(spread), 0, rep(0, n_coef)))
      starts[[names(which.max(ll))]]
    }
  )
}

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
  cat("Survival curves fitted to ", .pex_fit_data_text(length(dat$time), sum(dat$event)),
      ", times in ", dat$unit, "\n", sep = "")
  if (!is.null(dat$levels)) {
    cat("Groups (", dat$group_name, "): ", paste(dat$levels, collapse = ", "),
        "; a group changes each curve's location parameter\n", sep = "")
  }
  tab <- summary(x)
  number <- function(v) ifelse(is.na(v), "", format(round(v, 2), nsmall = 2))
  shown <- data.frame(distribution = format(tab$label), parameters = tab$parameters,
                      "log-likelihood" = number(tab$log_likelihood), AIC = number(tab$aic),
                      BIC = number(tab$bic), check.names = FALSE)
  if (!all(tab$converged)) shown$note <- tab$note
  cat("\n")
  print(shown, row.names = FALSE)
  if (any(tab$converged)) {
    cat("\nLowest AIC: ", tab$label[which.min(tab$aic)], "; lowest BIC: ",
        tab$label[which.min(tab$bic)], "\n", sep = "")
    cat("Each curve, such as x$", tab$distribution[1L], ", goes into a model with ",
        "pex_add_survival_fit().\n", sep = "")
  }
  invisible(x)
}

#' @rdname pex_fit_survival
#' @export
plot.pex_survival_fits <- function(x, distributions = names(x), max_time = NULL,
                                   type = "survival", ...) {
  refuse <- function(...) stop("plot(): ", ..., call. = FALSE)
  if (!is.character(type) || length(type) != 1L ||
      !type %in% c("survival", "hazard", "cloglog")) {
    refuse("'type' must be \"survival\", \"hazard\" or \"cloglog\".")
  }
  if (!is.character(distributions) || length(distributions) == 0L) {
    refuse("'distributions' must name one or more of the fitted curves: ",
           paste(.pex_q(names(x)), collapse = ", "), ".")
  }
  missing <- setdiff(distributions, names(x))
  if (length(missing) > 0L) {
    refuse(.pex_q(missing[1L]), " was not fitted, or did not converge; the curves are ",
           paste(.pex_q(names(x)), collapse = ", "), ".")
  }
  dat <- attr(x, "data")
  if (is.null(max_time)) max_time <- max(dat$time)
  if (!is.numeric(max_time) || length(max_time) != 1L || !is.finite(max_time) ||
      max_time <= 0) {
    refuse("'max_time' must be a number above 0.")
  }
  op <- .pex_par()
  on.exit(graphics::par(op))
  if (type == "cloglog") {
    .pex_plot_cloglog(dat)
    return(invisible(x))
  }
  times <- seq(0, max_time, length.out = 201L)
  # Some hazards are infinite at time 0.
  if (type == "hazard") times <- times[-1L]
  years <- times / .pex_unit_per_year[[dat$unit]]
  value <- if (type == "survival") .pex_fit_survival_values else .pex_fit_hazard_values
  # Each distribution keeps its color whichever curves are drawn.
  k <- match(distributions, names(.pex_mle_dists))
  labels <- c(if (type == "survival") "Kaplan-Meier" else "Data (events / time at risk)",
              vapply(x[distributions], \(cv) cv$curve$label, ""))
  G <- max(1L, length(dat$levels))
  nc <- min(G, 3L)
  lg <- .pex_legend_grid(labels)
  op2 <- graphics::par(mfrow = c(ceiling(G / nc), nc), oma = c(1.8 + 1.2 * lg$nrow, 0, 0, 0))
  on.exit(graphics::par(op2), add = TRUE, after = FALSE)
  # Panels in one row are tall enough for text at full size, which mfrow
  # shrinks to 66% with three panels.
  if (G <= nc) graphics::par(cex = 1)
  xlab <- paste0("Time (", dat$unit, ")")
  for (g in seq_len(G)) {
    rows <- if (is.null(dat$group)) seq_along(dat$time) else which(dat$group == g)
    main <- if (G > 1L) dat$levels[g] else ""
    curves <- lapply(distributions, \(d) value(x[[d]], g, years))
    if (type == "survival") {
      .pex_frame(c(0, max_time), c(0, 1), main, xlab, "Survival", ypct = TRUE)
    } else {
      steps <- .pex_data_hazard(dat$time[rows], dat$event[rows])
      # Up to twice the data's largest hazard, so that the data stay readable
      # when a curve rises far above them (or is infinite at time 0); such a
      # curve leaves the top of the plot.
      .pex_frame(c(0, max_time), c(0, 2 * max(steps$hazard)), main, xlab,
                 paste("Hazard per", sub("s$", "", dat$unit)))
    }
    for (i in seq_along(curves)) {
      graphics::lines(times, curves[[i]], col = .pex_series_col(k[i]), lwd = 2)
    }
    # The data on top, to the group's last time.
    if (type == "survival") {
      km <- .pex_kaplan_meier(dat$time[rows], dat$event[rows])
      surv <- c(1, km$survival)
      graphics::lines(c(0, km$time, max(dat$time[rows])), c(surv, surv[length(surv)]),
                      type = "s", col = .pex_ink[["primary"]], lwd = 1.5)
    } else {
      last <- nrow(steps)
      graphics::lines(c(steps$start, steps$end[last]), c(steps$hazard, steps$hazard[last]),
                      type = "s", col = .pex_ink[["primary"]], lwd = 1.5)
    }
  }
  graphics::par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE)
  graphics::plot.new()
  .pex_legend(legend = labels, col = c(.pex_ink[["primary"]], .pex_series_col(k)),
              lwd = c(1.5, rep(2, length(k))), ncol = lg$ncol)
  invisible(x)
}

# The Kaplan-Meier cumulative hazard, -log S, of each group against time, both
# on log scales, in one panel: steps at the event times where S is above 0,
# to the group's last time when S stays above 0. A color per group, with a
# legend when there are groups.
.pex_plot_cloglog <- function(dat) {
  G <- max(1L, length(dat$levels))
  steps <- lapply(seq_len(G), function(g) {
    rows <- if (is.null(dat$group)) seq_along(dat$time) else which(dat$group == g)
    km <- .pex_kaplan_meier(dat$time[rows], dat$event[rows])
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
  if (G > 1L) {
    graphics::par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE)
    graphics::plot.new()
    .pex_legend(legend = dat$levels, col = col, lwd = 1.5, ncol = lg$ncol)
  }
}

# A curve's survival formula for covariate pattern `row` at `time` (the model's
# years), with each parameter at its value, evaluated as the engine evaluates
# formulas.
.pex_fit_survival_values <- function(curve, row, time) {
  env <- new.env(parent = .pex_sandbox())
  p <- curve$parameters
  for (j in seq_len(nrow(p))) assign(p$name[j], p$value[j], envir = env)
  env$time <- env$time_in_state <- time
  .pex_eval(.pex_parse(curve$formulas$survival[row], "plot"), env, length(time), "plot")
}

# A curve's hazard for covariate pattern `row` at `time` (the model's years),
# per unit of the data's times. The survival formula surv_<distribution>(t,
# ...) gives t and the distribution's parameters, its arguments evaluated as
# the engine evaluates them; the hazard is in closed form, or exp(log f -
# log S) with log densities and log upper tails, so that no 0 / 0 arises in
# the tails.
.pex_fit_hazard_values <- function(curve, row, time) {
  env <- new.env(parent = .pex_sandbox())
  p <- curve$parameters
  for (j in seq_len(nrow(p))) assign(p$name[j], p$value[j], envir = env)
  env$time <- env$time_in_state <- time
  call <- .pex_parse(curve$formulas$survival[row], "plot")
  a <- lapply(as.list(call)[-1L], \(e) .pex_eval(e, env, length(time), "plot"))
  t <- a[[1L]]
  switch(sub("^surv_", "", as.character(call[[1L]])),
         exponential = a[[2L]],
         weibull = a[[2L]] / a[[3L]] * (t / a[[3L]])^(a[[2L]] - 1),
         gompertz = a[[3L]] * exp(a[[2L]] * t),
         loglogistic = a[[2L]] / a[[3L]] * (t / a[[3L]])^(a[[2L]] - 1) /
           (1 + (t / a[[3L]])^a[[2L]]),
         lognormal = exp(stats::dlnorm(t, a[[2L]], a[[3L]], log = TRUE) -
                           stats::plnorm(t, a[[2L]], a[[3L]], lower.tail = FALSE, log.p = TRUE)),
         gamma = exp(stats::dgamma(t, a[[2L]], a[[3L]], log = TRUE) -
                       stats::pgamma(t, a[[2L]], a[[3L]], lower.tail = FALSE, log.p = TRUE)),
         gengamma = exp(.pex_gengamma_logf(t, a[[2L]], a[[3L]], a[[4L]]) -
                          .pex_gengamma_logS(t, a[[2L]], a[[3L]], a[[4L]])))
}
