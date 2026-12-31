# Fitted curves in simulations (L42, round 8): the time at which a curve's
# cumulative hazard, times a hazard ratio that lasts some years and then
# falls evenly to 1, reaches a person's number (qcurve()), and that
# cumulative hazard between two times (hcurve()), in the manner of
# qpiecewise() and hpiecewise(). The builder's simulations draw a move given
# by a curve with them, each person with their own curve, and draw it again
# when a characteristic is gained, each person keeping their luck.

# The curves, by the names of the survival helpers (surv_exponential() and so
# on), with their parameters a, b, c and d in the helpers' order: the
# exponential curve's rate; the Weibull curve's shape and scale; the Weibull
# curve's shape and scale in its proportional hazards form, whose cumulative
# hazard is scale * t^shape; the Gompertz curve's shape and rate; the
# log-logistic curve's shape and scale; the lognormal curve's meanlog and
# sdlog; the gamma curve's shape and rate; the generalised gamma's mu, sigma
# and Q; the generalised F's mu, sigma, Q and P; the poly-Weibull's shape1,
# scale1, shape2 and scale2; a spline's gammas (a) and knots (b), on log
# time, on the hazard, odds or normal scale (L48, round 8d).
.pex_curve_dists <- c("exponential", "weibull", "weibull_ph", "gompertz", "loglogistic",
                      "lognormal", "gamma", "gengamma", "genf", "polyweibull", "spline",
                      "spline_odds", "spline_normal")
.pex_curve_splines <- c("spline", "spline_odds", "spline_normal")
# The curves whose time at a cumulative hazard has a closed form; the others
# are searched for (.pex_curve_search()).
.pex_curve_closed <- c("exponential", "weibull", "weibull_ph", "gompertz", "loglogistic",
                       "lognormal")

# A curve for n values: its family `dist`; its parameters a, b, c and d, a
# value each (a spline's a and b a row each of a matrix); its cure fraction
# `cure` (0: none) and whether a cure model is a mixture (S = cure + (1 -
# cure) S0) or not (S = cure^F0, F0 = 1 - S0). The values `k` of a curve:
.pex_curve_sub <- function(cv, k) {
  for (p in c("a", "b")) {
    cv[[p]] <- if (is.matrix(cv[[p]])) cv[[p]][k, , drop = FALSE] else cv[[p]][k]
  }
  for (p in c("c", "d", "cure")) cv[[p]] <- cv[[p]][k]
  cv
}

# The cumulative hazard H0(t) of the curve without its cure fraction, at
# times t of 0 or more (finite), a time for each value.
.pex_curve_base <- function(cv, t) {
  a <- cv$a
  b <- cv$b
  switch(cv$dist,
         exponential = a * t,
         weibull = (t / b)^a,
         weibull_ph = b * t^a,
         gompertz = {
           # rate * t * g(shape * t), g(x) = (exp(x) - 1) / x, g(0) = 1, as
           # surv_gompertz().
           x <- a * t
           g <- expm1(x) / x
           g[x == 0] <- 1
           b * t * g
         },
         loglogistic = log1p((t / b)^a),
         lognormal = -stats::pnorm((log(t) - a) / b, lower.tail = FALSE, log.p = TRUE),
         gamma = -stats::pgamma(t, shape = a, rate = b, lower.tail = FALSE, log.p = TRUE),
         gengamma = {
           # As surv_gengamma(), on the log scale: an upper gamma tail for
           # Q > 0, a lower one for Q < 0, the lognormal for Q = 0.
           Q <- cv$c
           q <- Q
           q[Q == 0] <- 1
           w <- (log(t) - a) / b
           u <- exp(q * w) / q^2
           out <- stats::pgamma(u, shape = 1 / q^2, lower.tail = FALSE, log.p = TRUE)
           neg <- Q < 0
           out[neg] <- stats::pgamma(u[neg], shape = 1 / q[neg]^2, log.p = TRUE)
           zero <- Q == 0
           out[zero] <- stats::pnorm(w[zero], lower.tail = FALSE, log.p = TRUE)
           -out
         },
         genf = -.pex_genf_logS(t, a, b, cv$c, cv$d),
         polyweibull = (t / b)^a + (t / cv$d)^cv$c,
         spline = exp(.pex_spline(t, a, b, "qcurve")),
         spline_odds = .pex_log1pexp(.pex_spline(t, a, b, "qcurve")),
         spline_normal = -stats::pnorm(.pex_spline(t, a, b, "qcurve"), lower.tail = FALSE,
                                       log.p = TRUE))
}

