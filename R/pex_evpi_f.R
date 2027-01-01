# The value of information: CEAC, expected loss, EVPI and EVPPI ----------------

#' Cost-effectiveness acceptability curve
#'
#' For each willingness-to-pay threshold, the probability that each strategy
#' has the highest net monetary benefit across PSA samples, and whether it is
#' the strategy with the highest *expected* net monetary benefit (the
#' cost-effectiveness acceptability frontier). Ties go to the first strategy.
#'
#' @param psa A `pex_psa` object from [pex_run_psa()] or [pex_psa()].
#' @param wtp Numeric vector of thresholds.
#'
#' @return A data frame with `wtp`, `strategy`, `prob` and `optimal`; for the
#'   PSAs of every scenario ([pex_run_psa_scenarios()]), first a column
#'   `scenario`, and for those of every subgroup ([pex_run_psa_subgroups()]),
#'   a column `subgroup`.
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1)
#' pex_ceac(psa, wtp = c(0, 5000, 10000))
pex_ceac <- function(psa, wtp) {
  if (inherits(psa, c("pex_psa_scenarios", "pex_psa_subgroups"))) {
    out <- do.call(rbind, lapply(names(psa$runs), function(s) {
      data.frame(run = s, pex_ceac(psa$runs[[s]], wtp), stringsAsFactors = FALSE)
    }))
    names(out)[1L] <- if (inherits(psa, "pex_psa_scenarios")) "scenario" else "subgroup"
    rownames(out) <- NULL
    return(out)
  }
  .pex_assert_psa(psa)
  K <- length(psa$strategies)
  res <- lapply(wtp, function(w) {
    nmb <- w * psa$qaly - psa$cost
    data.frame(wtp = w, strategy = psa$strategies,
               prob = tabulate(.pex_nmb_best(nmb), K) / nrow(nmb),
               optimal = seq_len(K) == which.max(colSums(nmb)),
               stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, res)
  rownames(out) <- NULL
  out
}

#' Expected value of perfect information
#'
#' EVPI from a PSA: the expected net monetary benefit with perfect
#' information (the mean over samples of the best strategy's NMB) minus the
#' expected NMB of the strategy that is best on average, per person or, with
#' `population`, for everyone the decision affects.
#'
#' @inheritParams pex_ceac
#' @param population Number of people the decision affects, usually from
#'   [pex_population()]; the default 1 gives values per person.
#'
#' @return A data frame with `wtp` and `evpi` (per person times
#'   `population`), with the attribute `population`.
#' @seealso [pex_evppi()], [pex_plot_evpi()]
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1)
#' pex_evpi(psa, wtp = c(0, 5000, 10000))
#' pex_evpi(psa, wtp = c(0, 5000, 10000), population = pex_population(1000, 10))
pex_evpi <- function(psa, wtp, population = 1) {
  .pex_assert_psa(psa)
  .pex_check_population(population, "pex_evpi")
  n <- nrow(psa$cost)
  evpi <- vapply(wtp, function(w) {
    nmb <- w * psa$qaly - psa$cost
    best <- nmb[cbind(seq_len(n), .pex_nmb_best(nmb))]
    max_mean <- max(colSums(nmb)) / n
    e <- sum(best) / n - max_mean
    if (e < 0 && e > -1e-9 * max(1, abs(max_mean))) e <- 0
    e
  }, numeric(1))
  .pex_voi_population(data.frame(wtp = wtp, evpi = evpi), "evpi", population)
}

#' Expected loss curves
#'
#' For each willingness-to-pay threshold, the expected loss of each strategy:
#' the net monetary benefit given up on average, over the PSA samples, by
#' choosing it rather than the strategy that is best in each sample
#' (Alarid-Escudero et al. 2019). The strategy with the lowest expected loss
#' has the highest expected net monetary benefit, and its expected loss is
#' the EVPI. Unlike the acceptability curves, which say how often a strategy
#' is best, the expected loss also counts how much is lost when it is not.
#'
#' @inheritParams pex_evpi
#'
#' @return A data frame with `wtp`, `strategy`, `loss` (per person times
#'   `population`) and `optimal` (the strategy with the highest expected net
#'   monetary benefit, as in [pex_ceac()]; ties go to the first strategy),
#'   with the attribute `population`.
#' @references Alarid-Escudero F, Enns EA, Kuntz KM, Michaud TL, Jalal H.
#'   "Time traveling is just too dangerous" but some methods are worth
#'   revisiting: the advantages of expected loss curves over
#'   cost-effectiveness acceptability curves and frontier. Value Health.
#'   2019;22(5):611-618. \doi{10.1016/j.jval.2019.02.008}
#' @seealso [pex_ceac()], [pex_evpi()], [pex_plot_expected_loss()]
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1)
#' pex_expected_loss(psa, wtp = c(0, 5000, 10000))
pex_expected_loss <- function(psa, wtp, population = 1) {
  .pex_assert_psa(psa)
  .pex_check_population(population, "pex_expected_loss")
  n <- nrow(psa$cost)
  K <- length(psa$strategies)
  res <- lapply(wtp, function(w) {
    nmb <- w * psa$qaly - psa$cost
    best <- sum(nmb[cbind(seq_len(n), .pex_nmb_best(nmb))]) / n
    sums <- colSums(nmb)
    loss <- best - sums / n
    # The same guard as pex_evpi(): each sample's best is at least every
    # strategy's net benefit, so a loss below 0 is rounding.
    loss[loss < 0 & loss > -1e-9 * max(1, abs(max(sums) / n))] <- 0
    data.frame(wtp = w, strategy = psa$strategies, loss = loss,
               optimal = seq_len(K) == which.max(sums), stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, res)
  rownames(out) <- NULL
  .pex_voi_population(out, "loss", population)
}

#' Number of people a decision affects
#'
#' The number of people who would receive the chosen strategy while the
#' decision applies, with later years discounted, to turn per-person values
#' of information into population values (Rothery et al. 2020, equation 15):
#' \deqn{\sum_{k=1}^{years} \frac{n_k}{(1 + discount)^{k - 1}}}{
#' sum over k = 1, ..., years of n[k] / (1 + discount)^(k - 1)}
#' where \eqn{n_k}{n[k]} is the number of people treated in year k
#' (`per_year`). People treated in the first year are not discounted, as
#' costs and effects in the first cycle of a model that discounts from the
#' start of each cycle.
#'
#' With `continuous = TRUE`, the people of each year are spread evenly over
#' it and discounted continuously at the rate `discount`, as the voi
#' package's `pop_voi()` and `enbs()` do:
#' \deqn{\sum_{k=1}^{years} n_k \int_{k-1}^{k} e^{-discount \, t} dt}{
#' sum over k = 1, ..., years of n[k] times the integral from k - 1 to k of
#' exp(-discount t)}
#' which is `per_year * (1 - exp(-discount * years)) / discount` for the same
#' number each year (and `per_year * years` at a rate of 0): about 2% fewer
#' people over 10 years at 3.5% (388,124 rather than 395,954 for 46,000 a
#' year).
#'
#' @param per_year Number of people who would be treated each year: one
#'   number, or one per year (to allow for a growing uptake, for example).
#' @param years Number of years the decision applies (often 10 to 20), a
#'   whole number from 1 to 1,000.
#' @param discount Discount rate per year, e.g. `0.035` for 3.5%.
#' @param continuous `TRUE` to discount continuously, as the voi package
#'   does, rather than once a year (`FALSE`, the default).
#'
#' @return One number.
#' @references Rothery C, Strong M, Koffijberg HE, et al. Value of
#'   information analytical methods: report 2 of the ISPOR Value of
#'   Information Analysis Emerging Good Practices Task Force. Value Health.
#'   2020;23(3):277-286. \doi{10.1016/j.jval.2020.01.004}
#' @seealso [pex_evpi()], [pex_evppi()]
#' @export
#'
#' @examples
#' pex_population(1000, years = 10, discount = 0.035)
#' pex_population(c(500, 800, 1000, 1000, 1000), years = 5)
#' # As voi's pop_voi(): 388,124 people
#' pex_population(46000, years = 10, continuous = TRUE)
pex_population <- function(per_year, years, discount = 0.035, continuous = FALSE) {
  if (!is.numeric(years) || length(years) != 1L || !is.finite(years) ||
      years < 1 || years > 1000 || years != round(years)) {
    stop("pex_population(): 'years' must be a whole number from 1 to 1,000.",
         call. = FALSE)
  }
  if (!is.numeric(per_year) || !length(per_year) %in% c(1L, years) ||
      !all(is.finite(per_year)) || any(per_year < 0)) {
    stop("pex_population(): 'per_year' must be one number of 0 or more, or one ",
         "per year (", years, ").", call. = FALSE)
  }
  if (!is.numeric(discount) || length(discount) != 1L || !is.finite(discount) ||
      discount < 0) {
    stop("pex_population(): 'discount' must be a number of 0 or more.", call. = FALSE)
  }
  if (!isTRUE(continuous) && !isFALSE(continuous)) {
    stop("pex_population(): 'continuous' must be TRUE or FALSE.", call. = FALSE)
  }
  n <- rep_len(per_year, years)
  start <- seq_len(years) - 1L
  if (!continuous) return(sum(n / (1 + discount)^start))
  if (discount == 0) return(sum(n))
  # The integral over year k is exp(-r (k - 1)) (1 - exp(-r)) / r; expm1()
  # keeps its digits at small rates.
  sum(n * exp(-discount * start)) * -expm1(-discount) / discount
}

.pex_check_population <- function(population, fn) {
  if (!is.numeric(population) || length(population) != 1L ||
      !is.finite(population) || population < 0) {
    stop(fn, "(): 'population' must be a number of 0 or more.", call. = FALSE)
  }
}

# Multiplies the per-person values of information in `column`, their
# standard errors (a column `se`) and the EVPI and EVPPI that an EVPPI or
# EVSI result carries by the population, and records it.
.pex_voi_population <- function(x, column, population) {
  x[[column]] <- x[[column]] * population
  if (!is.null(x[["se"]])) x[["se"]] <- x[["se"]] * population
  # An EVPPI curve's EVPI is a table of thresholds (D246).
  evpi <- attr(x, "evpi")
  if (is.data.frame(evpi)) {
    evpi$evpi <- evpi$evpi * population
    attr(x, "evpi") <- evpi
  } else if (!is.null(evpi)) {
    attr(x, "evpi") <- evpi * population
  }
  if (!is.null(attr(x, "evppi"))) attr(x, "evppi") <- attr(x, "evppi") * population
  attr(x, "population") <- population
  x
}

.pex_assert_psa <- function(psa) {
  if (!inherits(psa, "pex_psa")) {
    stop("'psa' must be a pex_psa object from pex_run_psa() or pex_psa().", call. = FALSE)
  }
}

# Stops `fn` unless `seed` is NULL or a seed for set.seed().
.pex_check_seed <- function(seed, fn) {
  if (!is.null(seed) &&
      (!is.numeric(seed) || length(seed) != 1L || !is.finite(seed) || seed != round(seed) ||
       abs(seed) > .Machine$integer.max)) {
    stop(fn, "(): 'seed' must be NULL or a whole number between -2147483647 and ",
         "2147483647.", call. = FALSE)
  }
}

# A function that puts the session's random number state back as it is now,
# or removes the state if there is none, for on.exit().
.pex_keep_random <- function() {
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old <- if (had) get(".Random.seed", envir = globalenv(), inherits = FALSE)
  function() {
    if (had) {
      assign(".Random.seed", old, envir = globalenv())
    } else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) {
      rm(".Random.seed", envir = globalenv())
    }
  }
}

# Sets the random numbers to `seed`, skips `skip` uniforms (those the PSA
# drew), a million at a time, and returns the state there.
.pex_seed_past <- function(seed, skip) {
  set.seed(seed)
  while (skip > 0) {
    k <- min(skip, 1e6)
    stats::runif(k)
    skip <- skip - k
  }
  get(".Random.seed", envir = globalenv())
}

#' Expected value of partial perfect information
#'
#' Estimates, for each parameter or group of parameters, the expected value
#' of partial perfect information (EVPPI) per person: how much removing the
#' uncertainty in that parameter alone, or in the parameters of the group
#' together, would be worth at one willingness-to-pay threshold. It shows
#' which parameters most deserve further research; a group answers what a
#' study that measures several parameters at once would be worth, which the
#' EVPPIs of its parameters do not (they do not add up). The EVPI (all
#' parameters at once) is the most any parameter or group can be worth.
#'
#' The estimates use the PSA samples only, with the regression method of
#' Strong, Oakley and Brennan (2014): each strategy's incremental net benefit
#' against the comparator is regressed on the parameter, and the fitted
#' values estimate the expected net benefit given the parameter. The EVPPI is
#' the mean of the best fitted value minus the best mean. The regression is a
#' penalized cubic regression spline with 10 knots at evenly spaced distinct
#' values of the parameter, or a straight line, whichever has the lower
#' generalized cross-validation score. The score has a factor of 1.4 on the
#' degrees of freedom so the fit does not follow noise; the spline is the one
#' of `mgcv::gam(y ~ s(x, bs = "cr"), method = "GCV.Cp", gamma = 1.4)` with
#' the same knots. A parameter spread over many orders of magnitude has its
#' spline built on its ranks, and one with fewer than four distinct values (a
#' fixed one) uses the mean at each value.
#'
#' A group of two to four parameters is regressed on the tensor product of
#' the parameters' splines, as the voi package does: the spline of
#' `mgcv::gam(y ~ te(x1, x2, bs = "cr", k = 5), method = "GCV.Cp",
#' gamma = 1.4)`, with 5 knots per parameter (4 for four parameters) and one
#' penalty per parameter. It has many more coefficients, so a group needs at
#' least 50 PSA samples for two parameters, 250 for three and 512 for four;
#' four parameters take a few seconds per strategy. Parameters without
#' uncertainty in the PSA (fixed ones) are left out of a group: they change
#' nothing.
#'
#' A group of five or more parameters, which would need too many
#' coefficients, is estimated by Gaussian process regression (Strong, Oakley
#' and Brennan 2014), as voi's `evppi(method = "gp")` does: the incremental
#' net benefit is a linear function of the parameters plus a Gaussian
#' process with squared exponential correlations and a nugget, each
#' parameter rescaled to 0 to 1. The correlation lengths and the nugget are
#' at their posterior mode, with voi's priors, found by Nelder-Mead on the
#' first min(30 x parameters, 250) samples. The fit uses the first 5,000
#' samples at most, as its cost grows with the cube of their number. With
#' 1,000 samples, a group of five takes a few seconds per strategy and one of
#' a dozen up to a minute, as the search for the correlation lengths grows
#' with the number of parameters; 5,000 samples add about 15 seconds. With
#' more samples, the EVPPI of such a group comes from the first 5,000 and the
#' EVPI (attribute `evpi`) from all of them. Such a group needs at least 512
#' samples and has at most 100 parameters.
#'
#' The estimates vary with the samples, most when the EVPPI comes from a few
#' samples in a tail of the parameter's distribution, and can then even
#' exceed the EVPI, which the true values cannot, or put a group below one of
#' its parameters: use several thousand samples. The app and [pex_report()]
#' say when an estimate is more than 1% above the EVPI or a group's is more
#' than 1% below that of one of its parameters.
#'
#' With `se = TRUE`, each estimate has a standard error, as voi's
#' `evppi(se = TRUE)` gives for its regressions by mgcv, following Strong,
#' Oakley and Brennan (2014): for each strategy, 1,000 sets of the regression's
#' coefficients are drawn from their approximate posterior, normal with the
#' fitted coefficients as mean and the covariance of mgcv's `vcov()` for the
#' fit's penalties (the residual variance times the inverse of the penalized
#' cross-products), independently for each strategy; each set gives fitted
#' values and their EVPPI, and the standard error is the standard deviation of
#' the 1,000 EVPPIs. It shows how precisely the samples determine the
#' regressions, not the estimates' tendency to be too high when few samples
#' change the decision, nor any doubt about the form of the regression: an
#' estimate can be two standard errors above the true value. A parameter without
#' uncertainty in the PSA has a standard error of 0, and a group of five or more
#' (a Gaussian process) has none (`NA`). With a seed, the draws of each
#' parameter or group start again from the same point of the seeded random
#' numbers, past the PSA's own uniforms, so that a standard error does not
#' depend on the other estimates and its draws do not depend on the samples; the
#' session's random number state is restored afterwards. Samples drawn in R and
#' made a PSA by [pex_psa()] may have taken more uniforms than are skipped (see
#' its `seed`): the draws are then independent of them only with a seed other
#' than theirs. A standard error itself varies by about 2% with the draws.
#'
#' @param psa A `pex_psa` object from [pex_run_psa()] or [pex_psa()].
#' @param wtp Willingness-to-pay threshold; defaults to the model setting.
#' @param parameters Names of the parameters, one EVPPI each; or a list
#'   whose elements are a parameter's name or the names of a group of
#'   parameters, labelled by the list's names (an unnamed group by its
#'   parameters joined with " + "). By default every parameter with a
#'   distribution, then every usable group of the model's
#'   `parameter_groups` that the PSA has enough samples for.
#' @inheritParams pex_evpi
#' @param seed Random seed of the draws of the standard errors; by default
#'   the PSA's. `NULL` continues the session's random numbers.
#' @param se Whether to estimate the standard error of each EVPPI: `TRUE` or
#'   `FALSE`.
#' @param method `"regression"` (the default, above), `"linear"`, a linear
#'   regression of the incremental net benefit on the parameters of each
#'   group, fast but blind to curvature and interactions, `"binning"`, for
#'   single parameters, Strong and Oakley's (2013) estimate: the samples
#'   sorted by the parameter and cut into `bins` groups of equal size, each
#'   group's mean net benefit taking the place of the regression's fitted
#'   values (items 171), or one of three other regressions (item 148):
#'   `"mars"`, multivariate adaptive regression splines (Friedman 1991), with
#'   hinge functions of the parameters and their pairwise products chosen by
#'   generalised cross-validation; `"bart"`, Bayesian additive regression trees
#'   (Chipman, George and McCulloch 2010), the posterior mean of a sum of 50
#'   trees after 250 draws of burn-in and 500 kept, from the first 3,000
#'   samples, its draws from `seed`; and `"inla"`, the INLA-SPDE approach of
#'   Heath, Manolopoulou and Baio (2016), suited to large groups: the
#'   parameters projected onto two dimensions by principal fitted components,
#'   then a Gaussian random field of Matern smoothness fitted as an SPDE on a
#'   grid, with its hyperparameters at their highest marginal likelihood. None
#'   of these gives standard errors.
#' @param bins For `method = "binning"`, the number of groups; by default
#'   the square root of the number of samples, rounded.
#'
#' A name in `parameters` can also be a calculation that does not change over
#' the cycles, such as a relative effect built from several parameters: its
#' value in each sample is computed from the sample's parameters, and its
#' EVPPI is the value of learning it, whatever the parameters behind it
#' (item 173).
#'
#' @return A data frame with `parameter` (the parameter or the group's
#'   label), `description` (a group's parameters), `n_parameters`, `evppi`
#'   (per person times `population`) and, with `se = TRUE`, `se` (its
#'   standard error, times `population`; `NA` for a group of five or more),
#'   the largest EVPPI first, with attributes `wtp`, `evpi` (the EVPI at the
#'   same threshold, times `population`) and `population`.
#' @references Strong M, Oakley JE, Brennan A. Estimating multiparameter
#'   partial expected value of perfect information from a probabilistic
#'   sensitivity analysis sample: a nonparametric regression approach. Med
#'   Decis Making. 2014;34(3):311-326. \doi{10.1177/0272989X13505910}
#'
#'   Strong M, Oakley JE. An efficient method for computing single-parameter
#'   partial expected value of perfect information. Med Decis Making.
#'   2013;33(6):755-766. \doi{10.1177/0272989X12465123}
#' @seealso [pex_evpi()], [pex_plot_evppi()]
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 5000, seed = 1)
#' pex_evppi(psa)
#' # A group of parameters, near the ICER, where the decision is uncertain
#' pex_evppi(psa, wtp = 6300,
#'           parameters = list("rr_comb", "c_med_A",
#'                             Costs = c("c_med_A", "c_med_B", "c_med_C")))
#' # With the standard errors of the estimates
#' pex_evppi(psa, wtp = 6300, parameters = c("rr_comb", "c_med_A"), se = TRUE)
pex_evppi <- function(psa, wtp = NULL, parameters = NULL, population = 1, seed = psa$seed,
                      se = FALSE, method = c("regression", "linear", "binning", "mars", "bart",
                                             "inla"), bins = NULL) {
  .pex_assert_psa(psa)
  .pex_check_population(population, "pex_evppi")
  if (!isTRUE(se) && !isFALSE(se)) {
    stop("pex_evppi(): 'se' must be TRUE or FALSE.", call. = FALSE)
  }
  method <- match.arg(method)
  if (method != "regression" && se) {
    stop("pex_evppi(): standard errors come with the regression method only.", call. = FALSE)
  }
  if (!is.null(bins) && !(is.numeric(bins) && length(bins) == 1L && bins >= 2 &&
                          bins == round(bins))) {
    stop("pex_evppi(): 'bins' must be a whole number of groups, 2 or more.", call. = FALSE)
  }
  # Only the standard errors use the seed: the PSA's, which pex_run_psa()
  # takes as set.seed() does, is checked only for them.
  if (se || !missing(seed)) .pex_check_seed(seed, "pex_evppi")
  model <- psa$model
  wtp <- wtp %||% model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp) || wtp < 0) {
    stop("pex_evppi(): 'wtp' must be a number of at least 0.", call. = FALSE)
  }
  n <- nrow(psa$cost)
  if (is.null(parameters)) parameters <- .pex_evppi_targets(model, n)$targets
  if (!is.character(parameters) &&
      !(is.list(parameters) && all(vapply(parameters, is.character, logical(1))))) {
    stop("pex_evppi(): 'parameters' must be parameter names, or a list of names ",
         "and groups of names.", call. = FALSE)
  }
  # A vector of names is one parameter per name, labelled by itself.
  if (is.character(parameters)) parameters <- as.list(unname(parameters))
  groups <- lapply(parameters, unique)
  if (any(lengths(groups) == 0L)) {
    stop("pex_evppi(): every group in 'parameters' needs a parameter.", call. = FALSE)
  }
  p <- model$parameters
  calcs <- intersect(setdiff(unlist(groups), p$name), model$calculations$name)
  unknown <- setdiff(unlist(groups), c(p$name, calcs))
  if (length(unknown) > 0L) {
    stop("pex_evppi(): ", paste(.pex_q(unknown), collapse = ", "),
         if (length(unknown) == 1L) " is not a parameter" else " are not parameters",
         if (.pex_psa_from_samples(psa)) " of the PSA." else " of the model.", call. = FALSE)
  }
  if (method == "binning" && any(lengths(groups) > 1L)) {
    stop("pex_evppi(): the binning method is for single parameters; use another method for ",
         "groups.", call. = FALSE)
  }
  # The samples of the parameters, and the values of the calculations named
  # (item 173).
  inputs <- psa$params
  if (length(calcs) > 0L) inputs <- cbind(inputs, .pex_psa_calculations(psa, calcs, "pex_evppi"))
  labels <- names(parameters) %||% character(length(groups))
  unnamed <- is.na(labels) | !nzchar(labels)
  labels[unnamed] <- vapply(groups[unnamed], paste, "", collapse = " + ")
  nmb <- wtp * psa$qaly - psa$cost
  ic <- match(.pex_comparator(model), psa$strategies)
  inb <- nmb[, -ic, drop = FALSE] - nmb[, ic]
  # With a seed, the draws of each standard error start again from one state,
  # past the PSA's uniforms and the draws of its sets of samples, so that they
  # depend neither on the other estimates nor on the PSA's samples.
  start <- NULL
  if (se && !is.null(seed)) {
    restore <- .pex_keep_random()
    on.exit(restore(), add = TRUE)
    start <- .pex_seed_past(seed, .pex_psa_draws(psa, model))
  }
  if (method == "bart" && !is.null(seed)) {
    restore_bart <- .pex_keep_random()
    on.exit(restore_bart(), add = TRUE)
  }
  values <- vapply(seq_along(groups), function(i) {
    xs <- inputs[, .pex_evppi_varying(inputs, groups[[i]]), drop = FALSE]
    d <- ncol(xs)
    fit <- if (method == "linear") {
      .pex_linear_fit(xs, inb)
    } else if (method == "mars") {
      .pex_mars_fit(xs, inb)
    } else if (method == "bart") {
      # Each group's trees from the same seeded random numbers (item 148).
      if (!is.null(seed)) set.seed(seed)
      .pex_bart_fit(xs, inb)
    } else if (method == "inla") {
      .pex_spde_fit(xs, inb)
    } else if (method == "binning") {
      .pex_binned_fit(if (d == 1L) xs[, 1L] else numeric(n), inb, bins)
    } else if (d <= 1L) {
      .pex_smooth_fit(if (d == 1L) xs[, 1L] else numeric(n), inb, posterior = se)
    } else {
      label <- .pex_q(labels[i])
      if (n < .pex_group_samples(d)) {
        stop("pex_evppi(): the EVPPI of ", label, " (", d, " parameters) needs a PSA of ",
             "at least ", .pex_group_samples(d), " samples",
             if (d > 4L) ", as for a group of four", "; this one has ", n, ".",
             call. = FALSE)
      }
      # The splines need as many distinct values as knots; the Gaussian
      # process does not.
      if (d <= 4L) {
        few <- apply(xs, 2L, \(v) length(unique(v))) < .pex_group_knots(d)
        if (any(few)) {
          stop("pex_evppi(): ", .pex_q(colnames(xs)[few][1L]), " takes fewer than ",
               .pex_group_knots(d), " different values in the PSA, too few for the ",
               "EVPPI of ", label, ".", call. = FALSE)
        }
      }
      tryCatch(if (d <= 4L) .pex_tensor_fit(xs, inb, posterior = se) else .pex_gp_fit(xs, inb),
               error = function(e) {
        stop("pex_evppi(): the EVPPI of ", label, " cannot be estimated: ",
             conditionMessage(e), ".", call. = FALSE)
      })
    }
    # Expected incremental net benefit given the parameters, the comparator's
    # being 0, for each sample of the fit (the first 5,000 for a Gaussian
    # process).
    g <- cbind(0, fit)
    rows <- nrow(g)
    best <- g[cbind(seq_len(rows), max.col(g, ties.method = "first"))]
    # Never negative but for rounding: the mean of the row maxima is at least
    # the largest column mean.
    evppi <- max(sum(best) / rows - max(colSums(g)) / rows, 0)
    # A Gaussian process gives no posterior: its standard error is NA.
    if (!se || is.null(attr(fit, "posterior"))) return(c(evppi, NA_real_))
    if (!is.null(start)) assign(".Random.seed", start, envir = globalenv())
    c(evppi, .pex_voi_se(fit, attr(fit, "posterior")))
  }, numeric(2))
  single <- lengths(groups) == 1L
  description <- vapply(groups, paste, "", collapse = ", ")
  one <- unlist(groups[single])
  description[single] <- ifelse(one %in% p$name, p$description[match(one, p$name)],
                                model$calculations$description[
                                  match(one, model$calculations$name)])
  out <- data.frame(parameter = labels, description = description,
                    n_parameters = lengths(groups), evppi = values[1L, ])
  if (se) out$se <- values[2L, ]
  out <- out[order(-out$evppi), , drop = FALSE]
  rownames(out) <- NULL
  attr(out, "wtp") <- wtp
  attr(out, "evpi") <- pex_evpi(psa, wtp)$evpi
  .pex_voi_population(out, "evppi", population)
}

