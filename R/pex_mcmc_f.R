# PExEasy MCMC tools (items 147 and 216) -----------------------------------------
#
# An adaptive random-walk Metropolis sampler for Bayesian survival fits, and
# the diagnostics of chains: the split R-hat and the effective sample size of
# Gelman et al., Bayesian Data Analysis, 3rd edition (2013), sections 11.4
# and 11.5. Base R only, so the web version has them too.

# Chains of a random-walk Metropolis sampler of `log_post`, a function of the
# free estimates that returns the log posterior with the log-likelihood as
# its attribute "ll". Proposals are normal with covariance `cov` (the maximum
# likelihood fit's) times a scale tuned during the burn-in towards an
# acceptance of 0.25 (Robbins-Monro steps on its log). The first chain starts
# at `start`, the others at draws from the normal approximation, so that
# chains that disagree show in R-hat. Returns the kept states as an array
# (draws x chains x estimates), their log-likelihoods (draws x chains) and
# each chain's acceptance.
.pex_metropolis <- function(log_post, start, cov, draws, burn, chains) {
  d <- length(start)
  ev <- eigen((cov + t(cov)) / 2, symmetric = TRUE)
  root <- ev$vectors %*% diag(sqrt(pmax(ev$values, 1e-12 * max(ev$values, 1e-300))), d)
  keep <- array(NA_real_, c(draws, chains, d))
  ll_keep <- matrix(NA_real_, draws, chains)
  acceptance <- numeric(chains)
  for (k in seq_len(chains)) {
    x <- start
    lp <- log_post(x)
    if (k > 1L) {
      for (try in 1:20) {
        y <- start + drop(root %*% stats::rnorm(d))
        ly <- log_post(y)
        if (is.finite(ly)) {
          x <- y
          lp <- ly
          break
        }
      }
    }
    log_scale <- log(2.38 / sqrt(d))
    accepted <- 0
    for (i in seq_len(burn + draws)) {
      y <- x + exp(log_scale) * drop(root %*% stats::rnorm(d))
      ly <- log_post(y)
      a <- is.finite(ly) && log(stats::runif(1L)) < ly - lp
      if (a) {
        x <- y
        lp <- ly
      }
      if (i <= burn) {
        log_scale <- log_scale + (a - 0.25) / sqrt(i)
      } else {
        accepted <- accepted + a
        keep[i - burn, k, ] <- x
        ll_keep[i - burn, k] <- attr(lp, "ll")
      }
    }
    acceptance[k] <- accepted / draws
  }
  list(chains = keep, ll = ll_keep, acceptance = acceptance)
}

# The split R-hat of each estimate of chains given as an array (draws x
# chains x estimates): each chain cut in halves, then the potential scale
# reduction sqrt(var+ / W), var+ = (n - 1) / n W + B / n.
.pex_rhat <- function(chains) {
  n <- dim(chains)[1L] %/% 2L
  if (n < 2L) return(rep(NA_real_, dim(chains)[3L]))
  vapply(seq_len(dim(chains)[3L]), function(j) {
    x <- chains[, , j, drop = FALSE]
    halves <- cbind(matrix(x[seq_len(n), , 1L], n), matrix(x[n + seq_len(n), , 1L], n))
    w <- mean(apply(halves, 2L, stats::var))
    b <- n * stats::var(colMeans(halves))
    if (!is.finite(w) || w <= 0) return(NA_real_)
    sqrt(((n - 1) / n * w + b / n) / w)
  }, numeric(1))
}