# The cumulative hazard H(t) of the curve with its cure fraction: -log(cure +
# (1 - cure) S0) for a mixture, -log(cure) (1 - S0) for a non-mixture model.
.pex_curve_cumhaz <- function(cv, t) {
  h <- .pex_curve_base(cv, t)
  k <- cv$cure > 0
  if (!any(k)) return(h)
  f <- -expm1(-h[k])
  h[k] <- if (cv$mixture) -log1p(-(1 - cv$cure[k]) * f) else -log(cv$cure[k]) * f
  h
}

# The time at which H0 reaches x (0 or more), Inf where it never does: in
# closed form, a Gompertz curve of negative shape stopping at rate / -shape;
# otherwise searched for.
.pex_curve_base_time <- function(cv, x) {
  a <- cv$a
  b <- cv$b
  switch(cv$dist,
         exponential = x / a,
         weibull = b * x^(1 / a),
         weibull_ph = (x / b)^(1 / a),
         gompertz = {
           y <- a * x / b
           out <- x / b
           never <- a < 0 & y <= -1
           k <- a != 0 & !never
           out[k] <- log1p(y[k]) / a[k]
           out[never] <- Inf
           out
         },
         loglogistic = b * expm1(x)^(1 / a),
         lognormal = exp(a + b * stats::qnorm(-x, lower.tail = FALSE, log.p = TRUE)),
         .pex_curve_search(cv, x))
}

# The time at which H0 reaches x for a curve with no closed form, by bisection
# on log time from e^-700 to 1e15 years, until the midpoint is an end (the
# precision of the numbers), as the live workbook's macro searches: Inf where
# H0 is below x at 1e15 years.
.pex_curve_search <- function(cv, x) {
  out <- rep(Inf, length(x))
  out[x == 0] <- 0
  k <- which(x > 0 & is.finite(x))
  if (length(k) == 0L) return(out)
  cv <- .pex_curve_sub(cv, k)
  target <- x[k]
  hi_t <- 1e15
  lo <- rep(-700, length(k))
  hi <- rep(log(hi_t), length(k))
  for (step in 1:200) {
    mid <- lo + (hi - lo) / 2
    open <- which(mid > lo & mid < hi)
    if (length(open) == 0L) break
    below <- .pex_curve_base(.pex_curve_sub(cv, open), exp(mid[open])) < target[open]
    lo[open[below]] <- mid[open[below]]
    hi[open[!below]] <- mid[open[!below]]
  }
  found <- exp(hi)
  found[.pex_curve_base(cv, rep(hi_t, length(k))) < target] <- Inf
  out[k] <- found
  out
}

# The time at which H reaches x: that at which H0 reaches the cumulative
# hazard it then has, -log(1 + expm1(-x) / (1 - cure)) for a mixture and
# -log(1 - x / -log(cure)) for a non-mixture model, Inf where x is
# -log(cure) or more, which a cured person never reaches.
.pex_curve_time <- function(cv, x) {
  k <- which(cv$cure > 0)
  if (length(k)) {
    top <- -log(cv$cure[k])
    reach <- x[k] < top
    j <- k[reach]
    x[k[!reach]] <- Inf
    x[j] <- if (cv$mixture) -log1p(expm1(-x[j]) / (1 - cv$cure[j])) else
      -log1p(-x[j] / top[reach])
  }
  .pex_curve_base_time(cv, x)
}