#' The EVPPI over a range of thresholds
#'
#' Estimates the EVPPI of each parameter or group with [pex_evppi()] at each
#' willingness-to-pay threshold of `wtp` (D246), so that its value at a
#' threshold is the one [pex_evppi()] gives there. The value of learning a
#' parameter is highest where the decision is most uncertain, near the
#' thresholds at which the optimal strategy changes, and it can rank the
#' parameters differently at different thresholds.
#'
#' Each threshold fits the regressions again: with many parameters, groups of
#' five or more (fitted by Gaussian process regression) and many thresholds it
#' can take minutes; give the parameters of interest in `parameters`.
#'
#' @inheritParams pex_evppi
#' @param wtp The thresholds, two or more of at least 0; by default 11 from 0
#'   to three times the model's threshold.
#'
#' @return A data frame of class `pex_evppi_curve` with a row per threshold
#'   and parameter (or group): `wtp`, `parameter`, `description`,
#'   `n_parameters`, `evppi` and, with `se = TRUE`, `se`, as [pex_evppi()]
#'   gives them, with attributes `evpi` (the EVPI at each threshold, as
#'   [pex_evpi()] gives it) and `population`.
#' @seealso [pex_evppi()], [pex_plot_evppi_curve()]
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("hiv"), n_sim = 1000, seed = 1)
#' curve <- pex_evppi_curve(psa, wtp = seq(0, 15000, 2500),
#'                          parameters = c("rr_comb", "c_med_A", "c_med_C"))
#' head(curve)
#' pex_plot_evppi_curve(curve)
pex_evppi_curve <- function(psa, wtp = NULL, parameters = NULL, population = 1,
                            seed = psa$seed, se = FALSE) {
  .pex_assert_psa(psa)
  if (is.null(wtp)) {
    base <- psa$model$settings$wtp
    if (!is.numeric(base) || length(base) != 1L || !is.finite(base) || base <= 0) {
      stop("pex_evppi_curve(): give the thresholds in 'wtp'.", call. = FALSE)
    }
    wtp <- seq(0, 3 * base, length.out = 11L)
  }
  if (!is.numeric(wtp) || anyNA(wtp) || any(!is.finite(wtp) | wtp < 0) ||
      length(unique(wtp)) < 2L) {
    stop("pex_evppi_curve(): 'wtp' must be two or more thresholds of at least 0.",
         call. = FALSE)
  }
  wtp <- sort(unique(wtp))
  rows <- lapply(wtp, function(w) {
    e <- pex_evppi(psa, w, parameters, population, seed = seed, se = se)
    data.frame(wtp = w, as.data.frame(unclass(e), stringsAsFactors = FALSE))
  })
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  structure(out, evpi = pex_evpi(psa, wtp, population), population = population,
            class = c("pex_evppi_curve", "data.frame"))
}

