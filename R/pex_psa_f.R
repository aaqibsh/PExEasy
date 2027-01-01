# Probabilistic sensitivity analysis: distributions, samples, runs, summaries ---

# PSA -------------------------------------------------------------------------------

.pex_qtriangle <- function(u, a, mode, b) {
  fc <- (mode - a) / (b - a)
  ifelse(u < fc, a + sqrt(u * (b - a) * (mode - a)),
         b - sqrt((1 - u) * (b - a) * (b - mode)))
}

# Quantiles of a beta-PERT distribution from a to b with its mode at `mode`
# (D194): a + (b - a) times a beta quantile of shapes 1 + 4 (mode - a) / (b - a)
# and 1 + 4 (b - mode) / (b - a); its mean is (a + 4 mode + b) / 6.
.pex_qpert <- function(u, a, mode, b) {
  r <- b - a
  a + r * stats::qbeta(u, 1 + 4 * (mode - a) / r, 1 + 4 * (b - mode) / r)
}

# Quantiles of a distribution cut at `a` and `b`, either missing for none
# (D209, D329): `p` and `q` are its distribution and quantile functions, with
# their parameters set. Where the lower bound is above `mid`, the upper
# tail's probabilities keep their digits.
.pex_qtrunc <- function(u, p, q, a, b, mid) {
  a <- if (length(a) == 0L || is.na(a)) -Inf else a
  b <- if (length(b) == 0L || is.na(b)) Inf else b
  x <- if (a > mid) {
    qa <- p(a, lower.tail = FALSE)
    qb <- p(b, lower.tail = FALSE)
    q(qa - u * (qa - qb), lower.tail = FALSE)
  } else {
    pa <- p(a)
    pb <- p(b)
    q(pa + u * (pb - pa))
  }
  pmin(pmax(x, a), b)
}

# A normal distribution with mean `mu` and standard deviation `sigma`, a
# gamma with mean `mu` and standard error `sigma` (shape mu^2 / sigma^2), and
# a lognormal with median `mu` and log-scale standard error `sigma`, each cut
# at `a` and `b`.
.pex_qtruncnorm <- function(u, mu, sigma, a, b) {
  .pex_qtrunc(u, function(x, ...) stats::pnorm(x, mu, sigma, ...),
              function(p, ...) stats::qnorm(p, mu, sigma, ...), a, b, mu)
}
.pex_qtruncgamma <- function(u, mu, sigma, a, b) {
  shape <- mu^2 / sigma^2
  scale <- sigma^2 / mu
  .pex_qtrunc(u, function(x, ...) stats::pgamma(x, shape, scale = scale, ...),
              function(p, ...) stats::qgamma(p, shape, scale = scale, ...), a, b, mu)
}
.pex_qtrunclnorm <- function(u, mu, sigma, a, b) {
  .pex_qtrunc(u, function(x, ...) stats::plnorm(x, log(mu), sigma, ...),
              function(p, ...) stats::qlnorm(p, log(mu), sigma, ...), a, b, mu)
}

.pex_quantile <- function(par, u) {
  v <- par$value
  switch(par$dist,
         normal = stats::qnorm(u, v, par$se),
         beta = qbeta_mse(u, v, par$se),
         gamma = qgamma_mse(u, v, par$se),
         lognormal = stats::qlnorm(u, log(v), par$se),
         uniform = stats::qunif(u, par$min, par$max),
         triangular = .pex_qtriangle(u, par$min, v, par$max),
         pert = .pex_qpert(u, par$min, v, par$max),
         truncnormal = .pex_qtruncnorm(u, v, par$se, par$min, par$max),
         truncgamma = .pex_qtruncgamma(u, v, par$se, par$min, par$max),
         trunclognormal = .pex_qtrunclnorm(u, v, par$se, par$min, par$max),
         # Moved to start at min (item 230).
         shiftedgamma = par$min + qgamma_mse(u, v - par$min, par$se),
         shiftedlognormal = par$min + stats::qlnorm(u, log(v - par$min), par$se),
         rep(v, length(u)))
}

#' Standard error from a confidence interval
#'
#' Converts a confidence interval into the standard error that a PExEasy
#' parameter's distribution takes, for estimates published with an interval
#' only.
#'
#' For a lognormal distribution the standard error is on the log scale,
#' \eqn{(\log(upper) - \log(lower)) / (2 z)}{(log(upper) - log(lower)) /
#' (2 z)}, where \eqn{z} is the standard normal quantile of the confidence
#' level (1.96 for 95%): the interval of a ratio, such as a hazard ratio, is
#' symmetric on that scale. For the normal, beta and gamma distributions it
#' is \eqn{(upper - lower) / (2 z)}{(upper - lower) / (2 z)}, the normal
#' approximation; beta and gamma distributions with this standard error have
#' an interval close to the published one unless it is very skewed. Given
#' the parameter's `value`, the standard error of a beta or gamma
#' distribution is instead fitted to both limits: the one whose distribution
#' with that mean has the interval closest to them (least squares of the two
#' limits). The normal's formula above is already that fit, and the
#' lognormal's is the fit on the log scale. The app shows the interval each
#' distribution then has, to check.
#'
#' @param lower,upper Lower and upper limits of the interval (vectors of the
#'   same length).
#' @param dist The parameter's distribution: `"normal"`, `"lognormal"`,
#'   `"beta"` or `"gamma"`. It has no default, because the lognormal's
#'   standard error is on another scale.
#' @param level Confidence level of the interval.
#' @param value The parameter's value (the mean of a beta or gamma
#'   distribution), one for all intervals or one each, to fit the standard
#'   error of a beta or gamma distribution to both limits; `NULL`, the
#'   default, gives the normal approximation.
#'
#' @return The standard error, one per interval.
#' @export
#'
#' @examples
#' # A hazard ratio of 0.509 (95% CI 0.365 to 0.710), a lognormal parameter
#' pex_se_from_ci(0.365, 0.710, "lognormal")
#' # A utility of 0.85 (95% CI 0.79 to 0.91), a beta parameter
#' pex_se_from_ci(0.79, 0.91, "beta")
#' # A cost of 2,756 (95% CI 1,500 to 4,500), a gamma parameter fitted to both
#' # limits
#' pex_se_from_ci(1500, 4500, "gamma", value = 2756)
pex_se_from_ci <- function(lower, upper, dist, level = 0.95, value = NULL) {
  dist <- match.arg(dist, c("normal", "lognormal", "beta", "gamma"))
  if (length(lower) != length(upper)) {
    stop("pex_se_from_ci(): 'lower' and 'upper' must have the same length.", call. = FALSE)
  }
  if (!is.numeric(lower) || !is.numeric(upper) || length(lower) == 0L ||
      !all(is.finite(lower) & is.finite(upper) & lower < upper)) {
    stop("pex_se_from_ci(): 'lower' and 'upper' must be numbers, each lower limit below ",
         "its upper limit.", call. = FALSE)
  }
  if (!is.numeric(level) || length(level) != 1L || !is.finite(level) || level <= 0 ||
      level >= 1) {
    stop("pex_se_from_ci(): 'level' must be a number between 0 and 1, such as 0.95.",
         call. = FALSE)
  }
  bad <- switch(dist, lognormal = any(lower <= 0), beta = any(lower < 0 | upper > 1),
                gamma = any(lower < 0), FALSE)
  if (bad) {
    stop("pex_se_from_ci(): a ", dist, " interval needs limits ",
         switch(dist, lognormal = "greater than 0", beta = "between 0 and 1",
                gamma = "of 0 or more"), ".", call. = FALSE)
  }
  if (!is.null(value)) {
    if (!is.numeric(value) || !length(value) %in% c(1L, length(lower)) ||
        !all(is.finite(value))) {
      stop("pex_se_from_ci(): 'value' must be numbers, one for all intervals or one each.",
           call. = FALSE)
    }
    value <- rep_len(value, length(lower))
    if (dist %in% c("beta", "gamma")) {
      ok <- if (dist == "beta") value > 0 & value < 1 else value > 0
      if (!all(ok)) {
        stop("pex_se_from_ci(): a ", dist, " distribution needs a value ",
             if (dist == "beta") "between 0 and 1" else "above 0", ".", call. = FALSE)
      }
      return(vapply(seq_along(lower), function(k) {
        .pex_se_fit(lower[k], upper[k], dist, level, value[k])
      }, numeric(1)))
    }
  }
  z <- stats::qnorm((1 + level) / 2)
  if (dist == "lognormal") (log(upper) - log(lower)) / (2 * z) else (upper - lower) / (2 * z)
}

# The standard error whose beta or gamma distribution with mean `value` has the
# interval closest to the limits: the least squares fit of the two quantiles
# (D60). A grid of standard errors, evenly spaced on the log scale from far
# below the normal approximation to the largest a beta can have (or far above
# the approximation for a gamma), finds the region of the best fit, and
# optimize() refines it between the grid's neighbours, so that a flat or
# uneven loss does not stop the search at a poor value.
.pex_se_fit <- function(lower, upper, dist, level, value) {
  p <- c(1 - level, 1 + level) / 2
  width <- (upper - lower) / (2 * stats::qnorm(p[2L]))
  top <- if (dist == "beta") sqrt(value * (1 - value)) * (1 - 1e-9) else 100 * width
  bottom <- min(width / 100, top / 1e4)
  loss <- function(se) {
    q <- .pex_quantile(list(value = value, dist = dist, se = se), p)
    sum((q - c(lower, upper))^2)
  }
  grid <- exp(seq(log(bottom), log(top), length.out = 200L))
  k <- which.min(vapply(grid, loss, numeric(1)))
  ends <- grid[c(max(k - 1L, 1L), min(k + 1L, length(grid)))]
  stats::optimize(loss, ends, tol = 1e-10 * width)$minimum
}

.pex_check_n <- function(x, arg, max = Inf) {
  if (!is.numeric(x) || length(x) != 1L || !is.finite(x) || x < 1 ||
      x != round(x) || x > max) {
    range <- if (is.finite(max)) {
      paste("between 1 and", format(max, big.mark = ",", scientific = FALSE))
    } else {
      "of at least 1"
    }
    stop("'", arg, "' must be a whole number ", range, ".", call. = FALSE)
  }
  as.integer(x)
}

#' Sample parameter values for probabilistic sensitivity analysis
#'
#' Draws `n_sim` values of every parameter from its distribution by inverse
#' transform sampling: one uniform draw per sample and uncertain parameter,
#' in the order of the parameters table, mapped through the distribution's
#' quantile function ([qbeta_mse()], [qgamma_mse()], [stats::qnorm()],
#' [stats::qlnorm()], [stats::qunif()], a triangular, a beta-PERT or a
#' truncated normal quantile). Fixed parameters keep their value.
#'
#' Correlated parameters (the `correlations` of [pex_model()]) are sampled
#' with a Gaussian copula, as in heemod: their uniform draws are turned into
#' standard normal scores, multiplied by the Cholesky factor of their
#' correlation matrix and turned back into uniforms before the quantile
#' functions. Normal parameters then have exactly the given correlations (and
#' with their standard errors a multivariate normal distribution), lognormal
#' parameters have them between their logarithms, and the other
#' distributions between their normal scores, whose rank (Spearman)
#' correlation is \eqn{6 \arcsin(\rho / 2) / \pi}, within 0.02 of
#' \eqn{\rho}. A correlation of the kind `"rank"` is first turned into the
#' correlation of normal scores that gives it, \eqn{2 \sin(\pi \rho / 6)},
#' so the two parameters have exactly that rank correlation whatever their
#' distributions. Each parameter keeps its own distribution, and parameters
#' without correlations get the same samples as in a model without any.
#'
#' Parameters with the distribution `"samples"` take no uniform number: they
#' are drawn from their sets of samples (the `samples` of [pex_model()], see
#' [pex_set_samples()]), after the uniform numbers of the other parameters,
#' so that these take the values they would take with those parameters
#' fixed. In each sample, the parameters of a set take the values of one of
#' its samples together, which keeps their joint distribution; the sets are
#' drawn independently, in the order of their first rows, with the rule of
#' hesim's `custom()` distribution: a set with as many samples as `n_sim`
#' gives sample i its sample i; a larger set, the first `n_sim` of its
#' samples in a random order (`order(runif(n))`, without replacement); a
#' smaller one, samples drawn with replacement (`ceiling(n * runif(n_sim))`
#' for a set of `n` samples).
#'
#' The parameters of a group of the `dirichlet` table of [pex_model()] are
#' drawn together from a Dirichlet distribution with parameters
#' \eqn{\alpha_i = n v_i / \sum_j v_j}, where \eqn{v_i} are their values and
#' \eqn{n} the total of their counts: each takes its uniform number, in the
#' order of the parameters table, through the quantile function of a gamma
#' distribution of shape \eqn{\alpha_i} ([stats::qgamma()]), and is divided
#' by the sum of its group's draws. Their means are then their values, each
#' has a beta distribution with parameters \eqn{\alpha_i} and
#' \eqn{n - \alpha_i}, and each sample of the group adds up to exactly 1.
#'
#' The model's `constraints` (item 123) are kept in every sample: a sample
#' in which a `lower` parameter is above its `upper` one is drawn again,
#' with all its drawn parameters (independent uniform numbers whatever the
#' sampling; the parameters of sets of samples keep their values), until it
#' keeps them all, so that the samples come from the parameters' joint
#' distribution restricted to the orders. The attribute `redrawn` of the
#' result counts the draws made again.
#'
#' With `sampling = "latin"`, the uniform numbers form a Latin hypercube
#' (McKay, Beckman and Conover, 1979): for each uncertain parameter, the
#' interval from 0 to 1 is split into `n_sim` equal parts, and each sample
#' takes a point drawn uniformly in one of them, the parts in a random order
#' of their own for each parameter. Each parameter's samples then cover its
#' distribution evenly, which makes the PSA's means and percentiles more
#' precise for the same number of samples. The points are drawn first, then
#' each parameter's order (`order(runif(n_sim))`), so that the draws take
#' twice as many random numbers. The Gaussian copula and the Dirichlet
#' division come after: the first parameter of a correlated group keeps
#' exactly one sample in each part, and the others, and the parameters of a
#' Dirichlet group, keep it only approximately.
#'
#' With `sampling = "sobol"`, the uniform numbers are Sobol points (Sobol,
#' 1967) with the direction numbers of Joe and Kuo (2008), for up to 500
#' uncertain parameters, each parameter's coordinates shifted by a random
#' 31-bit number (a random digital shift, drawn with the seed), so that the
#' samples are random and their means unbiased, yet spread more evenly than
#' random ones, in every pair of parameters too; a number of samples that is a
#' power of 2 keeps that balance best (D299).
#'
#' With `sampling = "antithetic"`, each uniform number drawn is followed by
#' its mirror, one minus it, for every parameter at once (item 177): the
#' samples come in pairs whose errors in the PSA's means largely cancel when
#' the results move with the parameters in one direction, so the means are
#' more precise for the same number of samples; the pairs also show whether
#' the random numbers sway a result. An odd number of samples ends on an
#' unpaired one. The Gaussian copula and the Dirichlet division keep each
#' pair's mirroring for the normal scores (a sample's scores are the other's
#' with the sign changed).
#' @param model A `pex_model`.
#' @param n_sim Number of samples.
#' @param seed Random seed. If not `NULL`, [set.seed()] is called with it, so
#'   the same seed always gives the same samples.
#' @param sampling How the uniform numbers are drawn: `"random"` (independent
#'   draws, simple Monte Carlo), `"latin"` (a Latin hypercube), `"sobol"`
#'   (randomly shifted Sobol points) or `"antithetic"` (mirrored pairs).
#'
#' @return A numeric matrix with one row per sample and one column per
#'   parameter.
#' @export
#'
#' @examples
#' head(pex_sample_parameters(pex_example("hiv"), n_sim = 5, seed = 1))
#' # A Latin hypercube: one sample in each tenth of each distribution, such
#' # as that of n_AA, a gamma distribution of shape 1251
#' x <- pex_sample_parameters(pex_example("hiv"), n_sim = 10, seed = 1,
#'                            sampling = "latin")
#' sort(ceiling(10 * pgamma(x[, "n_AA"], 1251)))
pex_sample_parameters <- function(model, n_sim, seed = NULL,
                                  sampling = c("random", "latin", "sobol", "antithetic")) {
  model <- .pex_read_model(model, "pex_sample_parameters")
  n_sim <- .pex_check_n(n_sim, "n_sim", max = 1e6)
  sampling <- .pex_match_arg(sampling, "sampling", "pex_sample_parameters")
  log <- .pex_new_log()
  .pex_check_parameters(log, model)
  .pex_check_correlations(log, model)
  .pex_check_constraints(log, model)
  .pex_stop_on_errors(.pex_log_df(log))
  p <- model$parameters
  out <- matrix(rep(p$value, each = n_sim), n_sim, nrow(p),
                dimnames = list(NULL, p$name))
  unc <- which(!p$dist %in% c("fixed", "samples"))
  groups <- .pex_dirichlet_groups(model)
  alpha <- stats::setNames(unlist(lapply(groups, `[[`, "alpha")),
                           unlist(lapply(groups, `[[`, "parameter")))
  # The PSA's generator (item 232), the session's put back afterwards.
  rng <- model$settings$psa_rng %||% "Mersenne-Twister"
  if (!identical(rng, RNGkind()[1L])) {
    old_kind <- RNGkind()
    # Without a seed, the PSA's generator starts from a number drawn from the
    # session's, which moves on, so that the next PSA draws other samples
    # rather than the same again (D417).
    if (is.null(seed)) seed <- sample.int(.Machine$integer.max, 1L)
    restore <- .pex_keep_random()
    on.exit({
      RNGkind(old_kind[1L], old_kind[2L], old_kind[3L])
      restore()
    }, add = TRUE)
    suppressWarnings(RNGkind(rng))
  }
  if (!is.null(seed)) set.seed(seed)
  u <- .pex_psa_uniforms(n_sim, length(unc), sampling)
  inside <- \(x) pmin(pmax(x, .Machine$double.xmin), 1 - .Machine$double.eps / 2)
  r <- .pex_correlation_matrix(model)
  if (!is.null(r)) {
    # Gaussian copula, or Student's t (item 227): the normal scores divided by
    # the square root of a chi-squared over its degrees of freedom, one per
    # sample, drawn after the uniforms so that the Gaussian's draws stay as
    # they were. pnorm() rounds to exactly 1 above about 8.3 standard
    # deviations; the uniforms stay inside (0, 1), as those of runif() do, so
    # that every quantile is finite.
    cols <- match(rownames(r), p$name[unc])
    z <- stats::qnorm(u[, cols, drop = FALSE]) %*% chol(r)
    if (identical(model$settings$psa_copula, "t")) {
      df <- model$settings$psa_copula_df %||% 4
      z <- z / sqrt(stats::rchisq(n_sim, df) / df)
      u[, cols] <- inside(stats::pt(z, df))
    } else {
      u[, cols] <- inside(stats::pnorm(z))
    }
  }
  # Archimedean copulas, a group of parameters each (item 227).
  for (g in .pex_archimedean_groups(model)) {
    cols <- match(g$parameters, p$name[unc])
    u[, cols] <- inside(.pex_archimedean_uniforms(u[, cols, drop = FALSE], g$kind, g$tau))
  }
  for (q in seq_along(unc)) {
    k <- unc[q]
    out[, k] <- if (p$dist[k] == "dirichlet") {
      stats::qgamma(u[, q], alpha[[p$name[k]]])
    } else {
      .pex_quantile(p[k, ], u[, q])
    }
  }
  for (g in groups) {
    total <- rowSums(out[, g$col, drop = FALSE])
    if (any(total == 0)) {
      stop("Dirichlet group ", .pex_q(g$group), ": its counts are too small to draw from ",
           "(every draw of a sample was 0). Use larger counts.", call. = FALSE)
    }
    out[, g$col] <- out[, g$col, drop = FALSE] / total
  }
  for (set in .pex_samples_sets(model)) {
    out[, colnames(set$values)] <- set$values[.pex_samples_rows(set$n, n_sim), , drop = FALSE]
  }
  if (nrow(model$constraints %||% data.frame()) > 0L) out <- .pex_apply_constraints(model, out)
  out
}