# The effective sample size of each estimate over all chains: m n / tau,
# tau = -1 + 2 sum of the pairs rho(2k) + rho(2k + 1) while positive
# (Geyer's initial positive sequence), rho(t) = 1 - (W - mean autocovariance
# at lag t) / var+.
.pex_ess <- function(chains) {
  n <- dim(chains)[1L]
  m <- dim(chains)[2L]
  if (n < 4L) return(rep(NA_real_, dim(chains)[3L]))
  vapply(seq_len(dim(chains)[3L]), function(j) {
    x <- matrix(chains[, , j], n, m)
    w <- mean(apply(x, 2L, stats::var))
    var_plus <- (n - 1) / n * w + if (m > 1L) stats::var(colMeans(x)) else 0
    if (!is.finite(var_plus) || var_plus <= 0) return(NA_real_)
    lag_max <- min(n - 1L, 1000L)
    acov <- rowMeans(vapply(seq_len(m), function(k) {
      drop(stats::acf(x[, k], lag.max = lag_max, type = "covariance", plot = FALSE,
                      demean = TRUE)$acf)
    }, numeric(lag_max + 1L)))
    rho <- 1 - (w - acov) / var_plus
    rho[1L] <- 1
    total <- 0
    for (k in seq(1L, lag_max, by = 2L)) {
      if (k + 1L > length(rho)) break
      pair <- rho[k] + rho[k + 1L]
      if (pair < 0) break
      total <- total + pair
    }
    tau <- max(-1 + 2 * total, 1 / log10(n * m))
    m * n / tau
  }, numeric(1))
}

#' Diagnostics of MCMC chains
#'
#' The split R-hat and the effective sample size of each parameter of Markov
#' chain Monte Carlo chains (item 216), as Gelman et al. define them: R-hat
#' compares the variance between and within the chains, each cut in halves,
#' and is near 1 when they agree (values above 1.01 to 1.05 call for longer
#' runs); the effective sample size says how many independent draws the
#' correlated draws are worth (at least 100 per chain is a common aim).
#'
#' @param x The chains: a Bayesian curve from [pex_fit_survival()] with
#'   `bayes`, a calibration from [pex_calibrate()] by MCMC, or an array of
#'   draws x chains x parameters.
#'
#' @return A data frame with a row per parameter: `parameter`, `mean`, `sd`,
#'   `rhat` and `ess`.
#' @references
#' Gelman A, Carlin JB, Stern HS, Dunson DB, Vehtari A, Rubin DB. *Bayesian
#' Data Analysis*. 3rd edition. Chapman and Hall/CRC; 2013 (sections 11.4,
#' 11.5).
#' @seealso [pex_fit_survival()], [pex_calibrate()]
#' @export
#'
#' @examples
#' set.seed(1)
#' draws <- array(rnorm(4000), c(1000, 2, 2),
#'                dimnames = list(NULL, NULL, c("a", "b")))
#' pex_mcmc_diagnostics(draws)
pex_mcmc_diagnostics <- function(x) {
  chains <- if (is.array(x) && length(dim(x)) == 3L) {
    x
  } else if (inherits(x, "pex_survival_fit") && !is.null(x$bayes)) {
    x$bayes$chains
  } else if (inherits(x, "pex_calibration") && !is.null(x$mcmc$chains)) {
    x$mcmc$chains
  } else {
    stop("pex_mcmc_diagnostics(): 'x' must be a Bayesian curve from pex_fit_survival(), a ",
         "calibration by MCMC or an array of draws x chains x parameters.", call. = FALSE)
  }
  if (!is.numeric(chains) || any(!is.finite(chains))) {
    stop("pex_mcmc_diagnostics(): the chains must hold finite numbers.", call. = FALSE)
  }
  nm <- dimnames(chains)[[3L]] %||% paste0("parameter_", seq_len(dim(chains)[3L]))
  flat <- matrix(chains, ncol = dim(chains)[3L])
  data.frame(parameter = nm, mean = colMeans(flat), sd = apply(flat, 2L, stats::sd),
             rhat = .pex_rhat(chains), ess = .pex_ess(chains), row.names = NULL)
}