# The values in each sample of a PSA of the calculations `names` (item 173),
# computed from the samples' parameters at the first cycle; a calculation
# whose value differs in the second, third, middle or last cycle has no single
# value per sample and is refused.
.pex_psa_calculations <- function(psa, names, fn) {
  model <- psa$model
  P <- psa$params
  values <- as.list(as.data.frame(P[, intersect(colnames(P), model$parameters$name),
                                    drop = FALSE]))
  at <- function(cycle) {
    env <- .pex_base_env(model, cycle, values)
    vapply(names, function(nm) {
      v <- get0(nm, envir = env, inherits = FALSE)
      if (is.null(v) || !is.numeric(v)) {
        stop(fn, "(): the calculation ", .pex_q(nm), " cannot be computed from the PSA's ",
             "samples.", call. = FALSE)
      }
      rep_len(as.numeric(v), nrow(P))
    }, numeric(nrow(P)))
  }
  first <- matrix(at(1L), nrow(P), length(names), dimnames = list(NULL, names))
  if (!identical(model$type, "decision_tree")) {
    last <- max(2L, as.integer(model$settings$n_cycles %||% 2L))
    for (cycle in unique(c(2L, 3L, round(last / 2), last))) {
      later <- matrix(at(cycle), nrow(P), length(names))
      moved <- which(colSums(abs(later - first) > 1e-12 * pmax(1, abs(first))) > 0)
      if (length(moved) > 0L) {
        stop(fn, "(): the calculation ", .pex_q(names[moved[1L]]), " changes over the ",
             "cycles, so it has no single value in each sample.", call. = FALSE)
      }
    }
  }
  first
}

