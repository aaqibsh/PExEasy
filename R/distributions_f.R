# The Gompertz, log-logistic, Weibull (proportional hazards) and generalized
# gamma (Prentice) distributions of the flexsurv package (Christopher Jackson;
# GPL (>= 2)), written again in base R so that the simulation engine needs no
# flexsurv (D180). The parametrizations, formulas, checks of the parameters
# and random numbers are flexsurv 2.4.0's, so a seed gives the same draws.
# Two corrections: qllogis() with log.p = TRUE, where flexsurv takes the
# logarithm twice, and rgengamma() with Q of 0 for some draws only, where
# flexsurv gives those draws the first draws' mu and sigma.
# Not exported: the simulations' formulas, draw_tte(), qtimecov() and
# rcond_gompertz_lu() find them in PExEasy's namespace, and anyone who
# attaches flexsurv keeps flexsurv's own.

pgompertz <- function(q, shape, rate = 1, lower.tail = TRUE, log.p = FALSE) {
  .pex_dist_numeric(q = q, shape = shape, rate = rate)
  if (length(q) == 0L) return(numeric(0))
  n <- max(length(q), length(shape), length(rate))
  q <- rep_len(q, n)
  shape <- rep_len(shape, n)
  rate <- rep_len(rate, n)
  bad <- !.pex_gompertz_ok(shape, rate)
  out <- rep(NA_real_, n)
  below <- !bad & !is.na(q) & q < 0
  out[below] <- .pex_dist_below(lower.tail, log.p)
  todo <- !bad & !below
  expo <- todo & !is.na(shape) & shape == 0
  out[expo] <- stats::pexp(q[expo] * rate[expo], 1, lower.tail, log.p)
  todo <- todo & !expo
  q <- q[todo]
  shape <- shape[todo]
  rate <- rate[todo]
  # The log of the survival, -rate q (exp(shape q) - 1) / (shape q); at an
  # infinite time rate / shape for a negative shape (those who never have the
  # event), -Inf otherwise.
  sq <- shape * q
  log_s <- -rate * q * ifelse(sq == 0, 1, expm1(sq) / sq)
  inf <- is.infinite(q)
  log_s[inf] <- ifelse(!is.na(shape[inf]) & shape[inf] < 0, rate[inf] / shape[inf], -Inf)
  out[todo] <- if (lower.tail) {
    if (log.p) log1p(-exp(log_s)) else -expm1(log_s)
  } else {
    if (log.p) log_s else exp(log_s)
  }
  out
}

qgompertz <- function(p, shape, rate = 1, lower.tail = TRUE, log.p = FALSE) {
  d <- .pex_dist_prep(list(p = .pex_dist_p(p, lower.tail, log.p), shape = shape, rate = rate),
                      .pex_gompertz_ok)
  p <- d$args$p
  shape <- d$args$shape
  rate <- d$args$rate
  x <- numeric(length(p))
  expo <- shape == 0
  x[expo] <- stats::qexp(p[expo], rate = rate[expo])
  # A negative shape leaves a share that never has the event.
  never <- shape < 0 & p > 1 - exp(rate / shape)
  x[never] <- Inf
  g <- !expo & !never
  x[g] <- 1 / shape[g] * log1p(-log1p(-p[g]) * shape[g] / rate[g])
  d$out[d$ok] <- x
  d$out
}

rgompertz <- function(n, shape = 1, rate = 1) {
  if (length(n) > 1L) n <- length(n)
  d <- .pex_dist_prep(list(shape = shape, rate = rate), .pex_gompertz_ok, n)
  d$out[d$ok] <- qgompertz(stats::runif(sum(d$ok)), d$args$shape, d$args$rate)
  d$out
}

