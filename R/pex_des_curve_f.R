# Fitted curves in simulations (L42, round 8): the time at which a curve's
# cumulative hazard, times a hazard ratio that lasts some years and then
# falls evenly to 1, reaches a person's number (qcurve()), and that
# cumulative hazard between two times (hcurve()), in the manner of
# qpiecewise() and hpiecewise(). The builder's simulations draw a move given
# by a curve with them, each person with their own curve, and draw it again
# when a characteristic is gained, each person keeping their luck.

# The curves, by the names of the survival helpers (surv_exponential() and so
# on), each with two parameters a and b in the helpers' order: the
# exponential curve's rate (b not used); the Weibull curve's shape and scale;
# the Weibull curve's shape and scale in its proportional hazards form, whose
# cumulative hazard is scale * t^shape; the Gompertz curve's shape and rate;
# the log-logistic curve's shape and scale; the lognormal curve's meanlog and
# sdlog.
.pex_curve_dists <- c("exponential", "weibull", "weibull_ph", "gompertz", "loglogistic",
                      "lognormal")

# The cumulative hazard H(t) of curve `dist` at times t of 0 or more (finite).
.pex_curve_cumhaz <- function(dist, t, a, b) {
  switch(dist,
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
         lognormal = -stats::pnorm((log(t) - a) / b, lower.tail = FALSE, log.p = TRUE))
}

# The time at which the cumulative hazard of curve `dist` reaches x (0 or
# more), Inf where it never does: a Gompertz curve of negative shape stops at
# rate / -shape.
.pex_curve_time <- function(dist, x, a, b) {
  switch(dist,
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
         lognormal = exp(a + b * stats::qnorm(-x, lower.tail = FALSE, log.p = TRUE)))
}

# The nodes and weights of Gauss-Legendre's rule of 8 points on [0, 1].
.pex_curve_gl <- local({
  x <- c(0.1834346424956498, 0.5255324099163290, 0.7966664774136267, 0.9602898564975363)
  w <- c(0.3626837833783620, 0.3137066458778873, 0.2223810344533745, 0.1012285362903763)
  list(x = (1 + c(-rev(x), x)) / 2, w = c(rev(w), w) / 2)
})

# The integral of H(s) - H(s1) over s from s1 to s2 (s2 at or after s1): in
# closed form for the exponential, Weibull and Gompertz curves; for the
# log-logistic and lognormal curves by Gauss-Legendre's rule on 8 panels of
# 8 points in v, with s = s1 + (s2 - s1) * v^4, which smooths a hazard that
# is infinite at 0 (a shape below 1).
.pex_curve_area <- function(dist, s1, s2, a, b) {
  h1 <- .pex_curve_cumhaz(dist, s1, a, b)
  len <- s2 - s1
  if (dist %in% c("loglogistic", "lognormal")) {
    # Summed point by point, in the order of the points, as the macro sums.
    out <- numeric(length(s1))
    for (panel in 0:7) {
      for (j in 1:8) {
        v <- (panel + .pex_curve_gl$x[j]) / 8
        weight <- 4 * (.pex_curve_gl$w[j] / 8) * v^3
        out <- out + weight * (.pex_curve_cumhaz(dist, s1 + len * v^4, a, b) - h1)
      }
    }
    return(out * len)
  }
  # G(t), the integral of H from 0 to t.
  area <- function(t) {
    switch(dist,
           exponential = a * t^2 / 2,
           weibull = t * (t / b)^a / (a + 1),
           weibull_ph = b * t^(a + 1) / (a + 1),
           gompertz = {
             # (rate / shape^2) * (exp(shape * t) - 1 - shape * t) is
             # rate * t^2 * k(shape * t), k(x) = (expm1(x) - x) / x^2, by its
             # series near 0.
             x <- a * t
             k <- (expm1(x) - x) / x^2
             near <- abs(x) < 0.01
             xn <- x[near]
             k[near] <- 1 / 2 + xn / 6 + xn^2 / 24 + xn^3 / 120 + xn^4 / 720 + xn^5 / 5040
             b * t^2 * k
           })
  }
  area(s2) - area(s1) - h1 * len
}