# Orders that every sample keeps (item 123): the samples that break one are
# drawn again, all their drawn parameters (those of sets of samples stay),
# with independent uniform numbers whatever the sampling, until none breaks
# one; the samples thus come from the parameters' joint distribution
# restricted to the orders. The attribute `redrawn` counts the draws made
# again. Draws that keep the orders less than once in 1,000 stop it.
.pex_apply_constraints <- function(model, out) {
  cs <- model$constraints
  free <- model
  free$constraints <- cs[0L, , drop = FALSE]
  drawn <- which(model$parameters$dist != "samples")
  broken <- function(x) {
    which(rowSums(x[, cs$lower, drop = FALSE] > x[, cs$upper, drop = FALSE]) > 0L)
  }
  bad <- broken(out)
  redrawn <- 0L
  while (length(bad) > 0L) {
    redrawn <- redrawn + length(bad)
    if (redrawn > 1000 * nrow(out)) {
      stop("The PSA's constraints hold in fewer than 1 draw in 1,000 (",
           paste(paste(cs$lower, "at most", cs$upper), collapse = "; "), "): check that the ",
           "parameters' distributions can keep them.", call. = FALSE)
    }
    new <- pex_sample_parameters(free, length(bad), seed = NULL, sampling = "random")
    out[bad, drawn] <- new[, drawn]
    bad <- bad[broken(out[bad, , drop = FALSE])]
  }
  attr(out, "redrawn") <- redrawn
  out
}

# The PSA's uniform numbers, a matrix with a row per sample and a column per
# uncertain parameter: independent draws, or a Latin hypercube (D196), whose
# columns each take a point in every one of n equal parts of (0, 1), the parts
# in a random order. A Latin hypercube draws the points, then each column's
# order, so that it always takes 2 n k random numbers (.pex_psa_draws()).
.pex_psa_uniforms <- function(n, k, sampling = "random") {
  if (sampling == "sobol") return(.pex_sobol(n, k))
  # Mirrored pairs (item 177): ceiling(n / 2) rows of uniforms, each followed
  # by one minus it.
  if (sampling == "antithetic") {
    half <- ceiling(n / 2)
    u <- matrix(stats::runif(half * k), half, k)
    both <- matrix(0, 2L * half, k)
    both[2L * seq_len(half) - 1L, ] <- u
    both[2L * seq_len(half), ] <- 1 - u
    return(both[seq_len(n), , drop = FALSE])
  }
  u <- matrix(stats::runif(n * k), n, k)
  if (sampling == "latin" && k > 0L) {
    parts <- matrix(vapply(seq_len(k), \(j) order(stats::runif(n)), integer(n)), n, k)
    # runif() never gives 0 or 1; the bound keeps a sum rounded up to 1 out.
    u <- pmin((parts - 1 + u) / n, 1 - .Machine$double.eps / 2)
  }
  u
}

# Sobol points (D299): n points in k dimensions in their natural order, the
# j-th coordinate of point i the exclusive-or of the direction numbers of
# the bits of i - 1, as 31-bit integers, each dimension shifted by a random
# 31-bit number (a random digital shift, k uniforms) so that the points are
# random but keep their balance; coordinates in (0, 1). Joe and Kuo's
# direction numbers give up to 500 dimensions.
.pex_sobol <- function(n, k) {
  if (k > length(.pex_sobol_table) + 1L) {
    stop("Sobol points are available for up to ", length(.pex_sobol_table) + 1L,
         " uncertain parameters; this model has ", k, ": use Latin hypercube sampling.",
         call. = FALSE)
  }
  shift <- floor(stats::runif(k) * 2^31)
  bits <- max(1L, ceiling(log2(n)))
  index <- seq_len(n) - 1L
  out <- matrix(0, n, k)
  for (d in seq_len(k)) {
    m <- rep(1L, bits)
    if (d > 1L) {
      row <- as.integer(strsplit(.pex_sobol_table[d - 1L], " ", fixed = TRUE)[[1L]])
      s <- row[1L]
      a <- row[2L]
      m <- c(row[-(1:2)], integer(max(0L, bits - s)))[seq_len(max(bits, s))]
      for (i in seq_len(bits)[seq_len(bits) > s]) {
        mi <- bitwXor(m[i - s], bitwShiftL(m[i - s], s))
        for (t in seq_len(s - 1L)) {
          if (bitwAnd(bitwShiftR(a, s - 1L - t), 1L) == 1L) {
            mi <- bitwXor(mi, bitwShiftL(m[i - t], t))
          }
        }
        m[i] <- mi
      }
    }
    x <- integer(n)
    for (b in seq_len(bits)) {
      on <- bitwAnd(index, bitwShiftL(1L, b - 1L)) != 0L
      x[on] <- bitwXor(x[on], bitwShiftL(m[b], 31L - b))
    }
    out[, d] <- (bitwXor(x, as.integer(shift[d])) + 0.5) / 2^31
  }
  out
}

