# PExEasy survival curves fitted to data (D75, cure models D111) --------------
#
# Maximum likelihood in base R, with no survival or flexsurv function, so that
# the web version can fit curves. Each curve has flexsurv's parameters and is
# estimated on flexsurv's scale (the log of each positive parameter), so a
# fitted curve is a pex_survival_fit curve like one read from a flexsurv fit,
# and a cure curve one like that of the same flexsurvcure fit.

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
                  location = "mu"),
  genf = list(pars = c("mu", "sigma", "Q", "P"), log_scale = c(FALSE, TRUE, FALSE, TRUE),
              location = "mu"),
  # Two Weibull hazards added (item 209), fitted without groups or covariates.
  polyweibull = list(pars = c("shape1", "scale1", "shape2", "scale2"),
                     log_scale = rep(TRUE, 4L), location = "scale1")
)
# The curves fitted when no distributions are named: all but the generalised
# F (item 141), which is slow and often fails to converge, as in flexsurv's
# own examples, and the poly-Weibull, whose two hazards the data often cannot
# tell apart.
.pex_mle_default <- setdiff(names(.pex_mle_dists), c("genf", "polyweibull"))

# The fits whose estimates start each fit, and an order in which every fit
# comes after them.
.pex_mle_starts <- list(exponential = character(0), weibull = "exponential",
                        gompertz = "exponential", loglogistic = "lognormal",
                        lognormal = "weibull", gamma = "exponential",
                        gengamma = c("weibull", "lognormal", "gamma"),
                        genf = c("gengamma", "loglogistic"), polyweibull = "weibull")
.pex_mle_fit_order <- c("exponential", "weibull", "gompertz", "gamma", "lognormal",
                        "loglogistic", "gengamma", "genf", "polyweibull")

# Royston-Parmar spline curves (D112): the name of the survival helper and the
# number of internal knots, 1 to 5, and the standard curve that starts each
# scale's splines, the spline whose coefficients past gamma1 are 0.
.pex_spline_fits <- paste0(rep(c("spline", "spline_odds", "spline_normal"), each = 5L), "_", 1:5)
.pex_spline_sources <- c(spline = "weibull", spline_odds = "loglogistic",
                         spline_normal = "lognormal")

# The parameter that `on_shape` acts on in each distribution (E19): the shape
# of the Weibull, Gompertz, log-logistic and gamma, the lognormal's sdlog and
# the sigma of the generalised gamma and F; the exponential has none.
.pex_mle_shape <- c(weibull = "shape", gompertz = "shape", loglogistic = "shape",
                    lognormal = "sdlog", gamma = "shape", gengamma = "sigma", genf = "sigma")
# How the effects on the shape of the fit that starts another carry over to
# it, as the starting values of the parameters do (.pex_mle_start()): a
# Weibull's shape is pi / sqrt(6) over the sdlog of the lognormal that starts
# from it, a lognormal's sdlog pi / sqrt(3) over the log-logistic's shape, a
# generalised gamma's sigma 1 over the Weibull's shape, the lognormal's sdlog
# or 1 over the square root of the gamma's shape, and a generalised F's sigma
# the generalised gamma's or sqrt(2) over the log-logistic's shape.
.pex_shape_start_factor <- c("weibull>lognormal" = -1, "lognormal>loglogistic" = -1,
                             "weibull>gengamma" = -1, "lognormal>gengamma" = 1,
                             "gamma>gengamma" = -0.5, "gengamma>genf" = 1,
                             "loglogistic>genf" = -1)

# The logit of the cure fraction from its linear predictor `lp` on the scale
# of its link (E16), computed from log(theta) and log(1 - theta) so that it
# stays exact where theta is near 0 or 1: the cure likelihoods work on the
# logit whatever the link.
.pex_cure_logit <- function(lp, link) {
  switch(link,
         logistic = lp,
         probit = stats::pnorm(lp, log.p = TRUE) -
           stats::pnorm(lp, lower.tail = FALSE, log.p = TRUE),
         loglog = {
           e <- exp(lp)
           -e - log(-expm1(-e))
         })
}

# Each interval-censored person's log-likelihood (E21), log(S(lower) -
# S(upper)) for the people `rows` whose event happened between `lower` (0 or
# later) and `upper`: for a mixture cure model (1 - theta) times the
# distribution's difference, for a non-mixture model the difference of
# theta^(1 - S), from the distribution's log survival at both times (0 at
# time 0).
.pex_interval_loglik <- function(logfs, p, eta, rows, lower, upper, cure) {
  ps <- lapply(p, \(v) v[rows])
  log_surv <- function(at) {
    out <- numeric(length(at))
    pos <- which(at > 0)
    if (length(pos) > 0L) {
      de <- list(t = at[pos], lt = log(at[pos]), ev = integer(0), ce = seq_along(pos))
      out[pos] <- logfs(lapply(ps, \(v) v[pos]), de, seq_along(pos))$S
    }
    out
  }
  s_low <- log_surv(lower)
  s_up <- log_surv(upper)
  # log(exp(a) - exp(b)) for b below a.
  log_diff <- function(a, b) a + log(-expm1(b - a))
  if (cure == "none") return(log_diff(s_low, s_up))
  e <- eta[rows]
  if (cure == "mixture") return(-.pex_log1pexp(e) + log_diff(s_low, s_up))
  log_theta <- -.pex_log1pexp(-e)
  log_diff(-expm1(s_low) * log_theta, -expm1(s_up) * log_theta)
}

# The positions and values on the estimation scale of a fit's `fixed` or
# `start` values (E24), for estimates named `fit_names`: a parameter above 0
# on the log scale, the cure fraction theta on its link's and a coefficient as
# it is.
.pex_fit_values <- function(values, arg, fit_names, spec, link, dist, fn) {
  if (length(values) == 0L) return(list(idx = integer(0), value = numeric(0)))
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  idx <- match(names(values), fit_names)
  if (anyNA(idx)) {
    refuse(.pex_q(names(values)[is.na(idx)][1L]), " in '", arg, "' is not an estimate of the ",
           dist, " curve, whose estimates are ", paste(.pex_q(fit_names), collapse = ", "), ".")
  }
  v <- unname(values)
  for (i in seq_along(idx)) {
    j <- match(fit_names[idx[i]], spec$pars)
    if (fit_names[idx[i]] == "theta") {
      if (!(v[i] > 0 && v[i] < 1)) {
        refuse("the cure fraction theta in '", arg, "' must be between 0 and 1.")
      }
      v[i] <- .pex_cure_links[[link]]$link_value(v[i])
    } else if (!is.na(j) && spec$log_scale[j]) {
      if (!(v[i] > 0)) refuse(.pex_q(spec$pars[j]), " in '", arg, "' must be above 0.")
      v[i] <- log(v[i])
    }
  }
  list(idx = idx, value = v)
}

# log(1 + exp(x)) without overflow.
.pex_log1pexp <- function(x) pmax(x, 0) + log1p(exp(-abs(x)))

# Log density of the generalised gamma (flexsurv's parametrisation, Prentice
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

# Log survival of the generalised gamma: an upper gamma tail for Q > 0 and a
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

# Each distribution's log density at the events and log survival at the rows
# `s`, with `p` the parameters of each person (vectors as long as the data)
# and `dat` the data (`t`, `lt` = log t, and the rows of the events, `ev`, and
# of the censored times, `ce`): `list(f = <log f at dat$ev>, S = <log S at
# s>)`. One source for the standard and the cure likelihoods
# (.pex_cure_loglik()).
.pex_mle_logfs <- list(
  exponential = function(p, dat, s) {
    e <- dat$ev
    H <- p$rate * dat$t
    list(f = log(p$rate[e]) - H[e], S = -H[s])
  },
  weibull = function(p, dat, s) {
    e <- dat$ev
    lz <- dat$lt - log(p$scale)
    log_s <- -exp(p$shape * lz)
    list(f = log(p$shape[e]) - log(p$scale[e]) + (p$shape[e] - 1) * lz[e] + log_s[e],
         S = log_s[s])
  },
  gompertz = function(p, dat, s) {
    e <- dat$ev
    # The cumulative hazard rate * t * (exp(x) - 1) / x, x = shape * t, as in
    # surv_gompertz().
    x <- p$shape * dat$t
    g <- expm1(x) / x
    g[x == 0] <- 1
    log_s <- -p$rate * dat$t * g
    list(f = log(p$rate[e]) + x[e] + log_s[e], S = log_s[s])
  },
  loglogistic = function(p, dat, s) {
    e <- dat$ev
    lz <- p$shape * (dat$lt - log(p$scale))
    l1 <- .pex_log1pexp(lz)
    list(f = log(p$shape[e]) - dat$lt[e] + lz[e] - 2 * l1[e], S = -l1[s])
  },
  lognormal = function(p, dat, s) {
    e <- dat$ev
    z <- (dat$lt - p$meanlog) / p$sdlog
    list(f = stats::dnorm(z[e], log = TRUE) - log(p$sdlog[e]) - dat$lt[e],
         S = stats::pnorm(z[s], lower.tail = FALSE, log.p = TRUE))
  },
  gamma = function(p, dat, s) {
    e <- dat$ev
    list(f = stats::dgamma(dat$t[e], p$shape[e], p$rate[e], log = TRUE),
         S = stats::pgamma(dat$t[s], p$shape[s], p$rate[s], lower.tail = FALSE, log.p = TRUE))
  },
  gengamma = function(p, dat, s) {
    e <- dat$ev
    list(f = .pex_gengamma_logf(dat$t[e], p$mu[e], p$sigma[e], p$Q[e]),
         S = .pex_gengamma_logS(dat$t[s], p$mu[s], p$sigma[s], p$Q[s]))
  },
  genf = function(p, dat, s) {
    e <- dat$ev
    list(f = .pex_genf_logf(dat$t[e], p$mu[e], p$sigma[e], p$Q[e], p$P[e]),
         S = .pex_genf_logS(dat$t[s], p$mu[s], p$sigma[s], p$Q[s], p$P[s]))
  },
  # h = shape1 / t (t / scale1)^shape1 + shape2 / t (t / scale2)^shape2, its
  # log as the log of a sum of exponentials.
  polyweibull = function(p, dat, s) {
    e <- dat$ev
    l1 <- p$shape1 * (dat$lt - log(p$scale1))
    l2 <- p$shape2 * (dat$lt - log(p$scale2))
    log_s <- -(exp(l1) + exp(l2))
    a1 <- log(p$shape1[e]) + l1[e]
    a2 <- log(p$shape2[e]) + l2[e]
    log_h <- pmax(a1, a2) + log1p(exp(-abs(a1 - a2))) - dat$lt[e]
    list(f = log_h + log_s[e], S = log_s[s])
  }
)

# The log-likelihood from a distribution's log densities `u$f` at the events
# and log survival `u$S` (.pex_mle_logfs): for `cure = "none"`, the sum of
# log f over the events and of log S over the censored times (`u$S` at
# those); for a cure model (D111), with `eta` each person's logit of the cure
# fraction theta and S_u, f_u the distribution's survival and density:
# mixture, S = theta + (1 - theta) S_u and f = (1 - theta) f_u (`u$S` at the
# censored times, log S as the log of a sum of exponentials); non-mixture,
# S = theta^(1 - S_u) and f = -log(theta) f_u S (`u$S` at every time).
# log(theta) = -log(1 + exp(-eta)) and log(1 - theta) = -log(1 + exp(eta)),
# without overflow.
.pex_cure_loglik <- function(u, eta, dat, cure, log_bh = NULL) {
  if (!is.null(log_bh)) return(.pex_relative_loglik(u, eta, dat, cure, log_bh))
  if (cure == "none") return(sum(u$f) + sum(u$S))
  e <- dat$ev
  log_theta <- -.pex_log1pexp(-eta)
  if (cure == "mixture") {
    cured <- log_theta[dat$ce]
    not_cured <- -.pex_log1pexp(eta[dat$ce]) + u$S
    return(sum(-.pex_log1pexp(eta[e]) + u$f) +
             sum(pmax(cured, not_cured) + log1p(exp(-abs(cured - not_cured)))))
  }
  sum(log(-log_theta[e]) + u$f) - sum(expm1(u$S) * log_theta)
}

# Each person's log-likelihood contribution (item 122), with the same terms
# as .pex_cure_loglik() and .pex_relative_loglik(): `u$S` at the censored
# rows for cure "none" and "mixture" without background hazards, at every row
# otherwise. A weighted or truncated fit sums these with the weights.
.pex_person_loglik <- function(u, eta, dat, cure, log_bh, n) {
  out <- numeric(n)
  e <- dat$ev
  ce <- dat$ce
  if (!is.null(log_bh)) {
    log_s <- u$S
    log_f <- u$f
    if (cure != "none") {
      log_theta <- -.pex_log1pexp(-eta)
      log_rest <- -.pex_log1pexp(eta)
      if (cure == "mixture") {
        b <- log_rest + u$S
        log_s <- pmax(log_theta, b) + log1p(exp(-abs(log_theta - b)))
        log_f <- log_rest[e] + u$f
      } else {
        log_s <- -expm1(u$S) * log_theta
        log_f <- log(-log_theta[e]) + u$f + log_s[e]
      }
    }
    x <- log_bh + log_s[e]
    out[e] <- pmax(x, log_f) + log1p(exp(-abs(x - log_f)))
    out[ce] <- log_s[ce]
    return(out)
  }
  if (cure == "none") {
    out[e] <- u$f
    out[ce] <- u$S
    return(out)
  }
  log_theta <- -.pex_log1pexp(-eta)
  if (cure == "mixture") {
    out[e] <- -.pex_log1pexp(eta[e]) + u$f
    cured <- log_theta[ce]
    not_cured <- -.pex_log1pexp(eta[ce]) + u$S
    out[ce] <- pmax(cured, not_cured) + log1p(exp(-abs(cured - not_cured)))
    return(out)
  }
  out <- -expm1(u$S) * log_theta
  out[e] <- out[e] + log(-log_theta[e]) + u$f
  out
}