pllogis <- function(q, shape = 1, scale = 1, lower.tail = TRUE, log.p = FALSE) {
  .pex_dist_numeric(q = q, shape = shape, scale = scale)
  if (length(q) == 0L) return(numeric(0))
  n <- max(length(q), length(shape), length(scale))
  q <- rep_len(q, n)
  shape <- rep_len(shape, n)
  scale <- rep_len(scale, n)
  bad <- !.pex_llogis_ok(shape, scale)
  out <- rep(NA_real_, n)
  below <- !bad & !is.na(q) & q < 0
  out[below] <- .pex_dist_below(lower.tail, log.p)
  todo <- !bad & !below
  out[todo] <- stats::plogis(log(q[todo]), log(scale[todo]), 1 / shape[todo], lower.tail, log.p)
  out
}

qllogis <- function(p, shape = 1, scale = 1, lower.tail = TRUE, log.p = FALSE) {
  d <- .pex_dist_prep(list(p = .pex_dist_p(p, lower.tail, log.p), shape = shape, scale = scale),
                      .pex_llogis_ok)
  d$out[d$ok] <- exp(stats::qlogis(d$args$p, log(d$args$scale), 1 / d$args$shape))
  d$out
}

rllogis <- function(n, shape = 1, scale = 1) {
  if (length(n) > 1L) n <- length(n)
  d <- .pex_dist_prep(list(shape = shape, scale = scale), .pex_llogis_ok, n)
  d$out[d$ok] <- qllogis(stats::runif(sum(d$ok)), d$args$shape, d$args$scale)
  d$out
}

pweibullPH <- function(q, shape, scale = 1, lower.tail = TRUE, log.p = FALSE) {
  stats::pweibull(q, shape = shape, scale = scale^(-1 / shape),
                  lower.tail = lower.tail, log.p = log.p)
}

qweibullPH <- function(p, shape, scale = 1, lower.tail = TRUE, log.p = FALSE) {
  stats::qweibull(p, shape = shape, scale = scale^(-1 / shape),
                  lower.tail = lower.tail, log.p = log.p)
}

rweibullPH <- function(n, shape, scale = 1) {
  stats::rweibull(n, shape = shape, scale = scale^(-1 / shape))
}

pgengamma <- function(q, mu = 0, sigma = 1, Q, lower.tail = TRUE, log.p = FALSE) {
  .pex_dist_numeric(q = q, mu = mu, sigma = sigma, Q = Q)
  if (length(q) == 0L) return(numeric(0))
  n <- max(length(q), length(mu), length(sigma), length(Q))
  q <- rep_len(q, n)
  mu <- rep_len(mu, n)
  sigma <- rep_len(sigma, n)
  Q <- rep_len(Q, n)
  bad <- !.pex_gengamma_ok(mu, sigma, Q)
  out <- rep(NA_real_, n)
  below <- !bad & !is.na(q) & q < 0
  out[below] <- .pex_dist_below(lower.tail, log.p)
  todo <- !bad & !below & !is.na(Q)
  lnorm <- todo & Q == 0
  out[lnorm] <- stats::plnorm(q[lnorm], mu[lnorm], sigma[lnorm], lower.tail, log.p)
  # Q above 0: the gamma's lower tail is the curve's; Q below 0: its upper.
  for (positive in c(TRUE, FALSE)) {
    g <- todo & Q != 0 & (Q > 0) == positive
    w <- (log(q[g]) - mu[g]) / sigma[g]
    qq <- 1 / (Q[g] * Q[g])
    out[g] <- stats::pgamma(exp(Q[g] * w) * qq, qq, 1,
                            lower.tail = if (positive) lower.tail else !lower.tail,
                            log.p = log.p)
  }
  out
}

qgengamma <- function(p, mu = 0, sigma = 1, Q, lower.tail = TRUE, log.p = FALSE) {
  d <- .pex_dist_prep(list(p = .pex_dist_p(p, lower.tail, log.p), mu = mu, sigma = sigma, Q = Q),
                      .pex_gengamma_ok)
  p <- d$args$p
  mu <- d$args$mu
  sigma <- d$args$sigma
  Q <- d$args$Q
  p[Q < 0] <- 1 - p[Q < 0]
  x <- numeric(length(p))
  lnorm <- Q == 0
  x[lnorm] <- stats::qlnorm(p[lnorm], mu[lnorm], sigma[lnorm])
  g <- !lnorm
  x[g] <- exp(mu[g] + sigma[g] * (log(Q[g]^2 * stats::qgamma(p[g], 1 / Q[g]^2, 1)) / Q[g]))
  d$out[d$ok] <- x
  d$out
}