# The nodes and weights of Gauss-Legendre's rule of 8 points on [0, 1].
.pex_curve_gl <- local({
  x <- c(0.1834346424956498, 0.5255324099163290, 0.7966664774136267, 0.9602898564975363)
  w <- c(0.3626837833783620, 0.3137066458778873, 0.2223810344533745, 0.1012285362903763)
  list(x = (1 + c(-rev(x), x)) / 2, w = c(rev(w), w) / 2)
})

# The integral of H(s) - H(s1) over s from s1 to s2 (s2 at or after s1): in
# closed form for the exponential, Weibull and Gompertz curves without a cure
# fraction; otherwise by Gauss-Legendre's rule on 8 panels of 8 points in v,
# with s = s1 + (s2 - s1) * v^4, which smooths a hazard that is infinite at 0
# (a shape below 1).
.pex_curve_area <- function(cv, s1, s2) {
  h1 <- .pex_curve_cumhaz(cv, s1)
  len <- s2 - s1
  closed <- cv$dist %in% c("exponential", "weibull", "weibull_ph", "gompertz") & cv$cure == 0
  out <- numeric(length(s1))
  q <- which(!closed)
  if (length(q)) {
    # Summed point by point, in the order of the points, as the macro sums.
    sub <- .pex_curve_sub(cv, q)
    acc <- numeric(length(q))
    for (panel in 0:7) {
      for (j in 1:8) {
        v <- (panel + .pex_curve_gl$x[j]) / 8
        weight <- 4 * (.pex_curve_gl$w[j] / 8) * v^3
        acc <- acc + weight * (.pex_curve_cumhaz(sub, s1[q] + len[q] * v^4) - h1[q])
      }
    }
    out[q] <- acc * len[q]
  }
  k <- which(closed)
  if (length(k)) {
    a <- cv$a[k]
    b <- cv$b[k]
    # G(t), the integral of H from 0 to t.
    area <- function(t) {
      switch(cv$dist,
             exponential = a * t^2 / 2,
             weibull = t * (t / b)^a / (a + 1),
             weibull_ph = b * t^(a + 1) / (a + 1),
             gompertz = {
               # (rate / shape^2) * (exp(shape * t) - 1 - shape * t) is
               # rate * t^2 * g(shape * t), g(x) = (expm1(x) - x) / x^2, by its
               # series near 0.
               x <- a * t
               g <- (expm1(x) - x) / x^2
               near <- abs(x) < 0.01
               xn <- x[near]
               g[near] <- 1 / 2 + xn / 6 + xn^2 / 24 + xn^3 / 120 + xn^4 / 720 + xn^5 / 5040
               b * t^2 * g
             })
    }
    out[k] <- area(s2[k]) - area(s1[k]) - h1[k] * len[k]
  }
  out
}

# The cumulative hazard from curve time s1, where a hazard ratio of hr falls
# evenly to 1 over `fade` years, to s (s1 to s1 + fade): the integral of the
# ratio m against dH, by parts m(s) * D(s) minus the integral of m' * D, with
# D(s) = H(s) - H(s1).
.pex_curve_fading <- function(cv, s1, s, hr, fade) {
  d <- .pex_curve_cumhaz(cv, s) - .pex_curve_cumhaz(cv, s1)
  m <- hr + (1 - hr) * (s - s1) / fade
  m * d - (1 - hr) / fade * .pex_curve_area(cv, s1, s)
}