# The log survival (net survival, for a relative survival fit) at the entry
# times `entry` of the people `rows`, whose contributions it divides by in a
# fit of left-truncated data (item 122).
.pex_entry_logS <- function(logfs, p, eta, rows, entry, cure) {
  ps <- lapply(p, \(v) v[rows])
  de <- list(t = entry, lt = log(entry), ev = integer(0), ce = seq_along(rows))
  ls <- logfs(ps, de, seq_along(rows))$S
  if (cure == "none") return(ls)
  log_theta <- -.pex_log1pexp(-eta[rows])
  if (cure == "mixture") {
    b <- -.pex_log1pexp(eta[rows]) + ls
    return(pmax(log_theta, b) + log1p(exp(-abs(log_theta - b))))
  }
  -expm1(ls) * log_theta
}

# The robust (sandwich) covariance of a weighted fit (item 122): H^-1 B H^-1,
# with H^-1 the fit's covariance and B the sum over people of the weighted
# scores' outer products, the scores from central differences of each
# person's contribution. The fit's own covariance where a score is not
# finite.
.pex_sandwich <- function(person, theta, cov, w) {
  h <- 1e-5 * pmax(1, abs(theta))
  scores <- vapply(seq_along(theta), function(j) {
    up <- theta
    dn <- theta
    up[j] <- up[j] + h[j]
    dn[j] <- dn[j] - h[j]
    (person(up) - person(dn)) / (2 * h[j])
  }, numeric(length(w)))
  scores <- matrix(scores, nrow = length(w))
  if (!all(is.finite(scores[w > 0, , drop = FALSE]))) return(cov)
  ws <- scores * w
  ws[w == 0, ] <- 0
  cov %*% crossprod(ws) %*% cov
}

# The log-likelihood of a relative survival fit (D302), with `log_bh` each
# event's log background hazard and `u$S` the distribution's log survival at
# every time: the curve's (a cure model's, as above) log survival S at every
# time, and at each event the log of the density of all deaths, (h_b + h) S =
# h_b S + f, as flexsurv's bhazard takes it.
.pex_relative_loglik <- function(u, eta, dat, cure, log_bh) {
  e <- dat$ev
  log_s <- u$S
  log_f <- u$f
  if (cure != "none") {
    log_theta <- -.pex_log1pexp(-eta)
    log_rest <- -.pex_log1pexp(eta)
    if (cure == "mixture") {
      b <- log_rest + u$S
      log_s <- pmax(log_theta, b) + log1p(exp(-abs(log_theta - b)))
      log_f <- log_rest[e] + u$f
    } else {
      log_s <- -expm1(u$S) * log_theta
      log_f <- log(-log_theta[e]) + u$f + log_s[e]
    }
  }
  x <- log_bh + log_s[e]
  sum(pmax(x, log_f) + log1p(exp(-abs(x - log_f)))) + sum(log_s[dat$ce])
}

# The basis of a Royston-Parmar spline of log time `x` with the given knots,
# as .pex_spline() and flexsurv build it, and its derivative in x: B has the
# columns 1, x and v_j(x), D the columns 0, 1 and
# v_j'(x) = 3 ((x - k_j)_+^2 - l_j (x - k_min)_+^2 - (1 - l_j) (x - k_max)_+^2),
# so that s = B gamma and s' = D gamma (D112).
.pex_spline_basis <- function(x, knots) {
  m <- length(knots)
  k_min <- knots[1L]
  k_max <- knots[m]
  B <- D <- matrix(0, length(x), m)
  B[, 1L] <- 1
  B[, 2L] <- x
  D[, 2L] <- 1
  above_min <- pmax(x - k_min, 0)
  above_max <- pmax(x - k_max, 0)
  for (j in seq_len(m - 2L)) {
    l <- (k_max - knots[j + 1L]) / (k_max - k_min)
    above <- pmax(x - knots[j + 1L], 0)
    B[, j + 2L] <- above^3 - l * above_min^3 - (1 - l) * above_max^3
    D[, j + 2L] <- 3 * (above^2 - l * above_min^2 - (1 - l) * above_max^2)
  }
  list(B = B, D = D)
}

# The negative log-likelihood of a spline curve on the scale "hazard", "odds"
# or "normal" (D112), with its gradient and Hessian, as functions of the
# estimates theta: the gammas, then the groups' coefficients on gamma0 (the
# columns of X). With s = [B X] theta and s' = D gamma at each person's log
# time (.pex_spline_basis()), the log-likelihood is the sum over the events
# of log s' - log t + a(s) and over the censored times of b(s):
#   hazard: a = s - e^s,             b = -e^s
#   odds:   a = s - 2 log(1 + e^s),  b = -log(1 + e^s)
#   normal: a = log phi(s),          b = log Phi(-s)
# Its gradient and Hessian are sums of the basis rows times 1 / s', a', a'',
# b' and b''. Each term is concave in s or s', which are linear in theta, so
# the log-likelihood has at most one maximum. Where s' is not above 0 at an
# event, the curve has no density there, and the value is infinite.
.pex_spline_nll <- function(scale, B, D, X, dat, w = NULL, entry = NULL) {
  BX <- cbind(B, X)
  Be <- BX[dat$ev, , drop = FALSE]
  Bc <- BX[dat$ce, , drop = FALSE]
  De <- cbind(D, matrix(0, nrow(D), ncol(X)))[dat$ev, , drop = FALSE]
  # Weights (item 122): each person's terms times their weight, which is 1
  # without weights, so that the sums are those of the unweighted fit.
  wv <- if (is.null(w)) rep(1, nrow(BX)) else w
  we <- wv[dat$ev]
  wc <- wv[dat$ce]
  sum_log_t <- sum(we * dat$lt[dat$ev])
  # Delayed entry (item 122): the log survival at each entry, with its first
  # and second derivatives in s, is taken off the person's contribution.
  Ben <- entry$B
  wen <- if (is.null(entry)) NULL else wv[entry$rows]
  log_surv <- function(s) {
    switch(scale,
           hazard = {
             e <- exp(s)
             list(value = -e, d1 = -e, d2 = -e)
           },
           odds = {
             q <- stats::plogis(s)
             list(value = -.pex_log1pexp(s), d1 = -q, d2 = -q * (1 - q))
           },
           normal = {
             v <- stats::pnorm(s, lower.tail = FALSE, log.p = TRUE)
             ratio <- exp(stats::dnorm(s, log = TRUE) - v)
             list(value = v, d1 = -ratio, d2 = -ratio * (ratio - s))
           })
  }
  # The log-likelihood with s' and the derivatives of a and b, or NULL where
  # theta is outside the model.
  terms <- function(theta) {
    ds <- drop(De %*% theta)
    if (!all(ds > 0)) return(NULL)
    se <- drop(Be %*% theta)
    sc <- drop(Bc %*% theta)
    r <- switch(
      scale,
      hazard = {
        ee <- exp(se)
        ec <- exp(sc)
        list(ll = sum(we * (se - ee)) - sum(wc * ec), a1 = 1 - ee, a2 = -ee, b1 = -ec,
             b2 = -ec)
      },
      odds = {
        pe <- stats::plogis(se)
        pc <- stats::plogis(sc)
        list(ll = sum(we * (se - 2 * .pex_log1pexp(se))) - sum(wc * .pex_log1pexp(sc)),
             a1 = 1 - 2 * pe, a2 = -2 * pe * (1 - pe), b1 = -pc, b2 = -pc * (1 - pc))
      },
      normal = {
        log_s <- stats::pnorm(sc, lower.tail = FALSE, log.p = TRUE)
        # phi(s) / Phi(-s), the derivative of -log Phi(-s).
        ratio <- exp(stats::dnorm(sc, log = TRUE) - log_s)
        list(ll = sum(we * stats::dnorm(se, log = TRUE)) + sum(wc * log_s), a1 = -se,
             a2 = rep(-1, length(se)), b1 = -ratio, b2 = -ratio * (ratio - sc))
      })
    r$ll <- r$ll + sum(we * log(ds)) - sum_log_t
    if (!is.null(entry)) {
      r$entry <- log_surv(drop(Ben %*% theta))
      r$ll <- r$ll - sum(wen * r$entry$value)
    }
    if (!is.finite(r$ll)) return(NULL)
    r$ds <- ds
    r
  }
  list(
    value = function(theta) {
      r <- terms(theta)
      if (is.null(r)) Inf else -r$ll
    },
    gradient = function(theta) {
      r <- terms(theta)
      if (is.null(r)) return(rep(NA_real_, length(theta)))
      g <- colSums(De * (we / r$ds)) + colSums(Be * (we * r$a1)) + colSums(Bc * (wc * r$b1))
      if (!is.null(entry)) g <- g - colSums(Ben * (wen * r$entry$d1))
      -g
    },
    hessian = function(theta) {
      r <- terms(theta)
      if (is.null(r)) return(matrix(NA_real_, length(theta), length(theta)))
      h <- crossprod(De / r$ds * sqrt(we)) - crossprod(Be * (we * r$a2), Be) -
        crossprod(Bc * (wc * r$b2), Bc)
      if (!is.null(entry)) h <- h + crossprod(Ben * (wen * r$entry$d2), Ben)
      h
    },
    # Each person's contribution, for the robust covariance (item 122).
    person = function(theta) {
      ds <- drop(De %*% theta)
      se <- drop(Be %*% theta)
      out <- numeric(nrow(BX))
      out[dat$ev] <- switch(scale, hazard = se - exp(se),
                            odds = se - 2 * .pex_log1pexp(se),
                            normal = stats::dnorm(se, log = TRUE)) + log(ds) - dat$lt[dat$ev]
      out[dat$ce] <- log_surv(drop(Bc %*% theta))$value
      if (!is.null(entry)) {
        out[entry$rows] <- out[entry$rows] - log_surv(drop(Ben %*% theta))$value
      }
      out
    })
}

# Whether a spline's survival rises (D112): the two knots (log time) around
# the first interval where s' = D gamma falls below 0, or NULL. Between two
# knots s' is a quadratic in log time, so its least value there is exact from
# its values at the ends and in the middle; below the first knot and beyond
# the last it keeps its value there.
.pex_spline_rise <- function(gamma, knots) {
  for (a in seq_len(length(knots) - 1L)) {
    x <- c(knots[a], (knots[a] + knots[a + 1L]) / 2, knots[a + 1L])
    v <- drop(.pex_spline_basis(x, knots)$D %*% gamma)
    half <- (x[3L] - x[1L]) / 2
    # s' = c2 z^2 + c1 z + v[2], z being the distance from the middle.
    c2 <- (v[1L] - 2 * v[2L] + v[3L]) / (2 * half^2)
    c1 <- (v[3L] - v[1L]) / (2 * half)
    least <- min(v)
    if (c2 > 0 && abs(c1 / (2 * c2)) < half) least <- min(least, v[2L] - c1^2 / (4 * c2))
    if (least < 0) return(knots[a + 0:1])
  }
  NULL
}

# The gradient of f at x by central differences with steps h.
.pex_num_gradient <- function(f, x, h) {
  vapply(seq_along(x), function(i) {
    e <- numeric(length(x))
    e[i] <- h[i]
    (f(x + e) - f(x - e)) / (2 * h[i])
  }, numeric(1))
}

# The gradient and Hessian of f at x, where f is f0, by central differences.
# Along each axis the step is 3% of 1 / sqrt(curvature), the distance over
# which f changes by about 1/2, so that it suits the parameter however it is
# scaled (a Gompertz shape per day moves f on a scale near 5e-4, where a
# fixed step of 1e-3 would miss the curvature by 1%). Starting from h, the
# steps are rescaled until they are within a factor 2 of that, but never
# below 1e-8 of the parameter (where its digits run out). Over such a step f
# changes by about 5e-4, far above its rounding errors (near 1e-13 for a
# log-likelihood near 1000, and larger where a long double is a double, as
# on Apple's processors; a Hessian made ill-conditioned by a cure fraction
# passes them on to the standard errors), and the stencils' errors fall with
# the fourth power of the step: the five-point stencil for the gradient and
# the second derivatives on the axes, and Richardson's extrapolation of the
# four-point stencil off them, from steps h and 2h. Returns NULL where a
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
    h_new <- pmax(0.03 / sqrt(curvature), 1e-8 * pmax(1, abs(x)))
    if (pass == 4L || all(h_new > h / 2 & h_new < 2 * h)) break
    h <- h_new
  }
  up2 <- down2 <- numeric(p)
  for (i in seq_len(p)) {
    up2[i] <- f(x + axis(i, 2 * h[i]))
    down2[i] <- f(x - axis(i, 2 * h[i]))
  }
  H <- diag((16 * (up + down) - 30 * f0 - up2 - down2) / (12 * h^2), p)
  cross <- function(i, j, k) {
    ei <- axis(i, k * h[i])
    ej <- axis(j, k * h[j])
    (f(x + ei + ej) - f(x + ei - ej) - f(x - ei + ej) + f(x - ei - ej)) / (4 * k^2 * h[i] * h[j])
  }
  for (i in seq_len(p)) {
    for (j in seq_len(i - 1L)) {
      H[i, j] <- H[j, i] <- (4 * cross(i, j, 1) - cross(i, j, 2)) / 3
    }
  }
  list(gradient = (8 * (up - down) - up2 + down2) / (12 * h), hessian = H, h = h)
}