# The EVPPI's fitted values by a linear regression of each column of `y` on
# `xs` (item 171).
.pex_linear_fit <- function(xs, y) {
  X <- cbind(1, as.matrix(xs))
  X <- X[, c(TRUE, apply(X[, -1L, drop = FALSE], 2L, stats::sd) > 0), drop = FALSE]
  fit <- stats::lm.fit(X, as.matrix(y))
  as.matrix(y) - fit$residuals
}

# Strong and Oakley's (2013) single-parameter EVPPI (item 171): the samples
# sorted by `x` and cut into `bins` groups of (nearly) equal size, each
# sample's fitted value its group's mean of each column of `y`.
.pex_binned_fit <- function(x, y, bins = NULL) {
  y <- as.matrix(y)
  n <- length(x)
  bins <- min(bins %||% round(sqrt(n)), n)
  # Equal values share a bin (an input that does not vary is one bin, and its
  # EVPPI 0); distinct values are binned by their order as before (D417).
  group <- ceiling(rank(x, ties.method = "min") * bins / n)
  means <- rowsum(y, group) / as.vector(table(group))
  means[match(group, as.integer(rownames(means))), , drop = FALSE]
}

# The parameters of `group` whose samples in `params` (a PSA's) vary: the
# EVPPI is regressed on these alone, so a group of five or more parameters
# of which four or fewer vary has splines, not a Gaussian process.
.pex_evppi_varying <- function(params, group) {
  group[apply(params[, group, drop = FALSE], 2L, \(v) any(v != v[1L]))]
}