# The direction numbers of Sobol points for dimensions 2 to 500 (Joe and Kuo,
# 2008; their file new-joe-kuo-6.21201): the degree s of each dimension's
# primitive polynomial, its coefficients a and the first numbers m_1 to m_s.
# Copyright (c) 2008, Frances Y. Kuo and Stephen Joe, under their BSD-style
# licence (inst/COPYRIGHTS).
.pex_sobol_table <- c(
  "1 0 1", "2 1 1 3", "3 1 1 3 1", "3 2 1 1 1", "4 1 1 1 3 3", "4 4 1 3 5 13", "5 2 1 1 5 5 17",
  "5 4 1 1 5 5 5", "5 7 1 1 7 11 19", "5 11 1 1 5 1 1", "5 13 1 1 1 3 11", "5 14 1 3 5 5 31",
  "6 1 1 3 3 9 7 49", "6 13 1 1 1 15 21 21", "6 16 1 3 1 13 27 49", "6 19 1 1 1 15 7 5",
  "6 22 1 3 1 15 13 25", "6 25 1 1 5 5 19 61", "7 1 1 3 7 11 23 15 103", "7 4 1 3 7 13 13 15 69",
  "7 7 1 1 3 13 7 35 63", "7 8 1 3 5 9 1 25 53", "7 14 1 3 1 13 9 35 107",
  "7 19 1 3 1 5 27 61 31", "7 21 1 1 5 11 19 41 61", "7 28 1 3 5 3 3 13 69",
  "7 31 1 1 7 13 1 19 1", "7 32 1 3 7 5 13 19 59", "7 37 1 1 3 9 25 29 41",
  "7 41 1 3 5 13 23 1 55", "7 42 1 3 7 3 13 59 17", "7 50 1 3 1 3 5 53 69",
  "7 55 1 1 5 5 23 33 13", "7 56 1 1 7 7 1 61 123", "7 59 1 1 7 9 13 61 49",
  "7 62 1 3 3 5 3 55 33", "8 14 1 3 1 15 31 13 49 245", "8 21 1 3 5 15 31 59 63 97",
  "8 22 1 3 1 11 11 11 77 249", "8 38 1 3 1 11 27 43 71 9", "8 47 1 1 7 15 21 11 81 45",
  "8 49 1 3 7 3 25 31 65 79", "8 50 1 3 1 1 19 11 3 205", "8 52 1 1 5 9 19 21 29 157",
  "8 56 1 3 7 11 1 33 89 185", "8 67 1 3 3 3 15 9 79 71", "8 70 1 3 7 11 15 39 119 27",
  "8 84 1 1 3 1 11 31 97 225", "8 97 1 1 1 3 23 43 57 177", "8 103 1 3 7 7 17 17 37 71",
  "8 115 1 3 1 5 27 63 123 213", "8 122 1 1 3 5 11 43 53 133", "9 8 1 3 5 5 29 17 47 173 479",
  "9 13 1 3 3 11 3 1 109 9 69", "9 16 1 1 1 5 17 39 23 5 343", "9 22 1 3 1 5 25 15 31 103 499",
  "9 25 1 1 1 11 11 17 63 105 183", "9 44 1 1 5 11 9 29 97 231 363",
  "9 47 1 1 5 15 19 45 41 7 383", "9 52 1 3 7 7 31 19 83 137 221",
  "9 55 1 1 1 3 23 15 111 223 83", "9 59 1 1 5 13 31 15 55 25 161",
  "9 62 1 1 3 13 25 47 39 87 257", "9 67 1 1 1 11 21 53 125 249 293",
  "9 74 1 1 7 11 11 7 57 79 323", "9 81 1 1 5 5 17 13 81 3 131", "9 82 1 1 7 13 23 7 65 251 475",
  "9 87 1 3 5 1 9 43 3 149 11", "9 91 1 1 3 13 31 13 13 255 487", "9 94 1 3 3 1 5 63 89 91 127",
  "9 103 1 1 3 3 1 19 123 127 237", "9 104 1 1 5 7 23 31 37 243 289",
  "9 109 1 1 5 11 17 53 117 183 491", "9 122 1 1 1 5 1 13 13 209 345",
  "9 124 1 1 3 15 1 57 115 7 33", "9 137 1 3 1 11 7 43 81 207 175",
  "9 138 1 3 1 1 15 27 63 255 49", "9 143 1 3 5 3 27 61 105 171 305",
  "9 145 1 1 5 3 1 3 57 249 149", "9 152 1 1 3 5 5 57 15 13 159",
  "9 157 1 1 1 11 7 11 105 141 225", "9 167 1 3 3 5 27 59 121 101 271",
  "9 173 1 3 5 9 11 49 51 59 115", "9 176 1 1 7 1 23 45 125 71 419",
  "9 181 1 1 3 5 23 5 105 109 75", "9 182 1 1 7 15 7 11 67 121 453",
  "9 185 1 3 7 3 9 13 31 27 449", "9 191 1 3 1 15 19 39 39 89 15",
  "9 194 1 1 1 1 1 33 73 145 379", "9 199 1 3 1 15 15 43 29 13 483",
  "9 218 1 1 7 3 19 27 85 131 431", "9 220 1 3 3 3 5 35 23 195 349",
  "9 227 1 3 3 7 9 27 39 59 297", "9 229 1 1 3 9 11 17 13 241 157",
  "9 230 1 3 7 15 25 57 33 189 213", "9 234 1 1 7 1 9 55 73 83 217",
  "9 236 1 3 3 13 19 27 23 113 249", "9 241 1 3 5 3 23 43 3 253 479",
  "9 244 1 1 5 5 11 5 45 117 217", "9 253 1 3 3 7 29 37 33 123 147",
  "10 4 1 3 1 15 5 5 37 227 223 459", "10 13 1 1 7 5 5 39 63 255 135 487",
  "10 19 1 3 1 7 9 7 87 249 217 599", "10 22 1 1 3 13 9 47 7 225 363 247",
  "10 50 1 3 7 13 19 13 9 67 9 737", "10 55 1 3 5 5 19 59 7 41 319 677",
  "10 64 1 1 5 3 31 63 15 43 207 789", "10 69 1 1 7 9 13 39 3 47 497 169",
  "10 98 1 3 1 7 21 17 97 19 415 905", "10 107 1 3 7 1 3 31 71 111 165 127",
  "10 115 1 1 5 11 1 61 83 119 203 847", "10 121 1 3 3 13 9 61 19 97 47 35",
  "10 127 1 1 7 7 15 29 63 95 417 469", "10 134 1 3 1 9 25 9 71 57 213 385",
  "10 140 1 3 5 13 31 47 101 57 39 341", "10 145 1 1 3 3 31 57 125 173 365 551",
  "10 152 1 3 7 1 13 57 67 157 451 707", "10 158 1 1 1 7 21 13 105 89 429 965",
  "10 161 1 1 5 9 17 51 45 119 157 141", "10 171 1 3 7 7 13 45 91 9 129 741",
  "10 181 1 3 7 1 23 57 67 141 151 571", "10 194 1 1 3 11 17 47 93 107 375 157",
  "10 199 1 3 3 5 11 21 43 51 169 915", "10 203 1 1 5 3 15 55 101 67 455 625",
  "10 208 1 3 5 9 1 23 29 47 345 595", "10 227 1 3 7 7 5 49 29 155 323 589",
  "10 242 1 3 3 7 5 41 127 61 261 717", "10 251 1 3 7 7 17 23 117 67 129 1009",
  "10 253 1 1 3 13 11 39 21 207 123 305", "10 265 1 1 3 9 29 3 95 47 231 73",
  "10 266 1 3 1 9 1 29 117 21 441 259", "10 274 1 3 1 13 21 39 125 211 439 723",
  "10 283 1 1 7 3 17 63 115 89 49 773", "10 289 1 3 7 13 11 33 101 107 63 73",
  "10 295 1 1 5 5 13 57 63 135 437 177", "10 301 1 1 3 7 27 63 93 47 417 483",
  "10 316 1 1 3 1 23 29 1 191 49 23", "10 319 1 1 3 15 25 55 9 101 219 607",
  "10 324 1 3 1 7 7 19 51 251 393 307", "10 346 1 3 3 3 25 55 17 75 337 3",
  "10 352 1 1 1 13 25 17 65 45 479 413", "10 361 1 1 7 7 27 49 99 161 213 727",
  "10 367 1 3 5 1 23 5 43 41 251 857", "10 382 1 3 3 7 11 61 39 87 383 835",
  "10 395 1 1 3 15 13 7 29 7 505 923", "10 398 1 3 7 1 5 31 47 157 445 501",
  "10 400 1 1 3 7 1 43 9 147 115 605", "10 412 1 3 3 13 5 1 119 211 455 1001",
  "10 419 1 1 3 5 13 19 3 243 75 843", "10 422 1 3 7 7 1 19 91 249 357 589",
  "10 426 1 1 1 9 1 25 109 197 279 411", "10 428 1 3 1 15 23 57 59 135 191 75",
  "10 433 1 1 5 15 29 21 39 253 383 349", "10 446 1 3 3 5 19 45 61 151 199 981",
  "10 454 1 3 5 13 9 61 107 141 141 1", "10 457 1 3 1 11 27 25 85 105 309 979",
  "10 472 1 3 3 11 19 7 115 223 349 43", "10 493 1 1 7 9 21 39 123 21 275 927",
  "10 505 1 1 7 13 15 41 47 243 303 437", "10 508 1 1 1 7 7 3 15 99 409 719",
  "11 2 1 3 3 15 27 49 113 123 113 67 469", "11 11 1 3 7 11 3 23 87 169 119 483 199",
  "11 21 1 1 5 15 7 17 109 229 179 213 741", "11 22 1 1 5 13 11 17 25 135 403 557 1433",
  "11 35 1 3 1 1 1 61 67 215 189 945 1243", "11 49 1 1 7 13 17 33 9 221 429 217 1679",
  "11 50 1 1 3 11 27 3 15 93 93 865 1049", "11 56 1 3 7 7 25 41 121 35 373 379 1547",
  "11 61 1 3 3 9 11 35 45 205 241 9 59", "11 70 1 3 1 7 3 51 7 177 53 975 89",
  "11 74 1 1 3 5 27 1 113 231 299 759 861", "11 79 1 3 3 15 25 29 5 255 139 891 2031",
  "11 84 1 3 1 1 13 9 109 193 419 95 17", "11 88 1 1 7 9 3 7 29 41 135 839 867",
  "11 103 1 1 7 9 25 49 123 217 113 909 215", "11 104 1 1 7 3 23 15 43 133 217 327 901",
  "11 112 1 1 3 3 13 53 63 123 477 711 1387", "11 115 1 1 3 15 7 29 75 119 181 957 247",
  "11 117 1 1 1 11 27 25 109 151 267 99 1461", "11 122 1 3 7 15 5 5 53 145 11 725 1501",
  "11 134 1 3 7 1 9 43 71 229 157 607 1835", "11 137 1 3 3 13 25 1 5 27 471 349 127",
  "11 146 1 1 1 1 23 37 9 221 269 897 1685", "11 148 1 1 3 3 31 29 51 19 311 553 1969",
  "11 157 1 3 7 5 5 55 17 39 475 671 1529", "11 158 1 1 7 1 1 35 47 27 437 395 1635",
  "11 162 1 1 7 3 13 23 43 135 327 139 389", "11 164 1 3 7 3 9 25 91 25 429 219 513",
  "11 168 1 1 3 5 13 29 119 201 277 157 2043", "11 173 1 3 5 3 29 57 13 17 167 739 1031",
  "11 185 1 3 3 5 29 21 95 27 255 679 1531", "11 186 1 3 7 15 9 5 21 71 61 961 1201",
  "11 191 1 3 5 13 15 57 33 93 459 867 223", "11 193 1 1 1 15 17 43 127 191 67 177 1073",
  "11 199 1 1 1 15 23 7 21 199 75 293 1611", "11 213 1 3 7 13 15 39 21 149 65 741 319",
  "11 214 1 3 7 11 23 13 101 89 277 519 711", "11 220 1 3 7 15 19 27 85 203 441 97 1895",
  "11 227 1 3 1 3 29 25 21 155 11 191 197", "11 236 1 1 7 5 27 11 81 101 457 675 1687",
  "11 242 1 3 1 5 25 5 65 193 41 567 781", "11 251 1 3 1 5 11 15 113 77 411 695 1111",
  "11 256 1 1 3 9 11 53 119 171 55 297 509", "11 259 1 1 1 1 11 39 113 139 165 347 595",
  "11 265 1 3 7 11 9 17 101 13 81 325 1733", "11 266 1 3 1 1 21 43 115 9 113 907 645",
  "11 276 1 1 7 3 9 25 117 197 159 471 475", "11 292 1 3 1 9 11 21 57 207 485 613 1661",
  "11 304 1 1 7 7 27 55 49 223 89 85 1523", "11 310 1 1 5 3 19 41 45 51 447 299 1355",
  "11 316 1 3 1 13 1 33 117 143 313 187 1073", "11 319 1 1 7 7 5 11 65 97 377 377 1501",
  "11 322 1 3 1 1 21 35 95 65 99 23 1239", "11 328 1 1 5 9 3 37 95 167 115 425 867",
  "11 334 1 3 3 13 1 37 27 189 81 679 773", "11 339 1 1 3 11 1 61 99 233 429 969 49",
  "11 341 1 1 1 7 25 63 99 165 245 793 1143", "11 345 1 1 5 11 11 43 55 65 71 283 273",
  "11 346 1 1 5 5 9 3 101 251 355 379 1611", "11 362 1 1 1 15 21 63 85 99 49 749 1335",
  "11 367 1 1 5 13 27 9 121 43 255 715 289", "11 372 1 3 1 5 27 19 17 223 77 571 1415",
  "11 375 1 1 5 3 13 59 125 251 195 551 1737", "11 376 1 3 3 15 13 27 49 105 389 971 755",
  "11 381 1 3 5 15 23 43 35 107 447 763 253", "11 385 1 3 5 11 21 3 17 39 497 407 611",
  "11 388 1 1 7 13 15 31 113 17 23 507 1995", "11 392 1 1 7 15 3 15 31 153 423 79 503",
  "11 409 1 1 7 9 19 25 23 171 505 923 1989", "11 415 1 1 5 9 21 27 121 223 133 87 697",
  "11 416 1 1 5 5 9 19 107 99 319 765 1461", "11 421 1 1 3 3 19 25 3 101 171 729 187",
  "11 428 1 1 3 1 13 23 85 93 291 209 37", "11 431 1 1 1 15 25 25 77 253 333 947 1073",
  "11 434 1 1 3 9 17 29 55 47 255 305 2037", "11 439 1 3 3 9 29 63 9 103 489 939 1523",
  "11 446 1 3 7 15 7 31 89 175 369 339 595", "11 451 1 3 7 13 25 5 71 207 251 367 665",
  "11 453 1 3 3 3 21 25 75 35 31 321 1603", "11 457 1 1 1 9 11 1 65 5 11 329 535",
  "11 458 1 1 5 3 19 13 17 43 379 485 383", "11 471 1 3 5 13 13 9 85 147 489 787 1133",
  "11 475 1 3 1 1 5 51 37 129 195 297 1783", "11 478 1 1 3 15 19 57 59 181 455 697 2033",
  "11 484 1 3 7 1 27 9 65 145 325 189 201", "11 493 1 3 1 15 31 23 19 5 485 581 539",
  "11 494 1 1 7 13 11 15 65 83 185 847 831", "11 499 1 3 5 7 7 55 73 15 303 511 1905",
  "11 502 1 3 5 9 7 21 45 15 397 385 597", "11 517 1 3 7 3 23 13 73 221 511 883 1265",
  "11 518 1 1 3 11 1 51 73 185 33 975 1441", "11 524 1 3 3 9 19 59 21 39 339 37 143",
  "11 527 1 1 7 1 31 33 19 167 117 635 639", "11 555 1 1 1 3 5 13 59 83 355 349 1967",
  "11 560 1 1 1 5 19 3 53 133 97 863 983", "11 565 1 3 1 13 9 41 91 105 173 97 625",
  "11 569 1 1 5 3 7 49 115 133 71 231 1063", "11 578 1 1 7 5 17 43 47 45 497 547 757",
  "11 580 1 3 5 15 21 61 123 191 249 31 631", "11 587 1 3 7 9 17 7 11 185 127 169 1951",
  "11 589 1 1 5 13 11 11 9 49 29 125 791", "11 590 1 1 1 15 31 41 13 167 273 429 57",
  "11 601 1 3 5 3 27 7 35 209 65 265 1393", "11 607 1 3 1 13 31 19 53 143 135 9 1021",
  "11 611 1 1 7 13 31 5 115 153 143 957 623", "11 614 1 1 5 11 25 19 29 31 297 943 443",
  "11 617 1 3 3 5 21 11 127 81 479 25 699", "11 618 1 1 3 11 25 31 97 19 195 781 705",
  "11 625 1 1 5 5 31 11 75 207 197 885 2037", "11 628 1 1 1 11 9 23 29 231 307 17 1497",
  "11 635 1 1 5 11 11 43 111 233 307 523 1259", "11 641 1 1 7 5 1 21 107 229 343 933 217",
  "11 647 1 1 1 11 3 21 125 131 405 599 1469", "11 654 1 3 5 5 9 39 33 81 389 151 811",
  "11 659 1 1 7 7 7 1 59 223 265 529 2021", "11 662 1 3 1 3 9 23 85 181 47 265 49",
  "11 672 1 3 5 11 19 23 9 7 157 299 1983", "11 675 1 3 1 5 15 5 21 105 29 339 1041",
  "11 682 1 1 1 1 5 33 65 85 111 705 479", "11 684 1 1 1 7 9 35 77 87 151 321 101",
  "11 689 1 1 5 7 17 1 51 197 175 811 1229", "11 695 1 3 3 15 23 37 85 185 239 543 731",
  "11 696 1 3 1 7 7 55 111 109 289 439 243", "11 713 1 1 7 11 17 53 35 217 259 853 1667",
  "11 719 1 3 1 9 1 63 87 17 73 565 1091", "11 724 1 1 3 3 11 41 1 57 295 263 1029",
  "11 733 1 1 5 1 27 45 109 161 411 421 1395", "11 734 1 3 5 11 25 35 47 191 339 417 1727",
  "11 740 1 1 5 15 21 1 93 251 351 217 1767", "11 747 1 3 3 11 3 7 75 155 313 211 491",
  "11 749 1 3 3 5 11 9 101 161 453 913 1067", "11 752 1 1 3 1 15 45 127 141 163 727 1597",
  "11 755 1 3 3 7 1 33 63 73 73 341 1691", "11 762 1 3 5 13 15 39 53 235 77 99 949",
  "11 770 1 1 5 13 31 17 97 13 215 301 1927", "11 782 1 1 7 1 1 37 91 93 441 251 1131",
  "11 784 1 3 7 9 25 5 105 69 81 943 1459", "11 787 1 3 7 11 31 43 13 209 27 1017 501",
  "11 789 1 1 7 15 1 33 31 233 161 507 387", "11 793 1 3 3 5 5 53 33 177 503 627 1927",
  "11 796 1 1 7 11 7 61 119 31 457 229 1875", "11 803 1 1 5 15 19 5 53 201 157 885 1057",
  "11 805 1 3 7 9 1 35 51 113 249 425 1009", "11 810 1 3 5 7 21 53 37 155 119 345 631",
  "11 815 1 3 5 7 15 31 109 69 503 595 1879", "11 824 1 3 3 1 25 35 65 131 403 705 503",
  "11 829 1 3 7 7 19 33 11 153 45 633 499", "11 830 1 3 3 5 11 3 29 93 487 33 703",
  "11 832 1 1 3 15 21 53 107 179 387 927 1757", "11 841 1 1 3 7 21 45 51 147 175 317 361",
  "11 847 1 1 1 7 7 13 15 243 269 795 1965", "11 849 1 1 3 5 19 33 57 115 443 537 627",
  "11 861 1 3 3 9 3 39 25 61 185 717 1049", "11 871 1 3 7 3 7 37 107 153 7 269 1581",
  "11 878 1 1 7 3 7 41 91 41 145 489 1245", "11 889 1 1 5 9 7 7 105 81 403 407 283",
  "11 892 1 1 7 9 27 55 29 77 193 963 949", "11 901 1 1 5 3 25 51 107 63 403 917 815",
  "11 908 1 1 7 3 7 61 19 51 457 599 535", "11 920 1 3 7 1 23 51 105 153 239 215 1847",
  "11 923 1 1 3 5 27 23 79 49 495 45 1935", "11 942 1 1 1 11 11 47 55 133 495 999 1461",
  "11 949 1 1 3 15 27 51 93 17 355 763 1675", "11 950 1 3 1 3 1 3 79 119 499 17 995",
  "11 954 1 1 1 1 15 43 45 17 167 973 799", "11 961 1 1 1 3 27 49 89 29 483 913 2023",
  "11 968 1 1 3 3 5 11 75 7 41 851 611", "11 971 1 3 1 3 7 57 39 123 257 283 507",
  "11 973 1 3 3 11 27 23 113 229 187 299 133", "11 979 1 1 3 13 9 63 101 77 451 169 337",
  "11 982 1 3 7 3 3 59 45 195 229 415 409", "11 986 1 3 5 3 11 19 71 93 43 857 369",
  "11 998 1 3 7 9 19 33 115 19 241 703 247", "11 1001 1 3 5 11 5 35 21 155 463 1005 1073",
  "11 1010 1 3 7 3 25 15 109 83 93 69 1189", "11 1012 1 3 5 7 5 21 93 133 135 167 903",
  "12 41 1 1 7 7 3 59 121 161 285 815 1769 3705", "12 52 1 3 1 1 3 47 103 171 381 609 185 373",
  "12 61 1 3 3 15 23 33 107 131 441 445 689 2059",
  "12 62 1 3 3 11 7 53 101 167 435 803 1255 3781", "12 76 1 1 5 11 15 59 41 19 135 835 1263 505",
  "12 104 1 1 7 11 21 49 23 219 127 961 1065 385",
  "12 117 1 3 5 15 7 47 117 217 45 731 1639 733", "12 131 1 1 7 11 27 57 91 87 81 35 1269 1007",
  "12 143 1 1 3 11 15 37 53 219 193 937 1899 3733",
  "12 145 1 3 5 3 13 11 27 19 199 393 965 2195", "12 157 1 3 1 3 5 1 37 173 413 1023 553 409",
  "12 167 1 3 1 7 15 29 123 95 255 373 1799 3841",
  "12 171 1 3 5 13 21 57 51 17 511 195 1157 1831", "12 176 1 1 1 15 29 19 7 73 295 519 587 3523",
  "12 181 1 1 5 13 13 35 115 191 123 535 717 1661",
  "12 194 1 3 3 5 23 21 47 251 379 921 1119 297",
  "12 217 1 3 3 9 29 53 121 201 135 193 523 2943", "12 236 1 1 1 7 29 45 125 9 99 867 425 601",
  "12 239 1 3 1 9 13 15 67 181 109 293 1305 3079", "12 262 1 3 3 9 5 35 15 209 305 87 767 2795",
  "12 283 1 3 3 11 27 57 113 123 179 643 149 523",
  "12 286 1 1 3 15 11 17 67 223 63 657 335 3309", "12 307 1 1 1 9 25 29 109 159 39 513 571 1761",
  "12 313 1 1 3 1 5 63 75 19 455 601 123 691", "12 319 1 1 1 3 21 5 45 169 377 513 1951 2565",
  "12 348 1 1 3 11 3 33 119 69 253 907 805 1449", "12 352 1 1 5 13 31 15 17 7 499 61 687 1867",
  "12 357 1 3 7 11 17 33 73 77 299 243 641 2345", "12 391 1 1 7 11 9 35 31 235 359 647 379 1161",
  "12 398 1 3 3 15 31 25 5 67 33 45 437 4067", "12 400 1 1 3 11 7 17 37 87 333 253 1517 2921",
  "12 412 1 1 7 15 7 15 107 189 153 769 1521 3427", "12 415 1 3 5 13 5 61 113 37 293 393 113 43",
  "12 422 1 1 1 15 29 43 107 31 167 147 301 1021", "12 440 1 1 1 13 3 1 35 93 195 181 2027 1491",
  "12 460 1 3 3 3 13 33 77 199 153 221 1699 3671",
  "12 465 1 3 5 13 7 49 123 155 495 681 819 809",
  "12 468 1 3 5 15 27 61 117 189 183 887 617 4053",
  "12 515 1 1 1 7 31 59 125 235 389 369 447 1039", "12 536 1 3 5 1 5 39 115 89 249 377 431 3747",
  "12 539 1 1 1 5 7 47 59 157 77 445 699 3439", "12 551 1 1 3 5 11 21 19 75 11 599 1575 735",
  "12 558 1 3 5 3 19 13 41 69 199 143 1761 3215", "12 563 1 3 5 7 19 43 25 41 41 11 1647 2783",
  "12 570 1 3 1 9 19 45 111 97 405 399 457 3219", "12 595 1 1 3 1 23 15 65 121 59 985 829 2259",
  "12 598 1 1 3 7 17 13 107 229 75 551 1299 2363",
  "12 617 1 1 5 5 21 57 23 199 509 139 2007 3875",
  "12 647 1 3 1 11 19 53 15 229 215 741 695 823", "12 654 1 3 7 1 29 3 17 163 417 559 549 319",
  "12 678 1 3 1 13 17 9 47 133 365 7 1937 1071", "12 713 1 3 5 7 19 37 55 163 301 249 689 2327",
  "12 738 1 3 5 13 11 23 61 205 257 377 615 1457", "12 747 1 3 5 1 23 37 13 75 331 495 579 3367",
  "12 750 1 1 1 9 1 23 49 129 475 543 883 2531", "12 757 1 3 1 5 23 59 51 35 343 695 219 369",
  "12 772 1 3 3 1 27 17 63 97 71 507 1929 613", "12 803 1 1 5 1 21 31 11 109 247 409 1817 2173",
  "12 810 1 1 3 15 23 9 7 209 301 23 147 1691", "12 812 1 1 7 5 5 19 37 229 249 277 1115 2309",
  "12 850 1 1 1 5 5 63 5 249 285 431 343 2467", "12 862 1 1 1 11 7 45 35 75 505 537 29 2919",
  "12 906 1 3 5 15 11 39 15 63 263 9 199 445", "12 908 1 3 3 3 27 63 53 171 227 63 1049 827",
  "12 929 1 1 3 13 7 11 115 183 179 937 1785 381",
  "12 930 1 3 1 11 13 15 107 81 53 295 1785 3757", "12 954 1 3 3 13 11 5 109 243 3 505 323 1373",
  "12 964 1 3 3 11 21 51 17 177 381 937 1263 3889",
  "12 982 1 3 5 9 27 25 85 193 143 573 1189 2995", "12 985 1 3 5 11 13 9 81 21 159 953 91 1751",
  "12 991 1 1 3 3 27 61 11 253 391 333 1105 635", "12 992 1 3 3 15 9 57 95 81 419 735 251 1141",
  "12 1067 1 1 5 9 31 39 59 13 319 807 1241 2433",
  "12 1070 1 3 3 5 27 13 107 141 423 937 2027 3233",
  "12 1096 1 3 3 9 9 25 125 23 443 835 1245 847",
  "12 1099 1 1 7 15 17 17 83 107 411 285 847 1571",
  "12 1116 1 1 3 13 29 61 37 81 349 727 1453 1957",
  "12 1143 1 3 7 11 31 13 59 77 273 591 1265 1533",
  "12 1165 1 1 7 7 13 17 25 25 187 329 347 1473", "12 1178 1 3 7 7 5 51 37 99 221 153 503 2583",
  "12 1184 1 3 1 13 19 27 11 69 181 479 1183 3229",
  "12 1202 1 3 3 13 23 21 103 147 323 909 947 315", "12 1213 1 3 1 3 23 1 31 59 93 513 45 2271",
  "12 1221 1 3 5 1 7 43 109 59 231 41 1515 2385", "12 1240 1 3 1 5 31 57 49 223 283 1013 11 701",
  "12 1246 1 1 5 1 19 53 55 31 31 299 495 693", "12 1252 1 3 3 9 5 33 77 253 427 791 731 1019",
  "12 1255 1 3 7 11 1 9 119 203 53 877 1707 3499",
  "12 1267 1 1 3 7 13 39 55 159 423 113 1653 3455", "12 1293 1 1 3 5 21 47 51 59 55 411 931 251",
  "12 1301 1 3 7 3 31 25 81 115 405 239 741 455",
  "12 1305 1 1 5 1 31 3 101 83 479 491 1779 2225",
  "12 1332 1 3 3 3 9 37 107 161 203 503 767 3435",
  "12 1349 1 3 7 9 1 27 61 119 233 39 1375 4089", "12 1384 1 1 5 9 1 31 45 51 369 587 383 2813",
  "12 1392 1 3 7 5 31 7 49 119 487 591 1627 53", "12 1402 1 1 7 1 9 47 1 223 369 711 1603 1917",
  "12 1413 1 3 5 3 21 37 111 17 483 739 1193 2775",
  "12 1417 1 3 3 7 17 11 51 117 455 191 1493 3821",
  "12 1423 1 1 5 9 23 39 99 181 343 485 99 1931",
  "12 1451 1 3 1 7 29 49 31 71 489 527 1763 2909",
  "12 1480 1 1 5 11 5 5 73 189 321 57 1191 3685",
  "12 1491 1 1 5 15 13 45 125 207 371 415 315 983",
  "12 1503 1 3 3 5 25 59 33 31 239 919 1859 2709",
  "12 1504 1 3 5 13 27 61 23 115 61 413 1275 3559",
  "12 1513 1 3 7 15 5 59 101 81 47 967 809 3189",
  "12 1538 1 1 5 11 31 15 39 25 173 505 809 2677",
  "12 1544 1 1 5 9 19 13 95 89 511 127 1395 2935", "12 1547 1 1 5 5 31 45 9 57 91 303 1295 3215",
  "12 1555 1 3 3 3 19 15 113 187 217 489 1285 1803",
  "12 1574 1 1 3 1 13 29 57 139 255 197 537 2183", "12 1603 1 3 1 15 11 7 53 255 467 9 757 3167",
  "12 1615 1 3 3 15 21 13 9 189 359 323 49 333",
  "12 1618 1 3 7 11 7 37 21 119 401 157 1659 1069",
  "12 1629 1 1 5 7 17 33 115 229 149 151 2027 279",
  "12 1634 1 1 5 15 5 49 77 155 383 385 1985 945",
  "12 1636 1 3 7 3 7 55 85 41 357 527 1715 1619",
  "12 1639 1 1 3 1 21 45 115 21 199 967 1581 3807",
  "12 1657 1 1 3 7 21 39 117 191 169 73 413 3417",
  "12 1667 1 1 1 13 1 31 57 195 231 321 367 1027",
  "12 1681 1 3 7 3 11 29 47 161 71 419 1721 437", "12 1697 1 1 7 3 11 9 43 65 157 1 1851 823",
  "12 1704 1 1 1 5 21 15 31 101 293 299 127 1321", "12 1709 1 1 7 1 27 1 11 229 241 705 43 1475",
  "12 1722 1 3 7 1 5 15 73 183 193 55 1345 49", "12 1730 1 3 3 3 19 3 55 21 169 663 1675 137",
  "12 1732 1 1 1 13 7 21 69 67 373 965 1273 2279",
  "12 1802 1 1 7 7 21 23 17 43 341 845 465 3355", "12 1804 1 3 5 5 25 5 81 101 233 139 359 2057",
  "12 1815 1 1 3 11 15 39 55 3 471 765 1143 3941",
  "12 1826 1 1 7 15 9 57 81 79 215 433 333 3855", "12 1832 1 1 5 5 19 45 83 31 209 363 701 1303",
  "12 1843 1 3 7 5 1 13 55 163 435 807 287 2031", "12 1849 1 3 3 7 3 3 17 197 39 169 489 1769",
  "12 1863 1 1 3 5 29 43 87 161 289 339 1233 2353",
  "12 1905 1 3 3 9 21 9 77 1 453 167 1643 2227", "12 1928 1 1 7 1 15 7 67 33 193 241 1031 2339",
  "12 1933 1 3 1 11 1 63 45 65 265 661 849 1979", "12 1939 1 3 1 13 19 49 3 11 159 213 659 2839",
  "12 1976 1 3 5 11 9 29 27 227 253 449 1403 3427",
  "12 1996 1 1 3 1 7 3 77 143 277 779 1499 475", "12 2013 1 1 1 5 11 23 87 131 393 849 193 3189",
  "12 2014 1 3 5 11 3 3 89 9 449 243 1501 1739", "12 2020 1 3 1 9 29 29 113 15 65 611 135 3687",
  "13 13 1 1 1 9 21 19 39 151 395 501 1339 959 2725",
  "13 19 1 3 7 1 7 35 45 33 119 225 1631 1695 1459",
  "13 26 1 1 1 3 25 55 37 79 167 907 1075 271 4059",
  "13 41 1 3 5 13 5 13 53 165 437 67 1705 3177 8095",
  "13 50 1 3 3 13 27 57 95 55 443 245 1945 1725 1929",
  "13 55 1 3 1 9 5 33 109 35 99 827 341 2401 2411",
  "13 69 1 1 5 9 7 33 43 39 87 799 635 3481 7159",
  "13 70 1 3 1 1 31 15 45 27 337 113 987 2065 2529",
  "13 79 1 1 5 9 5 15 105 123 479 289 1609 2177 4629",
  "13 82 1 3 5 11 31 47 97 87 385 195 1041 651 3271",
  "13 87 1 1 3 7 17 3 101 55 87 629 1687 1387 2745",
  "13 93 1 3 5 5 7 21 9 237 313 549 1107 117 6183",
  "13 94 1 1 3 9 9 5 55 201 487 851 1103 2993 4055",
  "13 97 1 1 5 9 31 19 59 7 363 381 1167 2057 5715",
  "13 100 1 3 3 15 23 63 19 227 387 827 487 1049 7471",
  "13 112 1 3 1 5 23 25 61 245 363 863 963 3583 6475",
  "13 121 1 1 5 1 5 27 81 85 275 49 235 3291 1195",
  "13 134 1 1 5 7 23 53 85 107 511 779 1265 1093 7859",
  "13 138 1 3 3 1 9 21 75 219 59 485 1739 3845 1109"
)