# The cumulative hazard from curve time s1, where a hazard ratio of hr falls
# evenly to 1 over `fade` years, to s (s1 to s1 + fade): the integral of the
# ratio m against dH, by parts m(s) * D(s) minus the integral of m' * D, with
# D(s) = H(s) - H(s1).
.pex_curve_fading <- function(dist, s1, s, a, b, hr, fade) {
  d <- .pex_curve_cumhaz(dist, s, a, b) - .pex_curve_cumhaz(dist, s1, a, b)
  m <- hr + (1 - hr) * (s - s1) / fade
  m * d - (1 - hr) / fade * .pex_curve_area(dist, s1, s, a, b)
}

# The checks that qcurve() and hcurve() (function `fn`) share; the lengths of
# their vectors recycled to n.
.pex_curve_check <- function(fn, dist, a, b, from, hr, keep, fade) {
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!(is.character(dist) && length(dist) == 1L && !is.na(dist) &&
        dist %in% .pex_curve_dists)) {
    refuse("'dist' must be one of ", paste0("\"", .pex_curve_dists, "\"", collapse = ", "), ".")
  }
  number <- function(x, what, ok) {
    if (!is.numeric(x) || length(x) == 0L || anyNA(x) || !all(ok(x))) refuse(what)
  }
  positive <- \(x) is.finite(x) & x > 0
  if (dist == "exponential") {
    number(a, "the exponential curve's rate 'a' must be a finite number of 0 or more.",
           \(x) is.finite(x) & x >= 0)
  } else if (dist == "gompertz") {
    number(a, "the Gompertz curve's shape 'a' must be a finite number.", is.finite)
    number(b, "the Gompertz curve's rate 'b' must be a finite number above 0.", positive)
  } else if (dist == "lognormal") {
    number(a, "the lognormal curve's meanlog 'a' must be a finite number.", is.finite)
    number(b, "the lognormal curve's sdlog 'b' must be a finite number above 0.", positive)
  } else {
    number(a, "the curve's shape 'a' must be a finite number above 0.", positive)
    number(b, "the curve's scale 'b' must be a finite number above 0.", positive)
  }
  number(from, "'from' must be a finite number of 0 or more.", \(x) is.finite(x) & x >= 0)
  number(hr, "'hr' must be a finite number of 0 or more.", \(x) is.finite(x) & x >= 0)
  number(keep, "'keep' must be a number of 0 or more (Inf: the ratio never ends).",
         \(x) !is.na(x) & x >= 0)
  number(fade, "'fade' must be a finite number of 0 or more.", \(x) is.finite(x) & x >= 0)
  invisible(NULL)
}