# The default targets of pex_evppi(): every parameter with a distribution,
# then the model's usable groups that n PSA samples are enough for.
# `left_out` lists the groups that need more samples.
.pex_evppi_targets <- function(model, n) {
  p <- model$parameters
  groups <- .pex_parameter_groups(model)$groups
  need <- .pex_group_samples(unname(lengths(groups)))
  enough <- n >= need
  list(targets = c(as.list(p$name[p$dist != "fixed"]), groups[enough]),
       left_out = data.frame(group = names(groups)[!enough],
                             parameters = unname(lengths(groups)[!enough]),
                             samples = need[!enough]))
}

#' The value of information of each scenario or subgroup
#'
#' The EVPI, and the EVPPI of chosen parameters, of each scenario of
#' [pex_run_psa_scenarios()] or each subgroup (and the population) of
#' [pex_run_psa_subgroups()] (D295), at one willingness to pay: whether more
#' research is worth more in some settings or groups than in others.
#'
#' @param x The result of [pex_run_psa_scenarios()] or
#'   [pex_run_psa_subgroups()].
#' @param wtp The willingness to pay; by default the model's.
#' @param parameters Parameters (or a list of groups) whose EVPPI to give, as
#'   in [pex_evppi()]; `NULL` for the EVPI only.
#' @param population The number of people the decision concerns.
#'
#' @return A data frame with `run` (the scenario or subgroup), `evpi` and, for
#'   each parameter or group, its EVPPI in a column of its name.
#' @seealso [pex_evpi()], [pex_evppi()]
#' @export
pex_voi_by <- function(x, wtp = NULL, parameters = NULL, population = 1) {
  fn <- "pex_voi_by"
  if (!inherits(x, c("pex_psa_scenarios", "pex_psa_subgroups"))) {
    stop(fn, "(): 'x' must be the result of pex_run_psa_scenarios() or ",
         "pex_run_psa_subgroups().", call. = FALSE)
  }
  wtp <- wtp %||% x$model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp)) {
    stop(fn, "(): 'wtp' must be one number.", call. = FALSE)
  }
  rows <- lapply(names(x$runs), function(nm) {
    psa <- x$runs[[nm]]
    out <- data.frame(run = nm, evpi = pex_evpi(psa, wtp, population)$evpi,
                      stringsAsFactors = FALSE)
    if (!is.null(parameters)) {
      ev <- pex_evppi(psa, wtp, parameters, population)
      for (k in seq_len(nrow(ev))) out[[ev$parameter[k]]] <- ev$evppi[k]
    }
    out
  })
  out <- do.call(rbind, rows)
  rownames(out) <- NULL
  structure(out, wtp = wtp, population = population)
}