# The curve of qcurve() and hcurve() (function `fn`) for n values, checked:
# its parameters recycled to n (a spline's gammas and knots as the rows of
# matrices), and its other numbers checked.
.pex_curve_make <- function(fn, dist, a, b, c, d, cure, mixture, from, hr, keep, fade) {
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!(is.character(dist) && length(dist) == 1L && !is.na(dist) &&
        dist %in% .pex_curve_dists)) {
    refuse("'dist' must be one of ", paste0("\"", .pex_curve_dists, "\"", collapse = ", "), ".")
  }
  number <- function(x, what, ok) {
    if (!is.numeric(x) || length(x) == 0L || anyNA(x) || !all(ok(x))) refuse(what)
  }
  positive <- \(x) is.finite(x) & x > 0
  name <- c(exponential = "exponential", weibull = "Weibull", weibull_ph = "Weibull",
            gompertz = "Gompertz", loglogistic = "log-logistic", lognormal = "lognormal",
            gamma = "gamma", gengamma = "generalised gamma", genf = "generalised F",
            polyweibull = "poly-Weibull")
  par <- function(x, letter, role, ok, what) {
    number(x, paste0("the ", name[[dist]], " curve's ", role, " '", letter, "' must be a ",
                     what, "."), ok)
  }
  finite <- \(x) "finite number"
  spline <- dist %in% .pex_curve_splines
  if (spline) {
    gam <- if (is.matrix(a)) a else matrix(a, nrow = 1L)
    kn <- if (is.matrix(b)) b else matrix(b, nrow = 1L)
    if (!is.numeric(gam) || !is.numeric(kn) || ncol(gam) < 2L || ncol(gam) != ncol(kn) ||
        anyNA(gam) || anyNA(kn) || any(!is.finite(gam)) || any(!is.finite(kn))) {
      refuse("a spline's gammas 'a' and knots 'b' must be finite numbers, as many of each, ",
             "two or more.")
    }
    if (any(kn[, -1L] <= kn[, -ncol(kn)])) refuse("a spline's knots 'b' must increase.")
    if (any(gam[, 2L] <= 0)) {
      refuse("a spline's gamma1, the second of 'a', must be above 0 for the curve to start ",
             "at 1.")
    }
  } else {
    switch(dist,
           exponential = par(a, "a", "rate", \(x) is.finite(x) & x >= 0,
                             "finite number of 0 or more"),
           gompertz = {
             par(a, "a", "shape", is.finite, "finite number")
             par(b, "b", "rate", positive, "finite number above 0")
           },
           lognormal = {
             par(a, "a", "meanlog", is.finite, "finite number")
             par(b, "b", "sdlog", positive, "finite number above 0")
           },
           gamma = {
             par(a, "a", "shape", positive, "finite number above 0")
             par(b, "b", "rate", positive, "finite number above 0")
           },
           gengamma = , genf = {
             par(a, "a", "mu", is.finite, "finite number")
             par(b, "b", "sigma", positive, "finite number above 0")
             par(c, "c", "Q", is.finite, "finite number")
             if (dist == "genf") par(d, "d", "P", positive, "finite number above 0")
           },
           polyweibull = {
             par(a, "a", "shape1", positive, "finite number above 0")
             par(b, "b", "scale1", positive, "finite number above 0")
             par(c, "c", "shape2", positive, "finite number above 0")
             par(d, "d", "scale2", positive, "finite number above 0")
           },
           {
             par(a, "a", "shape", positive, "finite number above 0")
             par(b, "b", "scale", positive, "finite number above 0")
           })
  }
  number(cure, "'cure' must be a cure fraction from 0 to below 1.",
         \(x) is.finite(x) & x >= 0 & x < 1)
  if (!(is.logical(mixture) && length(mixture) == 1L && !is.na(mixture))) {
    refuse("'mixture' must be TRUE or FALSE.")
  }
  number(from, "'from' must be a finite number of 0 or more.", \(x) is.finite(x) & x >= 0)
  number(hr, "'hr' must be a finite number of 0 or more.", \(x) is.finite(x) & x >= 0)
  number(keep, "'keep' must be a number of 0 or more (Inf: the ratio never ends).",
         \(x) !is.na(x) & x >= 0)
  number(fade, "'fade' must be a finite number of 0 or more.", \(x) is.finite(x) & x >= 0)
  list(dist = dist, a = if (spline) gam else a, b = if (spline) kn else b, c = c, d = d,
       cure = cure, mixture = mixture)
}