# The settings of Bayesian survival fits (item 147): NULL, or TRUE or a list
# completed with the defaults.
.pex_bayes_settings <- function(bayes, fn) {
  if (is.null(bayes) || isFALSE(bayes)) return(NULL)
  if (isTRUE(bayes)) bayes <- list()
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!is.list(bayes) || (length(bayes) > 0L && is.null(names(bayes)))) {
    refuse("'bayes' must be NULL, TRUE or a named list of settings.")
  }
  known <- c("draws", "burn", "chains", "seed", "prior_sd", "prior")
  unknown <- setdiff(names(bayes), known)
  if (length(unknown) > 0L) {
    refuse(.pex_q(unknown[1L]), " is not a setting of 'bayes', whose settings are ",
           .pex_and(.pex_q(known)), ".")
  }
  out <- list(draws = 2000L, burn = 1000L, chains = 2L, seed = 1L, prior_sd = 10, prior = list())
  out[names(bayes)] <- bayes
  whole <- function(x, arg, low, high) {
    if (!is.numeric(x) || length(x) != 1L || !is.finite(x) || x != round(x) || x < low ||
        x > high) {
      refuse("'bayes$", arg, "' must be a whole number from ", low, " to ",
             prettyNum(high, big.mark = ","), ".")
    }
    as.integer(x)
  }
  out$draws <- whole(out$draws, "draws", 100, 1e6)
  out$burn <- whole(out$burn, "burn", 50, 1e6)
  out$chains <- whole(out$chains, "chains", 1, 20)
  .pex_check_seed(out$seed, fn)
  if (!is.numeric(out$prior_sd) || length(out$prior_sd) != 1L || !is.finite(out$prior_sd) ||
      out$prior_sd <= 0) {
    refuse("'bayes$prior_sd' must be a number above 0.")
  }
  pr <- out$prior
  ok <- is.list(pr) && (length(pr) == 0L || (!is.null(names(pr)) && all(nzchar(names(pr))) &&
    all(vapply(pr, function(p) is.numeric(p) && length(p) == 2L && all(is.finite(p)) && p[2L] > 0,
               logical(1)))))
  if (!ok) {
    refuse("'bayes$prior' must be a named list of priors c(mean, sd), sd above 0, such as ",
           "list(shape = c(0, 0.5)).")
  }
  out
}

# A Bayesian fit's posterior (item 147): chains of the free estimates from
# .pex_metropolis(), started at the maximum likelihood fit `fit`, with normal
# priors on the estimates' scales; `ll_of` gives the log-likelihood of the
# free estimates and `est_names` names every estimate. The DIC is
# D-bar + pD, pD = D-bar - D(posterior mean), D = -2 log-likelihood.
.pex_bayes_fit <- function(ll_of, fit, free, est_names, bayes) {
  nm <- est_names[free]
  pm <- rep(0, length(free))
  ps <- rep(bayes$prior_sd, length(free))
  given <- intersect(names(bayes$prior), nm)
  pm[match(given, nm)] <- vapply(bayes$prior[given], `[`, 0, 1L)
  ps[match(given, nm)] <- vapply(bayes$prior[given], `[`, 0, 2L)
  log_post <- function(x) {
    ll <- ll_of(x)
    if (!is.finite(ll)) return(structure(-Inf, ll = NA_real_))
    structure(ll + sum(stats::dnorm(x, pm, ps, log = TRUE)), ll = ll)
  }
  restore <- .pex_keep_random()
  on.exit(restore(), add = TRUE)
  set.seed(bayes$seed)
  run <- .pex_metropolis(log_post, fit$theta[free], fit$cov[free, free, drop = FALSE],
                         bayes$draws, bayes$burn, bayes$chains)
  dimnames(run$chains) <- list(NULL, NULL, nm)
  flat <- matrix(run$chains, ncol = length(free))
  d_bar <- -2 * mean(run$ll)
  d_hat <- -2 * ll_of(colMeans(flat))
  list(chains = run$chains, acceptance = run$acceptance, rhat = .pex_rhat(run$chains),
       ess = .pex_ess(run$chains), dic = 2 * d_bar - d_hat, p_d = d_bar - d_hat,
       prior = data.frame(estimate = nm, mean = pm, sd = ps))
}