# The random numbers that a PSA took (D196): its uniform numbers, twice as
# many for a Latin hypercube, and the draws of its sets of samples. A PSA's
# `params` hold every parameter, fixed ones too, so that this counts at least
# as many as it drew, and the draws that start past them are independent of
# its samples. A subset of a PSA (pex_psa_subset()) keeps the number it drew
# (D417).
.pex_psa_draws <- function(psa, model) {
  n <- psa$drawn %||% nrow(psa$params)
  switch(psa$sampling %||% "random", latin = 2 * n, antithetic = ceiling(n / 2), n) *
    ncol(psa$params) +
    .pex_samples_draws(model, n)
}

# The number of samples of each set of a model (D127) from which parameters
# are drawn, named by set, in the order of the sets' first rows in the table
# (whichever parameters are drawn). Only for samples that pass
# .pex_check_samples().
.pex_samples_sizes <- function(model) {
  sm <- model$samples
  p <- model$parameters
  drawn <- .pex_rows(sm, sm$parameter %in% p$name[p$dist == "samples"])
  if (nrow(drawn) == 0L) return(stats::setNames(numeric(), character()))
  n <- tapply(drawn$sample, drawn$set, max)
  sets <- intersect(unique(sm$set), names(n))
  stats::setNames(as.vector(n[sets]), sets)
}

# The sets of .pex_samples_sizes(), each a list of its `name`, its number of
# samples `n` and its `values`, a matrix with a row per sample and a column
# per parameter drawn from it.
.pex_samples_sets <- function(model) {
  sizes <- .pex_samples_sizes(model)
  sm <- model$samples
  p <- model$parameters
  sm <- .pex_rows(sm, sm$parameter %in% p$name[p$dist == "samples"])
  lapply(names(sizes), function(set) {
    rows <- sm$set == set
    pars <- unique(sm$parameter[rows])
    values <- matrix(NA_real_, sizes[[set]], length(pars), dimnames = list(NULL, pars))
    values[cbind(sm$sample[rows], match(sm$parameter[rows], pars))] <- sm$value[rows]
    list(name = set, n = sizes[[set]], values = values)
  })
}

# The rows of a set of n samples that the N samples of a PSA take, as hesim's
# custom() takes them: in order when there are as many, the first N of a
# random order when there are more, and drawn with replacement when there are
# fewer. runif() gives numbers strictly between 0 and 1, so the rows drawn
# with replacement are 1 to n.
.pex_samples_rows <- function(n, N) {
  if (n == N) return(seq_len(n))
  if (n > N) return(order(stats::runif(n))[seq_len(N)])
  ceiling(n * stats::runif(N))
}

# The uniform numbers that .pex_samples_rows() draws for the sets of a model
# in a PSA of N samples.
.pex_samples_draws <- function(model, N) {
  n <- .pex_samples_sizes(model)
  sum(n[n > N]) + N * sum(n < N)
}