# Minimises the negative log-likelihood `nll` from `start`: BFGS with the
# gradient `gr`, then Newton steps with the gradient and the Hessian
# `hessian`; without them, central-difference gradients and finite-difference
# derivatives scaled to each parameter (.pex_num_derivatives()). `parscale`,
# the typical size of each estimate, scales them for BFGS. Once the Newton
# decrement g' H^-1 g (twice what a Newton step could still gain) is below
# 1e-14, one more step polishes the estimates: its gain is below what a
# double can show of the log-likelihood, so it is taken unless the
# log-likelihood falls by more than rounding (1e-12 relative). The fit
# converges when the Hessian is positive definite and the decrement is below
# 1e-8; the covariance of the estimates is then the inverse of the Hessian.
.pex_mle <- function(nll, start, gr = NULL, hessian = NULL, parscale = NULL) {
  fail <- function(...) list(converged = FALSE, note = paste0("did not converge: ", ...))
  f <- nll(start)
  if (!is.finite(f)) return(fail("the likelihood cannot be computed at the starting values"))
  if (is.null(gr)) gr <- \(theta) .pex_num_gradient(nll, theta, 1e-5 * pmax(1, abs(theta)))
  control <- list(maxit = 1000L, reltol = 1e-12)
  if (!is.null(parscale)) control$parscale <- parscale
  opt <- tryCatch(stats::optim(start, nll, gr, method = "BFGS", control = control),
                  error = function(e) NULL)
  if (is.null(opt)) return(fail("the optimiser stopped with an error"))
  theta <- opt$par
  f <- nll(theta)
  rounding <- 1e-12 * max(1, abs(f))
  no_maximum <- fail("the log-likelihood has no maximum where the optimiser stopped (it may ",
                     "grow without end, or the data may be too few for this curve)")
  h <- 1e-3 * pmax(1, abs(theta))
  last <- FALSE
  for (iter in 1:21) {
    d <- if (is.null(hessian)) .pex_num_derivatives(nll, theta, h, f) else
      list(gradient = gr(theta), hessian = hessian(theta), h = h)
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
.pex_kaplan_meier <- function(time, event, w = NULL, entry = NULL) {
  times <- sort(unique(time[event == 1]))
  if (is.null(w) && is.null(entry)) {
    at_risk <- length(time) - findInterval(times, sort(time), left.open = TRUE)
    events <- tabulate(match(time[event == 1], times), length(times))
  } else {
    # Weighted, and each person at risk from their entry time (item 122).
    risk <- .pex_risk_sets(time, event, times, w, entry)
    at_risk <- risk$at_risk
    events <- risk$events
  }
  data.frame(time = times, at_risk = at_risk, events = events,
             survival = cumprod(1 - ifelse(at_risk > 0, events / at_risk, 0)))
}

# The weighted number at risk and of events at each of `times`, counting each
# person from their entry time: at risk at u when entry < u <= time (item
# 122); weights 1 and entries 0 by default.
.pex_risk_sets <- function(time, event, times, w = NULL, entry = NULL) {
  if (is.null(w)) w <- rep(1, length(time))
  if (is.null(entry)) entry <- rep(0, length(time))
  list(at_risk = vapply(times, \(u) sum(w[entry < u & time >= u]), 1),
       events = vapply(times, \(u) sum(w[event == 1 & time == u]), 1))
}

# The data's hazard, constant within intervals that hold equal numbers of
# events: each interval's events divided by its time at risk (the time each
# person was followed within it). E events give k = floor(E / 10) intervals,
# from 1 to 10; interval j < k ends at the time of event round(j E / k), the
# last at the last time, and an event at an end belongs to the interval it
# ends (tied event times can merge two ends).
.pex_data_hazard <- function(time, event, w = NULL, entry = NULL) {
  ev <- sort(time[event == 1])
  E <- length(ev)
  k <- max(1L, min(10L, E %/% 10L))
  ends <- unique(c(ev[round(seq_len(k - 1L) * E / k)], max(time)))
  starts <- c(0, ends[-length(ends)])
  if (is.null(w) && is.null(entry)) {
    at_risk <- vapply(seq_along(ends), \(j) sum(pmax(0, pmin(time, ends[j]) - starts[j])), 1)
    events <- tabulate(findInterval(ev, ends, left.open = TRUE) + 1L, length(ends))
  } else {
    # Weighted time at risk from each person's entry, and weighted events
    # (item 122).
    if (is.null(w)) w <- rep(1, length(time))
    if (is.null(entry)) entry <- rep(0, length(time))
    at_risk <- vapply(seq_along(ends), function(j) {
      sum(w * pmax(0, pmin(time, ends[j]) - pmax(entry, starts[j])))
    }, 1)
    slot <- findInterval(time, ends, left.open = TRUE) + 1L
    events <- vapply(seq_along(ends), \(j) sum(w[event == 1 & slot == j]), 1)
  }
  data.frame(start = starts, end = ends, events = events, time_at_risk = at_risk,
             hazard = events / at_risk)
}

# The data's kernel-smoothed hazard at `at` (D216): the Nelson-Aalen
# increments d / Y at the event times smoothed with the Epanechnikov kernel
# and bandwidth b (Ramlau-Hansen), with Mueller and Wang's boundary kernels
# within b of time 0 and of the last time, so that the hazard does not fall
# towards them; negative values of the boundary kernels' estimate are 0.
# By default b is a quarter of the last time, times (8 / E)^(1/5) for E events.
.pex_smooth_hazard <- function(time, event, at, bandwidth = NULL, w = NULL, entry = NULL) {
  ev <- time[event == 1]
  tj <- sort(unique(ev))
  if (is.null(w) && is.null(entry)) {
    d <- tabulate(match(ev, tj), length(tj))
    dH <- d / vapply(tj, \(t) sum(time >= t), 1)
  } else {
    risk <- .pex_risk_sets(time, event, tj, w, entry)
    dH <- ifelse(risk$at_risk > 0, risk$events / risk$at_risk, 0)
  }
  last <- max(time)
  b <- if (is.null(bandwidth)) 0.25 * last * (8 / length(ev))^0.2 else bandwidth
  # Each point's side: the nearer boundary within b (left +1, right -1), and
  # q, its distance to it in bandwidths (1 away from both).
  left <- at / b
  right <- (last - at) / b
  side <- ifelse(left <= right, 1, -1)
  q <- pmin(1, left, right)
  z <- side * outer(at, tj, "-") / b
  k <- .pex_boundary_kernel(z, q)
  pmax(0, drop(k %*% dH) / b)
}

# Mueller and Wang's boundary kernel of the Epanechnikov kernel at z, a matrix
# with a row per point, for the points' distances q (from 0 to 1) to a
# boundary in bandwidths: on [-1, q] it integrates to 1 with a first moment of
# 0, and with q = 1 it is the Epanechnikov kernel 0.75 (1 - z^2).
.pex_boundary_kernel <- function(z, q) {
  q <- matrix(q, nrow(z), ncol(z))
  inside <- z >= -1 & z <= q
  out <- 12 / (1 + q)^4 * (z + 1) * (z * (1 - 2 * q) + (3 * q^2 - 2 * q + 1) / 2)
  out[!inside] <- 0
  out
}

#' Fit survival curves to data
#'
#' Fits the standard parametric survival curves to right-censored times by
#' maximum likelihood: the exponential, Weibull, Gompertz, log-logistic,
#' lognormal, gamma and generalised gamma (NICE DSU TSD 14), mixture or
#' non-mixture cure models built on them, or Royston-Parmar spline curves.
#' Each fit is a curve as from [pex_survival_fit()], with flexsurv's
#' parameters, the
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
#' the `mu` of the generalised gamma. This is a hazard ratio for the
#' Gompertz, a time ratio for the log-logistic, lognormal, gamma and
#' generalised gamma, and both for the exponential and Weibull. For separate
#' curves per group, fit each group's rows on their own.
#'
#' With `cure = "mixture"` or `cure = "non_mixture"`, each curve is a cure
#' model as flexsurvcure's `flexsurvcure()` fits it (Amdahl 2025): a cure
#' fraction theta, the share of people who never have the event, and the
#' distribution's curve S(t) for the others. The survival of a mixture model
#' is theta + (1 - theta) S(t), and that of a non-mixture model
#' theta^(1 - S(t)) (Lambert et al. 2007). The cure fraction is estimated on
#' the scale of its `link`: its logit (the parameter `<name>_logit_theta`) by
#' default, or its probit or log(-log) (E16). With `group`, each group other
#' than the first has a coefficient on the cure fraction's scale as well as
#' one on the location parameter, as flexsurvcure's `~ group` with `anc`
#' giving `~ group` to the location parameter; `cure_covariates` adds
#' patient characteristics that act on the cure fraction. Each
#' curve's `cure_fraction` gives the cure fraction of each group with its 95%
#' interval. A cure fraction is an extrapolation, which the data within the
#' follow-up seldom tell apart from a hazard that keeps falling: check that it
#' is plausible, such as against longer follow-up or the mortality of the
#' general population (Rutherford et al. 2020).
#'
#' A spline curve, `"spline_<k>"`, `"spline_odds_<k>"` or
#' `"spline_normal_<k>"`, is a Royston-Parmar curve as flexsurv's
#' `flexsurvspline()` fits it, with k = 1 to 5 internal knots (Royston and
#' Parmar 2002): a natural cubic spline s(x) of log time x is the log
#' cumulative hazard (hazard scale), the log cumulative odds of the event
#' (odds scale) or minus the probit of survival (normal scale). Its knots are
#' flexsurvspline's: the smallest and largest log event time, and the
#' quantiles of the log event times at equal steps of probability between
#' them, all groups together. Its parameters are flexsurvspline's `gamma0`,
#' `gamma1`, ..., and its formulas use [surv_spline()] and [tp_spline()], or
#' their `_odds` and `_normal` forms, with the knots written in them; the
#' curve's `curve$knots` holds them. With `group`, each group other than the
#' first has a coefficient on `gamma0`, as flexsurvspline's `~ group`: a log
#' hazard ratio on the hazard scale, a log odds ratio on the odds scale and a
#' shift of the probit on the normal scale. Beyond the last knot, s is a
#' straight line in log time, so the curve carries on as a Weibull,
#' log-logistic or lognormal curve, whose shape the data near the last knot
#' set. Each knot adds a parameter: more knots follow the data more closely
#' and may follow their noise. A spline is fitted where it falls at every
#' event, but it can rise between events; one that rises at its best values,
#' so is not a survival curve, is listed as not converged, as is one whose
#' knots coincide, which happens with few distinct event times. Spline curves
#' have no cure model.
#'
#' With `on_shape`, the group or covariates also act on each curve's shape
#' (E19), as flexsurv's `anc`: the shape of the Weibull, Gompertz,
#' log-logistic and gamma, the lognormal's `sdlog` and the `sigma` of the
#' generalised gamma and F; the exponential has no shape. The group on the
#' shape lets the hazard ratio or time ratio change over time (a dependent
#' model without proportional hazards, NICE DSU TSD 14), with coefficients
#' named `<name>_<shape>_<group><value>`. `fixed` holds estimates at given
#' values, such as a Weibull shape of 1 or a coefficient known from elsewhere,
#' and `start` gives starting values (E24). With `time_upper`, events seen
#' only between two visits are interval-censored (E21): each counts the
#' chance that the event happened between the last time without it and the
#' first time with it, S(time) - S(time_upper); the plots and residuals take
#' each interval's middle.
#'
#' Where the likelihood keeps rising as a cure fraction falls towards 0, its
#' maximum is at the edge of the model, where the estimate and its standard
#' error are not reliable. A fit whose best values have a cure fraction below
#' 0.0001 is listed as not converged, with the groups whose cure fraction
#' falls: with that distribution, the data fit those groups best with no one
#' cured. Such a fit is stopped once a cure fraction falls below 1e-8.
#'
#' The fits start from simpler ones (the Weibull, Gompertz and gamma from the
#' exponential, the generalised gamma from the best of the Weibull, lognormal
#' and gamma, which it contains, and a spline from the Weibull, log-logistic
#' or lognormal curve, its curve with no knots), so a curve fits at least as
#' well as those it contains. A spline curve's likelihood has at most one
#' maximum, which its exact gradient and Hessian find. Cure models start in
#' the same way from the cure models they
#' contain, and a cure fraction with nothing to start from at the end of its
#' group's Kaplan-Meier curve. A curve whose likelihood has no maximum, which
#' happens with few events or with a distribution that does not suit the
#' data, is listed in the summary as not converged and has no curve. The BIC
#' uses the number of people, as flexsurv's `BIC()` does.
#'
#' @param data A data frame with one row per person.
#' @param time,event Names of the columns of `data` with each person's time
#'   (above 0) and whether it ended with the event (1 or `TRUE`) or was
#'   censored (0 or `FALSE`).
#' @param name Prefix of the parameter names, as in [pex_survival_fit()].
#' @param group Name of a column of `data` whose values are groups, such as
#'   treatment arms, or `NULL` for one curve. The first group (the first
#'   level of a factor, otherwise the first value in sorted order) is the
#'   reference. Each group needs at least one event. The column cannot be
#'   named `survival`, `probability` or `cure_fraction`, nor, in a cure model,
#'   `estimate`, `lower` or `upper`: the curves' tables have columns of those
#'   names beside it.
#' @param distributions Distributions to fit: any of `"exponential"`,
#'   `"weibull"`, `"gompertz"`, `"loglogistic"`, `"lognormal"`, `"gamma"` and
#'   `"gengamma"` (all of them by default), the generalised F `"genf"`, with
#'   four parameters (only when named), the poly-Weibull `"polyweibull"`, two
#'   Weibull hazards added (only when named, without groups, covariates or
#'   cure; item 209), and spline curves on the hazard,
#'   odds or normal scale with 1 to 5 internal knots, such as `"spline_2"`,
#'   `"spline_odds_2"` or `"spline_normal_2"` (2 internal knots). In
#'   `plot()`, the fitted curves to draw (all of them by default).
#' @param unit Unit of the times in `data`: `"years"`, `"months"`, `"weeks"`
#'   or `"days"`. The formulas convert the model's years to it.
#' @param clock The curves' clock, as in [pex_survival_fit()].
#' @param cure `"none"` (the default) for the standard curves, or `"mixture"`
#'   or `"non_mixture"` for a cure model of each distribution.
#' @param link The link of a cure model's cure fraction: `"logistic"` (the
#'   default), `"probit"` or `"loglog"` (log(-log)), as flexsurvcure's.
#' @param cure_covariates Names of columns acting on a cure model's cure
#'   fraction, on the scale of its link, as the covariates of flexsurvcure's
#'   formula; numbers and other columns as for `covariates`.
#' @param on_shape Names of columns acting on each curve's shape as well:
#'   the group column, for a group effect that changes over time, or
#'   covariates. Not with spline curves.
#' @param time_upper The name of a column of the first time each event was
#'   seen, for events known only to have happened between two times
#'   (interval-censored), such as progression found at a visit: such a row has
#'   the event, its last time without it in `time` (0 or later) and a later
#'   time in `time_upper`. A missing upper time, or one equal to the time, is
#'   an exact time; censored rows ignore it. Not with spline curves or
#'   `background`.
#' @param fixed Values at which to hold estimates instead of fitting them,
#'   such as `list(shape = 1)`: a parameter (on its own scale), the cure
#'   fraction `theta` (between 0 and 1) or a coefficient as the curve's
#'   parameter names end, such as `groupB` (on the scale it acts on, such as a
#'   log scale). They apply to each curve asked for, so each must have them;
#'   a parameter that covariates act on cannot be held. A held estimate has
#'   no standard error and is not counted in the AIC. Not with spline curves.
#' @param start Starting values of estimates, as `fixed` names them, for a
#'   fit that does not converge from its own.
#' @param custom A distribution of your own from [pex_survival_distribution()],
#'   or a list of them, fitted beside `distributions` (item 210), which can be
#'   `NULL` to fit only these. They take groups and covariates, on their
#'   `location`, but no cure model, effects on the shape, background hazards
#'   or external survival.
#' @param bayes `NULL` (the default) for maximum likelihood, or `TRUE` or a
#'   list of settings for Bayesian fits (item 147): each curve asked for, but
#'   not the spline curves, is then also fitted by an adaptive random-walk
#'   Metropolis sampler started at its maximum likelihood fit, with normal
#'   priors on the estimates' scales (the log scale for positive parameters).
#'   The list can hold `draws` (kept per chain, 2000), `burn` (1000),
#'   `chains` (2), `seed` (1), `prior_sd` (10, the standard deviation of the
#'   priors centred at 0) and `prior`, a named list of priors `c(mean, sd)`
#'   for estimates named as in `fixed`, such as `list(shape = c(0, 0.5))`.
#'   The curve's values are then the posterior medians, its standard errors
#'   and correlations the posterior's, and its draws (`samples`) become a set
#'   of samples for the PSA when [pex_add_survival_fit()] adds it; `summary()`
#'   adds the DIC, the largest split R-hat and the smallest effective sample
#'   size, which [pex_mcmc_diagnostics()] gives for each estimate. Not with
#'   `weights`.
#' @param truncation The name of a column of right-truncation times, for data
#'   seen only because the event happened by then, such as cases found
#'   looking back from a date (item 211): each person's contribution is
#'   divided by the chance of the event by their truncation time, 1 - S(R).
#'   `Inf` in a row is no truncation. Not with spline curves.
#' @param covariates Names of columns of patient characteristics, such as age
#'   or sex, adjusted for as covariates on the location parameter, as
#'   flexsurv's are by default (D300): numbers as they are, other columns as a
#'   coefficient for each value but the first. Their coefficients become
#'   parameters `<name>_<covariate>` (`<name>_<location>(<covariate>)` in a
#'   cure model), which a simulation's formulas can use with each patient's
#'   values.
#' @param external Survival known from outside the trial, kept near by the
#'   fits (D301): a data frame with a row per time, `time` (in the data's
#'   unit), `survival` and its standard error `se`, and, with groups, `group`
#'   (the group it holds for; blank or left out for every group). A registry's
#'   survival at 10 years, or an expert's range (an interval from `lower` to
#'   `upper` at 95% is `survival = (lower + upper) / 2` and
#'   `se = (upper - lower) / 3.92`), enters each fit's likelihood as a normal
#'   term for the curve's survival at that time, at the covariates' values
#'   `at`. The fits' log-likelihoods and AIC are those of the data alone, at
#'   the estimates that also fit the external survival. Spline curves take no
#'   external survival.
#' @param background The name of a column holding each person's hazard of
#'   death in the general population at their time (per unit of the data's
#'   times), for relative survival (D302): the fits then estimate the excess
#'   hazard on top of it, with or without cure, as flexsurv's `bhazard` does
#'   (Lambert et al., 2007), and each curve is a relative survival curve, to
#'   be combined with the population's survival in the model (its print says
#'   so). Spline curves take no background hazards.
#' @param standardize `TRUE` for standardised (marginal) curves (L42): each
#'   group's curve is the mean of the curves of every person's covariates in
#'   `data`, as [pex_survival_fit()]'s `standardize` gives them (one curve per
#'   different combination of covariates, weighted by its number of people),
#'   rather than the curve at average covariates; refused with `at`, and when
#'   the people have too many different combinations to write as one
#'   formula (round or group a continuous covariate).
#' @param knots For spline curves, the times of their internal knots, in the
#'   unit of the data, increasing and between the first and the last event
#'   times (item 134); every spline curve asked for must have that many knots.
#'   By default the knots are flexsurvspline's, at quantiles of the log event
#'   times.
#' @param weights The name of a column of case weights, numbers of at least
#'   0, such as weights from matching to another population (item 122): each
#'   person's contribution to the likelihood counts their weight times. The
#'   log-likelihood, AIC and BIC are then those of the weighted likelihood,
#'   for comparing curves fitted with the same weights, and the Kaplan-Meier
#'   curve and the data's hazard in the plots are weighted too.
#' @param entry The name of a column of entry times, for left-truncated
#'   (delayed entry) data, such as people who join a registry some time after
#'   diagnosis (item 122): each person is counted only from their entry time,
#'   which must be before their time, by dividing their contribution by their
#'   survival at entry; the Kaplan-Meier curve, the numbers at risk and the
#'   data's hazard count them from it too.
#' @param robust `TRUE` for robust (sandwich) standard errors and
#'   correlations of the parameters, from each person's score; by default
#'   `TRUE` with `weights`, as the weights are not counts of people, and
#'   `FALSE` otherwise.
#' @param at The covariates' values of the curves' formulas: a list or a data
#'   frame of one row, named by the covariates (also those in
#'   `cure_covariates` and `on_shape`; a number, or a value of a
#'   column of values); by default the data's means, and for a column of values
#'   the share of each value, so that each group's curve is that of its
#'   average covariates.
#' @param x,object Curves from `pex_fit_survival()`.
#' @param max_time Longest time of the plot, in the unit of the data; by
#'   default the longest time in the data.
#' @param type The plot: `"survival"`, the fitted curves over the Kaplan-Meier
#'   curve; `"hazard"`, the hazard of each fitted curve (per unit of the data's
#'   times) over the data's hazard, the events divided by the time at risk in
#'   intervals with equal numbers of events (an interval per 10 events, from 1
#'   to 10 intervals); or `"cloglog"`, the Kaplan-Meier cumulative hazard of
#'   each group against time, both on log scales, as survival's
#'   `plot.survfit(fun = "cloglog")`; `"residuals"`, each curve's
#'   Nelson-Aalen cumulative hazard of its Cox-Snell residuals against them,
#'   which follows the line of equality when the curve suits the data
#'   ([pex_fit_residuals()]); or `"hazard_ratio"`, for curves fitted to
#'   groups, each group's hazard ratio against the first over time from each
#'   curve, with the data's in three intervals with equal numbers of events
#'   (item 119). The shape of a curve's hazard carries on
#'   beyond the data and decides the extrapolation. On the log cumulative hazard
#'   plot, parallel lines suggest that one curve with a group effect suits the
#'   groups, and straight lines suggest a Weibull curve (NICE DSU TSD 14); it
#'   shows the data only, and `max_time` is not used, unless `fitted = TRUE`
#'   (one panel per group with the curves). The vertical axis of the
#'   hazard plot runs to twice the data's largest hazard: a curve whose hazard
#'   rises higher, or is infinite at time 0 (a shape below 1), leaves the top
#'   of the plot.
#' @param at_risk For `type = "survival"`, `TRUE` (the default) writes the
#'   number of people at risk at each time on the axis under each group's
#'   panel: those whose time is at least that time.
#' @param smooth For `type = "hazard"`, `TRUE` draws the data's hazard
#'   smoothed with a kernel instead of in intervals: the Nelson-Aalen
#'   estimate's increments smoothed with the Epanechnikov kernel, with
#'   Mueller and Wang's boundary kernels near time 0 and the group's last
#'   time (negative values there taken as 0), from time 0 to the last time
#'   at which 10 people are at risk (the group's last time with fewer than
#'   20 people).
#' @param bandwidth For `smooth = TRUE`, the kernel's half-width in the
#'   unit of the data; by default a quarter of each group's last time, times
#'   (8 / E)^(1/5) for its E events. A wider kernel gives a smoother hazard.
#' @param average A curve from [pex_average_curves()] to draw too, dashed, as
#'   survival, hazard (from its survival) or cumulative hazard.
#' @param general The general population's survival from
#'   [pex_general_survival()], drawn dotted on the survival and hazard plots
#'   from the data's time 0 (item 160): a fitted curve should not stay above
#'   it, nor its hazard below it, unless the patients can live longer than
#'   the population.
#' @param fitted For `type = "cloglog"`, `TRUE` draws a panel per group with
#'   the cumulative hazard of each curve in `distributions`, -log S(t), over
#'   the Kaplan-Meier curve's, to `max_time`, both axes on log scales: a
#'   Weibull curve is a straight line, and the curve whose line follows the
#'   data's suits them. The vertical axis runs to 4 times the data's largest
#'   cumulative hazard.
#' @param ... Not used.
#'
#' @return `pex_fit_survival()` returns a `pex_survival_fits` object: a list of
#'   the curves that converged, named by distribution, each a
#'   `pex_survival_fit` (see [pex_survival_fit()]) whose `statistics` hold the
#'   number of people and events, the log-likelihood, the AIC and the BIC
#'   counting people (`bic`, as flexsurv's `BIC()`) and events (`bic_events`;
#'   D75), and
#'   whose `cure_fraction`, for a cure model, holds the cure fraction of each
#'   group with its 95% interval.
#'   `summary()` returns a data frame with a row per distribution, sorted by
#'   AIC with the curves that did not converge last. `plot()` draws a panel
#'   per group with its Kaplan-Meier curve and the fitted curves, or their
#'   hazards, or one panel of the groups' log cumulative hazards, and returns
#'   `x` invisibly.
#' @seealso [pex_survival_fit()] for curves fitted with flexsurv or
#'   flexsurvcure, [pex_add_survival_fit()], [pex_compare_observed()].
#' @references
#' Amdahl J. flexsurvcure: flexible parametric cure models. R package version
#' 1.3.3; 2025.
#'
#' Jackson C. flexsurv: a platform for parametric survival modeling in R.
#' *Journal of Statistical Software*. 2016;70(8):1-33.
#'
#' Lambert PC, Thompson JR, Weston CL, Dickman PW. Estimating and modeling the
#' cure fraction in population-based cancer survival analysis.
#' *Biostatistics*. 2007;8(3):576-594.
#'
#' Latimer N. *NICE DSU Technical Support Document 14: survival analysis for
#' economic evaluations alongside clinical trials - extrapolation with
#' patient-level data*. 2011 (updated 2013).
#'
#' Royston P, Parmar MKB. Flexible parametric proportional-hazards and
#' proportional-odds models for censored survival data, with application to
#' prognostic modelling and estimation of treatment effects. *Statistics in
#' Medicine*. 2002;21(15):2175-2197.
#'
#' Rutherford MJ, Lambert PC, Sweeting MJ, et al. *NICE DSU Technical Support
#' Document 21: flexible methods for survival analysis*. 2020.
#' @export
#'
#' @examplesIf requireNamespace("flexsurv", quietly = TRUE)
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
#'
#' # Mixture cure models: each group's cure fraction with its 95% interval
#' cure_fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs",
#'                               group = "group", cure = "mixture")
#' cure_fits
#' cure_fits$lognormal$cure_fraction
#'
#' # Spline curves with 1 and 2 internal knots on the hazard scale
#' splines <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs",
#'                             group = "group",
#'                             distributions = c("weibull", "spline_1",
#'                                               "spline_2"))
#' summary(splines)
#' plot(splines, max_time = 15, type = "hazard")
pex_fit_survival <- function(data, time, event, name, group = NULL,
                             distributions = .pex_mle_default, unit = "years",
                             clock = "time", cure = "none", covariates = NULL, at = NULL,
                             external = NULL, background = NULL, standardize = FALSE,
                             knots = NULL, weights = NULL, entry = NULL, robust = NULL,
                             link = "logistic", cure_covariates = NULL, on_shape = NULL,
                             time_upper = NULL, fixed = NULL, start = NULL, truncation = NULL,
                             custom = NULL, bayes = NULL) {
  fn <- "pex_fit_survival"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!is.data.frame(data)) refuse("'data' must be a data frame.")
  .pex_check_curve_args(name, unit, clock, fn)
  if (!is.character(cure) || length(cure) != 1L || is.na(cure) ||
      !cure %in% c("none", "mixture", "non_mixture")) {
    refuse("'cure' must be \"none\", \"mixture\" or \"non_mixture\".")
  }
  if (!is.character(link) || length(link) != 1L || is.na(link) ||
      !link %in% c("logistic", "loglog", "probit")) {
    refuse("'link' must be \"logistic\", \"loglog\" or \"probit\".")
  }
  if (cure == "none" && link != "logistic") {
    refuse("'link' is the link of a cure model's cure fraction: choose a cure model in 'cure'.")
  }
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
  bad <- which(!is.finite(t) | t < 0 | (t == 0 & is.null(time_upper)))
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
  # Interval-censored events (E21): an event seen only between two times, the
  # last time without it (`time`, which may be 0) and the first time with it
  # (`time_upper`); a missing upper time, or one equal to the time, is an
  # exact time.
  upper_t <- NULL
  is_int <- rep(FALSE, n)
  if (!is.null(time_upper)) {
    if (!is.character(time_upper) || length(time_upper) != 1L || is.na(time_upper)) {
      refuse("'time_upper' must be the name of a column of 'data'.")
    }
    if (!time_upper %in% names(data)) refuse("'data' has no column ", .pex_q(time_upper), ".")
    upper_t <- data[[time_upper]]
    if (!is.numeric(upper_t)) refuse(.pex_q(time_upper), " must hold numbers.")
    is_int <- d == 1 & !is.na(upper_t) & upper_t != t
    bad <- which(is_int & !(is.finite(upper_t) & upper_t > t))
    if (length(bad) > 0L) {
      refuse("row ", bad[1L], ": the upper time ", format(upper_t[bad[1L]]), " is not after ",
             "the time ", format(t[bad[1L]]), "; an interval-censored event happens between ",
             "the time and a later upper time.")
    }
    bad <- which(t == 0 & !is_int)
    if (length(bad) > 0L) {
      refuse("row ", bad[1L], " of ", .pex_q(time), " is 0, but times must be numbers above ",
             "0, other than the start of an interval-censored event's interval.")
    }
    if (any(is_int) && !is.null(background)) {
      refuse("interval-censored events take no background hazards: fit them without ",
             "'background'.")
    }
  }
  int_rows <- which(is_int)
  # The times the starting values and the plots take: each interval's middle.
  t_mid <- t
  t_mid[int_rows] <- (t[int_rows] + upper_t[int_rows]) / 2
  # Case weights and delayed entry (item 122).
  wv <- NULL
  if (!is.null(weights)) {
    wv <- column("weights", weights)
    if (!is.numeric(wv) || any(!is.finite(wv)) || any(wv < 0)) {
      refuse(.pex_q(weights), " must hold weights, numbers of at least 0.")
    }
    if (!any(wv[d == 1] > 0)) refuse("every event has the weight 0, so no curve can be fitted.")
  }
  entry_t <- NULL
  if (!is.null(entry)) {
    entry_t <- column("entry", entry)
    if (!is.numeric(entry_t) || any(!is.finite(entry_t)) || any(entry_t < 0)) {
      refuse(.pex_q(entry), " must hold entry times, numbers of at least 0.")
    }
    bad <- which(entry_t >= t)
    if (length(bad) > 0L) {
      refuse("row ", bad[1L], ": the entry time ", format(entry_t[bad[1L]]), " is not before ",
             "the time ", format(t[bad[1L]]), "; each person enters before their event or ",
             "censoring.")
    }
  }
  # Right truncation (item 211): a person is in the data only because the
  # event happened by their truncation time, so their contribution is
  # divided by the chance of that, F(R) = 1 - S(R).
  trunc_t <- NULL
  if (!is.null(truncation)) {
    trunc_t <- column("truncation", truncation)
    if (!is.numeric(trunc_t) || any(is.na(trunc_t)) || any(trunc_t <= 0)) {
      refuse(.pex_q(truncation), " must hold truncation times, numbers above 0 (Inf for none).")
    }
    bad <- which(trunc_t < t)
    if (length(bad) > 0L) {
      refuse("row ", bad[1L], ": the truncation time ", format(trunc_t[bad[1L]]), " is before ",
             "the time ", format(t[bad[1L]]), "; each person's time is at or before it.")
    }
  }
  bayes <- .pex_bayes_settings(bayes, fn)
  if (!is.null(bayes) && !is.null(wv)) {
    refuse("a Bayesian fit takes no 'weights': a weighted likelihood gives no posterior.")
  }
  if (is.null(robust)) robust <- !is.null(wv)
  if (!isTRUE(robust) && !isFALSE(robust)) refuse("'robust' must be NULL, TRUE or FALSE.")
  ent <- if (is.null(entry_t)) integer(0) else which(entry_t > 0)
  trn <- if (is.null(trunc_t)) integer(0) else which(is.finite(trunc_t))
  weighted <- !is.null(wv) || length(ent) > 0L || length(int_rows) > 0L || length(trn) > 0L
  w_all <- if (is.null(wv)) rep(1, n) else wv
  levels <- NULL
  gi <- rep(1L, n)
  if (!is.null(group)) {
    g <- column("group", group)
    # Labels that are not UTF-8, as read from a spreadsheet saved on Windows,
    # are read by .pex_utf8(); a factor's levels keep their order.
    if (is.factor(g)) levels(g) <- .pex_utf8(levels(g)) else if (is.character(g)) g <- .pex_utf8(g)
    # The groups' labels are a column of the formulas, beside these.
    if (group %in% c("survival", "probability", "cure_fraction")) {
      refuse("the group column ", .pex_q(group), " has the name of a column that holds the ",
             "formulas: rename it in the data.")
    }
    # So are they a column of a cure model's cure fractions, beside their
    # estimates and intervals.
    if (cure != "none" && group %in% c("estimate", "lower", "upper")) {
      refuse("the group column ", .pex_q(group), " has the name of a column of the element ",
             "'cure_fraction', which holds each group's cure fraction with its 95% interval: ",
             "rename it in the data.")
    }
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
  # Distributions of one's own (item 210) join the built-in ones here: these
  # copies of the tables shadow the package's within this call.
  custom <- .pex_custom_list(custom, fn)
  if (length(custom) > 0L) {
    .pex_mle_dists <- c(.pex_mle_dists, lapply(custom, function(d) {
      list(pars = d$pars, log_scale = d$positive, location = d$location)
    }))
    .pex_mle_logfs <- c(.pex_mle_logfs, lapply(custom, .pex_custom_logfs))
    .pex_mle_fit_order <- c(.pex_mle_fit_order, names(custom))
    if (is.null(distributions)) distributions <- character(0)
    if (is.character(distributions)) {
      distributions <- c(distributions, setdiff(names(custom), distributions))
    }
  }
  if (!is.character(distributions) || length(distributions) == 0L || anyNA(distributions)) {
    refuse("'distributions' must name one or more of ",
           paste(.pex_q(names(.pex_mle_dists)), collapse = ", "), ", or spline curves such ",
           "as 'spline_2', 'spline_odds_2' or 'spline_normal_2' (1 to 5 internal knots).")
  }
  fit_names <- c(names(.pex_mle_dists), .pex_spline_fits)
  unknown <- setdiff(distributions, fit_names)
  if (length(unknown) > 0L) {
    refuse(.pex_q(unknown[1L]), " is not a distribution pex_fit_survival() fits: use ",
           paste(.pex_q(names(.pex_mle_dists)), collapse = ", "), ", or a spline curve such ",
           "as 'spline_2', 'spline_odds_2' or 'spline_normal_2' (1 to 5 internal knots).")
  }
  twice <- distributions[duplicated(distributions)]
  if (length(twice) > 0L) refuse(.pex_q(twice[1L]), " is listed twice in 'distributions'.")
  distributions <- intersect(fit_names, distributions)
  splines <- intersect(.pex_spline_fits, distributions)
  if (cure != "none" && length(splines) > 0L) {
    refuse("spline curves have no cure model: fit them with cure = \"none\".")
  }
  if (length(splines) > 0L && !is.null(on_shape)) {
    refuse("spline curves take effects on gamma0 only: fit them without 'on_shape'.")
  }
  if (length(splines) > 0L && length(trn) > 0L) {
    refuse("spline curves take no right-truncated data: fit them without 'truncation'.")
  }
  if (length(splines) > 0L && length(int_rows) > 0L) {
    refuse("spline curves take no interval-censored events: fit them without 'time_upper'.")
  }
  if (length(splines) > 0L && (!is.null(fixed) || !is.null(start))) {
    refuse("spline curves take no 'fixed' or 'start' values: leave them out for spline curves.")
  }
  # Values held fixed and starting values (E24): named numbers.
  named_values <- function(arg, x) {
    if (is.null(x)) return(NULL)
    if (is.list(x)) {
      ok <- vapply(x, \(e) is.numeric(e) && length(e) == 1L, logical(1))
      if (!all(ok)) refuse("'", arg, "' must be a named list of numbers, such as list(shape = 1).")
      x <- unlist(x)
    }
    if (!is.numeric(x) || length(x) == 0L || is.null(names(x)) || any(!nzchar(names(x))) ||
        anyDuplicated(names(x)) || any(!is.finite(x))) {
      refuse("'", arg, "' must be a named list of numbers, such as list(shape = 1).")
    }
    x
  }
  fixed <- named_values("fixed", fixed)
  start <- named_values("start", start)
  if (!is.null(knots)) {
    if (!is.numeric(knots) || length(knots) < 1L || length(knots) > 5L ||
        any(!is.finite(knots)) || any(knots <= 0) || any(diff(knots) <= 0)) {
      refuse("'knots' must be NULL or 1 to 5 increasing times above 0, in the unit of the ",
             "data.")
    }
    if (length(splines) == 0L) {
      refuse("'knots' places the internal knots of spline curves: ask for one in ",
             "'distributions', such as \"spline_", length(knots), "\".")
    }
    n_knots <- as.integer(sub("^.*_", "", splines))
    if (any(n_knots != length(knots))) {
      wrong <- which(n_knots != length(knots))[1L]
      refuse(.pex_q(splines[wrong]), " has ", n_knots[wrong], " internal knot",
             if (n_knots[wrong] > 1L) "s", " but 'knots' gives ", length(knots), ".")
    }
    if (min(knots) <= min(t[d == 1]) || max(knots) >= max(t[d == 1])) {
      refuse("'knots' must lie between the first and the last event times (",
             format(signif(min(t[d == 1]), 4)), " and ", format(signif(max(t[d == 1]), 4)),
             ").")
    }
  }

  # Interval-censored people are neither events nor censored here: their
  # contributions replace whatever these give them (.pex_interval_loglik()).
  t_fit <- t
  t_fit[int_rows] <- upper_t[int_rows]
  dat <- list(t = t_fit, lt = log(t_fit), ev = which(d == 1 & !is_int), ce = which(d == 0))
  coefs <- if (is.null(levels)) character(0) else paste0(group, levels[-1L])
  n_coef <- length(coefs)
  # Covariates (D300): a column of the design for each number and for each
  # value but the first of the others, centred for the fit; the estimates go
  # back to the raw columns below.
  # Columns acting on the cure fraction (E16) and on the shape (E19), one
  # design for all of them; `loc_cols`, `cure_cols` and `sh_cols` are the
  # design's columns each acts with.
  if (!is.null(cure_covariates)) {
    if (cure == "none") {
      refuse("'cure_covariates' act on a cure model's cure fraction: choose a cure model in ",
             "'cure'.")
    }
    if (!is.character(cure_covariates) || anyNA(cure_covariates) ||
        anyDuplicated(cure_covariates)) {
      refuse("'cure_covariates' must be names of columns of 'data', each once.")
    }
    if (!is.null(group) && group %in% cure_covariates) {
      refuse(.pex_q(group), " is the group column, which acts on the cure fraction already: ",
             "leave it out of 'cure_covariates'.")
    }
  }
  if (!is.null(on_shape) &&
      (!is.character(on_shape) || anyNA(on_shape) || anyDuplicated(on_shape))) {
    refuse("'on_shape' must be names of columns of 'data', each once.")
  }
  group_on_shape <- !is.null(group) && group %in% on_shape
  shape_columns <- setdiff(on_shape, group)
  design_columns <- unique(c(covariates, cure_covariates, shape_columns))
  z <- .pex_covariate_design(data, if (length(design_columns) > 0L) design_columns, group, at,
                             fn)
  loc_cols <- which(z$source %in% covariates)
  cure_cols <- which(z$source %in% cure_covariates)
  sh_cols <- which(z$source %in% shape_columns)
  n_cov <- length(loc_cols)
  n_cc <- length(cure_cols)
  n_sc <- length(sh_cols)
  n_sg <- if (group_on_shape) n_coef else 0L
  # Standardised curves (L42, as D219): each group's curve is the mean of
  # the curves of every person's covariates.
  if (!isTRUE(standardize) && !isFALSE(standardize)) {
    refuse("'standardize' must be TRUE or FALSE.")
  }
  if (standardize && ncol(z$x) == 0L) {
    refuse("'standardize' needs 'covariates': without them each curve is the same for ",
           "everyone.")
  }
  if (standardize && !is.null(at)) {
    refuse("a standardised curve takes every person's covariates: leave out 'at'.")
  }
  if (standardize && !is.null(wv)) {
    refuse("standardised curves take every person once: fit them without 'weights'.")
  }
  combos <- NULL
  if (standardize) {
    key <- do.call(paste, c(lapply(seq_len(ncol(z$x)), \(j) format(z$x[, j], digits = 15)),
                            sep = "\r"))
    first <- !duplicated(key)
    combos <- list(x = z$x[first, , drop = FALSE],
                   count = tabulate(match(key, key[first]), sum(first)))
    n_groups <- if (is.null(levels)) 1L else length(levels)
    if (sum(first) > .pex_max_standard_patterns) {
      .pex_standard_refuse(fn, sum(first), 1L, 1L)
    }
  }
  zc <- sweep(z$x, 2L, z$means)
  z_loc <- zc[, loc_cols, drop = FALSE]
  z_cure <- zc[, cure_cols, drop = FALSE]
  z_shape <- zc[, sh_cols, drop = FALSE]
  at_c <- z$at - z$means
  ext <- .pex_external_survival(external, levels, fn)
  # Relative survival (D302): each person's background hazard at their time.
  log_bh <- NULL
  if (!is.null(background)) {
    bh <- column("background", background)
    if (!is.numeric(bh) || any(!is.finite(bh)) || any(bh < 0)) {
      refuse(.pex_q(background), " must hold hazards, numbers of at least 0.")
    }
    if (length(intersect(.pex_spline_fits, distributions)) > 0L) {
      refuse("spline curves take no background hazards: fit them without 'background'.")
    }
    log_bh <- log(bh[dat$ev])
  }
  if (!is.null(ext) && length(intersect(.pex_spline_fits, distributions)) > 0L) {
    refuse("spline curves take no external survival: fit them without 'external'.")
  }
  # A non-mixture cure fit needs each distribution's log survival at every
  # time, the others at the censored times.
  s_rows <- if (cure == "non_mixture" || !is.null(background)) seq_len(n) else dat$ce
  # The fits that start the requested ones are fitted too.
  spline_helpers <- sub("_[0-9]$", "", splines)
  needed <- c(distributions, unname(.pex_spline_sources[unique(spline_helpers)]))
  repeat {
    more <- setdiff(unlist(.pex_mle_starts[needed]), needed)
    if (length(more) == 0L) break
    needed <- c(needed, more)
  }
  # The names of a fit's estimates in the order it estimates them (E24): the
  # parameters, the coefficients on the location (of the groups, then of the
  # covariates), for a cure model the cure fraction theta and the
  # coefficients on it, and the coefficients on the shape, written as the
  # curve's parameter names end.
  fit_names_of <- function(dist) {
    spec <- .pex_mle_dists[[dist]]
    on_loc <- c(coefs, colnames(z$x)[loc_cols])
    if (cure != "none") on_loc <- paste0(spec$location, "(", on_loc, ")")
    anc <- .pex_mle_shape[dist]
    c(spec$pars, on_loc,
      if (cure != "none") c("theta", coefs, colnames(z$x)[cure_cols]),
      if (!is.na(anc)) paste0(anc, "(", c(if (group_on_shape) coefs,
                                          colnames(z$x)[sh_cols]), ")"))
  }
  for (dist in setdiff(distributions, splines)) {
    for (arg in c("fixed", "start")) {
      given <- names(list(fixed = fixed, start = start)[[arg]])
      unknown <- setdiff(given, fit_names_of(dist))
      if (length(unknown) > 0L) {
        refuse(.pex_q(unknown[1L]), " in '", arg, "' is not an estimate of the ", dist,
               " curve, whose estimates are ", paste(.pex_q(fit_names_of(dist)), collapse = ", "),
               ".")
      }
    }
    # A parameter that centred covariates act on is estimated at their means,
    # so it cannot be held at a value of the raw scale.
    held <- c(if (n_cov > 0L) .pex_mle_dists[[dist]]$location,
              if (n_sc > 0L) .pex_mle_shape[dist], if (n_cc > 0L) "theta")
    held <- intersect(held, names(fixed))
    if (length(held) > 0L) {
      refuse("'fixed' cannot hold ", .pex_q(held[1L]), " while covariates act on it: their ",
             "values move it.")
    }
  }
  # The poly-Weibull is fitted to one set of data without groups, covariates
  # or cure (item 209); a distribution of one's own takes groups and
  # covariates but no cure, effects on its shape, background hazards or
  # external survival (item 210).
  poly_note <- ""
  poly_parts <- c(group = n_coef > 0L, covariates = n_cov > 0L, cure = cure != "none",
                  on_shape = !is.null(on_shape), background = !is.null(background),
                  external = !is.null(ext))
  if ("polyweibull" %in% distributions && any(poly_parts)) {
    poly_note <- paste0("not fitted: the poly-Weibull takes no '", names(which(poly_parts))[1L],
                        "'; fit it to each group's rows alone")
  }
  own_parts <- poly_parts[c("cure", "on_shape", "background", "external")]
  own_note <- if (any(own_parts)) {
    paste0("not fitted: a distribution of your own takes no '", names(which(own_parts))[1L], "'")
  } else {
    ""
  }
  fits <- list()
  for (dist in intersect(.pex_mle_fit_order, needed)) {
    spec <- .pex_mle_dists[[dist]]
    k <- length(spec$pars)
    loc <- match(spec$location, spec$pars)
    logfs <- .pex_mle_logfs[[dist]]
    # The positions of the estimates after the parameters (E16, E19).
    anc_name <- unname(.pex_mle_shape[dist])
    anc <- match(anc_name, spec$pars)
    n_cure <- if (cure != "none") 1L + n_coef + n_cc else 0L
    i_lg <- k + seq_len(n_coef)
    i_lc <- k + n_coef + seq_len(n_cov)
    i_cure <- k + n_coef + n_cov + seq_len(n_cure)
    i_sg <- k + n_coef + n_cov + n_cure + seq_len(if (is.na(anc)) 0L else n_sg)
    i_sc <- k + n_coef + n_cov + n_cure + length(i_sg) + seq_len(if (is.na(anc)) 0L else n_sc)
    best <- Inf
    best_low <- integer(0)
    # The generalised F's best log P so far (item 141).
    best_genf <- Inf
    best_log_p <- 0
    pars_of <- function(theta) {
      lin <- lapply(theta[seq_len(k)], rep_len, n)
      # The reference group has no coefficient.
      lin[[loc]] <- lin[[loc]] + c(0, theta[i_lg])[gi]
      if (n_cov > 0L) lin[[loc]] <- lin[[loc]] + drop(z_loc %*% theta[i_lc])
      # Effects on the shape (E19).
      if (length(i_sg) > 0L) lin[[anc]] <- lin[[anc]] + c(0, theta[i_sg])[gi]
      if (length(i_sc) > 0L) lin[[anc]] <- lin[[anc]] + drop(z_shape %*% theta[i_sc])
      p <- lapply(seq_len(k), function(j) if (spec$log_scale[j]) exp(lin[[j]]) else lin[[j]])
      names(p) <- spec$pars
      # A cure fit's estimates after the location's: the first group's cure
      # fraction on its link's scale, the other groups' coefficients on it and
      # the cure covariates' (E16). `eta` is each person's logit of the cure
      # fraction, whatever the link.
      eta <- NULL
      eta_groups <- NULL
      if (cure != "none") {
        on_cure <- theta[i_cure]
        # Each group's at the covariates' means, which the fit's floor of the
        # cure fraction watches (D111).
        lp_groups <- on_cure[1L] + c(0, on_cure[1L + seq_len(n_coef)])
        lp <- lp_groups[gi]
        if (n_cc > 0L) lp <- lp + drop(z_cure %*% on_cure[1L + n_coef + seq_len(n_cc)])
        eta <- .pex_cure_logit(lp, link)
        eta_groups <- .pex_cure_logit(lp_groups, link)
      }
      list(p = p, eta = eta, eta_groups = eta_groups)
    }
    # Each person's contribution, an interval-censored person's from the
    # survival at both ends of their interval (E21), less their log survival
    # at entry (item 122).
    person_of <- function(p, eta) {
      v <- .pex_person_loglik(logfs(p, dat, s_rows), eta, dat, cure, log_bh, n)
      if (length(int_rows) > 0L) {
        v[int_rows] <- .pex_interval_loglik(logfs, p, eta, int_rows, t[int_rows],
                                            upper_t[int_rows], cure)
      }
      if (length(ent) > 0L) {
        v[ent] <- v[ent] - .pex_entry_logS(logfs, p, eta, ent, entry_t[ent], cure)
      }
      if (length(trn) > 0L) {
        ls <- .pex_entry_logS(logfs, p, eta, trn, trunc_t[trn], cure)
        v[trn] <- v[trn] - log(-expm1(ls))
      }
      v
    }
    person <- function(theta) {
      q <- pars_of(theta)
      suppressWarnings(person_of(q$p, q$eta))
    }
    nll <- function(theta) {
      q <- pars_of(theta)
      p <- q$p
      eta <- q$eta
      # Values the optimiser tries far from the maximum can make pgamma() and
      # others warn; they give an infinite value, which the optimiser avoids.
      v <- if (weighted) {
        -sum(w_all * suppressWarnings(person_of(p, eta)))
      } else {
        -suppressWarnings(.pex_cure_loglik(logfs(p, dat, s_rows), eta, dat, cure, log_bh))
      }
      if (!is.null(ext)) v <- v + penalty(theta)
      if (!is.finite(v)) return(Inf)
      if (dist == "genf" && v < best_genf) {
        best_genf <<- v
        best_log_p <<- theta[4L]
      }
      # Where the likelihood keeps rising as a cure fraction falls towards 0,
      # there is no maximum. The groups whose cure fraction is below 0.0001 at
      # the best value decide the fit at the end, so that a trial step past
      # 0.0001 stops nothing; the fit stops early, to save the optimiser's
      # crawl, once the best value has a cure fraction below 1e-8, from where
      # it does not come back (D111).
      if (cure != "none" && v < best) {
        best <<- v
        best_low <<- which(q$eta_groups < stats::qlogis(1e-4))
        if (any(q$eta_groups < stats::qlogis(1e-8))) {
          signalCondition(structure(class = c("pex_cure_floor", "condition"),
                                    list(message = "", call = NULL)))
        }
      }
      v
    }
    # The external survival's normal terms (D301): each row's curve at its
    # time, for its group at the covariates' values `at`.
    penalty <- function(theta) {
      m <- length(ext$time)
      lin <- lapply(theta[seq_len(k)], rep_len, m)
      lin[[loc]] <- lin[[loc]] + c(0, theta[i_lg])[ext$gi] + sum(at_c[loc_cols] * theta[i_lc])
      if (length(i_sg) > 0L) lin[[anc]] <- lin[[anc]] + c(0, theta[i_sg])[ext$gi]
      if (length(i_sc) > 0L) lin[[anc]] <- lin[[anc]] + sum(at_c[sh_cols] * theta[i_sc])
      pe <- lapply(seq_len(k), function(j) if (spec$log_scale[j]) exp(lin[[j]]) else lin[[j]])
      names(pe) <- spec$pars
      su <- exp(suppressWarnings(logfs(pe, ext$dat, seq_len(m))$S))
      if (cure != "none") {
        on_cure <- theta[i_cure]
        lp <- on_cure[1L] + c(0, on_cure[1L + seq_len(n_coef)])[ext$gi] +
          sum(at_c[cure_cols] * on_cure[1L + n_coef + seq_len(n_cc)])
        cured <- .pex_cure_links[[link]]$inverse_value(lp)
        su <- if (cure == "mixture") cured + (1 - cured) * su else cured^(1 - su)
      }
      0.5 * sum(((su - ext$survival) / ext$se)^2)
    }
    theta0 <- if (dist %in% names(custom)) {
      .pex_custom_start(custom[[dist]], n_coef + n_cov)
    } else {
      .pex_mle_start(dist, fits, t_mid, d, gi, n_coef, cure != "none", n_cov, link = link,
                     n_cure_cov = n_cc, n_shape = length(i_sg) + length(i_sc))
    }
    # Starting values and values held fixed (E24); the optimiser moves the
    # others.
    # Only the curves asked for take them, not those fitted to start them.
    names_here <- fit_names_of(dist)
    own <- dist %in% distributions
    given <- .pex_fit_values(if (own) start, "start", names_here, spec, link, dist, fn)
    theta0[given$idx] <- given$value
    held <- .pex_fit_values(if (own) fixed, "fixed", names_here, spec, link, dist, fn)
    theta0[held$idx] <- held$value
    free <- setdiff(seq_along(theta0), held$idx)
    full <- function(x) {
      out <- theta0
      out[free] <- x
      out
    }
    starts <- list(theta0)
    if (dist == "polyweibull") {
      weibull <- if (isTRUE(fits$weibull$converged)) fits$weibull$theta[1:2]
      starts <- .pex_polyweibull_starts(theta0, weibull, stats::median(t_mid), held$idx)
    }
    fit <- list(converged = FALSE)
    for (s0 in starts) {
      f <- tryCatch(.pex_mle(\(x) nll(full(x)), s0[free]),
                    pex_cure_floor = \(e) list(converged = FALSE))
      better <- isTRUE(f$converged) &&
        (!isTRUE(fit$converged) || f$log_likelihood > fit$log_likelihood)
      if (better || (!isTRUE(fit$converged) && is.null(fit$note))) fit <- f
    }
    if (dist == "polyweibull" && poly_note != "") fit <- list(converged = FALSE, note = poly_note)
    if (dist %in% names(custom) && own_note != "") fit <- list(converged = FALSE, note = own_note)
    if (isTRUE(fit$converged)) {
      if (robust) fit$cov <- .pex_sandwich(\(x) person(full(x)), fit$theta, fit$cov, w_all)
      cv <- matrix(0, length(theta0), length(theta0))
      cv[free, free] <- fit$cov
      fit$cov <- cv
      fit$theta <- full(fit$theta)
      # The component with the smaller shape first, so that the same fit
      # always reads the same (the likelihood is the same either way), unless
      # values are held.
      if (dist == "polyweibull" && length(held$idx) == 0L && fit$theta[1L] > fit$theta[3L]) {
        o <- c(3L, 4L, 1L, 2L)
        fit$theta <- fit$theta[o]
        fit$cov <- fit$cov[o, o]
      }
      # A Bayesian fit (item 147): the posterior from the maximum likelihood
      # fit, for the curves asked for.
      if (!is.null(bayes) && own) {
        fit$bayes <- .pex_bayes_fit(\(x) -nll(full(x)), fit, free, names_here, bayes)
      }
    }
    fit$free <- free
    # A generalised F whose likelihood keeps rising as P falls to 0 has no
    # maximum: it tends to the generalised gamma (item 141).
    if (dist == "genf" && !isTRUE(fit$converged) && best_log_p < log(1e-3)) {
      fit$note <- paste0("did not converge: its P falls towards 0, where the generalised F is ",
                         "the generalised gamma, which fits the data as well; use \"gengamma\"")
    }
    # The log-likelihood of the data alone, at the estimates that also fit the
    # external survival.
    if (!is.null(ext) && isTRUE(fit$converged)) {
      fit$log_likelihood <- fit$log_likelihood + penalty(fit$theta)
    }
    if (length(best_low) > 0L) {
      fit <- list(converged = FALSE, note = .pex_cure_floor_note(levels, best_low))
    }
    fits[[dist]] <- fit
  }
  # Royston-Parmar splines (D112), with flexsurvspline's knots: the smallest
  # and largest log event times, and the log event times' quantiles at equal
  # steps of probability between them, as flexsurvspline writes them.
  scales <- c(spline = "hazard", spline_odds = "odds", spline_normal = "normal")
  X <- if (n_coef > 0L) outer(gi, seq_len(n_coef) + 1L, "==") * 1 else matrix(0, n, 0L)
  X <- cbind(X, zc)
  log_events <- dat$lt[dat$ev]
  for (i in seq_along(splines)) {
    k <- as.integer(sub("^.*_", "", splines[i]))
    probs <- seq(0, 1, length.out = k + 2L)[-c(1L, k + 2L)]
    inner <- if (!is.null(knots)) {
      log(knots)
    } else if (!is.null(wv)) {
      # Weighted quantiles as flexsurvspline's quantile_weighted() (flexsurv,
      # Christopher Jackson, GPL (>= 2)): each log event time repeated
      # round(E * 100 * w / sum(w)) times (item 122).
      we <- wv[dat$ev]
      reps <- round(length(log_events) * 100 * we / sum(we))
      stats::quantile(rep(log_events, reps), probs, names = FALSE)
    } else {
      stats::quantile(log_events, probs, names = FALSE)
    }
    spline_knots <- c(min(log_events), inner, max(log_events))
    fit <- list(converged = FALSE,
                note = paste0("cannot be fitted: two of its knots coincide, as the data have ",
                              "too few distinct event times for ", k, " internal knot",
                              if (k > 1L) "s"))
    if (all(diff(spline_knots) > 0)) {
      basis <- .pex_spline_basis(dat$lt, spline_knots)
      entry_b <- if (length(ent) > 0L) {
        list(rows = ent, B = cbind(.pex_spline_basis(log(entry_t[ent]), spline_knots)$B,
                                   X[ent, , drop = FALSE]))
      }
      lik <- .pex_spline_nll(scales[[spline_helpers[i]]], basis$B, basis$D, X, dat, w = wv,
                             entry = entry_b)
      start <- .pex_spline_start(spline_helpers[i], fits, t, d, gi, n_coef, k, n_cov)
      # BFGS works on each estimate times the spread of its basis column, as
      # the cubic columns of log time in days reach the hundreds.
      spread <- c(1, 1, apply(basis$B[, -(1:2), drop = FALSE], 2L, stats::sd), rep(1, n_coef),
                  apply(zc, 2L, stats::sd))
      spread[!(spread > 0)] <- 1
      fit <- .pex_mle(lik$value, start, lik$gradient, lik$hessian, parscale = 1 / spread)
      if (robust && isTRUE(fit$converged)) {
        fit$cov <- .pex_sandwich(lik$person, fit$theta, fit$cov, w_all)
      }
      rise <- if (fit$converged) .pex_spline_rise(fit$theta[seq_len(k + 2L)], spline_knots)
      if (!is.null(rise)) {
        times <- vapply(exp(rise), \(v) format(signif(v, 3)), "")
        fit <- list(converged = FALSE,
                    note = paste0("is not a survival curve at its best values: it rises between ",
                                  times[1L], " and ", times[2L], " ", unit, "; fewer internal ",
                                  "knots may suit the data"))
      }
    }
    fit$knots <- spline_knots
    fits[[splines[i]]] <- fit
  }

  cure_spec <- if (cure != "none") list(mixture = cure == "mixture", link = link)
  # The rows of the curves' formulas: one per group, or per group and
  # combination of covariates for standardised curves, with each row's group
  # (its columns of the groups' coefficients) and covariates' values.
  n_groups <- if (is.null(levels)) 1L else length(levels)
  m <- if (is.null(combos)) 1L else nrow(combos$x)
  row_group <- rep(seq_len(n_groups), each = m)
  row_x <- if (is.null(combos)) {
    matrix(z$at, n_groups, ncol(z$x), byrow = TRUE)
  } else {
    combos$x[rep(seq_len(m), n_groups), , drop = FALSE]
  }
  group_x <- diag(n_groups)[row_group, -1L, drop = FALSE]
  row_labels <- if (is.null(levels)) {
    data.frame(row.names = seq_along(row_group))
  } else {
    stats::setNames(data.frame(levels[row_group]), group)
  }
  row.names(row_labels) <- NULL
  per_curve <- lapply(distributions, function(dist) {
    fit <- fits[[dist]]
    spline <- dist %in% splines
    if (spline) {
      helper <- sub("_[0-9]$", "", dist)
      pars <- paste0("gamma", seq_along(fit$knots) - 1L)
      spec <- list(pars = pars, log_scale = rep(FALSE, length(pars)), location = "gamma0")
      label <- .pex_fit_label(helper, NULL, fit$knots)
    } else {
      helper <- dist
      spec <- .pex_mle_dists[[dist]]
      label <- if (dist %in% names(custom)) custom[[dist]]$label else .pex_fit_label(dist, cure_spec)
    }
    n_par <- length(spec$pars)
    anc_name <- if (spline) NA_character_ else unname(.pex_mle_shape[dist])
    n_sh <- if (is.na(anc_name)) 0L else n_sg + n_sc
    n_cure <- if (cure != "none") 1L + n_coef + n_cc else 0L
    n_all <- n_par + n_coef + n_cov + n_cure + n_sh
    n_fixed <- n_all - length(fit$free %||% seq_len(n_all))
    k <- n_all - n_fixed
    row <- data.frame(distribution = dist, label = label,
                      parameters = k, log_likelihood = NA_real_, aic = NA_real_,
                      bic = NA_real_, bic_events = NA_real_, converged = fit$converged,
                      note = fit$note)
    if (!is.null(bayes)) row[c("dic", "rhat", "ess")] <- NA_real_
    if (!fit$converged) return(list(row = row, curve = NULL))
    if (!is.null(fit$bayes)) {
      row$dic <- fit$bayes$dic
      row$rhat <- max(fit$bayes$rhat)
      row$ess <- min(fit$bayes$ess)
    }
    ll <- fit$log_likelihood
    n_events <- length(dat$ev) + length(int_rows)
    statistics <- list(n = n, events = n_events, log_likelihood = ll, aic = -2 * ll + 2 * k,
                       bic = -2 * ll + k * log(n), bic_events = -2 * ll + k * log(n_events))
    kept <- c("log_likelihood", "aic", "bic", "bic_events")
    row[kept] <- statistics[kept]
    # The estimates in the fit's order: the parameters, the coefficients on
    # the location (groups, covariates), the cure fraction and the
    # coefficients on it, then those on the shape. Centring moved the
    # intercepts of the location, the cure fraction and the shape by the
    # covariates' coefficients times their means: back to the raw columns.
    theta <- fit$theta
    v <- fit$cov
    loc <- match(spec$location, spec$pars)
    i_lg <- n_par + seq_len(n_coef)
    i_lc <- n_par + n_coef + seq_len(n_cov)
    i_cure <- n_par + n_coef + n_cov + seq_len(n_cure)
    i_sg <- n_par + n_coef + n_cov + n_cure + seq_len(if (n_sh > 0L) n_sg else 0L)
    i_sc <- n_par + n_coef + n_cov + n_cure + length(i_sg) + seq_len(if (n_sh > 0L) n_sc else 0L)
    a <- diag(length(theta))
    a[loc, i_lc] <- -z$means[loc_cols]
    if (length(i_sc) > 0L) a[match(anc_name, spec$pars), i_sc] <- -z$means[sh_cols]
    if (n_cc > 0L) a[i_cure[1L], i_cure[1L + n_coef + seq_len(n_cc)]] <- -z$means[cure_cols]
    theta <- drop(a %*% theta)
    v <- a %*% v %*% t(a)
    # A Bayesian fit's draws of every estimate, held ones included, on the
    # curve's scale (centring undone, as for the estimates).
    bayes_est <- NULL
    if (!is.null(fit$bayes)) {
      b <- fit$bayes
      nd <- dim(b$chains)[1L]
      nc <- dim(b$chains)[2L]
      full_draws <- matrix(fit$theta, nd * nc, length(fit$theta), byrow = TRUE)
      full_draws[, fit$free] <- matrix(b$chains, ncol = length(fit$free))
      bayes_est <- c(b[c("acceptance", "dic", "p_d", "prior")],
                     list(draws = full_draws %*% t(a), n_draws = nd, n_chains = nc))
    }
    # Each block of coefficients: its estimates, names, the parameter it acts
    # on, the columns of its covariates and its design over the rows.
    cn <- colnames(z$x)
    on_loc <- function(x) if (cure != "none") paste0(spec$location, "(", x, ")") else x
    block <- function(idx, names, owner, column, design) {
      list(idx = idx, names = names, owner = rep(owner, length(idx)), column = column,
           design = design)
    }
    loc_blocks <- list(block(i_lg, on_loc(coefs), spec$location, coefs, group_x),
                       block(i_lc, on_loc(cn[loc_cols]), spec$location, cn[loc_cols],
                             row_x[, loc_cols, drop = FALSE]))
    cure_blocks <- if (cure != "none") {
      list(block(i_cure[1L + seq_len(n_coef)], coefs, "theta", coefs, group_x),
           block(i_cure[1L + n_coef + seq_len(n_cc)], cn[cure_cols], "theta", cn[cure_cols],
                 row_x[, cure_cols, drop = FALSE]))
    }
    shape_blocks <- if (n_sh > 0L) {
      list(block(i_sg, paste0(anc_name, "(", coefs[seq_along(i_sg)], ")"), anc_name,
                 coefs[seq_along(i_sg)], group_x[, seq_along(i_sg), drop = FALSE]),
           block(i_sc, paste0(anc_name, "(", cn[sh_cols], ")"), anc_name, cn[sh_cols],
                 row_x[, sh_cols, drop = FALSE]))
    }
    # flexsurvcure's order for a cure model: theta, the parameters, the
    # coefficients on theta, then the others (D110).
    blocks <- c(cure_blocks, loc_blocks, shape_blocks)
    blocks <- Filter(\(b) length(b$idx) > 0L, blocks)
    first <- if (cure != "none") i_cure[1L]
    ord <- c(first, seq_len(n_par), unlist(lapply(blocks, `[[`, "idx")))
    opt <- which(ord %in% (fit$free %||% seq_along(theta)))
    v <- v[ord, ord, drop = FALSE]
    design <- do.call(cbind, c(list(matrix(0, length(row_group), 0L)),
                               lapply(blocks, `[[`, "design")))
    est <- list(helper = helper,
                pars = c(if (cure != "none") "theta", spec$pars),
                log_scale = c(if (cure != "none") FALSE, spec$log_scale),
                estimates = theta[ord], opt = opt, cov = v[opt, opt, drop = FALSE],
                coefs = unlist(lapply(blocks, `[[`, "names")) %||% character(0),
                patterns = list(labels = row_labels, design = design,
                                owner = unlist(lapply(blocks, `[[`, "owner")) %||% character(0),
                                column = unlist(lapply(blocks, `[[`, "column")) %||%
                                  character(0)),
                knots = fit$knots, statistics = statistics, cure = cure_spec,
                custom = custom[[dist]], label = if (dist %in% names(custom)) label)
    if (!is.null(bayes_est)) {
      bayes_est$draws <- bayes_est$draws[, ord, drop = FALSE]
      est$bayes <- bayes_est
    }
    curve <- .pex_fit_curve(est, name, unit, clock, fn)
    if (!is.null(combos)) {
      labels <- if (is.null(levels)) data.frame(row.names = 1L) else
        stats::setNames(data.frame(levels), group)
      curve <- .pex_standard_curve(curve, list(group = row_group,
                                               count = rep(combos$count, n_groups),
                                               labels = labels, n = nrow(z$x)), clock, fn)
    }
    if (!is.null(background)) curve$curve$relative <- TRUE
    list(row = row, curve = curve)
  })
  table <- do.call(rbind, lapply(per_curve, `[[`, "row"))
  curves <- stats::setNames(lapply(per_curve, `[[`, "curve"), distributions)
  structure(curves[!vapply(curves, is.null, logical(1))], class = "pex_survival_fits",
            table = table,
            data = list(time = t_mid, event = d, group = if (is.null(levels)) NULL else gi,
                        group_name = group, levels = levels, unit = unit, cure = cure,
                        covariates = covariates, at = if (n_cov > 0L && !standardize) {
                          stats::setNames(z$at, colnames(z$x))
                        }, external = external, background = background,
                        standardized = if (standardize) nrow(z$x), weights = wv,
                        entry = entry_t, robust = robust, link = link,
                        cure_covariates = cure_covariates, on_shape = on_shape,
                        interval = if (length(int_rows) > 0L) {
                          list(rows = int_rows, lower = t[int_rows], upper = upper_t[int_rows])
                        }, fixed = fixed))
}

# The external survival of a fit (D301), checked: times, survivals, standard
# errors, each row's group index (1 without groups; a blank group is a row
# for each group) and the times as data for a distribution's survival.
.pex_external_survival <- function(external, levels, fn) {
  if (is.null(external)) return(NULL)
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!is.data.frame(external) || nrow(external) == 0L ||
      !all(c("time", "survival", "se") %in% names(external))) {
    refuse("'external' must be a data frame with the columns time, survival and se.")
  }
  num <- function(x) is.numeric(x) && all(is.finite(x))
  if (!num(external$time) || any(external$time <= 0)) {
    refuse("the times of 'external' must be numbers above 0.")
  }
  if (!num(external$survival) || any(external$survival <= 0 | external$survival >= 1)) {
    refuse("the survivals of 'external' must be numbers between 0 and 1.")
  }
  if (!num(external$se) || any(external$se <= 0)) {
    refuse("the standard errors of 'external' must be numbers above 0.")
  }
  g <- if ("group" %in% names(external)) as.character(external$group) else
    rep(NA_character_, nrow(external))
  g[!is.na(g) & !nzchar(trimws(g))] <- NA_character_
  if (is.null(levels)) {
    if (any(!is.na(g))) refuse("'external' names groups, but the fit has none.")
    rows <- seq_len(nrow(external))
    gi <- rep(1L, length(rows))
  } else {
    unknown <- setdiff(stats::na.omit(g), levels)
    if (length(unknown) > 0L) {
      refuse("the group ", .pex_q(unknown[1L]), " of 'external' is not a group of the data.")
    }
    each <- lapply(seq_len(nrow(external)), function(r) {
      if (is.na(g[r])) seq_along(levels) else match(g[r], levels)
    })
    rows <- rep(seq_len(nrow(external)), lengths(each))
    gi <- unlist(each)
  }
  t <- external$time[rows]
  list(time = t, survival = external$survival[rows], se = external$se[rows], gi = gi,
       dat = list(t = t, lt = log(t), ev = integer(0)))
}

# The design of a fit's covariates (D300): `x`, a column for each numeric
# covariate and for each value but the first of the others; `means`, their
# means, by which the fit centres them; and `at`, the values the curves'
# formulas take: the means, or those given in `at`.
.pex_covariate_design <- function(data, covariates, group, at, fn) {
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  n <- nrow(data)
  none <- list(x = matrix(0, n, 0L), means = numeric(0), at = numeric(0),
               source = character(0))
  if (is.null(covariates)) {
    if (!is.null(at)) refuse("'at' gives covariates' values, but there are no 'covariates'.")
    return(none)
  }
  if (!is.character(covariates) || anyNA(covariates) || anyDuplicated(covariates)) {
    refuse("'covariates' must be names of columns of 'data', each once.")
  }
  missing <- setdiff(covariates, names(data))
  if (length(missing) > 0L) refuse("'data' has no column ", .pex_q(missing[1L]), ".")
  if (!is.null(group) && group %in% covariates) {
    refuse(.pex_q(group), " is the group column: leave it out of 'covariates'.")
  }
  if (!is.null(at)) {
    if (is.data.frame(at)) {
      if (nrow(at) != 1L) refuse("'at' must be a list or a data frame of one row.")
      at <- as.list(at)
    }
    if (!is.list(at) || is.null(names(at)) || !all(names(at) %in% covariates)) {
      refuse("'at' must be named by the covariates.")
    }
  }
  cols <- list()
  values <- list()
  source <- character(0)
  for (v in covariates) {
    x <- data[[v]]
    if (anyNA(x)) refuse("row ", which(is.na(x))[1L], " of ", .pex_q(v), " is missing.")
    if (is.numeric(x)) {
      if (any(!is.finite(x))) refuse(.pex_q(v), " must hold finite numbers.")
      if (stats::sd(x) == 0) refuse(.pex_q(v), " has the same value for everyone.")
      cols[[v]] <- x
      source <- c(source, v)
      given <- at[[v]]
      if (!is.null(given) && !(is.numeric(given) && length(given) == 1L && is.finite(given))) {
        refuse("the value of ", .pex_q(v), " in 'at' must be a number.")
      }
      values[[v]] <- given %||% mean(x)
    } else {
      f <- if (is.factor(x)) droplevels(x) else factor(.pex_utf8(as.character(x)))
      lv <- levels(f)
      if (length(lv) < 2L) refuse(.pex_q(v), " has only one value.")
      given <- at[[v]]
      if (!is.null(given) && !(length(given) == 1L && as.character(given) %in% lv)) {
        refuse("the value of ", .pex_q(v), " in 'at' must be one of its values: ",
               paste(.pex_q(lv), collapse = ", "), ".")
      }
      for (l in lv[-1L]) {
        dummy <- as.numeric(f == l)
        cols[[paste0(v, l)]] <- dummy
        source <- c(source, v)
        values[[paste0(v, l)]] <- if (is.null(given)) mean(dummy) else
          as.numeric(as.character(given) == l)
      }
    }
  }
  x <- do.call(cbind, cols)
  colnames(x) <- names(cols)
  list(x = x, means = colMeans(x), at = unlist(values)[colnames(x)], source = source)
}

# The note of a cure fit whose best values have a cure fraction below 0.0001
# in the groups `low` (indices into `levels`, which is NULL without groups).
.pex_cure_floor_note <- function(levels, low) {
  several <- length(low) > 1L
  paste0("did not converge: the likelihood keeps rising as the cure fraction",
         if (is.null(levels)) " falls" else
           paste0(if (several) "s", " of ", .pex_and(.pex_q(levels[low])),
                  if (several) " fall" else " falls"),
         " towards 0")
}

# Starting values of a fit (D75), on the estimation scale: the base
# parameters, then the coefficients of the groups after the first and of the
# covariates on the location, for a cure fit (D111) the first group's cure
# fraction on the scale of its link, the other groups' coefficients on it and
# the cure covariates' (E16), then the coefficients on the shape (E19). A fit
# starts from the converged fit that starts it (.pex_mle_starts; the one with
# the highest log-likelihood where there are several), whose curve it
# contains, so that it fits at least as well; a cure fit also keeps that
# fit's cure fraction, and effects on the shape carry over as the shapes do
# (.pex_shape_start_factor).
# A poly-Weibull's starting values from a Weibull's log shape and log scale
# `w` (item 209): shapes the Weibull's times exp(-spread) and exp(spread),
# each component half of the Weibull's cumulative hazard H at the median time
# m, (m / scale_k)^shape_k = H(m) / 2.
.pex_polyweibull_start <- function(w, m, spread) {
  shape <- exp(w[1L])
  log_half <- log(0.5) + shape * (log(m) - w[2L])
  pars <- vapply(c(-spread, spread), function(sp) {
    a <- shape * exp(sp)
    c(log(a), log(m) - log_half / a)
  }, numeric(2))
  as.vector(pars)
}

# The starts a poly-Weibull fit tries (item 209), as its likelihood often has
# more than one maximum: the first from .pex_mle_start(), then splits of the
# Weibull's shape that are wider and narrower, its held values kept.
.pex_polyweibull_starts <- function(theta0, weibull, m, held) {
  if (is.null(weibull)) return(list(theta0))
  out <- lapply(c(0.5, 1, 1.5, 0.25), function(sp) {
    x <- .pex_polyweibull_start(weibull, m, sp)
    x[held] <- theta0[held]
    x
  })
  c(list(theta0), out[-1L])
}

.pex_mle_start <- function(dist, fits, t, d, gi, n_coef, cure = FALSE, n_cov = 0L,
                           link = "logistic", n_cure_cov = 0L, n_shape = 0L) {
  sources <- Filter(\(s) isTRUE(fits[[s]]$converged), .pex_mle_starts[[dist]])
  from <- NULL
  if (length(sources) > 0L) {
    from <- sources[which.max(vapply(sources, \(s) fits[[s]]$log_likelihood, numeric(1)))]
  }
  n_cure <- if (cure) 1L + n_coef + n_cure_cov else 0L
  # The estimates of the source's curve, of its cure fraction and of its
  # effects on the shape.
  x <- if (!is.null(from)) fits[[from]]$theta
  k_from <- if (!is.null(from)) length(.pex_mle_dists[[from]]$pars) else 0L
  w <- if (!is.null(from)) x[seq_len(k_from + n_coef + n_cov)]
  cure_from <- if (!is.null(from)) x[k_from + n_coef + n_cov + seq_len(n_cure)]
  shape_from <- if (!is.null(from)) x[-seq_len(k_from + n_coef + n_cov + n_cure)]
  factor <- if (!is.null(from)) .pex_shape_start_factor[paste0(from, ">", dist)] else NA
  on_shape <- rep(0, n_shape)
  if (n_shape > 0L && length(shape_from) == n_shape && !is.na(factor)) {
    on_shape <- unname(factor) * shape_from
  }
  coef <- function(k) w[-seq_len(k)]
  lt <- log(t)
  spread <- if (length(t) > 1L && stats::sd(lt) > 0) stats::sd(lt) else 1
  # The exponential's maximum likelihood estimates, in closed form: events
  # over time at risk in each group.
  log_rate <- log(tapply(d, gi, sum) / tapply(t, gi, sum))
  # Covariates (D300) start at 0 after the groups' coefficients.
  exponential <- unname(c(log_rate[1L], log_rate[-1L] - log_rate[1L], rep(0, n_cov)))
  n_coef_all <- n_coef + n_cov
  start <- switch(
    dist,
    exponential = exponential,
    weibull = ,
    gompertz = ,
    gamma = {
      e <- if (is.null(from)) exponential else w
      # Shape 1 (Weibull, gamma) or 0 (Gompertz) is the exponential; a Weibull
      # scale is 1 / rate.
      if (dist == "weibull") c(0, -e) else c(0, e)
    },
    lognormal = {
      if (is.null(from)) {
        c(mean(lt), log(spread), rep(0, n_coef_all))
      } else {
        # log T of the Weibull: log(scale) plus a Gumbel (minimum) variable
        # over the shape, with mean -0.5772 and standard deviation pi / sqrt(6).
        shape <- exp(w[1L])
        c(w[2L] - 0.5772157 / shape, log(pi / sqrt(6) / shape), coef(2L))
      }
    },
    # The logistic with the lognormal's standard deviation.
    loglogistic = if (is.null(from)) c(0, mean(lt), rep(0, n_coef_all)) else
      c(log(pi / sqrt(3)) - w[2L], w[1L], coef(2L)),
    # The generalised gamma is the Weibull at Q = 1, the lognormal at Q = 0 and
    # the gamma at Q = sigma.
    gengamma = switch(
      if (is.null(from)) "none" else from,
      none = c(mean(lt), log(spread), 0, rep(0, n_coef_all)),
      weibull = c(w[2L], -w[1L], 1, coef(2L)),
      lognormal = c(w[1L], w[2L], 0, coef(2L)),
      gamma = c(w[1L] - w[2L], -w[1L] / 2, exp(-w[1L] / 2), -coef(2L))),
    # The generalised F is the generalised gamma as P falls to 0 (from P =
    # 0.01), and the log-logistic with scale exp(mu) and shape sqrt(2) / sigma
    # at Q = 0, P = 1; without either, the log-logistic of the data's spread.
    genf = switch(
      if (is.null(from)) "none" else from,
      none = c(mean(lt), log(spread * sqrt(6) / pi), 0, 0, rep(0, n_coef_all)),
      gengamma = c(w[1L], w[2L], w[3L], log(0.01), coef(3L)),
      loglogistic = c(w[2L], log(sqrt(2)) - w[1L], 0, 0, coef(2L))),
    # The Weibull split into a falling and a rising hazard, each half of its
    # cumulative hazard at the median time (.pex_polyweibull_starts() tries
    # other splits).
    polyweibull = .pex_polyweibull_start(if (is.null(from)) c(0, -exponential[1L]) else w[1:2],
                                         stats::median(t), 0.5)
  )
  if (!cure) return(c(start, on_shape))
  if (!is.null(from)) return(c(start, cure_from, on_shape))
  # Each group's Kaplan-Meier survival at its last event, kept within 0.05 to
  # 0.95, on the scale of the link.
  tail <- vapply(seq_len(n_coef + 1L), function(g) {
    km <- .pex_kaplan_meier(t[gi == g], d[gi == g])
    km$survival[nrow(km)]
  }, numeric(1))
  eta <- .pex_cure_links[[link]]$link_value(pmin(pmax(tail, 0.05), 0.95))
  c(start, eta[1L], eta[-1L] - eta[1L], rep(0, n_cure_cov), on_shape)
}

# Starting values of a spline with k internal knots (D112): the gammas, then
# the groups' coefficients on gamma0. The spline is the standard curve it
# contains when its gammas past gamma1 are 0. On the hazard scale that is the
# Weibull, log H = shape (log t - log scale): gamma0 = -shape log(scale),
# gamma1 = shape, and a coefficient b on log(scale) is -shape b on gamma0; on
# the odds scale the log-logistic, the same with the log cumulative odds; on
# the normal scale the lognormal, s = (log t - meanlog) / sdlog:
# gamma0 = -meanlog / sdlog, gamma1 = 1 / sdlog, and a coefficient b on
# meanlog is -b / sdlog. Without that fit converged, the exponential's closed
# form starts the hazard scale (gamma0 = log rate, gamma1 = 1, the groups'
# log rate ratios), and the mean m and standard deviation sd of the log
# times the others (gamma0 = -m / sd, gamma1 = 1 / sd).
.pex_spline_start <- function(helper, fits, t, d, gi, n_coef, k, n_cov = 0L) {
  from <- fits[[.pex_spline_sources[[helper]]]]
  if (isTRUE(from$converged)) {
    w <- from$theta
    coef <- w[-(1:2)]
    if (helper == "spline_normal") {
      sdlog <- exp(w[2L])
      start <- c(-w[1L] / sdlog, 1 / sdlog, -coef / sdlog)
    } else {
      shape <- exp(w[1L])
      start <- c(-shape * w[2L], shape, -shape * coef)
    }
  } else if (helper == "spline") {
    log_rate <- log(tapply(d, gi, sum) / tapply(t, gi, sum))
    start <- unname(c(log_rate[1L], 1, log_rate[-1L] - log_rate[1L], rep(0, n_cov)))
  } else {
    lt <- log(t)
    spread <- if (length(t) > 1L && stats::sd(lt) > 0) stats::sd(lt) else 1
    start <- c(-mean(lt) / spread, 1 / spread, rep(0, n_coef + n_cov))
  }
  c(start[1:2], rep(0, k), start[-(1:2)])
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
  cure <- if (is.null(dat$cure)) "none" else dat$cure
  kind <- c(none = "Survival curves", mixture = "Mixture cure curves",
            non_mixture = "Non-mixture cure curves")[[cure]]
  cat(kind, " fitted to ", .pex_fit_data_text(length(dat$time), sum(dat$event)),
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
    dsa_low = NA_real_, dsa_high = NA_real_, source = "", unit = "", stringsAsFactors = FALSE)
  # The weighted sum of the curves' survival of each group, at time t and at
  # t + h (the formulas' time symbol shifted by the cycle length).
  shift <- function(text) {
    e <- do.call("substitute", list(str2lang(text),
                                    stats::setNames(list(str2lang(paste(time_symbol,
                                                                         "+ cycle_length"))),
                                                    time_symbol)))
    paste(deparse(e, width.cutoff = 500L), collapse = " ")
  }
  groups <- curves[[1L]]$formulas$group
  sums <- lapply(seq_along(groups), function(g) {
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
         formulas = data.frame(group = groups, survival = survival, probability = probability,
                               stringsAsFactors = FALSE),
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
                    unit = "", stringsAsFactors = FALSE)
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
    est <- .pex_kaplan_meier(dat$time[k], dat$event[k])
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
    paste0("<p>", .pex_xml(.pex_fit_data_text(length(dat$time), sum(dat$event))), ", times in ",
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
  bounds <- sort(c(crossing(1.959964), crossing(-1.959964)), na.last = TRUE)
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
  cat("RPSFTM: psi ", format(signif(x$psi, 4)), " (95% interval ",
      format(signif(x$lower, 4)), " to ", format(signif(x$upper, 4)), "), acceleration factor ",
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