# The curve's values recycled to n: its parameters, a spline's rows of gammas
# and knots, and its cure fraction.
.pex_curve_recycle <- function(cv, n) {
  for (p in c("a", "b")) {
    cv[[p]] <- if (is.matrix(cv[[p]])) {
      cv[[p]][rep_len(seq_len(nrow(cv[[p]])), n), , drop = FALSE]
    } else {
      rep_len(cv[[p]], n)
    }
  }
  for (p in c("c", "d", "cure")) cv[[p]] <- rep_len(cv[[p]], n)
  cv
}

# The time from `from` (the curve's own time now, such as the years since the
# person arrived in the state) to an event of curve `dist` (parameters a, b,
# c and d, see .pex_curve_dists, and a cure fraction `cure`, a mixture or
# not) whose hazard is multiplied by `hr` for `keep` years from now and then
# by a ratio that falls evenly to 1 over `fade` years: the time at which that
# cumulative hazard reaches -log(1 - u), or the cumulative hazard `hazard`
# itself, which keeps its precision where u would round to 1 (as
# qpiecewise()). Inf where it is never reached: hr = 0 for ever, a cured
# person, or a Gompertz curve of negative shape. Vectorized over u (or
# hazard), the parameters (a spline's as the rows of matrices), from, hr,
# keep and fade; simulation formulas call it.
qcurve <- function(u, dist, a, b = 1, from = 0, hr = 1, keep = Inf, fade = 0, hazard = NULL,
                   c = 0, d = 1, cure = 0, mixture = TRUE) {
  refuse <- function(...) stop("qcurve(): ", ..., call. = FALSE)
  cv <- .pex_curve_make("qcurve", dist, a, b, c, d, cure, mixture, from, hr, keep, fade)
  if (is.null(hazard)) {
    if (missing(u) || !is.numeric(u) || length(u) == 0L || anyNA(u) || any(u < 0 | u > 1)) {
      refuse("'u' must be a number from 0 to 1.")
    }
    need <- -log1p(-u)
  } else {
    if (!missing(u)) refuse("give 'u' or 'hazard', not both.")
    if (!is.numeric(hazard) || length(hazard) == 0L || anyNA(hazard) || any(hazard < 0)) {
      refuse("'hazard' must be a cumulative hazard of 0 or more.")
    }
    need <- hazard
  }
  rows <- \(x) if (is.matrix(x)) nrow(x) else length(x)
  n <- max(length(need), rows(cv$a), rows(cv$b), length(c), length(d), length(cure),
           length(from), length(hr), length(keep), length(fade))
  cv <- .pex_curve_recycle(cv, n)
  need <- rep_len(need, n)
  from <- rep_len(from, n)
  hr <- rep_len(hr, n)
  keep <- rep_len(keep, n)
  fade <- rep_len(fade, n)
  out <- rep(Inf, n)
  out[need == 0] <- 0
  h0 <- .pex_curve_cumhaz(cv, from)
  # While the ratio lasts.
  lasting <- need > 0 & hr > 0
  ends <- is.finite(keep)
  at_end <- rep(Inf, n)
  e <- which(ends)
  at_end[e] <- hr[e] * (.pex_curve_cumhaz(.pex_curve_sub(cv, e), from[e] + keep[e]) - h0[e])
  hit <- which(lasting & need <= at_end)
  out[hit] <- .pex_curve_time(.pex_curve_sub(cv, hit), h0[hit] + need[hit] / hr[hit]) - from[hit]
  # After it: the rest of the number, used while the ratio fades and then at a
  # ratio of 1.
  rest <- which(need > 0 & ends & !(seq_len(n) %in% hit))
  if (length(rest) == 0L) return(out)
  left <- need[rest] - at_end[rest]
  s1 <- from[rest] + keep[rest]
  fading <- fade[rest] > 0
  total <- numeric(length(rest))
  if (any(fading)) {
    k <- rest[fading]
    total[fading] <- .pex_curve_fading(.pex_curve_sub(cv, k), s1[fading], s1[fading] + fade[k],
                                       hr[k], fade[k])
  }
  inside <- fading & left <= total
  if (any(inside)) {
    # The time in the fading by bisection, at most 100 halvings, until the
    # midpoint is an end (the precision of the numbers), as the live
    # workbook's macro does: the halvings after it would change nothing.
    k <- rest[inside]
    start <- s1[inside]
    lo <- start
    hi <- start + fade[k]
    target <- left[inside]
    for (step in 1:100) {
      mid <- lo + (hi - lo) / 2
      open <- which(mid > lo & mid < hi)
      if (length(open) == 0L) break
      j <- k[open]
      below <- .pex_curve_fading(.pex_curve_sub(cv, j), start[open], mid[open], hr[j],
                                 fade[j]) < target[open]
      lo[open[below]] <- mid[open[below]]
      hi[open[!below]] <- mid[open[!below]]
    }
    out[k] <- hi - from[k]
  }
  after <- !inside
  if (any(after)) {
    k <- rest[after]
    sub <- .pex_curve_sub(cv, k)
    s2 <- s1[after] + fade[k]
    out[k] <- .pex_curve_time(sub, .pex_curve_cumhaz(sub, s2) + left[after] - total[after]) -
      from[k]
  }
  out
}