#' Run a probabilistic sensitivity analysis
#'
#' Samples all uncertain parameters with [pex_sample_parameters()] and runs
#' the model once per sample. All samples are evaluated together as vectors,
#' in chunks of `chunk_size` samples to bound memory.
#'
#' @param model A `pex_model`.
#' @param n_sim Number of samples.
#' @param seed Random seed (see [pex_sample_parameters()]).
#' @param chunk_size Maximum number of samples evaluated at once.
#' @param progress Optional function called as `progress(done, total)` after
#'   each chunk.
#' @param draws Optional, in R only (survey H37): a function of the drawn
#'   samples, a numeric matrix with a row per sample and a column per
#'   parameter, that returns them, changed as it likes, before any sample
#'   runs: values drawn from distributions PExEasy does not have, or by other
#'   code or programs. It must return a matrix of the same rows and columns,
#'   of finite numbers; values a parameter cannot take stop the run as they
#'   would in any sample. Model files never hold it, and the app does not
#'   offer it.
#' @param cores Number of the computer's cores to run a patient-level
#'   simulation's samples on, from 1 to the cores available. With more than
#'   one, [run_sim_parallel()] runs the samples in that many R sessions,
#'   which take a few seconds to start; the results are the same, as the
#'   simulation engine seeds each sample by its number. Each of those sessions loads
#'   the installed PExEasy, so more than one core needs PExEasy loaded with
#'   `library(PExEasy)` (not `devtools::load_all()`). A cohort model's
#'   samples are evaluated together as vectors, so it does not use them. Not
#'   available in the web version. `"plan"` runs a simulation's samples on the
#'   future plan the session has set, such as a cluster of computers
#'   (`future::plan(future::cluster, workers = ...)`), left as it is (item
#'   241).
#' @param scenario `NULL` for the PSA of the base case, or the name of one of
#'   the model's scenarios (see the `scenarios` argument of [pex_model()]) for
#'   the PSA of that scenario: exactly the PSA of
#'   `pex_apply_scenario(model, scenario)`. A parameter whose value the
#'   scenario changes keeps its distribution and standard error, centred on
#'   the new value (its mean; its median for lognormal and its mode for
#'   triangular and PERT distributions); a uniform distribution is drawn from
#'   its minimum to its maximum, and a parameter of a set of samples from its
#'   samples, whatever the value. With the same seed, the other
#'   parameters take the same values in every sample as in the base case's
#'   PSA, so the two analyses differ by the scenario, not by the samples.
#' @param sampling `"random"` (simple Monte Carlo), `"latin"` (a Latin
#'   hypercube, which covers each distribution evenly), `"sobol"` (randomly
#'   shifted Sobol points, even in every pair of parameters too) or
#'   `"antithetic"` (mirrored pairs of samples); see
#'   [pex_sample_parameters()].
#' @param target_se With a number, the PSA takes as many samples as needed
#'   for the Monte Carlo standard error of the mean incremental net monetary
#'   benefit of each strategy against the comparator, at the model's
#'   threshold, to be at most this amount (item 100): it runs `n_sim`
#'   samples, estimates from their spread how many it needs and runs again
#'   with that many, at most five times and at most `max_sim` samples. The
#'   result is exactly the PSA of its final number of samples with `seed`,
#'   and its attribute `"precision"` gives the target, the standard error
#'   reached, the number of samples and whether the target was met. `NULL`
#'   (the default) runs `n_sim` samples.
#' @param max_sim The most samples `target_se` may take.
#' @param parameters Optional names of the parameters to sample (item 124):
#'   every other parameter with a distribution stays at its value, as if it
#'   were fixed, and its correlations are left out. A Dirichlet group or a set
#'   of samples is sampled whole or not at all. `NULL` (the default) samples
#'   every parameter with a distribution.
#'
#' @param x A `pex_psa` object from `pex_run_psa()` or [pex_psa()].
#' @param row.names,optional Not used; for compatibility with the generic.
#'
#' @return An object of class `pex_psa`: a list with the `model` (the model
#'   given, with its scenarios), the `scenario` (its name, or `NULL`),
#'   `checks` (the warnings of the scenario's model that the base case does
#'   not have, with the parameter warnings about distributions but not those
#'   about DSA ranges or the calibration; the rounding of its time horizon to
#'   whole cycles; and its changes of uniform parameters and of parameters
#'   drawn from samples, which the PSA does not use), then, for the base case
#'   too, the sets of samples smaller than the PSA, whose samples are drawn
#'   with replacement (section `"Samples"`): a data frame with `section`,
#'   `item` and `message`; `n_sim`, `seed`, `sampling`, the sampled
#'   parameters `params` (samples x parameters), matrices (samples x
#'   strategies) `cost`, `qaly`,
#'   `ly` and their undiscounted versions, and `costs_by_year`: for a cohort
#'   model whose budget impact can be computed, each sample's undiscounted
#'   cost per person of each strategy, by cost category, in each year after
#'   starting it up to the last year of the budget table (an array of samples
#'   x years x strategies x cost categories, for [pex_budget_impact()]), and
#'   `NULL` otherwise. Use [summary()], [pex_ceac()], [pex_evpi()],
#'   [pex_plot_ce_plane()] and [pex_budget_impact()]. `summary()` compares
#'   each strategy with the comparator in `pairwise`, with the shares of the
#'   samples in each quadrant of the cost-effectiveness plane: `share_ne`
#'   (more costly, more effective), `share_se` (dominant: more effective, not
#'   more costly), `share_sw` (less costly, less effective), `share_nw`
#'   (dominated) and `share_same_effect`. [pex_psa()] makes a
#'   `pex_psa` from the samples of a PSA made elsewhere. `as.data.frame()`
#'   gives a data frame with one row per sample: `sample` (its number;
#'   `Sample number` when a parameter is called `sample`), the value of each
#'   parameter in the sample (a parameter without a distribution keeps its
#'   value), then each strategy's discounted costs, QALYs and life years (none
#'   for a PSA made by [pex_psa()]), in columns named `Cost (<strategy>)`,
#'   `QALYs (<strategy>)` and `Life years (<strategy>)`.
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1)
#' summary(psa)
#' # Only the treatment effect drawn, the others at their values (item 124)
#' rr_only <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1,
#'                        parameters = "rr_comb")
#' head(as.data.frame(psa))
#' # The PSA of a scenario
#' short <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1,
#'                      scenario = "Time horizon 10 years")
#' summary(short)
pex_run_psa <- function(model, n_sim = 1000L, seed = 12345L, chunk_size = 5000L,
                        progress = NULL, cores = 1L, scenario = NULL,
                        sampling = c("random", "latin", "sobol", "antithetic"), target_se = NULL,
                        max_sim = 100000L, parameters = NULL, draws = NULL) {
  model <- .pex_read_model(model, "pex_run_psa", analysis = TRUE)
  if (!is.null(parameters)) model <- .pex_psa_only(model, parameters, "pex_run_psa")
  .pex_check_n(n_sim, "n_sim", max = 1e6)
  sampling <- .pex_match_arg(sampling, "sampling", "pex_run_psa")
  chunk_size <- .pex_check_n(chunk_size, "chunk_size")
  cores <- .pex_check_cores(cores, "pex_run_psa", simulation = model$type == "des")
  if (!is.null(draws) && !is.function(draws)) {
    stop("pex_run_psa(): 'draws' must be a function of the samples, or NULL.", call. = FALSE)
  }
  begin <- .pex_psa_begin(model, scenario)
  if (is.null(target_se)) {
    return(.pex_psa_samples(model, begin, n_sim, seed, chunk_size, progress, cores, sampling,
                            draws))
  }
  if (!is.numeric(target_se) || length(target_se) != 1L || !is.finite(target_se) ||
      target_se <= 0) {
    stop("pex_run_psa(): 'target_se' must be a number above 0, or NULL.", call. = FALSE)
  }
  max_sim <- .pex_check_n(max_sim, "max_sim", max = 1e6)
  if (max_sim < n_sim) {
    stop("pex_run_psa(): 'max_sim' must be at least 'n_sim'.", call. = FALSE)
  }
  # Each round runs the PSA of n samples from the start, so the result is
  # that of its final n with this seed; the spread of a round's net
  # benefits gives the n of the next, with a tenth more for its own error.
  n <- n_sim
  for (round in 1:5) {
    psa <- .pex_psa_samples(model, begin, n, seed, chunk_size, progress, cores, sampling,
                            draws)
    se <- .pex_psa_inmb_se(psa)
    if (se <= target_se || n >= max_sim || round == 5L) break
    n <- min(max_sim, max(2L * n, ceiling(1.1 * n * (se / target_se)^2)))
  }
  attr(psa, "precision") <- list(target_se = target_se, se = se, n_sim = n,
                                 reached = se <= target_se, rounds = round)
  psa
}

# The model whose PSA samples only `parameters` (item 124): every other
# parameter with a distribution is fixed at its value, with its correlations,
# Dirichlet rows and samples left out. A Dirichlet group or a set of samples
# is chosen whole or not at all.
.pex_psa_only <- function(model, parameters, fn) {
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  p <- model$parameters
  if (!is.character(parameters) || length(parameters) == 0L || anyNA(parameters)) {
    refuse("'parameters' must name the parameters to sample.")
  }
  unknown <- setdiff(parameters, p$name)
  if (length(unknown) > 0L) refuse(.pex_q(unknown[1L]), " is not a parameter of the model.")
  uncertain <- p$name[p$dist != "fixed"]
  fixed <- setdiff(parameters, uncertain)
  if (length(fixed) > 0L) {
    refuse(.pex_q(fixed[1L]), " has no distribution, so the PSA cannot sample it.")
  }
  whole <- function(members, what) {
    for (g in names(members)) {
      chosen <- members[[g]] %in% parameters
      if (any(chosen) && !all(chosen)) {
        refuse("sample all the parameters of ", what, " ", .pex_q(g), " or none: ",
               paste(.pex_q(members[[g]][!chosen]), collapse = ", "), " ",
               if (sum(!chosen) == 1L) "is" else "are", " not chosen.")
      }
    }
  }
  dg <- model$dirichlet
  whole(split(dg$parameter, dg$group), "the Dirichlet group")
  sm <- model$samples
  whole(lapply(split(sm$parameter, sm$set), unique), "the set of samples")
  off <- setdiff(uncertain, parameters)
  x <- unclass(model)
  x$parameters$dist[x$parameters$name %in% off] <- "fixed"
  cr <- x$correlations
  x$correlations <- cr[!(cr$parameter_1 %in% off | cr$parameter_2 %in% off), , drop = FALSE]
  x$dirichlet <- dg[!dg$parameter %in% off, , drop = FALSE]
  x$samples <- sm[!sm$parameter %in% off, , drop = FALSE]
  out <- .pex_as_model(x)
  attr(out, "psa_only") <- parameters
  out
}

# The largest Monte Carlo standard error of a PSA's mean incremental net
# monetary benefit, of each strategy against the comparator at the model's
# threshold (of the net benefit, for a model of one strategy). Antithetic
# samples' error is that of their pairs' means (D417); Latin hypercube and
# Sobol samples' is at most about that of independent samples.
.pex_psa_inmb_se <- function(psa) {
  wtp <- psa$model$settings$wtp
  nmb <- wtp * psa$qaly - psa$cost
  comp <- match(.pex_comparator(psa$model), psa$strategies)
  inc <- if (ncol(nmb) > 1L) nmb[, -comp, drop = FALSE] - nmb[, comp] else nmb
  if (identical(psa$sampling, "antithetic") && nrow(inc) >= 4L) {
    inc <- apply(inc, 2L, .pex_pair_means)
    inc <- matrix(inc, ncol = ncol(nmb) - (ncol(nmb) > 1L))
  }
  max(apply(inc, 2L, stats::sd)) / sqrt(nrow(inc))
}

# The means of the complete pairs of antithetic samples (rows 1 and 2, 3 and
# 4, ...; .pex_psa_uniforms()).
.pex_pair_means <- function(x) {
  m <- length(x) %/% 2L
  (x[2L * seq_len(m) - 1L] + x[2L * seq_len(m)]) / 2
}

# The model a PSA runs (.pex_psa_model()) after the checks and the base case's
# run, which stops on errors; the app's browser workers start from it (D331).
.pex_psa_begin <- function(model, scenario = NULL, fn = "pex_run_psa") {
  rows <- if (!is.null(scenario)) .pex_scenario_rows(model, scenario, fn)
  base <- .pex_check_and_run(model)
  .pex_stop_on_errors(base$checks)
  .pex_psa_model(model, base$checks, scenario, rows)
}

# The model a PSA runs and its warnings (D92): the model given for the base
# case (`scenario` NULL), else the scenario's (`rows`, its changes), checked
# and run once as in pex_run_scenarios(), with the warnings that the base
# case's `base_checks` do not have and the changes the PSA does not use. A
# list with `model`, `scenario` and `checks`.
.pex_psa_model <- function(model, base_checks, scenario, rows, kind = "scenario") {
  run_model <- model
  checks <- data.frame(section = character(), item = character(), message = character(),
                       stringsAsFactors = FALSE)
  if (!is.null(scenario)) {
    run_model <- .pex_apply_changes(model, rows)
    res <- .pex_check_and_run(run_model)
    .pex_stop_on_problems(res$checks$message[res$checks$severity == "error"],
                          paste0(if (kind == "scenario") "Scenario " else "Subgroup ",
                                 .pex_q(scenario), " cannot be run"))
    base_keys <- .pex_warning_key(base_checks$message[base_checks$severity == "warning"])
    checks <- .pex_scenario_warnings(res$checks, base_keys, rows, parameters = TRUE)
    uniform <- .pex_uniform_changes(model, rows)
    if (nrow(uniform) > 0L) {
      checks <- rbind(checks, data.frame(
        section = "Parameters", item = uniform$parameter,
        message = paste0("Parameter ", .pex_q(uniform$parameter), ": its uniform ",
                         "distribution is drawn from its minimum to its maximum (",
                         .pex_num_label(uniform$min, 6), " to ",
                         .pex_num_label(uniform$max, 6), ") whatever its value, ",
                         "so the PSA does not use the ", kind, "'s value (",
                         .pex_num_label(uniform$value, 6), ")."),
        stringsAsFactors = FALSE))
    }
    drawn <- .pex_samples_changes(model, rows)
    if (nrow(drawn) > 0L) {
      checks <- rbind(checks, data.frame(
        section = "Parameters", item = drawn$parameter,
        message = paste0("Parameter ", .pex_q(drawn$parameter), ": its samples are drawn ",
                         "from the set ", .pex_q(drawn$set), " whatever its value, so the ",
                         "PSA does not use the ", kind, "'s value (",
                         .pex_num_label(drawn$value, 6), ")."),
        stringsAsFactors = FALSE))
    }
  }
  list(model = run_model, scenario = scenario, checks = checks)
}

# The samples of a PSA and the results of `run`'s model (from
# .pex_psa_model()) in each: a pex_psa object of `model`, the model given.
.pex_psa_samples <- function(model, run, n_sim, seed, chunk_size, progress, cores,
                             sampling = "random", draws = NULL) {
  start <- .pex_psa_start(model, run, n_sim, seed, sampling, draws)
  prep <- start$prep
  pm <- start$pm
  n_sim <- start$n_sim
  run_model <- start$run_model
  costs_by_year <- natural_outcomes <- NULL
  if (model$type == "des") {
    # A simulation's samples are one run_sim(), which seeds each sample by
    # its number; the website's workers run some of them each (D331).
    parts <- list(.pex_des_engine(prep, pm, \(i) paste("PSA sample", i), psa = TRUE,
                                  cores = cores))
    if (is.function(progress)) progress(n_sim, n_sim)
  } else {
    # With a budget table, each sample's costs per person in its years, for
    # the budget impact of the samples (D94).
    years <- .pex_psa_budget_years(run_model)
    if (years > 0L) {
      costs_by_year <- array(0, c(n_sim, years, prep$K, length(prep$cats)),
                             dimnames = list(NULL, NULL, prep$strategies, prep$cats))
    }
    # Each sample's outcomes counted in their own units, as each counts them
    # (D255).
    n_out <- length(prep$outs)
    natural_outcomes <- if (n_out > 0L) {
      array(0, c(n_sim, n_out, prep$K), dimnames = list(NULL, prep$outs, prep$strategies))
    }
    chunks <- split(seq_len(n_sim), ceiling(seq_len(n_sim) / chunk_size))
    parts <- vector("list", length(chunks))
    done <- 0L
    for (k in seq_along(chunks)) {
      idx <- chunks[[k]]
      parts[[k]] <- .pex_engine(prep, pm[idx, , drop = FALSE],
                                run_labels = function(i) paste("PSA sample", idx[i]),
                                budget_years = years)
      if (years > 0L) costs_by_year[idx, , , ] <- parts[[k]]$cat_years
      if (n_out > 0L) {
        counted <- parts[[k]]$oc_undisc
        counted[, prep$out_disc, ] <- parts[[k]]$oc_disc[, prep$out_disc, , drop = FALSE]
        natural_outcomes[idx, , ] <- counted
      }
      done <- done + length(idx)
      if (is.function(progress)) progress(done, n_sim)
    }
  }
  .pex_psa_end(start, parts, costs_by_year, natural_outcomes)
}

