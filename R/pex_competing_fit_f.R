# PExEasy competing risks mixture models (item 226) -----------------------------
#
# Larson and Dinse's (1985) mixture model for competing risks: each person
# fails from cause k with probability pi_k, and the time to failure from cause
# k follows a parametric distribution F_k. The overall survival is
# S(t) = sum_k pi_k S_k(t), the cumulative incidence of cause k is
# CIF_k(t) = pi_k (1 - S_k(t)), and the chance of cause k in a cycle given
# survival to t is pi_k (S_k(t) - S_k(t + h)) / S(t), the transition
# probability a Markov model needs. The shares are a multinomial logit (log
# odds against the first cause); each distribution's parameters are on
# flexsurv's scales, as pex_fit_survival() fits them.

#' Fit a competing risks mixture model
#'
#' Fits Larson and Dinse's mixture model for competing risks to data with the
#' cause of each event (item 226): each person fails from cause k with
#' probability \eqn{\pi_k}{pi_k}, and the time to failure from that cause
#' follows a parametric distribution of its own. It gives the cumulative
#' incidence of each cause, \eqn{\pi_k (1 - S_k(t))}{pi_k (1 - S_k(t))}, the
#' overall survival \eqn{\sum_k \pi_k S_k(t)}{sum of pi_k S_k(t)} and, for a
#' Markov model, the probability of each cause in a cycle among those alive
#' at its start, \eqn{\pi_k (S_k(t) - S_k(t + h)) / S(t)}{pi_k (S_k(t) -
#' S_k(t + h)) / S(t)}, as formulas of the model's time. The likelihood is
#' maximised in base R: an event of cause k adds
#' \eqn{\log \pi_k + \log f_k(t)}{log(pi_k) + log(f_k(t))}, a censored time
#' \eqn{\log \sum_k \pi_k S_k(t)}{log(sum of pi_k S_k(t))}.
#'
#' Unlike cause-specific hazards, the mixture says directly how many people
#' each cause takes in the end (the shares), which suits causes whose timing
#' differs, such as early complications and later relapse. Each cause needs
#' some events.
#'
#' @param data A data frame with a row per person.
#' @param time The name of the column of times, numbers above 0.
#' @param cause The name of the column of each person's cause of failure, with
#'   `censored` for those censored.
#' @param name A name for the fit, the start of its parameters' names.
#' @param distributions The distribution of each cause's times, any that
#'   [pex_fit_survival()] fits but splines and the poly-Weibull: one for every
#'   cause, or one per cause named by the causes.
#' @param unit,clock As in [pex_fit_survival()].
#' @param censored The value or values of `cause` that mean censored (0 by
#'   default); missing values are censored too.
#'
#' @return A `pex_competing_fit`: `parameters` and `correlations` for the
#'   model, which [pex_add_survival_fit()] adds; `formulas`, a row per cause
#'   with `probability` (in a cycle, given alive), `cumulative_incidence` and
#'   `survival` (overall); `shares`, each cause's share with its 95%
#'   interval; `statistics` (people, events, log-likelihood, AIC, BIC); and
#'   the data's cumulative incidence (`observed`, the Aalen-Johansen
#'   estimate), which `plot()` draws with the fitted curves.
#' @references
#' Larson MG, Dinse GE. A mixture model for the regression analysis of
#' competing risks data. *Journal of the Royal Statistical Society Series C*.
#' 1985;34(3):201-211.
#' @seealso [pex_fit_survival()], [pex_fit_multistate()],
#'   [pex_add_survival_fit()]
#' @export
#'
#' @examples
#' set.seed(4)
#' n <- 600
#' relapse <- runif(n) < 0.6
#' t <- ifelse(relapse, rweibull(n, 1.5, 3), rweibull(n, 0.8, 8))
#' end <- runif(n, 1, 10)
#' cause <- ifelse(t <= end, ifelse(relapse, "relapse", "death"), "0")
#' d <- data.frame(years = pmin(t, end), cause = cause)
#' fit <- pex_fit_competing(d, "years", "cause", "cr")
#' fit
#' fit$formulas$probability
pex_fit_competing <- function(data, time, cause, name, distributions = "weibull",
                              unit = "years", clock = "time", censored = 0) {
  fn <- "pex_fit_competing"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!is.data.frame(data)) refuse("'data' must be a data frame.")
  .pex_check_curve_args(name, unit, clock, fn)
  column <- function(arg, col) {
    if (!is.character(col) || length(col) != 1L || !col %in% names(data)) {
      refuse("'", arg, "' must name a column of 'data'.")
    }
    data[[col]]
  }
  t <- column("time", time)
  if (!is.numeric(t) || any(!is.finite(t)) || any(t <= 0)) {
    refuse(.pex_q(time), " must hold times, numbers above 0.")
  }
  cz <- column("cause", cause)
  is_cens <- is.na(cz) | as.character(cz) %in% as.character(censored)
  lev <- if (is.factor(cz)) levels(droplevels(cz[!is_cens])) else
    sort(unique(as.character(cz[!is_cens])))
  if (length(lev) < 2L) refuse("the data need at least two causes besides censoring.")
  k <- length(lev)
  ci <- match(as.character(cz), lev)
  ci[is_cens] <- 0L
  allowed <- setdiff(names(.pex_mle_dists), "polyweibull")
  if (!is.character(distributions) || anyNA(distributions) ||
      !(length(distributions) == 1L || (length(distributions) == k &&
                                         setequal(names(distributions), lev)))) {
    refuse("'distributions' must name one distribution, or one for each cause named by the ",
           "causes (", .pex_and(.pex_q(lev)), ").")
  }
  dists <- if (length(distributions) == 1L) rep(unname(distributions), k) else
    unname(distributions[lev])
  bad <- setdiff(dists, allowed)
  if (length(bad) > 0L) {
    refuse(.pex_q(bad[1L]), " is not a distribution for a cause: use one of ",
           .pex_and(.pex_q(allowed)), ".")
  }
  ids <- .pex_safe_id(lev)
  if (anyDuplicated(ids)) refuse("two causes give the same name once made a name: rename them.")

  # Starting values: the shares of the events, and each cause's distribution
  # fitted to its own event times.
  share0 <- tabulate(ci[ci > 0L], k) / sum(ci > 0L)
  starts <- lapply(seq_len(k), function(j) {
    own <- data.frame(t = t[ci == j], e = 1)
    f <- suppressWarnings(pex_fit_survival(own, "t", "e", "start", distributions = dists[j]))
    if (is.null(f[[dists[j]]])) {
      refuse("the times of the cause ", .pex_q(lev[j]), " cannot be fitted by the ", dists[j],
             " distribution alone: choose another distribution.")
    }
    spec <- .pex_mle_dists[[dists[j]]]
    v <- f[[dists[j]]]$parameters$value
    ifelse(spec$log_scale, log(v), v)
  })
  sizes <- vapply(dists, \(d) length(.pex_mle_dists[[d]]$pars), integer(1))
  idx <- split(seq_len(sum(sizes)) + (k - 1L), rep(seq_len(k), sizes))
  theta0 <- c(log(share0[-1L] / share0[1L]), unlist(starts))
  dat <- list(t = t, lt = log(t))
  ce <- which(ci == 0L)
  nll <- function(theta) {
    lo <- c(0, theta[seq_len(k - 1L)])
    log_pi <- lo - log(sum(exp(lo)))
    total <- 0
    log_s <- matrix(0, length(ce), k)
    for (j in seq_len(k)) {
      spec <- .pex_mle_dists[[dists[j]]]
      x <- theta[idx[[j]]]
      p <- stats::setNames(as.list(ifelse(spec$log_scale, exp(x), x)), spec$pars)
      p <- lapply(p, rep_len, length(t))
      u <- .pex_mle_logfs[[dists[j]]](p, c(dat, list(ev = which(ci == j), ce = ce)), ce)
      total <- total + sum(log_pi[j] + u$f)
      log_s[, j] <- log_pi[j] + u$S
    }
    if (length(ce) > 0L) {
      m <- apply(log_s, 1L, max)
      total <- total + sum(m + log(rowSums(exp(log_s - m))))
    }
    v <- -total
    if (!is.finite(v)) Inf else v
  }
  fit <- .pex_mle(\(x) suppressWarnings(nll(x)), theta0)
  if (!isTRUE(fit$converged)) refuse("the mixture model ", fit$note, ".")

  # Parameters: each cause's log odds against the first, then each cause's
  # distribution's parameters.
  pars <- unlist(lapply(seq_len(k), function(j) {
    paste0(name, "_", ids[j], "_", .pex_mle_dists[[dists[j]]]$pars)
  }))
  par_names <- c(paste0(name, "_", ids[-1L], "_logodds"), pars)
  long <- par_names[nchar(par_names) > .pex_max_name_chars]
  if (length(long) > 0L) refuse("the parameter name ", .pex_q(long[1L]), " is too long: ",
                                "choose a shorter 'name'.")
  on_log <- c(rep(FALSE, k - 1L), unlist(lapply(dists, \(d) .pex_mle_dists[[d]]$log_scale)))
  desc <- c(paste0(name, " (competing risks mixture): log odds of ", lev[-1L], " against ",
                   lev[1L]),
            unlist(lapply(seq_len(k), function(j) {
              paste0(name, " (competing risks mixture): ", .pex_fit_labels[[dists[j]]], " ",
                     .pex_mle_dists[[dists[j]]]$pars, " of the times to ", lev[j])
            })))
  se <- sqrt(diag(fit$cov))
  parameters <- data.frame(
    name = par_names, description = desc,
    value = ifelse(on_log, exp(fit$theta), fit$theta),
    dist = ifelse(on_log, "lognormal", "normal"), se = se, min = NA_real_, max = NA_real_,
    dsa_low = NA_real_, dsa_high = NA_real_, source = "", unit = "", confidential = FALSE
  )
  r <- stats::cov2cor(fit$cov)
  pairs <- which(upper.tri(r), arr.ind = TRUE)
  pairs <- pairs[order(pairs[, 1L], pairs[, 2L]), , drop = FALSE]
  kept <- r[pairs] != 0
  correlations <- data.frame(parameter_1 = par_names[pairs[kept, 1L]],
                             parameter_2 = par_names[pairs[kept, 2L]],
                             correlation = r[pairs][kept])

  # Formulas of the model's time.
  per_year <- c(years = "", months = " * 12", weeks = " * 365.25 / 7", days = " * 365.25")[[unit]]
  at_start <- paste0(clock, per_year)
  at_end <- if (nzchar(per_year)) paste0("(", clock, " + cycle_length)", per_year) else
    paste0(clock, " + cycle_length")
  surv_k <- function(j, at) {
    paste0("surv_", dists[j], "(", at, ", ",
           paste(paste0(name, "_", ids[j], "_", .pex_mle_dists[[dists[j]]]$pars), collapse = ", "),
           ")")
  }
  odds <- paste0("exp(", par_names[seq_len(k - 1L)], ")")
  denominator <- paste0("(1 + ", paste(odds, collapse = " + "), ")")
  share_text <- c(paste0("1 / ", denominator), paste0(odds, " / ", denominator))
  overall <- paste0("(", paste(paste0(share_text, " * ", vapply(seq_len(k), surv_k, "", at_start)),
                               collapse = " + "), ")")
  formulas <- data.frame(
    cause = lev,
    probability = vapply(seq_len(k), function(j) {
      paste0(share_text[j], " * (", surv_k(j, at_start), " - ", surv_k(j, at_end), ") / ",
             overall)
    }, ""),
    cumulative_incidence = vapply(seq_len(k), function(j) {
      paste0(share_text[j], " * (1 - ", surv_k(j, at_start), ")")
    }, ""),
    survival = overall
  )
  # The shares with 95% intervals from the normal distribution of the log
  # odds, by simulation of 10,000 draws (the shares are not monotone in each
  # log odds alone).
  restore <- .pex_keep_random()
  on.exit(restore(), add = TRUE)
  set.seed(1L)
  lo_draws <- if (k > 2L) {
    .pex_mvrnorm_draws(10000L, fit$theta[seq_len(k - 1L)],
                       fit$cov[seq_len(k - 1L), seq_len(k - 1L), drop = FALSE])
  } else {
    matrix(stats::rnorm(10000L, fit$theta[1L], se[1L]), ncol = 1L)
  }
  pi_draws <- cbind(1, exp(lo_draws))
  pi_draws <- pi_draws / rowSums(pi_draws)
  lo <- c(0, fit$theta[seq_len(k - 1L)])
  shares <- data.frame(cause = lev, share = exp(lo) / sum(exp(lo)),
                       lower = apply(pi_draws, 2L, stats::quantile, 0.025, names = FALSE),
                       upper = apply(pi_draws, 2L, stats::quantile, 0.975, names = FALSE),
                       events = tabulate(ci[ci > 0L], k), distribution = dists)
  n_par <- length(fit$theta)
  ll <- fit$log_likelihood
  statistics <- list(n = length(t), events = sum(ci > 0L), log_likelihood = ll,
                     aic = -2 * ll + 2 * n_par, bic = -2 * ll + n_par * log(length(t)))
  structure(list(parameters = parameters, correlations = correlations, formulas = formulas,
                 shares = shares, statistics = statistics,
                 observed = .pex_cif_observed(t, ci, lev),
                 curve = list(name = name, label = "competing risks mixture", unit = unit,
                              clock = clock, causes = lev, distributions = dists)),
            class = "pex_competing_fit")
}