# The cumulative hazard from `from` to `to` (the curve's own times) of curve
# `dist` with the hazard ratio that qcurve() takes, counted from `from`:
# qcurve(dist = , a = , b = , from = , hr = , keep = , fade = , hazard = x)
# gives back the time that uses up x, by which the builder's simulations draw
# a time again when a characteristic is gained, each person keeping their
# luck. Vectorized as qcurve().
hcurve <- function(from, to, dist, a, b = 1, hr = 1, keep = Inf, fade = 0, c = 0, d = 1,
                   cure = 0, mixture = TRUE) {
  refuse <- function(...) stop("hcurve(): ", ..., call. = FALSE)
  cv <- .pex_curve_make("hcurve", dist, a, b, c, d, cure, mixture, from, hr, keep, fade)
  if (!is.numeric(to) || length(to) == 0L || anyNA(to) || any(!is.finite(to))) {
    refuse("'to' must be a finite number.")
  }
  rows <- \(x) if (is.matrix(x)) nrow(x) else length(x)
  n <- max(length(from), length(to), rows(cv$a), rows(cv$b), length(c), length(d),
           length(cure), length(hr), length(keep), length(fade))
  cv <- .pex_curve_recycle(cv, n)
  from <- rep_len(from, n)
  to <- rep_len(to, n)
  hr <- rep_len(hr, n)
  keep <- rep_len(keep, n)
  fade <- rep_len(fade, n)
  if (any(to < from)) refuse("'to' must be at or after 'from'.")
  s1 <- pmin(to, from + keep)
  out <- hr * (.pex_curve_cumhaz(cv, s1) - .pex_curve_cumhaz(cv, from))
  out[hr == 0] <- 0
  k <- which(to > from + keep & fade > 0)
  if (length(k)) {
    s2 <- pmin(to[k], s1[k] + fade[k])
    out[k] <- out[k] + .pex_curve_fading(.pex_curve_sub(cv, k), s1[k], s2, hr[k], fade[k])
  }
  k <- which(to > from + keep + fade)
  if (length(k)) {
    sub <- .pex_curve_sub(cv, k)
    out[k] <- out[k] + .pex_curve_cumhaz(sub, to[k]) -
      .pex_curve_cumhaz(sub, from[k] + keep[k] + fade[k])
  }
  out
}