# The first part of a PSA (D331): its samples, the notes on sets with fewer
# samples than the PSA, and the prepared model of `run` (.pex_psa_model()).
.pex_psa_start <- function(model, run, n_sim, seed, sampling = "random", draws = NULL) {
  run_model <- run$model
  checks <- run$checks
  pm <- pex_sample_parameters(run_model, n_sim, seed, sampling)
  if (!is.null(draws)) pm <- .pex_psa_user_draws(pm, draws)
  n_sim <- nrow(pm)
  redrawn <- attr(pm, "redrawn") %||% 0L
  if (redrawn > 0L) {
    checks <- rbind(checks, data.frame(
      section = "Parameters", item = "Constraints",
      message = paste0(formatC(redrawn, format = "d", big.mark = ","), " draws broke a ",
                       "constraint and were drawn again, so that every sample keeps them."),
      stringsAsFactors = FALSE))
  }
  sizes <- .pex_samples_sizes(run_model)
  few <- sizes[sizes < n_sim]
  if (length(few) > 0L) {
    checks <- rbind(checks, data.frame(
      section = "Samples", item = names(few),
      message = paste0("Set ", .pex_q(names(few)), " has ",
                       formatC(unname(few), format = "d", big.mark = ","),
                       " samples, fewer than the PSA's ",
                       formatC(n_sim, format = "d", big.mark = ","),
                       ", so they are drawn with replacement and some are used more than ",
                       "once."),
      stringsAsFactors = FALSE))
  }
  list(model = model, run_model = run_model, scenario = run$scenario, checks = checks,
       pm = pm, n_sim = n_sim, seed = seed, sampling = sampling,
       prep = .pex_prepare(run_model))
}

# The samples `pm` as the user's function `draws` returns them (survey H37):
# a numeric matrix of the same rows and columns, of finite numbers, keeping
# the samples' attributes.
.pex_psa_user_draws <- function(pm, draws) {
  out <- draws(pm)
  if (!(is.matrix(out) && is.numeric(out) && identical(dim(out), dim(pm)) &&
        identical(colnames(out), colnames(pm)))) {
    stop("pex_run_psa(): 'draws' must return the samples as it got them: a numeric matrix of ",
         nrow(pm), " rows and the same ", ncol(pm), " columns.", call. = FALSE)
  }
  if (any(!is.finite(out))) {
    stop("pex_run_psa(): the samples that 'draws' returns must be finite numbers.",
         call. = FALSE)
  }
  extra <- setdiff(names(attributes(pm)), c("dim", "dimnames"))
  attributes(out)[extra] <- attributes(pm)[extra]
  storage.mode(out) <- "double"
  out
}

# The PSA from its start (.pex_psa_start()) and the engine's results of its
# samples, in parts of consecutive samples.
.pex_psa_end <- function(start, parts, costs_by_year = NULL, natural_outcomes = NULL) {
  stack <- function(field) do.call(rbind, lapply(parts, `[[`, field))
  # A simulation's outcomes counted in their own units, sample by sample, as
  # its engine or the browser's workers kept them (L34).
  nat <- if (identical(start$model$type, "des")) start$prep$natural
  if (is.null(natural_outcomes) && length(nat)) {
    natural_outcomes <- array(0, c(start$n_sim, length(nat), length(start$prep$strategies)),
                              dimnames = list(NULL, nat, start$prep$strategies))
    at <- 0L
    for (part in parts) {
      n <- dim(part$oc_disc)[1L]
      natural_outcomes[at + seq_len(n), , ] <- part$oc_disc
      at <- at + n
    }
  }
  structure(list(model = start$model, scenario = start$scenario, checks = start$checks,
                 n_sim = start$n_sim, seed = start$seed, sampling = start$sampling,
                 strategies = start$model$strategies$name, params = start$pm,
                 cost = stack("cost"), qaly = stack("qaly"), ly = stack("ly"),
                 cost_undisc = stack("cost_undisc"),
                 qaly_undisc = stack("qaly_undisc"),
                 ly_undisc = stack("ly_undisc"), costs_by_year = costs_by_year,
                 natural_outcomes = natural_outcomes),
            class = "pex_psa")
}

#' @rdname pex_run_psa
#' @export
as.data.frame.pex_psa <- function(x, row.names = NULL, optional = FALSE, ...) {
  label <- \(what) paste0(what, " (", x$strategies, ")")
  pars <- colnames(x$params)
  # A parameter may be called "sample". A model's parameters have no spaces
  # in their names, but those of a PSA made from samples (pex_psa()) may
  # have the name of another column.
  id <- if ("sample" %in% pars) "Sample number" else "sample"
  others <- c(id, label("Cost"), label("QALYs"), if (!is.null(x$ly)) label("Life years"))
  clash <- pars[pars %in% others]
  if (length(clash) > 0L) {
    stop("as.data.frame(): the parameter ", .pex_q(clash[1L]), " has the name of another ",
         "column; rename it.", call. = FALSE)
  }
  # data.frame() takes a matrix of no columns, the parameters of a PSA
  # without them, for one of no rows; a PSA made from samples has no life
  # years.
  tables <- list(x$params, x$cost, x$qaly, x$ly)
  tables <- tables[vapply(tables, \(m) !is.null(m) && ncol(m) > 0L, logical(1))]
  out <- do.call(data.frame, c(list(sample = seq_len(nrow(x$cost))), tables,
                               list(check.names = FALSE)))
  names(out) <- c(id, pars, others[-1L])
  out
}

.pex_nmb_best <- function(nmb) max.col(nmb, ties.method = "first")

# The shares of samples in each quadrant of the cost-effectiveness plane, by
# pex_compare()'s rule: a sample of the same costs is dominant or dominated,
# and one of the same effect counts apart (D201).
.pex_quadrant_shares <- function(dq, dc) {
  c(share_ne = mean(dq > 0 & dc > 0), share_se = mean(dq > 0 & dc <= 0),
    share_sw = mean(dq < 0 & dc < 0), share_nw = mean(dq < 0 & dc >= 0),
    share_same_effect = mean(dq == 0))
}

# The shares of row `k` of a PSA summary's comparisons as words, the share of
# the same effect only when there is one (D201).
.pex_quadrant_words <- function(pairwise, k) {
  words <- c(share_ne = "more costly, more effective", share_se = "dominant",
             share_sw = "less costly, less effective", share_nw = "dominated",
             share_same_effect = "same effect")
  shares <- unlist(pairwise[k, names(words)])
  keep <- shares > 0 | names(words) != "share_same_effect"
  paste0(words[keep], " ", .pex_pct(shares[keep], TRUE), collapse = "; ")
}

#' @rdname pex_run_psa
#' @param object A `pex_psa` object.
#' @param comparator Comparator strategy; defaults to the model setting.
#' @param wtp Willingness-to-pay threshold; defaults to the model setting.
#' @param ... Not used.
#' @export
summary.pex_psa <- function(object, comparator = NULL, wtp = NULL, ...) {
  model <- object$model
  comparator <- .pex_comparator(model, comparator)
  .pex_assert_strategy(comparator, object$strategies, "summary", "comparator")
  wtp <- wtp %||% model$settings$wtp
  ci <- function(m) {
    q <- apply(m, 2L, stats::quantile, probs = c(0.025, 0.975), names = FALSE)
    list(mean = unname(colMeans(m)), lower = unname(q[1L, ]), upper = unname(q[2L, ]))
  }
  cs <- ci(object$cost)
  qs <- ci(object$qaly)
  # A PSA made from samples (pex_psa()) has no life years.
  none <- rep(NA_real_, length(object$strategies))
  ls <- if (is.null(object$ly)) list(mean = none, lower = none, upper = none) else ci(object$ly)
  results <- data.frame(strategy = object$strategies,
                        cost_mean = cs$mean, cost_lower = cs$lower, cost_upper = cs$upper,
                        qaly_mean = qs$mean, qaly_lower = qs$lower, qaly_upper = qs$upper,
                        ly_mean = ls$mean, ly_lower = ls$lower, ly_upper = ls$upper,
                        stringsAsFactors = FALSE)
  ref <- match(comparator, object$strategies)
  others <- setdiff(seq_along(object$strategies), ref)
  pair <- lapply(others, function(k) {
    dc <- object$cost[, k] - object$cost[, ref]
    dq <- object$qaly[, k] - object$qaly[, ref]
    qc <- stats::quantile(dc, c(0.025, 0.975), names = FALSE)
    qq <- stats::quantile(dq, c(0.025, 0.975), names = FALSE)
    data.frame(strategy = object$strategies[k], comparator = comparator,
               inc_cost_mean = mean(dc), inc_cost_lower = qc[1L], inc_cost_upper = qc[2L],
               inc_qaly_mean = mean(dq), inc_qaly_lower = qq[1L], inc_qaly_upper = qq[2L],
               icer = if (mean(dq) != 0) mean(dc) / mean(dq) else NA_real_,
               inmb_mean = mean(wtp * dq - dc), prob_cost_effective = mean(wtp * dq - dc > 0),
               as.list(.pex_quadrant_shares(dq, dc)), stringsAsFactors = FALSE)
  })
  pairwise <- do.call(rbind, pair)
  best <- .pex_nmb_best(wtp * object$qaly - object$cost)
  prob <- data.frame(strategy = object$strategies,
                     prob = tabulate(best, length(object$strategies)) / object$n_sim,
                     stringsAsFactors = FALSE)
  structure(list(results = results, pairwise = pairwise, prob_cost_effective = prob,
                 comparator = comparator, wtp = wtp, n_sim = object$n_sim,
                 currency = model$settings$currency, scenario = object$scenario,
                 checks = object$checks, precision = attr(object, "precision")),
            class = "pex_psa_summary")
}

#' @export
print.pex_psa_summary <- function(x, ...) {
  r <- x$results
  cat(if (is.null(x$scenario)) "PSA results" else paste0("PSA results of scenario ",
                                                          .pex_q(x$scenario)),
      ", mean (95% interval) over ", x$n_sim, " samples\n", sep = "")
  print(data.frame(Strategy = r$strategy,
                   Cost = .pex_fmt_interval(r$cost_mean, r$cost_lower, r$cost_upper, 0,
                                            cost = TRUE),
                   QALYs = .pex_fmt_interval(r$qaly_mean, r$qaly_lower, r$qaly_upper, 3,
                                             small = TRUE),
                   check.names = FALSE), row.names = FALSE, right = FALSE)
  if (!is.null(x$pairwise) && nrow(x$pairwise) > 0L) {
    p <- x$pairwise
    cat("\nCompared with ", x$comparator, "\n", sep = "")
    print(data.frame(Strategy = p$strategy,
                     `Inc. cost` = .pex_fmt_interval(p$inc_cost_mean, p$inc_cost_lower,
                                                     p$inc_cost_upper, 0, cost = TRUE),
                     `Inc. QALYs` = .pex_fmt_interval(p$inc_qaly_mean, p$inc_qaly_lower,
                                                      p$inc_qaly_upper, 3, small = TRUE),
                     ICER = .pex_fmt(p$icer, 0),
                     `P(cost-effective)` = .pex_fmt(p$prob_cost_effective, 3),
                     check.names = FALSE), row.names = FALSE, right = FALSE)
    cat("\nShare of samples in each quadrant of the cost-effectiveness plane\n")
    cat(paste0("  ", p$strategy, ": ",
               vapply(seq_len(nrow(p)), \(k) .pex_quadrant_words(p, k), ""), collapse = "\n"),
        "\n")
  }
  cat("\nProbability each strategy is optimal at ", .pex_money(x$wtp, x$currency),
      " per QALY:\n", sep = "")
  pr <- x$prob_cost_effective
  cat(paste0("  ", pr$strategy, ": ", .pex_fmt(pr$prob, 3), collapse = "\n"), "\n")
  pc <- x$precision
  if (!is.null(pc)) {
    cat("\nSamples chosen for a standard error of the mean INMB of at most ",
        .pex_money(pc$target_se, x$currency, 2), ": ", pc$n_sim, " samples give ",
        .pex_money(pc$se, x$currency, 2),
        if (!pc$reached) " (the target was not reached within the most samples allowed)",
        ".\n", sep = "")
  }
  chk <- x$checks
  sets <- chk$section == "Samples"
  if (any(!sets)) {
    cat("\nWarnings of the scenario's model\n")
    cat(paste0("  - ", chk$message[!sets]), sep = "\n")
  }
  if (any(sets)) {
    cat("\nSamples for the PSA\n")
    cat(paste0("  - ", chk$message[sets]), sep = "\n")
  }
  invisible(x)
}

#' Run the PSA of every scenario
#'
#' Runs the probabilistic sensitivity analysis (PSA) of the base case and of
#' each scenario of a model with the same number of samples and seed: the
#' base case's is that of [pex_run_psa()], and each scenario's that of
#' `pex_run_psa(model, scenario = <its name>)`. The parameters a scenario
#' does not change take the same values in every sample of every analysis,
#' so the analyses differ by the scenarios, not by the samples.
#'
#' @inheritParams pex_run_psa
#' @param scenarios Names of the scenarios; all by default.
#' @param progress Optional function called as `progress(done, total)` after
#'   each chunk, with the samples run in all the analyses.
#'
#' @return An object of class `pex_psa_scenarios`: a list with the `model`
#'   and `runs`, the `pex_psa` objects of the base case (`"Base case"`) and
#'   of each scenario, named after them. Every scenario is checked and run
#'   once before the first sample is drawn. [summary()] gives each analysis's
#'   mean costs and QALYs, the incremental net benefit of each strategy and
#'   the probability that each strategy is the most cost-effective at a
#'   threshold, with the warnings of the scenarios' models; [pex_ceac()]
#'   gives their acceptability curves, with a column `scenario`, which
#'   [pex_plot_ceac()] draws side by side.
#' @seealso [pex_run_scenarios()] for the scenarios' results without
#'   uncertainty.
#' @export
#'
#' @examples
#' all <- pex_run_psa_scenarios(pex_example("hiv"), n_sim = 200, seed = 1)
#' all
#' pex_plot_ceac(pex_ceac(all, wtp = seq(0, 20000, 500)))
pex_run_psa_scenarios <- function(model, scenarios = NULL, n_sim = 1000L, seed = 12345L,
                                  chunk_size = 5000L, progress = NULL, cores = 1L,
                                  sampling = c("random", "latin", "sobol", "antithetic")) {
  fn <- "pex_run_psa_scenarios"
  model <- .pex_read_model(model, fn)
  sampling <- .pex_match_arg(sampling, "sampling", fn)
  .pex_check_n(n_sim, "n_sim", max = 1e6)
  chunk_size <- .pex_check_n(chunk_size, "chunk_size")
  cores <- .pex_check_cores(cores, fn, simulation = model$type == "des")
  ch <- .pex_scenario_changes(model)
  named <- unique(ch$scenario[nzchar(ch$scenario)])
  if (length(named) == 0L) {
    stop(fn, "(): the model has no scenarios. Add them to its scenarios table.",
         call. = FALSE)
  }
  if (is.null(scenarios)) {
    scenarios <- named
  } else {
    if (!is.character(scenarios) || length(scenarios) == 0L || anyNA(scenarios)) {
      stop(fn, "(): 'scenarios' must be scenario names.", call. = FALSE)
    }
    unknown <- setdiff(scenarios, named)
    if (length(unknown) > 0L) {
      stop(fn, "(): ", paste(.pex_q(unknown), collapse = ", "),
           if (length(unknown) > 1L) " are not scenarios" else " is not a scenario",
           " of the model.", call. = FALSE)
    }
    scenarios <- unique(scenarios)
  }
  base <- .pex_check_and_run(model)
  .pex_stop_on_errors(base$checks)
  runs <- c(list(.pex_psa_model(model, base$checks, NULL, NULL)),
            lapply(scenarios, function(s) {
              .pex_psa_model(model, base$checks, s, .pex_scenario_rows(model, s, fn))
            }))
  out <- lapply(seq_along(runs), function(i) {
    tick <- if (is.function(progress)) {
      function(done, n) progress((i - 1L) * n + done, length(runs) * n)
    }
    .pex_psa_samples(model, runs[[i]], n_sim, seed, chunk_size, tick, cores, sampling)
  })
  names(out) <- c(.pex_base_label, scenarios)
  structure(list(model = model, runs = out), class = "pex_psa_scenarios")
}