# Draws from a multivariate normal distribution by the eigen decomposition.
.pex_mvrnorm_draws <- function(n, mu, sigma) {
  ev <- eigen((sigma + t(sigma)) / 2, symmetric = TRUE)
  root <- ev$vectors %*% diag(sqrt(pmax(ev$values, 0)), length(mu))
  sweep(matrix(stats::rnorm(n * length(mu)), n) %*% t(root), 2L, mu, "+")
}

# The data's cumulative incidence of each cause (the Aalen-Johansen estimate
# without covariates): at each event time, the sum of the overall
# Kaplan-Meier survival just before it times the cause's events over those at
# risk.
.pex_cif_observed <- function(t, ci, lev) {
  times <- sort(unique(t[ci > 0L]))
  at_risk <- length(t) - findInterval(times, sort(t), left.open = TRUE)
  d_all <- tabulate(match(t[ci > 0L], times), length(times))
  s_before <- c(1, cumprod(1 - d_all / at_risk))[seq_along(times)]
  do.call(rbind, lapply(seq_along(lev), function(j) {
    dj <- tabulate(match(t[ci == j], times), length(times))
    data.frame(cause = lev[j], time = times, incidence = cumsum(s_before * dj / at_risk))
  }))
}

#' @export
print.pex_competing_fit <- function(x, ...) {
  st <- x$statistics
  cat("Competing risks mixture ", .pex_q(x$curve$name), " in ", x$curve$unit, ": ",
      prettyNum(st$n, big.mark = ","), " people, ", prettyNum(st$events, big.mark = ","),
      " events; log-likelihood ", format(round(st$log_likelihood, 2), nsmall = 2), ", AIC ",
      format(round(st$aic, 2), nsmall = 2), "\n\n", sep = "")
  sh <- x$shares
  print(data.frame(cause = sh$cause, events = sh$events, distribution = sh$distribution,
                   share = round(sh$share, 4), lower = round(sh$lower, 4),
                   upper = round(sh$upper, 4)), row.names = FALSE)
  cat("\n")
  p <- x$parameters
  print(data.frame(name = p$name, value = signif(p$value, 6), se = signif(p$se, 6)),
        row.names = FALSE)
  invisible(x)
}