# The time from `from` (the curve's own time now, such as the years since the
# person arrived in the state) to an event of curve `dist` (parameters a and
# b, see .pex_curve_dists) whose hazard is multiplied by `hr` for `keep`
# years from now and then by a ratio that falls evenly to 1 over `fade`
# years: the time at which that cumulative hazard reaches -log(1 - u), or the
# cumulative hazard `hazard` itself, which keeps its precision where u would
# round to 1 (as qpiecewise()). Inf where it is never reached: hr = 0 for
# ever, or a Gompertz curve of negative shape. Vectorized over u (or hazard),
# a, b, from, hr, keep and fade; simulation formulas call it.
qcurve <- function(u, dist, a, b = 1, from = 0, hr = 1, keep = Inf, fade = 0, hazard = NULL) {
  refuse <- function(...) stop("qcurve(): ", ..., call. = FALSE)
  .pex_curve_check("qcurve", dist, a, b, from, hr, keep, fade)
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
  n <- max(length(need), length(a), length(b), length(from), length(hr), length(keep),
           length(fade))
  need <- rep_len(need, n)
  a <- rep_len(a, n)
  b <- rep_len(b, n)
  from <- rep_len(from, n)
  hr <- rep_len(hr, n)
  keep <- rep_len(keep, n)
  fade <- rep_len(fade, n)
  out <- rep(Inf, n)
  out[need == 0] <- 0
  h0 <- .pex_curve_cumhaz(dist, from, a, b)
  # While the ratio lasts.
  lasting <- need > 0 & hr > 0
  ends <- is.finite(keep)
  at_end <- rep(Inf, n)
  at_end[ends] <- hr[ends] * (.pex_curve_cumhaz(dist, from[ends] + keep[ends], a[ends],
                                                b[ends]) - h0[ends])
  hit <- which(lasting & need <= at_end)
  out[hit] <- .pex_curve_time(dist, h0[hit] + need[hit] / hr[hit], a[hit], b[hit]) - from[hit]
  # After it: the rest of the number, used while the ratio fades and then at a
  # ratio of 1.
  rest <- which(need > 0 & ends & !(seq_len(n) %in% hit))
  if (length(rest) == 0L) return(out)
  left <- need[rest] - at_end[rest]
  s1 <- from[rest] + keep[rest]
  fading <- fade[rest] > 0
  total <- numeric(length(rest))
  if (any(fading)) {
    k <- fading
    total[k] <- .pex_curve_fading(dist, s1[k], s1[k] + fade[rest][k], a[rest][k], b[rest][k],
                                  hr[rest][k], fade[rest][k])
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
      below <- .pex_curve_fading(dist, start[open], mid[open], a[j], b[j], hr[j], fade[j]) <
        target[open]
      lo[open[below]] <- mid[open[below]]
      hi[open[!below]] <- mid[open[!below]]
    }
    out[k] <- hi - from[k]
  }
  after <- !inside
  if (any(after)) {
    k <- rest[after]
    s2 <- s1[after] + fade[k]
    out[k] <- .pex_curve_time(dist, .pex_curve_cumhaz(dist, s2, a[k], b[k]) + left[after] -
                                total[after], a[k], b[k]) - from[k]
  }
  out
}

# The cumulative hazard from `from` to `to` (the curve's own times) of curve
# `dist` with the hazard ratio that qcurve() takes, counted from `from`:
# qcurve(dist = , a = , b = , from = , hr = , keep = , fade = , hazard = x)
# gives back the time that uses up x, by which the builder's simulations draw
# a time again when a characteristic is gained, each person keeping their
# luck. Vectorized over from, to, a, b, hr, keep and fade.
hcurve <- function(from, to, dist, a, b = 1, hr = 1, keep = Inf, fade = 0) {
  refuse <- function(...) stop("hcurve(): ", ..., call. = FALSE)
  .pex_curve_check("hcurve", dist, a, b, from, hr, keep, fade)
  if (!is.numeric(to) || length(to) == 0L || anyNA(to) || any(!is.finite(to))) {
    refuse("'to' must be a finite number.")
  }
  n <- max(length(from), length(to), length(a), length(b), length(hr), length(keep),
           length(fade))
  from <- rep_len(from, n)
  to <- rep_len(to, n)
  a <- rep_len(a, n)
  b <- rep_len(b, n)
  hr <- rep_len(hr, n)
  keep <- rep_len(keep, n)
  fade <- rep_len(fade, n)
  if (any(to < from)) refuse("'to' must be at or after 'from'.")
  cumhaz <- \(t, k) .pex_curve_cumhaz(dist, t, a[k], b[k])
  all_k <- seq_len(n)
  s1 <- pmin(to, from + keep)
  out <- hr * (cumhaz(s1, all_k) - cumhaz(from, all_k))
  out[hr == 0] <- 0
  k <- which(to > from + keep & fade > 0)
  if (length(k)) {
    s2 <- pmin(to[k], s1[k] + fade[k])
    out[k] <- out[k] + .pex_curve_fading(dist, s1[k], s2, a[k], b[k], hr[k], fade[k])
  }
  k <- which(to > from + keep + fade)
  if (length(k)) {
    s2 <- from[k] + keep[k] + fade[k]
    out[k] <- out[k] + cumhaz(to[k], k) - cumhaz(s2, k)
  }
  out
}