#' @rdname pex_run_psa_scenarios
#' @param object A `pex_psa_scenarios` object.
#' @param comparator Comparator strategy; defaults to the model setting.
#' @param wtp Willingness-to-pay threshold; defaults to the model setting.
#' @param ... Not used.
#' @export
summary.pex_psa_scenarios <- function(object, comparator = NULL, wtp = NULL, ...) {
  structure(.pex_psa_runs_summary(object, comparator, wtp, "scenario"),
            class = "pex_psa_scenarios_summary")
}

# The summary of several PSAs of one model (`object$runs`, named), each named
# in the first column, `key`, of the table and of the warnings: its means,
# the INMB of each strategy against the comparator and the probability that
# each is the most cost-effective, at `wtp`.
.pex_psa_runs_summary <- function(object, comparator, wtp, key) {
  sms <- lapply(object$runs, summary, comparator = comparator, wtp = wtp)
  table <- do.call(rbind, lapply(names(sms), function(s) {
    sm <- sms[[s]]
    r <- sm$results
    data.frame(run = s, strategy = r$strategy, cost_mean = r$cost_mean,
               qaly_mean = r$qaly_mean,
               inmb_mean = sm$pairwise$inmb_mean[match(r$strategy, sm$pairwise$strategy)],
               prob_cost_effective = sm$prob_cost_effective$prob,
               stringsAsFactors = FALSE)
  }))
  checks <- do.call(rbind, lapply(names(sms), function(s) {
    data.frame(run = rep(s, nrow(sms[[s]]$checks)), sms[[s]]$checks,
               stringsAsFactors = FALSE)
  }))
  names(table)[1L] <- key
  names(checks)[1L] <- key
  rownames(table) <- NULL
  rownames(checks) <- NULL
  list(table = table, checks = checks, comparator = sms[[1L]]$comparator,
       wtp = sms[[1L]]$wtp, n_sim = sms[[1L]]$n_sim,
       currency = object$model$settings$currency)
}

#' @export
print.pex_psa_scenarios <- function(x, ...) {
  print(summary(x))
  invisible(x)
}

#' @export
print.pex_psa_scenarios_summary <- function(x, ...) {
  n <- length(unique(x$table$scenario)) - 1L
  .pex_print_psa_runs(x, "scenario", paste0("PSA of the base case and ", n,
                                            if (n == 1L) " scenario" else " scenarios"))
}

# Prints a .pex_psa_runs_summary() whose runs are named in the column `key`,
# under the heading `head`.
.pex_print_psa_runs <- function(x, key, head) {
  t <- x$table
  cat(head, ", ", formatC(x$n_sim, format = "d", big.mark = ","), " samples each, at ",
      .pex_money(x$wtp, x$currency), " per QALY\n", sep = "")
  cat("Means; INMB: incremental net monetary benefit against ", x$comparator,
      "; P(optimal): probability of being the most cost-effective\n", sep = "")
  inmb <- .pex_fmt_cost(t$inmb_mean)
  inmb[is.na(t$inmb_mean)] <- "comparator"
  runs <- data.frame(ifelse(duplicated(t[[key]]), "", t[[key]]))
  names(runs) <- paste0(toupper(substring(key, 1L, 1L)), substring(key, 2L))
  print(cbind(runs, data.frame(Strategy = t$strategy, Cost = .pex_fmt_cost(t$cost_mean),
                               QALYs = .pex_fmt_small(t$qaly_mean), INMB = inmb,
                               `P(optimal)` = .pex_fmt(t$prob_cost_effective, 3),
                               check.names = FALSE)), row.names = FALSE, right = FALSE)
  chk <- x$checks
  if (nrow(chk) > 0L) {
    cat("\nWarnings of the ", key, "s' models and samples\n", sep = "")
    cat(paste0("  - ", chk[[key]], ": ", chk$message), sep = "\n")
  }
  invisible(x)
}

#' A PSA made elsewhere
#'
#' Makes a probabilistic sensitivity analysis (PSA) from its samples, made
#' in a spreadsheet, in TreeAge or with another R package: each sample's
#' costs and effects of each strategy and, for the value of information of
#' parameters, each sample's values of the parameters. The result is a
#' `pex_psa`, as [pex_run_psa()] gives, so that [`summary()`][pex_run_psa()],
#' [pex_ceac()], [pex_expected_loss()], [pex_evpi()], [pex_evppi()],
#' [pex_evsi()] (and with it [pex_enbs()]), [pex_convergence()] and
#' [pex_plot_ce_plane()] take it, as the web tools SAVI and BCEAweb take a
#' PSA's samples (Tuffaha et al. 2021).
#'
#' The columns of `cost` and `effect` are the strategies, taken in order, as
#' dampack, BCEA and voi take them. A file written by [utils::write.csv()]
#' keeps the row names as a first column unless `row.names = FALSE`: leave
#' that column out, or it is read as a strategy. The strategies are named by
#' `strategies`, else by the column names of `cost`, else by those of
#' `effect`, else "Strategy 1", "Strategy 2" and so on. Without
#' `strategies`, columns of `cost` and `effect` named differently are
#' refused, as they may be in different orders: `strategies` takes them in
#' their order. With `strategies`, a table whose columns are those
#' strategies in another order is refused.
#'
#' The effects are called QALYs in the results: the net benefit is the
#' threshold times the effects less the costs, so with another measure of
#' effect, such as life years, the threshold is per unit of it. Each column
#' of `parameters` is a parameter, named as the column is, spaces included.
#' One that takes the same value in every sample is fixed, so that
#' [pex_evppi()] estimates by default the EVPPI of the others; groups of
#' parameters are given to [pex_evppi()].
#'
#' Such a PSA has no model, so [pex_report()], [pex_methods()] and
#' [pex_budget_impact()] refuse it, and no life years (its summary gives
#' `NA`), undiscounted results or costs by year.
#'
#' @param cost The costs: a data frame or matrix of numbers with a row per
#'   sample and a column per strategy.
#' @param effect The effects, usually QALYs, as `cost`: the same samples and
#'   strategies, in the same order.
#' @param parameters `NULL`, or the values of the parameters: a data frame
#'   or matrix of numbers with a row per sample (the samples of `cost`, in
#'   the same order) and a column per parameter, named by the parameter.
#' @param strategies The names of the strategies, one per column of `cost`;
#'   by default the column names of `cost` (or of `effect`).
#' @param wtp Willingness-to-pay threshold per QALY, the default of the
#'   functions that analyse the PSA, as a model's setting.
#' @param comparator The strategy the others are compared with, or `NA` for
#'   the first.
#' @param currency Currency label used when displaying results.
#' @param seed Random seed of the standard errors of [pex_evppi()] and of
#'   the study's data in [pex_evsi()] (their default `seed`), or `NULL` to
#'   continue the session's random numbers. If the samples were drawn in R,
#'   give a seed other than theirs: [pex_evppi()] and [pex_evsi()] start
#'   their draws past one uniform per sample and parameter, and the samples
#'   may have taken more (two per draw of [stats::rnorm()], for one), which
#'   those draws would then reuse.
#'
#' @return A `pex_psa` object (see [pex_run_psa()]) whose `model` is not a
#'   model but a list of what the functions that analyse a PSA read:
#'   `strategies`, `settings` (`wtp`, `comparator` and `currency`),
#'   `parameters` (`name`, `description` and `dist`, `"fixed"` for a
#'   parameter with one value and `"samples"` for the others) and
#'   `parameter_groups` (none). `ly`, the undiscounted results and
#'   `costs_by_year` are `NULL`.
#' @references Tuffaha H, Rothery C, Kunst N, Jackson C, Strong M, Birch S.
#'   A review of web-based tools for value-of-information analysis. Appl
#'   Health Econ Health Policy. 2021;19(5):645-651.
#'   \doi{10.1007/s40258-021-00662-4}
#' @seealso [pex_run_psa()] for the PSA of a model.
#' @export
#'
#' @examples
#' # A PSA's costs, effects and parameters, as a spreadsheet would write
#' # them: here those of a PSA of the HIV example.
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 500, seed = 1)
#' files <- tempfile(c("costs", "effects", "parameters"), fileext = ".csv")
#' utils::write.csv(psa$cost, files[1], row.names = FALSE)
#' utils::write.csv(psa$qaly, files[2], row.names = FALSE)
#' utils::write.csv(psa$params, files[3], row.names = FALSE)
#' made <- pex_psa(utils::read.csv(files[1]), utils::read.csv(files[2]),
#'                 utils::read.csv(files[3]), wtp = 6300)
#' summary(made)
#' pex_evppi(made)
pex_psa <- function(cost, effect, parameters = NULL, strategies = NULL, wtp = 20000,
                    comparator = NA, currency = "GBP", seed = 12345L) {
  fail <- function(...) stop("pex_psa(): ", ..., call. = FALSE)
  count <- \(n) formatC(n, format = "d", big.mark = ",")
  # A column named in messages by its name, or by its number when it has none.
  column <- function(names, j, arg) {
    name <- if (is.null(names)) "" else trimws(names[j])
    paste0("column ", if (is.na(name) || !nzchar(name)) j else .pex_q(name), " of '", arg, "'")
  }
  # A data frame or matrix of finite numbers as a matrix of doubles with its
  # column names, if any, and no row names.
  read_table <- function(x, arg, per) {
    if (is.data.frame(x)) {
      plain <- vapply(x, \(v) is.numeric(v) && is.null(dim(v)), logical(1))
      if (!all(plain)) {
        fail(column(names(x), which(!plain)[1L], arg), " must be a column of numbers.")
      }
      x <- matrix(as.double(unlist(x, use.names = FALSE)), nrow(x), ncol(x),
                  dimnames = list(NULL, names(x)))
    } else if (is.matrix(x) && is.numeric(x)) {
      storage.mode(x) <- "double"
      dimnames(x) <- list(NULL, colnames(x))
    } else {
      fail("'", arg, "' must be a data frame or matrix of numbers, with a row per sample and a ",
           "column per ", per, ".")
    }
    bad <- which(!is.finite(x), arr.ind = TRUE)
    if (nrow(bad) > 0L) {
      bad <- bad[order(bad[, "col"], bad[, "row"]), , drop = FALSE]
      fail(column(colnames(x), bad[1L, "col"], arg), " has a value that is not a finite number ",
           "(sample ", bad[1L, "row"], ").")
    }
    x
  }
  cost <- read_table(cost, "cost", "strategy")
  effect <- read_table(effect, "effect", "strategy")
  if (!is.null(parameters)) {
    parameters <- read_table(parameters, "parameters", "parameter, or NULL")
  }
  n <- nrow(cost)
  k <- ncol(cost)
  if (n < 2L) fail("a PSA needs two or more samples; 'cost' has ", count(n), ".")
  if (k < 2L) {
    fail("a PSA compares two or more strategies; 'cost' has ", k, if (k == 1L) " column." else
      " columns.")
  }
  if (!identical(dim(effect), dim(cost))) {
    size <- \(x) paste(count(nrow(x)), "x", count(ncol(x)))
    fail("'effect' must have a row per sample and a column per strategy, as 'cost' (",
         size(cost), "); it has ", size(effect), ".")
  }
  if (is.null(parameters)) parameters <- matrix(numeric(0), n, 0L)
  if (nrow(parameters) != n) {
    fail("'parameters' must have a row per sample, as 'cost' (", count(n), "); it has ",
         count(nrow(parameters)), ".")
  }
  pars <- .pex_text(colnames(parameters) %||% character(ncol(parameters)))
  if (!all(nzchar(pars))) {
    fail("column ", which(!nzchar(pars))[1L], " of 'parameters' needs a name, the parameter's.")
  }
  if (anyDuplicated(pars)) {
    fail(.pex_q(pars[anyDuplicated(pars)]), " names more than one column of 'parameters'.")
  }
  if (ncol(parameters) > 0L) colnames(parameters) <- pars
  # The strategies, whose columns are taken in order (D137).
  named <- list(cost = colnames(cost), effect = colnames(effect))
  named <- lapply(named[!vapply(named, is.null, logical(1))], .pex_text)
  if (is.null(strategies) && length(named) == 0L) {
    strategies <- paste("Strategy", seq_len(k))
  } else if (is.null(strategies)) {
    from <- names(named)[1L]
    strategies <- named[[from]]
    if (!all(nzchar(strategies)) || anyDuplicated(strategies)) {
      fail("the columns of '", from, "' must have different names, the strategies'; or give ",
           "them in 'strategies'.")
    }
    j <- if (length(named) == 2L) match(TRUE, named$effect != strategies) else NA
    if (!is.na(j)) {
      fail("column ", j, " of 'cost' is ", .pex_q(strategies[j]), " but column ", j,
           " of 'effect' is ", .pex_q(named$effect[j]), ": give the strategies' names in ",
           "'strategies' to take the columns in their order.")
    }
  } else {
    each <- paste0("'strategies' must name the ", k, " strategies, one per column of 'cost', ",
                   "each once.")
    if (!(is.character(strategies) || is.factor(strategies)) || length(strategies) != k) {
      fail(each)
    }
    strategies <- .pex_text(strategies)
    if (!all(nzchar(strategies)) || anyDuplicated(strategies)) fail(each)
    for (arg in names(named)) {
      given <- named[[arg]]
      j <- match(TRUE, given != strategies)
      if (!is.na(j) && setequal(given, strategies)) {
        fail("the columns of '", arg, "' are the strategies in another order (column ", j,
             " is ", .pex_q(given[j]), "): put them in the order of 'strategies'.")
      }
    }
  }
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp) || wtp < 0) {
    fail("'wtp' must be a number of at least 0.")
  }
  if (is.null(comparator) || (length(comparator) == 1L && is.na(comparator))) {
    comparator <- NA_character_
  } else {
    .pex_assert_strategy(comparator, strategies, "pex_psa", "comparator")
    comparator <- as.character(comparator)
  }
  if (!is.character(currency) || length(currency) != 1L || is.na(currency)) {
    fail("'currency' must be a single string.")
  }
  .pex_check_seed(seed, "pex_psa")
  dimnames(cost) <- list(NULL, strategies)
  dimnames(effect) <- list(NULL, strategies)
  # A parameter with one value in every sample is fixed, so that the EVPPI
  # by default estimates the others, as a model's with distributions.
  varies <- vapply(seq_len(ncol(parameters)), \(j) any(parameters[, j] != parameters[1L, j]),
                   logical(1))
  model <- list(strategies = data.frame(name = strategies),
                settings = list(wtp = as.numeric(wtp), comparator = comparator,
                                currency = .pex_text(currency)),
                parameters = data.frame(name = pars, description = rep("", length(pars)),
                                        dist = c("fixed", "samples")[varies + 1L]),
                parameter_groups = data.frame(group = character(), parameter = character()))
  checks <- data.frame(section = character(), item = character(), message = character(),
                       stringsAsFactors = FALSE)
  structure(list(model = model, scenario = NULL, checks = checks, n_sim = n, seed = seed,
                 strategies = strategies, params = parameters, cost = cost, qaly = effect,
                 ly = NULL, cost_undisc = NULL, qaly_undisc = NULL, ly_undisc = NULL,
                 costs_by_year = NULL),
            class = "pex_psa")
}