#' @export
plot.pex_competing_fit <- function(x, ...) {
  ob <- x$observed
  lev <- x$curve$causes
  per_year <- c(years = 1, months = 12, weeks = 365.25 / 7, days = 365.25)[[x$curve$unit]]
  t_max <- max(ob$time)
  grid <- seq(0, t_max, length.out = 200L)
  env <- new.env(parent = .pex_sandbox())
  p <- x$parameters
  for (j in seq_len(nrow(p))) assign(p$name[j], p$value[j], envir = env)
  env$time <- env$time_in_state <- grid / per_year
  fitted <- vapply(seq_along(lev), function(j) {
    .pex_eval(.pex_parse(x$formulas$cumulative_incidence[j], "plot"), env, length(grid), "plot")
  }, numeric(length(grid)))
  cols <- .pex_pal[seq_along(lev)]
  old <- graphics::par(mar = c(4.5, 4.5, 1, 1))
  on.exit(graphics::par(old), add = TRUE)
  graphics::plot(NA, xlim = c(0, t_max), ylim = c(0, max(1e-9, ob$incidence, fitted) * 1.05),
                 xlab = paste0("Time (", x$curve$unit, ")"), ylab = "Cumulative incidence",
                 las = 1, bty = "l")
  for (j in seq_along(lev)) {
    o <- ob[ob$cause == lev[j], ]
    graphics::lines(c(0, o$time), c(0, o$incidence), type = "s", col = cols[j])
    graphics::lines(grid, fitted[, j], col = cols[j], lwd = 2, lty = 2)
  }
  graphics::legend("topleft", legend = c(lev, "data (steps)", "fitted (dashed)"),
                   col = c(cols, "grey40", "grey40"), lty = c(rep(1, length(lev)), 1, 2),
                   lwd = c(rep(2, length(lev)), 1, 2), bty = "n")
  invisible(x)
}