rgengamma <- function(n, mu = 0, sigma = 1, Q) {
  if (length(n) > 1L) n <- length(n)
  d <- .pex_dist_prep(list(mu = mu, sigma = sigma, Q = Q), .pex_gengamma_ok, n)
  mu <- d$args$mu
  sigma <- d$args$sigma
  Q <- d$args$Q
  x <- numeric(length(Q))
  # As flexsurv: n lognormal numbers drawn whatever Q is, then n gamma numbers
  # if any Q is not 0, of which the first serve.
  lognormal <- stats::rlnorm(n, mu, sigma)
  x[Q == 0] <- lognormal[which(Q == 0)]
  g <- Q != 0
  if (any(g)) {
    w <- log(Q[g]^2 * stats::rgamma(n, 1 / Q[g]^2, 1)[seq_len(sum(g))]) / Q[g]
    x[g] <- exp(mu[g] + sigma[g] * w)
  }
  d$out[d$ok] <- x
  d$out
}

# The generalized F (item 141), as flexsurv's pgenf(), qgenf() and rgenf():
# the generalized gamma where P is 0, and otherwise log T = mu + (sigma /
# delta) log F with F an F variable (.pex_genf_shapes()). qgenf() and
# rgenf() compute s1 and s2 as flexsurv does, so that a seed gives
# flexsurv's draws; pgenf() takes PExEasy's survival of the curve, whose s1
# and s2 keep their digits where P is small.
pgenf <- function(q, mu = 0, sigma = 1, Q, P, lower.tail = TRUE, log.p = FALSE) {
  .pex_dist_numeric(q = q, mu = mu, sigma = sigma, Q = Q, P = P)
  if (length(q) == 0L) return(numeric(0))
  n <- max(length(q), length(mu), length(sigma), length(Q), length(P))
  q <- rep_len(q, n)
  mu <- rep_len(mu, n)
  sigma <- rep_len(sigma, n)
  Q <- rep_len(Q, n)
  P <- rep_len(P, n)
  bad <- !.pex_genf_ok(mu, sigma, Q, P)
  out <- rep(NA_real_, n)
  below <- !bad & !is.na(q) & q < 0
  out[below] <- .pex_dist_below(lower.tail, log.p)
  todo <- !bad & !below & !is.na(P)
  gg <- todo & P == 0
  out[gg] <- pgengamma(q[gg], mu[gg], sigma[gg], Q[gg], lower.tail, log.p)
  f <- todo & P != 0
  log_s <- .pex_genf_logS(q[f], mu[f], sigma[f], Q[f], P[f])
  value <- if (lower.tail) log(-expm1(log_s)) else log_s
  out[f] <- if (log.p) value else exp(value)
  out
}

qgenf <- function(p, mu = 0, sigma = 1, Q, P, lower.tail = TRUE, log.p = FALSE) {
  d <- .pex_dist_prep(list(p = .pex_dist_p(p, lower.tail, log.p), mu = mu, sigma = sigma, Q = Q,
                           P = P), .pex_genf_ok)
  a <- d$args
  x <- numeric(length(a$p))
  gg <- a$P == 0
  x[gg] <- qgengamma(a$p[gg], a$mu[gg], a$sigma[gg], a$Q[gg])
  f <- !gg
  tmp <- a$Q[f]^2 + 2 * a$P[f]
  delta <- sqrt(tmp)
  s1 <- 2 / (tmp + a$Q[f] * delta)
  s2 <- 2 / (tmp - a$Q[f] * delta)
  x[f] <- exp(log(stats::qf(a$p[f], 2 * s1, 2 * s2)) * a$sigma[f] / delta + a$mu[f])
  d$out[d$ok] <- x
  d$out
}