# Whether a PSA was made from samples by pex_psa(), with no model of its own.
.pex_psa_from_samples <- function(psa) !inherits(psa$model, "pex_model")

#' Convergence of a probabilistic sensitivity analysis
#'
#' Shows whether a PSA has enough samples. PSA results are averages over
#' random samples, so they carry Monte Carlo error, which shrinks as more
#' samples are drawn. For each strategy other than the comparator, this
#' gives the mean incremental net monetary benefit (INMB) of the first 1, 2,
#' ..., n samples with its 95% Monte Carlo interval: the mean plus or minus
#' 1.96 times the standard deviation of those samples divided by the square
#' root of their number (for antithetic samples, whose two of a pair are not
#' independent, the standard deviation of the pairs' means divided by the
#' square root of the number of pairs; for Latin hypercube and Sobol samples
#' the interval is wider than their true precision, so it errs on the side of
#' more samples). When the mean no longer drifts and the interval is
#' narrow compared with it (or clearly on one side of 0), more samples would
#' not change the conclusion. The interval describes the precision of the
#' mean only, not the uncertainty in the parameters, which the
#' cost-effectiveness plane and the acceptability curves show.
#'
#' The INMB is used rather than the ICER: it is an average, so its Monte
#' Carlo error is known, whereas an ICER jumps when the mean incremental
#' QALYs come near 0.
#'
#' @param psa A `pex_psa` object from [pex_run_psa()] or [pex_psa()].
#' @param wtp Willingness-to-pay threshold; defaults to the model setting.
#' @param comparator Strategy the others are compared with; defaults to the
#'   model's comparator.
#'
#' @return A data frame with one row per number of samples `n` and strategy
#'   other than the comparator: `strategy`, `inmb` (the mean INMB of the
#'   first `n` samples), `lower` and `upper` (its 95% Monte Carlo interval,
#'   `NA` for one sample), with attributes `wtp`, `comparator` and
#'   `strategies` (all strategies, in order). With one strategy it has no
#'   rows.
#' @seealso [pex_plot_convergence()]
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 1000, seed = 1)
#' conv <- pex_convergence(psa)
#' conv[c(100, 500, 1000), ]
#' pex_plot_convergence(conv, currency = "GBP")
pex_convergence <- function(psa, wtp = NULL, comparator = NULL) {
  .pex_assert_psa(psa)
  model <- psa$model
  wtp <- wtp %||% model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp) || wtp < 0) {
    stop("pex_convergence(): 'wtp' must be a number of at least 0.", call. = FALSE)
  }
  comparator <- .pex_comparator(model, comparator)
  .pex_assert_strategy(comparator, psa$strategies, "pex_convergence", "comparator")
  ic <- match(comparator, psa$strategies)
  n <- seq_len(nrow(psa$cost))
  z <- stats::qnorm(0.975)
  nmb <- wtp * psa$qaly - psa$cost
  anti <- identical(psa$sampling, "antithetic")
  # The standard errors of the means of the first 1, 2, ... values of v.
  # Sums of the values minus their overall mean keep the sums of squares
  # accurate when the mean is large compared with the spread.
  running_se <- function(v) {
    k <- seq_along(v)
    t1 <- cumsum(v - mean(v))
    se <- sqrt(pmax(cumsum((v - mean(v))^2) - t1^2 / k, 0) / (k - 1) / k)
    se[1L] <- NA
    se
  }
  parts <- lapply(setdiff(seq_along(psa$strategies), ic), function(k) {
    x <- nmb[, k] - nmb[, ic]
    center <- mean(x)
    s1 <- cumsum(x - center)
    se <- running_se(x)
    if (anti) {
      # The pairs' means are independent, their two samples not (D417): the
      # first n samples' error is that of their complete pairs.
      pairs <- floor(n / 2)
      by_pair <- running_se(.pex_pair_means(x))
      se <- ifelse(pairs >= 2L, by_pair[pmax(pairs, 1L)], NA_real_)
    }
    inmb <- center + s1 / n
    data.frame(n = n, strategy = psa$strategies[k], inmb = inmb,
               lower = inmb - z * se, upper = inmb + z * se)
  })
  out <- if (length(parts) > 0L) do.call(rbind, parts) else
    data.frame(n = integer(0), strategy = character(0), inmb = numeric(0),
               lower = numeric(0), upper = numeric(0))
  attr(out, "wtp") <- wtp
  attr(out, "comparator") <- comparator
  attr(out, "strategies") <- psa$strategies
  out
}

#' Which inputs drive the uncertainty
#'
#' Regresses each sample's result of a probabilistic analysis on the sampled
#' parameters (D294): the incremental net monetary benefit of a strategy
#' against the comparator (or its incremental cost or QALYs). It gives each
#' parameter's standardized coefficient (the change in the result, in its
#' standard deviations, for one standard deviation of the parameter), the
#' share of the result's variance it explains alone (its squared
#' correlation), and the share lost when it is left out of the regression (its
#' partial R squared), which accounts for correlated parameters.
#'
#' @param psa The result of [pex_run_psa()].
#' @param strategy,comparator The strategies; by default the model's
#'   comparator and the first other strategy.
#' @param outcome `"inmb"`, `"cost"` or `"qaly"` (incremental).
#' @param wtp The willingness to pay of the INMB; by default the model's.
#' @param calculations Names of calculations that do not change over the
#'   cycles, regressed on beside the parameters, their values computed from
#'   each sample's parameters (item 173).
#'
#' @return A data frame with `parameter`, `coefficient` (standardised),
#'   `r2_alone` and `r2_partial`, ordered by the size of the coefficient, with
#'   the attribute `r2`, the share of variance the parameters explain together.
#' @seealso [pex_run_psa()], [pex_evppi()]
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 300)
#' head(pex_psa_drivers(psa))
pex_psa_drivers <- function(psa, strategy = NULL, comparator = NULL,
                            outcome = c("inmb", "cost", "qaly"), wtp = NULL,
                            calculations = NULL) {
  fn <- "pex_psa_drivers"
  if (!inherits(psa, "pex_psa")) stop(fn, "(): 'psa' must be the result of pex_run_psa().",
                                      call. = FALSE)
  outcome <- match.arg(outcome)
  model <- psa$model
  strategies <- psa$strategies
  comparator <- .pex_comparator(model, comparator)
  .pex_assert_strategy(comparator, strategies, fn, "comparator")
  strategy <- strategy %||% setdiff(strategies, comparator)[1L]
  .pex_assert_strategy(strategy, strategies, fn, "strategy")
  wtp <- wtp %||% model$settings$wtp
  i <- match(strategy, strategies)
  k <- match(comparator, strategies)
  dc <- psa$cost[, i] - psa$cost[, k]
  dq <- psa$qaly[, i] - psa$qaly[, k]
  y <- switch(outcome, inmb = wtp * dq - dc, cost = dc, qaly = dq)
  x <- as.matrix(psa$params)
  # Calculations as inputs beside the parameters (item 173).
  if (!is.null(calculations)) {
    unknown <- setdiff(calculations, model$calculations$name)
    if (!is.character(calculations) || length(unknown) > 0L) {
      stop(fn, "(): ", .pex_q(as.character(unknown)[1L]), " is not a calculation of the model.",
           call. = FALSE)
    }
    x <- cbind(x, .pex_psa_calculations(psa, calculations, fn))
  }
  vary <- apply(x, 2L, stats::sd) > 0
  x <- x[, vary, drop = FALSE]
  if (ncol(x) == 0L || stats::sd(y) == 0) {
    stop(fn, "(): no parameter varies, or the result does not, in this PSA.", call. = FALSE)
  }
  if (nrow(x) <= ncol(x) + 1L) {
    stop(fn, "(): the PSA needs more samples than parameters.", call. = FALSE)
  }
  z <- scale(x)
  zy <- (y - mean(y)) / stats::sd(y)
  fit <- stats::lm.fit(cbind(1, z), zy)
  r2 <- 1 - sum(fit$residuals^2) / sum(zy^2)
  r2_without <- vapply(seq_len(ncol(z)), function(j) {
    f <- stats::lm.fit(cbind(1, z[, -j, drop = FALSE]), zy)
    1 - sum(f$residuals^2) / sum(zy^2)
  }, 0)
  coef <- fit$coefficients[-1L]
  coef[is.na(coef)] <- 0
  out <- data.frame(parameter = colnames(x), coefficient = unname(coef),
                    r2_alone = as.vector(stats::cor(x, y))^2,
                    r2_partial = pmax(r2 - r2_without, 0), stringsAsFactors = FALSE)
  out <- out[order(-abs(out$coefficient)), ]
  rownames(out) <- NULL
  structure(out, r2 = r2, outcome = outcome, strategies = c(strategy, comparator))
}

#' Structural uncertainty: scenarios averaged inside the PSA
#'
#' Treats the base case and scenarios of [pex_run_psa_scenarios()] as rival
#' model structures with weights, such as experts' beliefs in each (D297).
#' Each sample of the result takes its costs, effects and parameters from one
#' structure, each structure getting its weight's share of the samples in an
#' order drawn with `seed`, so that the summaries, acceptability curves and
#' EVPI of the result include the uncertainty about the structure (the
#' parameter approach of Bojke et al. 2009). The runs share the parameters'
#' draws, so a sample's structure is all that its choice changes.
#'
#' The value of knowing which structure is right comes from all the
#' structures' samples, not only those drawn: the weighted mean of each
#' structure's largest expected net benefit minus the largest weighted mean
#' net benefit.
#'
#' @param x The result of [pex_run_psa_scenarios()].
#' @param weights The structures' weights, named by the runs of `x` (the base
#'   case's name and the scenarios'); runs left out are not used. They are
#'   scaled to add up to 1. By default, equal weights for every run.
#' @param wtp The willingness to pay of the value of knowing the structure; by
#'   default the model's. Several values give one row each.
#' @param seed The seed of the order of the structures among the samples.
#'
#' @return A PSA, as from [pex_run_psa()], with the field `structure` (each
#'   sample's structure) and the attributes `structures` (a data frame of
#'   `structure` and `weight`) and `structure_value` (a data frame of `wtp`
#'   and `value`, per person).
#' @references Bojke L, Claxton K, Sculpher M, Palmer S. Characterizing
#'   structural uncertainty in decision analytic models: a review and
#'   application of methods. Value Health. 2009;12(5):739-749.
#' @seealso [pex_run_psa_scenarios()], [pex_evpi()]
#' @export
#'
#' @examples
#' m <- pex_add_discount_scenarios(pex_example("hiv"))
#' x <- pex_run_psa_scenarios(m, n_sim = 200, seed = 1)
#' w <- c("Base case" = 0.6, "Time horizon 10 years" = 0.4)
#' s <- pex_structural_psa(x, w)
#' attr(s, "structure_value")
pex_structural_psa <- function(x, weights = NULL, wtp = NULL, seed = 12345L) {
  fn <- "pex_structural_psa"
  if (!inherits(x, "pex_psa_scenarios")) {
    stop(fn, "(): 'x' must be the result of pex_run_psa_scenarios().", call. = FALSE)
  }
  runs <- names(x$runs)
  weights <- weights %||% stats::setNames(rep(1, length(runs)), runs)
  if (!is.numeric(weights) || is.null(names(weights)) || any(!is.finite(weights)) ||
      any(weights < 0) || sum(weights) <= 0 || anyDuplicated(names(weights))) {
    stop(fn, "(): 'weights' must be numbers of at least 0 named by the runs of 'x', ",
         "with a sum above 0.", call. = FALSE)
  }
  unknown <- setdiff(names(weights), runs)
  if (length(unknown) > 0L) {
    stop(fn, "(): ", .pex_q(unknown[1L]), " is not a run of 'x' (", .pex_and(.pex_q(runs)),
         ").", call. = FALSE)
  }
  weights <- weights[weights > 0] / sum(weights)
  if (length(weights) < 2L) {
    stop(fn, "(): give at least two structures a weight above 0.", call. = FALSE)
  }
  wtp <- wtp %||% x$model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) == 0L || any(!is.finite(wtp)) || any(wtp < 0)) {
    stop(fn, "(): 'wtp' must be numbers of at least 0.", call. = FALSE)
  }
  .pex_check_seed(seed, fn)
  psas <- x$runs[names(weights)]
  n <- nrow(psas[[1L]]$cost)
  # Each structure's share of the samples, the remainders to the largest
  # fractions, in an order drawn with the seed.
  counts <- floor(weights * n)
  extra <- n - sum(counts)
  if (extra > 0) {
    top <- order(-(weights * n - counts))[seq_len(extra)]
    counts[top] <- counts[top] + 1
  }
  if (!is.null(seed)) {
    restore <- .pex_keep_random()
    on.exit(restore(), add = TRUE)
    set.seed(seed)
  }
  drawn <- sample(rep(seq_along(weights), counts))
  out <- psas[[1L]]
  shape <- function(v) if (is.data.frame(v)) c(nrow(v), ncol(v)) else dim(v) %||% length(v)
  for (f in names(out)) {
    v <- out[[f]]
    by_sample <- (is.data.frame(v) && nrow(v) == n) ||
      ((is.matrix(v) || is.array(v)) && dim(v)[1L] == n)
    # A part of the samples some runs lack, or hold in another shape (a
    # scenario with a shorter time horizon keeps fewer years), is left out
    # rather than mixed (D417).
    if (by_sample && !all(vapply(psas[-1L], \(p) !is.null(p[[f]]) &&
                                   identical(shape(p[[f]]), shape(v)), logical(1)))) {
      out[[f]] <- NULL
      next
    }
    if (is.data.frame(v) && nrow(v) == n) {
      for (k in seq_along(psas)[-1L]) {
        rows <- which(drawn == k)
        v[rows, ] <- psas[[k]][[f]][rows, , drop = FALSE]
      }
      out[[f]] <- v
    } else if ((is.matrix(v) || is.array(v)) && dim(v)[1L] == n) {
      mixed <- matrix(v, n)
      for (k in seq_along(psas)[-1L]) {
        rows <- which(drawn == k)
        mixed[rows, ] <- matrix(psas[[k]][[f]], n)[rows, , drop = FALSE]
      }
      out[[f]] <- array(mixed, dim(v), dimnames(v))
    }
  }
  out["scenario"] <- list(NULL)
  out$checks <- unique(do.call(rbind, lapply(psas, `[[`, "checks")))
  out$structure <- names(weights)[drawn]
  values <- vapply(wtp, function(w) {
    nb <- vapply(psas, \(p) colMeans(w * p$qaly - p$cost), numeric(ncol(out$cost)))
    max(sum(weights * apply(nb, 2L, max)) - max(nb %*% weights), 0)
  }, numeric(1))
  attr(out, "structures") <- data.frame(structure = names(weights), weight = unname(weights),
                                        stringsAsFactors = FALSE)
  attr(out, "structure_value") <- data.frame(wtp = wtp, value = values)
  out
}