rgenf <- function(n, mu = 0, sigma = 1, Q, P) {
  if (length(n) > 1L) n <- length(n)
  d <- .pex_dist_prep(list(mu = mu, sigma = sigma, Q = Q, P = P), .pex_genf_ok, n)
  a <- d$args
  x <- numeric(length(a$P))
  # As flexsurv: the generalized gamma's draws first, then the F's.
  gg <- a$P == 0
  x[gg] <- rgengamma(sum(gg), a$mu[gg], a$sigma[gg], a$Q[gg])
  f <- !gg
  if (any(f)) {
    tmp <- a$Q[f]^2 + 2 * a$P[f]
    delta <- sqrt(tmp)
    s1 <- 2 / (tmp + a$Q[f] * delta)
    s2 <- 2 / (tmp - a$Q[f] * delta)
    x[f] <- exp(log(stats::rf(sum(f), 2 * s1, 2 * s2)) * a$sigma[f] / delta + a$mu[f])
  }
  d$out[d$ok] <- x
  d$out
}

# flexsurv's dbase() (quantiles, `p` first) and rbase() (draws): the arguments
# recycled to one length; NaN where a parameter is out of range or NaN, or a
# probability outside 0 to 1; NA where an argument is NA; `ok` the other
# positions, and `args` the arguments there.
.pex_dist_prep <- function(args, valid, n = max(lengths(args))) {
  args <- lapply(args, rep, length.out = n)
  out <- numeric(n)
  out[!do.call(valid, args[names(args) != "p"])] <- NaN
  missing <- logical(n)
  for (a in args) {
    out[is.nan(a)] <- NaN
    missing <- missing | (is.na(a) & !is.nan(a))
  }
  if (!is.null(args$p)) out[args$p < 0 | args$p > 1] <- NaN
  out[missing] <- NA
  ok <- !is.nan(out) & !missing
  list(out = out, ok = ok, args = lapply(args, `[`, ok))
}

.pex_dist_p <- function(p, lower.tail, log.p) {
  if (log.p) p <- exp(p)
  if (!lower.tail) p <- 1 - p
  p
}

.pex_dist_below <- function(lower.tail, log.p) {
  p <- if (lower.tail) 0 else 1
  if (log.p) log(p) else p
}

.pex_dist_numeric <- function(...) {
  args <- list(...)
  for (name in names(args)) {
    if (!is.numeric(args[[name]])) {
      stop(sprintf("Non-numeric value supplied for `%s`", name), call. = FALSE)
    }
  }
}

# The parameters each distribution accepts (flexsurv's checks, with their
# warnings); an NA parameter is accepted, to give NA.
.pex_gompertz_ok <- function(shape, rate) {
  bad <- !is.na(rate) & rate < 0
  if (any(bad)) warning("Negative rate parameter", call. = FALSE)
  !bad
}

.pex_llogis_ok <- function(shape, scale) {
  if (any(!is.na(shape) & shape < 0)) warning("Non-positive shape parameter", call. = FALSE)
  if (any(!is.na(scale) & scale < 0)) warning("Non-positive scale parameter", call. = FALSE)
  !((!is.na(shape) & shape <= 0) | (!is.na(scale) & scale <= 0))
}

.pex_gengamma_ok <- function(mu, sigma, Q) {
  bad <- !is.na(sigma) & sigma < 0
  if (any(bad)) warning("Negative scale parameter \"sigma\"", call. = FALSE)
  !bad
}

.pex_genf_ok <- function(mu, sigma, Q, P) {
  bad_sigma <- !is.na(sigma) & sigma < 0
  if (any(bad_sigma)) warning("Negative scale parameter \"sigma\"", call. = FALSE)
  bad_p <- !is.na(P) & P < 0
  if (any(bad_p)) warning("Negative shape parameter \"P\"", call. = FALSE)
  !(bad_sigma | bad_p)
}
