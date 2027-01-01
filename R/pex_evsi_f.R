# The expected value of sample information and of sampling (EVSI, ENBS) --------

#' Expected value of sample information
#'
#' Estimates the expected value of sample information (EVSI) per person: how
#' much a study of a given design would be worth at one willingness-to-pay
#' threshold, for each of several numbers of people in it. A study learns
#' less about its parameters than perfect information would, so its EVSI
#' lies between 0 and the EVPPI of those parameters, which it approaches as
#' the study grows. Times the population, it is the most such a study could
#' be worth: the first step towards choosing its size.
#'
#' The EVSI is estimated from the PSA alone, with no new runs of the model,
#' by the regression of Strong et al. (2015), the default of the voi
#' package's `evsi()`. For each PSA sample, the study's data are simulated
#' from the sample's parameter values and summed up in a statistic that
#' holds all their information; each strategy's incremental net benefit
#' against the comparator is regressed on the statistic as in [pex_evppi()]
#' (on two statistics as on a group of two parameters); and the EVSI is the
#' mean of the largest fitted net benefit (the comparator's being 0) minus
#' the largest mean net benefit. The designs are voi's built-in studies:
#' * `"binary"`: `n` people, each with an event of probability `p` (one
#'   parameter whose PSA values are between 0 and 1); the statistic is the
#'   number with the event, binomial with size `n` and probability `p`.
#' * `"trial_binary"`: two groups of `n` people, with probabilities `p1` and
#'   `p2` (two such parameters); the statistics are the numbers with the
#'   event in each group. The regression on both needs five distinct values
#'   of each, which a small study of a rare event may not give: when the
#'   count with fewer values (the first group's on a tie) takes fewer than
#'   five, the net benefit is regressed on the other count separately for
#'   each of its values.
#' * `"normal_known"`: `n` observations, each normal with mean `theta` (one
#'   parameter) and standard deviation `sd`; the statistic is their mean,
#'   normal with mean `theta` and standard deviation `sd / sqrt(n)`.
#' * `"trial_normal"`: two groups of `n` observations, normal with means
#'   `theta1` and `theta2` (two parameters) and the same standard deviation
#'   `sd`; the statistics are the two means, regressed on as on a group of two
#'   parameters (D247).
#' * `"poisson"`: events at a rate `lambda` per year (one parameter whose PSA
#'   values are at least 0) among `n` people followed for `followup` years
#'   each; the statistic is the number of events, Poisson with mean
#'   `n * followup * lambda`: a study of a rate over person-years, such as of
#'   exacerbations or of an event rare enough that few people leave the study
#'   by having it (D247).
#' * `"gamma_known"`: `n` observations, each gamma with mean `theta` (one
#'   parameter whose PSA values are above 0) and standard deviation `sd`, such
#'   as costs; the statistic is their mean, gamma with shape
#'   `n * theta^2 / sd^2` and rate `n * theta / sd^2` (D247).
#' * `"survival"`: the time to an event of `n` people followed for
#'   `followup` years each, at a constant rate `lambda` per year (one
#'   parameter whose PSA values are above 0); the statistic is the estimated
#'   log rate, normal with mean `log(lambda)` and variance `1 / d`, where
#'   `d = n * (1 - exp(-lambda * followup))` is the number of events expected
#'   (the large-sample distribution of the exponential model's estimate)
#'   (D296).
#' * `"trial_survival"`: a trial of two groups of `n` people followed for
#'   `followup` years, the comparator's group with an event rate `rate` per
#'   year and the other with a hazard ratio `hr` against it (one parameter
#'   whose PSA values are above 0); the statistic is the estimated log hazard
#'   ratio, normal with mean `log(hr)` and variance `1 / d0 + 1 / d1`, with
#'   `d0` and `d1` the events expected in each group (D296). Both survival
#'   designs need some events in each group: with fewer than about ten
#'   expected, the normal approximation is rough.
#'
#' The statistics come from uniform random numbers by inverse CDF,
#' `qbinom(u, n, p)`, `theta + sd / sqrt(n) * qnorm(u)`, `qpois()` and
#' `qgamma()`, with the same uniforms for every `n`, so that the EVSI changes
#' smoothly with the size.
#' The uniforms follow the PSA's own: after `set.seed(seed)`, as many are
#' skipped as the PSA has samples times parameters, plus those that drew the
#' rows of its sets of samples, so the study's data are independent of the
#' parameters' values, and the session's random number state is restored
#' afterwards. With `seed = NULL` they continue the session's random numbers
#' instead. Samples drawn in R and made a PSA by [pex_psa()] may have taken
#' more uniforms (two per draw of [stats::rnorm()], for one): the study's
#' data are then independent of them only with a seed other than theirs.
#'
#' As for the EVPPI, the estimates vary with the samples and tend to be too
#' high, most when few samples change the best strategy or a small study of
#' a rare event gives counts with few values: an estimate can then be far
#' too high, fall as the study grows or exceed the EVPPI, which true values
#' cannot. Use more samples until the EVSI rises with the size of the study
#' and stays below the EVPPI. With 5,000 samples of `pex_example("thr")`
#' (seed 12345) at 2,200 per QALY, a binary study of 25 people of `omrPTHR`,
#' a risk of 2% on average, gives 1.12 per person; three PSAs of 50,000 give
#' 0.03 to 0.21.
#'
#' With `se = TRUE`, each size's EVSI has a standard error, as voi's
#' `evsi(se = TRUE)` gives for its regressions by mgcv: 1,000 draws of each
#' strategy's regression coefficients from their approximate posterior, as for
#' the EVPPI (see [pex_evppi()]), each giving an EVSI; the standard error is
#' their standard deviation. A trial's fits for each value of one count share
#' one residual variance, as one model would. It shows how precisely the samples
#' determine the regression, not the estimates' bias: in the example above, the
#' study of 25 people gives 1.12 with a standard error of 0.46. The draws of
#' each size start again from the same point of the seeded random numbers, past
#' the study's uniforms.
#'
#' A study of one's own design (item 233) is a function of `inputs`, a data
#' frame of the PSA's samples of every parameter (a row per sample), and `n`,
#' the people in the study, that simulates the study's data for each sample
#' and returns their summary: a number per sample, or a matrix of two
#' columns, such as the events in each group of a trial. Its EVSI is then
#' estimated by the regression of the net benefits on that summary, as for
#' the designs above. The function draws its own random numbers, which start
#' at the same point for every size with a `seed`, so that the EVSI changes
#' smoothly with the size; only the regression method takes it.
#'
#' @param psa A `pex_psa` object from [pex_run_psa()] or [pex_psa()].
#' @param parameters Names of the parameters the study informs: two for
#'   `"trial_binary"` and `"trial_normal"`, one for the other designs given
#'   by name, and one or more for a design of one's own.
#' @param design The study: `"binary"`, `"trial_binary"`, `"normal_known"`,
#'   `"trial_normal"`, `"poisson"`, `"gamma_known"`, `"survival"` or
#'   `"trial_survival"`, or a function of `inputs` and `n` for a study of
#'   one's own design (see Details).
#' @param n Numbers of people in the study (in each group for the two
#'   trials), whole numbers of at least 1.
#' @param sd For `"normal_known"`, `"trial_normal"` and `"gamma_known"`
#'   only: the standard deviation of one observation, a number above 0.
#' @param wtp Willingness-to-pay threshold; defaults to the model setting.
#' @param seed Random seed of the study's data and of the draws of the
#'   standard errors; by default the PSA's. `NULL` continues the session's
#'   random numbers.
#' @param se Whether to estimate the standard error of each size's EVSI:
#'   `TRUE` or `FALSE`.
#' @param followup For `"poisson"`, `"survival"` and `"trial_survival"`
#'   only: the years each person is followed, a number above 0; 1 by default.
#' @param rate For `"trial_survival"` only: the event rate per year in the
#'   comparator's group, a number above 0.
#' @param method How the EVSI is estimated (item 142): `"regression"` (Strong
#'   and others' nonparametric regression, the default), `"importance"`
#'   (Menzies' importance sampling, each dataset's net benefits the PSA's
#'   weighted by the study's likelihood), `"gaussian"` (Jalal and
#'   Alarid-Escudero's Gaussian approximation, the regression read at each
#'   sample shrunk towards the mean) or `"moment_matching"` (Heath, Manolopoulou
#'   and Baio's, which runs the model again for prior draws of each dataset,
#'   so it needs the PSA of a cohort model from [pex_run_psa()]). Only the
#'   regression takes `se = TRUE` and a design of one's own; the Gaussian
#'   approximation takes the designs of one parameter.
#' @param n_datasets For `"importance"` only: the number of the PSA's first
#'   samples whose studies are simulated, a whole number of at least 1.
#' @param q,n_inner For `"moment_matching"` only: the number of datasets,
#'   spread evenly over the first parameter's samples, and the number of prior
#'   draws of every parameter run for each, whole numbers of at least 1.
#' @inheritParams pex_evpi
#'
#' @return A data frame with `n` (the distinct numbers of people, in
#'   increasing order), `evsi` (per person times `population`) and, with
#'   `se = TRUE`, `se` (its standard error, times `population`), with
#'   attributes `wtp`, `evpi` and `evppi` (the EVPI and the EVPPI of
#'   `parameters` together, at the same threshold, times `population`),
#'   `population`, `design`, `parameters`, `sd` (`NULL` for the designs
#'   without one), `followup` (`NULL` but for the designs with one), `rate`
#'   (`NULL` but for `"trial_survival"`) and `seed`.
#' @references Strong M, Oakley JE, Brennan A, Breeze P. Estimating the
#'   expected value of sample information using the probabilistic
#'   sensitivity analysis sample: a fast, nonparametric regression-based
#'   method. Med Decis Making. 2015;35(5):570-583.
#'   \doi{10.1177/0272989X15575286}
#' @seealso [pex_evppi()], [pex_plot_evsi()]; [pex_report()] and
#'   [pex_methods()] take the result with the PSA it was estimated from.
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("thr"), n_sim = 2000, seed = 1)
#' # A study of the utility after a successful operation, near the ICER,
#' # where the decision is uncertain
#' ev <- pex_evsi(psa, "u_successP", "normal_known", sd = 0.2, wtp = 2200)
#' ev
#' pex_plot_evsi(ev, currency = "GBP")
pex_evsi <- function(psa, parameters, design = c("binary", "trial_binary", "normal_known",
                                                 "trial_normal", "poisson", "gamma_known",
                                                 "survival", "trial_survival"),
                     n = c(10, 25, 50, 100, 250, 500, 1000), sd = NULL, wtp = NULL,
                     population = 1, seed = psa$seed, se = FALSE, followup = NULL,
                     rate = NULL,
                     method = c("regression", "importance", "gaussian", "moment_matching"),
                     n_datasets = 1000L, q = 30L, n_inner = 1000L) {
  .pex_assert_psa(psa)
  # A study of one's own design (item 233): a function that simulates its
  # data's summary for each sample.
  own_design <- if (is.function(design)) design
  design <- if (is.null(own_design)) .pex_match_arg(design, "design", "pex_evsi") else "own"
  method <- .pex_match_arg(method, "evsi_method", "pex_evsi")
  if (!is.null(own_design) && method != "regression") {
    stop("pex_evsi(): a study of one's own design takes the regression method only.",
         call. = FALSE)
  }
  if (method != "regression" && se) {
    stop("pex_evsi(): standard errors are for the regression method only.", call. = FALSE)
  }
  if (method == "gaussian" && .pex_evsi_groups[[design]] != 1L) {
    stop("pex_evsi(): the Gaussian approximation is for the designs of one parameter.",
         call. = FALSE)
  }
  if (method == "moment_matching" &&
      (.pex_psa_from_samples(psa) || isTRUE(psa$model$type == "des"))) {
    stop("pex_evsi(): moment matching runs the model again, so it needs the PSA of a cohort ",
         "model run by pex_run_psa().", call. = FALSE)
  }
  n_datasets <- .pex_check_n(n_datasets, "n_datasets", max = 1e5)
  q <- .pex_check_n(q, "q", max = 1000)
  n_inner <- .pex_check_n(n_inner, "n_inner", max = 1e5)
  .pex_check_population(population, "pex_evsi")
  if (!isTRUE(se) && !isFALSE(se)) {
    stop("pex_evsi(): 'se' must be TRUE or FALSE.", call. = FALSE)
  }
  model <- psa$model
  wtp <- wtp %||% model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp) || wtp < 0) {
    stop("pex_evsi(): 'wtp' must be a number of at least 0.", call. = FALSE)
  }
  if (!is.numeric(n) || length(n) == 0L || any(!is.finite(n)) || any(n < 1) ||
      any(n != round(n))) {
    stop("pex_evsi(): 'n' must be one or more whole numbers of at least 1.", call. = FALSE)
  }
  n <- sort(unique(as.numeric(n)))
  if (design %in% .pex_evsi_sd_designs) {
    if (!is.numeric(sd) || length(sd) != 1L || !is.finite(sd) || sd <= 0) {
      stop("pex_evsi(): the design ", .pex_q(design), " needs 'sd', the standard deviation ",
           "of one observation, a number above 0.", call. = FALSE)
    }
  } else if (!is.null(sd)) {
    stop("pex_evsi(): 'sd' is only for the designs ", .pex_and(.pex_q(.pex_evsi_sd_designs)),
         ".", call. = FALSE)
  }
  if (design %in% .pex_evsi_followup_designs) {
    followup <- followup %||% 1
    if (!is.numeric(followup) || length(followup) != 1L || !is.finite(followup) ||
        followup <= 0) {
      stop("pex_evsi(): 'followup' must be the years each person is followed, a number ",
           "above 0.", call. = FALSE)
    }
  } else if (!is.null(followup)) {
    stop("pex_evsi(): 'followup' is only for the designs ",
         .pex_and(.pex_q(.pex_evsi_followup_designs)), ".", call. = FALSE)
  }
  if (design == "trial_survival") {
    if (!is.numeric(rate) || length(rate) != 1L || !is.finite(rate) || rate <= 0) {
      stop("pex_evsi(): the design 'trial_survival' needs 'rate', the event rate per year ",
           "in the comparator's group, a number above 0.", call. = FALSE)
    }
  } else if (!is.null(rate)) {
    stop("pex_evsi(): 'rate' is only for the design 'trial_survival'.", call. = FALSE)
  }
  .pex_check_seed(seed, "pex_evsi")
  if (!is.character(parameters)) {
    stop("pex_evsi(): 'parameters' must be parameter names.", call. = FALSE)
  }
  m <- if (design == "own") max(1L, length(parameters)) else .pex_evsi_groups[[design]]
  if (length(parameters) != m) {
    stop("pex_evsi(): the design ", .pex_q(design), " informs ",
         if (m == 1L) "one parameter" else "two parameters", "; 'parameters' has ",
         length(parameters), ".", call. = FALSE)
  }
  unknown <- setdiff(parameters, model$parameters$name)
  if (length(unknown) > 0L) {
    stop("pex_evsi(): ", .pex_q(unknown[1L]), " is not a parameter of the ",
         if (.pex_psa_from_samples(psa)) "PSA." else "model.", call. = FALSE)
  }
  if (anyDuplicated(parameters)) {
    one_group <- c(trial_binary = "binary", trial_normal = "normal_known")[[design]]
    stop("pex_evsi(): the two groups of the design ", .pex_q(design), " need different ",
         "parameters (for one parameter, use ", .pex_q(one_group), " with twice the people).",
         call. = FALSE)
  }
  n_sim <- nrow(psa$params)
  if (m == 2L && design != "own" && n_sim < .pex_group_samples(2L)) {
    stop("pex_evsi(): the design ", .pex_q(design), " needs a PSA of at least ",
         .pex_group_samples(2L), " samples; this one has ", n_sim, ".", call. = FALSE)
  }
  x <- psa$params[, parameters, drop = FALSE]
  for (j in seq_len(m)) {
    if (all(x[, j] == x[1L, j])) {
      stop("pex_evsi(): ", .pex_q(parameters[j]), " does not vary in the PSA, so a study ",
           "of it would change nothing.", call. = FALSE)
    }
    if (design %in% c("binary", "trial_binary") && any(x[, j] < 0 | x[, j] > 1)) {
      stop("pex_evsi(): the design ", .pex_q(design), " needs a probability, but ",
           .pex_q(parameters[j]), " takes values outside 0 to 1 in the PSA.", call. = FALSE)
    }
    if (design == "poisson" && any(x[, j] < 0)) {
      stop("pex_evsi(): the design 'poisson' needs a rate, but ", .pex_q(parameters[j]),
           " takes values below 0 in the PSA.", call. = FALSE)
    }
    if (design == "gamma_known" && any(x[, j] <= 0)) {
      stop("pex_evsi(): the design 'gamma_known' needs a mean above 0, but ",
           .pex_q(parameters[j]), " takes values of 0 or less in the PSA.", call. = FALSE)
    }
    if (design %in% c("survival", "trial_survival") && any(x[, j] <= 0)) {
      stop("pex_evsi(): the design ", .pex_q(design), " needs ",
           if (design == "survival") "a rate" else "a hazard ratio", " above 0, but ",
           .pex_q(parameters[j]), " takes values of 0 or less in the PSA.", call. = FALSE)
    }
  }
  # The EVPPI of the study's parameters, which the EVSI approaches as the
  # study grows, comes first, so that a failure stops before the study's fits.
  # Its regressions draw no random numbers.
  ev <- tryCatch(pex_evppi(psa, wtp, parameters = list(parameters)), error = function(e) {
    stop("pex_evsi(): the EVPPI of the study's parameters cannot be estimated (",
         sub("^pex_evppi\\(\\): ", "", conditionMessage(e)), ").", call. = FALSE)
  })
  if (!is.null(seed)) {
    restore <- .pex_keep_random()
    on.exit(restore(), add = TRUE)
    # The PSA drew one uniform per sample and uncertain parameter, and the
    # draws of its sets of samples; skipping as many leaves the study's
    # uniforms independent of the parameters' values.
    .pex_seed_past(seed, .pex_psa_draws(psa, model))
  }
  u <- matrix(stats::runif(n_sim * m), n_sim, m)
  # The draws of the standard errors start here again for each size, past the
  # study's uniforms, as do the draws of a study of one's own design.
  start <- if ((se || design == "own") && !is.null(seed)) {
    get(".Random.seed", envir = globalenv())
  }
  inputs <- if (design == "own") as.data.frame(psa$params)
  nmb <- wtp * psa$qaly - psa$cost
  ic <- match(.pex_comparator(model), psa$strategies)
  inb <- nmb[, -ic, drop = FALSE] - nmb[, ic]
  # The model of moment matching (item 142), its prior draws of every
  # parameter shared by its datasets and sizes, and the regression of the net
  # benefits on the study's parameters that it rescales.
  mm <- if (method == "moment_matching") {
    .pex_evsi_mm_setup(psa, x, inb, n_sim, q, n_inner, wtp, ic)
  }
  # Each size's resampling starts from the same random numbers, so that a
  # size's value does not depend on the other sizes asked for (D417).
  mm_start <- if (!is.null(mm) && !is.null(seed)) get(".Random.seed", envir = globalenv())
  values <- vapply(n, function(size) {
    if (!is.null(mm_start)) assign(".Random.seed", mm_start, envir = globalenv())
    if (design == "own") {
      if (!is.null(start)) assign(".Random.seed", start, envir = globalenv())
      stat <- .pex_evsi_own_statistic(own_design, inputs, size, n_sim)
    } else {
      stat <- .pex_evsi_statistic(design, size, x, u, sd, followup, rate)
    }
    fit <- switch(method,
      regression = if (design == "own") .pex_evsi_own_fit(stat, inb, se, size, n_sim) else
        .pex_evsi_fit(design, stat, inb, se, size, n_sim),
      importance = .pex_evsi_importance(design, size, x, u, inb, sd, followup, rate,
                                        n_datasets),
      gaussian = .pex_evsi_gaussian(design, size, x, inb, sd, followup, rate),
      moment_matching = .pex_evsi_mm(mm, design, size, x, u, inb, sd, followup, rate))
    # As for the EVPPI: the mean of the row maxima minus the largest column
    # mean, never negative but for rounding.
    g <- cbind(0, fit)
    rows <- nrow(g)
    best <- g[cbind(seq_len(rows), max.col(g, ties.method = "first"))]
    evsi <- max(sum(best) / rows - max(colSums(g)) / rows, 0)
    if (!se) return(c(evsi, NA_real_))
    if (!is.null(start)) assign(".Random.seed", start, envir = globalenv())
    c(evsi, .pex_voi_se(fit, attr(fit, "posterior")))
  }, numeric(2))
  out <- data.frame(n = n, evsi = values[1L, ])
  if (se) out$se <- values[2L, ]
  attr(out, "wtp") <- wtp
  attr(out, "evpi") <- attr(ev, "evpi")
  attr(out, "evppi") <- ev$evppi
  attr(out, "design") <- design
  attr(out, "parameters") <- parameters
  attr(out, "sd") <- sd
  attr(out, "followup") <- followup
  attr(out, "rate") <- rate
  attr(out, "seed") <- seed
  attr(out, "method") <- method
  .pex_voi_population(out, "evsi", population)
}

# The designs of pex_evsi() (D106, D247, D296): the number of parameters each
# informs, its groups of n people (a survival trial's two groups inform one
# hazard ratio), those whose observations have a known standard deviation and
# those that follow people for a time.
.pex_evsi_groups <- c(binary = 1L, trial_binary = 2L, normal_known = 1L, trial_normal = 2L,
                      poisson = 1L, gamma_known = 1L, survival = 1L, trial_survival = 1L)
.pex_evsi_arms <- c(.pex_evsi_groups[setdiff(names(.pex_evsi_groups), "trial_survival")],
                    trial_survival = 2L, own = 1L)

# The summary of a study of one's own design (item 233) for `size` people: a
# number per sample, or two columns, checked.
.pex_evsi_own_statistic <- function(fun, inputs, size, n_sim) {
  refuse <- function(...) stop("pex_evsi(): ", ..., call. = FALSE)
  stat <- tryCatch(fun(inputs, size), error = function(e) {
    refuse("the study's function fails for ", size, " people: ", conditionMessage(e))
  })
  if (is.data.frame(stat)) stat <- as.matrix(stat)
  if (is.logical(stat)) stat <- stat + 0
  ok <- is.numeric(stat) && if (is.matrix(stat)) {
    nrow(stat) == n_sim && ncol(stat) %in% 1:2
  } else length(stat) == n_sim
  if (!ok) {
    refuse("the study's function must return a number per sample of the PSA (", n_sim,
           "), or a matrix of two columns with a row per sample.")
  }
  if (any(!is.finite(stat))) {
    refuse("the study's function returns values that are not finite numbers for ", size,
           " people.")
  }
  if (is.matrix(stat) && ncol(stat) == 1L) stat <- stat[, 1L]
  stat
}

# The regression of the net benefits on the summary of a study of one's own
# design: a smooth of one statistic, a tensor product of two.
.pex_evsi_own_fit <- function(stat, inb, se, size, n_sim) {
  constant <- if (is.matrix(stat)) any(apply(stat, 2L, \(v) all(v == v[1L]))) else
    all(stat == stat[1L])
  if (constant) {
    stop("pex_evsi(): the summary of the study of ", size, " people is the same in every ",
         "sample, so it can change no decision.", call. = FALSE)
  }
  if (!is.matrix(stat)) return(.pex_smooth_fit(stat, inb, posterior = se))
  if (n_sim < .pex_group_samples(2L)) {
    stop("pex_evsi(): a summary of two numbers needs a PSA of at least ",
         .pex_group_samples(2L), " samples; this one has ", n_sim, ".", call. = FALSE)
  }
  tryCatch(.pex_tensor_fit(stat, inb, posterior = se), error = function(e) {
    stop("pex_evsi(): the regression on the two numbers of the study of ", size, " people ",
         "cannot be fitted: ", conditionMessage(e), call. = FALSE)
  })
}
.pex_evsi_sd_designs <- c("normal_known", "trial_normal", "gamma_known")
.pex_evsi_followup_designs <- c("poisson", "survival", "trial_survival")

# The study's statistic for `size` people from the uniforms `u` and the
# parameters' values `x` (a PSA's, one column per parameter): a vector, or a
# matrix of the two groups' statistics (D106, D247, D296).
.pex_evsi_statistic <- function(design, size, x, u, sd, followup, rate) {
  switch(design,
    binary = stats::qbinom(u[, 1L], size, x[, 1L]),
    normal_known = x[, 1L] + sd / sqrt(size) * stats::qnorm(u[, 1L]),
    poisson = stats::qpois(u[, 1L], size * followup * x[, 1L]),
    gamma_known = stats::qgamma(u[, 1L], shape = size * x[, 1L]^2 / sd^2,
                                rate = size * x[, 1L] / sd^2),
    # The estimated log rate and log hazard ratio, normal with the variance of
    # the exponential model's estimates for the events expected (D296).
    survival = {
      d <- size * (1 - exp(-x[, 1L] * followup))
      log(x[, 1L]) + stats::qnorm(u[, 1L]) / sqrt(d)
    },
    trial_survival = {
      d0 <- size * (1 - exp(-rate * followup))
      d1 <- size * (1 - exp(-rate * x[, 1L] * followup))
      log(x[, 1L]) + sqrt(1 / d0 + 1 / d1) * stats::qnorm(u[, 1L])
    },
    trial_normal = x + sd / sqrt(size) * stats::qnorm(u),
    trial_binary = cbind(stats::qbinom(u[, 1L], size, x[, 1L]),
                         stats::qbinom(u[, 2L], size, x[, 2L])))
}

# The regression of the net benefits `inb` on the statistic (Strong et al.
# 2015): a smooth of one statistic, a tensor product of two; a two-group
# binary trial whose count with fewer values takes fewer than five, a smooth
# of the other count for each of its values.
.pex_evsi_fit <- function(design, stat, inb, se, size, n_sim) {
  if (!is.matrix(stat)) return(.pex_smooth_fit(stat, inb, posterior = se))
  if (design == "trial_normal") {
    return(tryCatch(.pex_tensor_fit(stat, inb, posterior = se), error = function(e) {
      stop("pex_evsi(): the regression on the means of two groups of ", size,
           " people failed (", conditionMessage(e), ").", call. = FALSE)
    }))
  }
  counts <- stat
  distinct <- apply(counts, 2L, \(v) length(unique(v)))
  if (min(distinct) >= .pex_group_knots(2L)) {
    return(tryCatch(.pex_tensor_fit(counts, inb, posterior = se), error = function(e) {
      stop("pex_evsi(): the regression on the counts of two groups of ", size,
           " people failed (", conditionMessage(e), ").", call. = FALSE)
    }))
  }
  # The count with few values as a category: a regression on the other count
  # for each of its values, whose posteriors are blocks of its rows.
  level <- which.min(distinct)
  by_level <- inb
  blocks <- rep(list(list()), ncol(inb))
  residual <- 0
  for (rows in split(seq_len(n_sim), counts[, level])) {
    # With se, each fit's posterior is for a residual variance of 1, scaled
    # below.
    f <- .pex_smooth_fit(counts[rows, 3L - level], inb[rows, , drop = FALSE],
                         posterior = se, sigma2 = if (se) rep(1, ncol(inb)))
    by_level[rows, ] <- f
    if (se) {
      residual <- residual + attr(f, "residual")
      for (j in seq_along(blocks)) {
        blocks[[j]] <- c(blocks[[j]], lapply(attr(f, "posterior")[[j]], function(b) {
          b$rows <- if (is.null(b$rows)) rows else rows[b$rows]
          b
        }))
      }
    }
  }
  if (se) {
    # One residual variance for the fits of all values, as one model with a
    # fit for each value has: a value with as many values of the other count
    # as samples leaves no residual of its own.
    scale <- unname(sqrt(residual["rss", ] / residual["df", ]))
    attr(by_level, "posterior") <- lapply(seq_along(blocks), function(j) {
      lapply(blocks[[j]], function(b) {
        b$L <- b$L * scale[j]
        b
      })
    })
  }
  by_level
}

# The log-likelihood of each dataset's statistic `stat` (a vector, or a matrix
# of two groups' statistics, a row per dataset) under each PSA sample's
# parameters `x`: a matrix with a row per dataset and a column per sample
# (item 142).
.pex_evsi_loglik <- function(design, stat, x, size, sd, followup, rate) {
  one <- function(s, f) outer(s, seq_len(nrow(x)), f)
  switch(design,
    binary = one(stat, \(s, j) stats::dbinom(s, size, x[j, 1L], log = TRUE)),
    normal_known = one(stat, \(s, j) stats::dnorm(s, x[j, 1L], sd / sqrt(size), log = TRUE)),
    poisson = one(stat, \(s, j) stats::dpois(s, size * followup * x[j, 1L], log = TRUE)),
    gamma_known = one(stat, \(s, j) stats::dgamma(s, shape = size * x[j, 1L]^2 / sd^2,
                                                  rate = size * x[j, 1L] / sd^2, log = TRUE)),
    survival = one(stat, function(s, j) {
      d <- size * (1 - exp(-x[j, 1L] * followup))
      stats::dnorm(s, log(x[j, 1L]), 1 / sqrt(d), log = TRUE)
    }),
    trial_survival = one(stat, function(s, j) {
      d0 <- size * (1 - exp(-rate * followup))
      d1 <- size * (1 - exp(-rate * x[j, 1L] * followup))
      stats::dnorm(s, log(x[j, 1L]), sqrt(1 / d0 + 1 / d1), log = TRUE)
    }),
    trial_normal = outer(stat[, 1L], x[, 1L], \(s, m) stats::dnorm(s, m, sd / sqrt(size),
                                                                    log = TRUE)) +
      outer(stat[, 2L], x[, 2L], \(s, m) stats::dnorm(s, m, sd / sqrt(size), log = TRUE)),
    trial_binary = outer(stat[, 1L], x[, 1L], \(s, p) stats::dbinom(s, size, p, log = TRUE)) +
      outer(stat[, 2L], x[, 2L], \(s, p) stats::dbinom(s, size, p, log = TRUE)))
}

# Importance sampling (Menzies 2016, item 142): each of the first
# `n_datasets` samples' study gives the posterior mean of the net benefits as
# the PSA samples' mean weighted by the study's likelihood under each, in
# blocks of 100 datasets; a matrix with a row per dataset.
.pex_evsi_importance <- function(design, size, x, u, inb, sd, followup, rate, n_datasets) {
  k <- min(n_datasets, nrow(x))
  stat <- .pex_evsi_statistic(design, size, x[seq_len(k), , drop = FALSE],
                              u[seq_len(k), , drop = FALSE], sd, followup, rate)
  out <- matrix(0, k, ncol(inb))
  for (rows in split(seq_len(k), ceiling(seq_len(k) / 100))) {
    st <- if (is.matrix(stat)) stat[rows, , drop = FALSE] else stat[rows]
    ll <- .pex_evsi_loglik(design, st, x, size, sd, followup, rate)
    ll <- ll - apply(ll, 1L, max)
    w <- exp(ll)
    out[rows, ] <- (w %*% inb) / rowSums(w)
  }
  out
}

# The Gaussian approximation (Jalal and Alarid-Escudero 2018, item 142): the
# study's posterior mean of the parameter, on the scale of its statistic (the
# log for the survival designs), is the prior mean plus sqrt(k) times each
# sample's distance from it, k the share of the posterior's precision that
# the study gives (its data's variance against the PSA's); the regression of
# the net benefits on the parameter, read at those values, gives their
# posterior means.
.pex_evsi_gaussian <- function(design, size, x, inb, sd, followup, rate) {
  log_scale <- design %in% c("survival", "trial_survival")
  theta <- if (log_scale) log(x[, 1L]) else x[, 1L]
  mu <- mean(theta)
  v <- stats::var(theta)
  m <- mean(x[, 1L])
  data_var <- switch(design,
    binary = m * (1 - m) / size,
    normal_known = ,
    gamma_known = sd^2 / size,
    poisson = m / (size * followup),
    survival = 1 / (size * (1 - exp(-m * followup))),
    trial_survival = 1 / (size * (1 - exp(-rate * followup))) +
      1 / (size * (1 - exp(-rate * m * followup))))
  k <- v / (v + data_var)
  shrunk <- mu + sqrt(k) * (theta - mu)
  fit <- .pex_smooth_fit(theta, inb)
  o <- order(theta)
  vapply(seq_len(ncol(inb)), function(j) {
    stats::approx(theta[o], fit[o, j], xout = shrunk, rule = 2, ties = mean)$y
  }, numeric(length(shrunk)))
}

# Moment matching (Heath, Manolopoulou and Baio 2018, item 142): the
# regression of the net benefits on the study's parameters (their EVPPI's),
# the datasets' samples (`q` samples evenly spread over the first
# parameter's values) and, for each dataset, prior draws of every parameter
# of its own, shared by the sizes: draws shared by the datasets too would
# give every dataset's posterior variance the same error.
.pex_evsi_mm_setup <- function(psa, x, inb, n_sim, q, n_inner, wtp, ic) {
  run_model <- .pex_psa_begin(psa$model, psa$scenario)$model
  fit <- if (ncol(x) == 1L) .pex_smooth_fit(x[, 1L], inb) else .pex_tensor_fit(x, inb)
  pick <- order(x[, 1L])[unique(round(seq(1, n_sim, length.out = min(q, n_sim))))]
  priors <- lapply(seq_along(pick), \(k) pex_sample_parameters(run_model, n_inner, seed = NULL))
  list(model = run_model, prep = .pex_prepare(run_model), fit = fit, pick = pick,
       priors = priors, wtp = wtp, ic = ic)
}

# For each dataset at `size`, the posterior of the study's parameters by
# sampling-importance-resampling of the PSA's values (weights the study's
# likelihood), the model run on the dataset's prior draws with those values,
# and the variance of the net benefits; their mean is the expected posterior
# variance. The regression's values are rescaled to the variance the study
# leaves to learn, the PSA's less that mean, which cannot exceed the
# regression's own (the EVSI is at most the EVPPI): with S the regression's
# covariance, the rescaling is S^-1/2 M^1/2 S^1/2, M = S^-1/2 T S^-1/2 for the
# target T, its eigenvalues kept within 0 to 1.
.pex_evsi_mm <- function(mm, design, size, x, u, inb, sd, followup, rate) {
  pars <- colnames(x)
  k <- ncol(inb)
  post <- matrix(0, k, k)
  for (h in seq_along(mm$pick)) {
    i <- mm$pick[h]
    stat <- .pex_evsi_statistic(design, size, x[i, , drop = FALSE], u[i, , drop = FALSE], sd,
                                followup, rate)
    ll <- drop(.pex_evsi_loglik(design, stat, x, size, sd, followup, rate))
    w <- exp(ll - max(ll))
    pm <- mm$priors[[h]]
    draws <- sample.int(nrow(x), nrow(pm), replace = TRUE, prob = w)
    pm[, pars] <- x[draws, , drop = FALSE]
    out <- .pex_engine(mm$prep, pm, run_labels = \(r) paste("EVSI moment matching run", r))
    nmb <- mm$wtp * out$qaly - out$cost
    g <- nmb[, -mm$ic, drop = FALSE] - nmb[, mm$ic]
    post <- post + stats::cov(g)
  }
  post <- post / length(mm$pick)
  root <- function(m, inverse = FALSE, cap = Inf) {
    e <- eigen((m + t(m)) / 2, symmetric = TRUE)
    val <- pmin(pmax(e$values, 0), cap)
    if (inverse) val <- ifelse(val > 1e-12 * max(val, 1e-300), 1 / val, 0)
    e$vectors %*% diag(sqrt(val), length(val)) %*% t(e$vectors)
  }
  fit <- mm$fit
  s_fit <- stats::cov(fit)
  s_inv <- root(s_fit, inverse = TRUE)
  m_root <- root(s_inv %*% (stats::cov(inb) - post) %*% s_inv, cap = 1)
  centre <- colMeans(fit)
  scaled <- sweep(fit, 2L, centre) %*% (s_inv %*% m_root %*% root(s_fit))
  sweep(scaled, 2L, centre, "+")
}

# The studies of pex_evsi() in words, as the app's card and the methods name
# them.
.pex_evsi_labels <- c(binary = "People with an event",
                      trial_binary = "People with an event in two groups",
                      normal_known = "Mean of a measurement",
                      trial_normal = "Mean of a measurement in two groups",
                      poisson = "Events over people's follow-up",
                      gamma_known = "Mean of a cost or other positive measurement",
                      survival = "Time to an event (its rate)",
                      trial_survival = "Time to an event in two groups (hazard ratio)",
                      own = "A study of one's own design")

# Whether a result of pex_evsi() or pex_enbs() (attribute `design`) has the
# standard deviation and the follow-up its design needs.
.pex_evsi_design_ok <- function(x) {
  one <- \(a) is.numeric(a) && length(a) == 1L && is.finite(a) && a > 0
  design <- attr(x, "design")
  (if (design %in% .pex_evsi_sd_designs) one(attr(x, "sd")) else TRUE) &&
    (if (design %in% .pex_evsi_followup_designs) one(attr(x, "followup")) else TRUE) &&
    (if (design == "trial_survival") one(attr(x, "rate")) else TRUE)
}

#' Expected net benefit of sampling
#'
#' Weighs the value of a study against its cost for each number of people in
#' it: the expected net benefit of sampling (ENBS) is the population EVSI,
#' from [pex_evsi()], minus the study's cost. A study is worth running only if
#' its ENBS is above 0, and the size with the highest ENBS is the best of
#' those estimated.
#'
#' The study's cost is the setup cost plus the cost per person times the
#' people in it: `n`, or `2 * n` for a trial of two groups of `n` people
#' (`"trial_binary"`). The population EVSI is the EVSI per person times the
#' number of people the decision affects, usually summed over the years it
#' applies with discounting, as by [pex_population()].
#'
#' The ENBS of each size is as in the voi package's `enbs()` without
#' smoothing: the best size is the best of those given, so a finer grid of
#' sizes gives a finer answer. As the EVSI estimates are noisy, the sizes
#' whose ENBS is within 5% of the highest (voi's `pcut`) are given too: they
#' are nearly as good, and another PSA could make one of them the best.
#' To reproduce voi's ENBS of a trial, give half its cost per participant,
#' which it multiplies by `n`, the size of each group, and its population,
#' which it discounts continuously (`pex_population(continuous = TRUE)`).
#'
#' With `smooth = TRUE`, the ENBS is smoothed over the sizes, which needs
#' four sizes or more, as voi's `enbs(smooth = TRUE)` does: a penalized
#' cubic regression spline of the ENBS on the logarithm of the size, with at
#' most six knots (one fewer than the sizes) at evenly spaced sizes and its
#' penalty chosen by generalized cross-validation. The best size is then the
#' whole number of people, from the smallest size to the largest, with the
#' highest smoothed ENBS, and the sizes near it are read off the same curve:
#' smoothing finds a best size between those estimated and through the noise
#' of their estimates. (voi fits a thin plate spline of the ENBS on the size
#' itself, with mgcv, so its smoothed best size differs a little.)
#'
#' A cost is known unless given a 95% interval (`setup_cost_range`,
#' `cost_per_person_range`). With known costs, an EVSI with standard errors
#' (`pex_evsi(se = TRUE)`) gives the ENBS's. An uncertain cost is taken as
#' normal, with a standard deviation of its interval's width over 2 x 1.96
#' (voi divides by 4, which makes it 2% smaller), and the costs as
#' independent of each other and of the EVSI's estimate. Only an interval's
#' width is used, the cost being the mean, so an interval that is far from
#' symmetric about its cost is not reproduced. The standard
#' deviation of the ENBS of a size is then the square root of the sum of the
#' squares of those of the setup cost, of the cost of the people in the study
#' and of the population EVSI (its standard error, where there is one), and
#' the probability that a study of that size is worth its cost is that of an
#' ENBS above 0 under a normal distribution with that standard deviation, as
#' voi's `enbs()` works them out. With `costs = "lognormal"` (D415), an
#' uncertain cost is instead log-normal, its median the cost given and its
#' spread the interval's width on the log scale, log(upper / lower) / (2 x
#' 1.96), so that it cannot fall below 0 and is skewed as study budgets are:
#' the ENBS takes each cost's mean, above its median, and the standard
#' deviation of the ENBS and the probability that a study is worth its cost
#' come from 100,000 draws of the costs and of the EVSI's estimate, with the
#' seed `seed`.
#'
#' An EVSI estimated elsewhere, such as by voi's `evsi()` with its moment
#' matching or importance sampling, which [pex_evsi()] does not offer, is
#' given as a data frame of the sizes `n` and the EVSI per person `evsi`,
#' with standard errors `se` if known, together with `wtp`, the threshold
#' it was estimated at, and `groups`, the number of groups of `n` people in
#' the study (voi's `n` is the size of each group). voi's result at several
#' thresholds has their column `k`, whose rows at `wtp` are taken. Such an
#' ENBS has the design `"given"`, without the EVSI's EVPI and EVPPI, so
#' [pex_report()] and [pex_methods()], which check an ENBS against their
#' PSA, do not take it.
#'
#' @param evsi A result of [pex_evsi()], or an EVSI estimated elsewhere: a
#'   data frame of the sizes `n`, the EVSI per person `evsi` and, if known,
#'   its standard errors `se` (see Details).
#' @param setup_cost The cost of setting up the study, whatever its size: a
#'   number of 0 or more.
#' @param cost_per_person The cost of each person in the study (in both
#'   groups of a trial): a number of 0 or more.
#' @param population Number of people the decision affects, e.g. from
#'   [pex_population()]. By default, the population the EVSI was estimated
#'   for, which must then not be 1 (a value per person); a population given
#'   with an EVSI for another population rescales it.
#' @param setup_cost_range,cost_per_person_range Optional 95% intervals of
#'   the costs, when they are uncertain: each the lower and upper ends, two
#'   numbers of 0 or more that hold the cost, which stays the estimate.
#'   `NULL` (the default) for a known cost.
#' @param smooth `TRUE` to smooth the ENBS over the sizes and read the best
#'   size off the smoothed curve (four sizes or more); `FALSE`, the default,
#'   takes the best of the sizes estimated.
#' @param wtp,groups Only for an EVSI estimated elsewhere: the threshold it
#'   was estimated at (by default the single value of its column `k`, if it
#'   has one), and the number of groups of `n` people in the study, 1 by
#'   default (2 for a trial of two groups of `n` each).
#' @param costs How an uncertain cost is distributed: `"normal"` (the default,
#'   as voi's) or `"lognormal"` (D415; see Details), which takes each cost's
#'   mean in `cost` and `enbs`.
#' @param seed With log-normal costs, the seed of the draws.
#'
#' @return A data frame of class `pex_enbs` with one row per size, in the
#'   EVSI's order: `n` (as in the EVSI), `people` (`n`, or `2 * n` for a
#'   trial), `evsi` (for the population), `cost`, `enbs` and, when the EVSI
#'   has standard errors (`pex_evsi(se = TRUE)`), `se`: the standard error of
#'   the population EVSI (and of the ENBS, when the costs are known). With an
#'   interval of a cost, also `cost_sd`, the standard deviation of the
#'   study's cost; `enbs_sd`, that of the ENBS; and `p_worth`, the
#'   probability that a study of that size is worth its cost (both `NA`
#'   where the EVSI's standard error is). With `smooth = TRUE`, also
#'   `enbs_smooth`, the smoothed ENBS of each size. Its attributes are
#'   `best_n` (the size with the highest ENBS, the smallest of tied sizes, or
#'   the whole number with the highest smoothed ENBS), `best_enbs` (its ENBS,
#'   smoothed if smoothed), `near` (the smallest and largest sizes whose ENBS
#'   is within 5% of the highest), `smooth` (with `smooth = TRUE`: the
#'   smoothed curve as its knots, logarithms of sizes, and its values there,
#'   which `stats::splinefun(knots, values, method = "natural")` joins),
#'   `population`, `setup_cost`, `cost_per_person`, the intervals
#'   given (`setup_cost_range`, `cost_per_person_range`), and the EVSI's
#'   `wtp`, `evpi` and `evppi` (both for the population; `NA` for an EVSI
#'   estimated elsewhere, whose design is `"given"`, with `groups`), `design`,
#'   `parameters`, `sd` and `seed`.
#' @references Ades AE, Lu G, Claxton K. Expected value of sample information
#'   calculations in medical decision modeling. Med Decis Making.
#'   2004;24(2):207-227. \doi{10.1177/0272989X04263162}
#' @seealso [pex_evsi()], [pex_plot_enbs()]
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("thr"), n_sim = 2000, seed = 1)
#' ev <- pex_evsi(psa, "u_successP", "normal_known", sd = 0.2, wtp = 2200)
#' # 40,000 operations a year for 10 years, discounted at 3.5% a year
#' en <- pex_enbs(ev, setup_cost = 100000, cost_per_person = 500,
#'                population = pex_population(40000, years = 10))
#' en
#' pex_plot_enbs(en, currency = "GBP")
#' # The same costs, uncertain: the probability that each size is worth its
#' # cost, with bands around the cost and the ENBS
#' unsure <- pex_enbs(ev, setup_cost = 100000, cost_per_person = 500,
#'                    population = pex_population(40000, years = 10),
#'                    setup_cost_range = c(60000, 140000),
#'                    cost_per_person_range = c(300, 700))
#' unsure
#' pex_plot_enbs(unsure, currency = "GBP")
#' # Smoothed over the sizes: the best size between those estimated
#' pex_enbs(ev, setup_cost = 100000, cost_per_person = 500,
#'          population = pex_population(40000, years = 10), smooth = TRUE)
#' # An EVSI estimated elsewhere, as voi's evsi() gives it (made-up values,
#' # per person), of trials of two groups of n people each
#' given <- data.frame(n = c(50, 100, 200, 400), evsi = c(0.8, 1.2, 1.5, 1.6))
#' pex_enbs(given, setup_cost = 100000, cost_per_person = 500,
#'          population = pex_population(40000, years = 10), wtp = 20000,
#'          groups = 2)
pex_enbs <- function(evsi, setup_cost, cost_per_person, population = NULL,
                     setup_cost_range = NULL, cost_per_person_range = NULL,
                     smooth = FALSE, wtp = NULL, groups = NULL, costs = c("normal", "lognormal"),
                     seed = 1) {
  costs <- match.arg(costs)
  if (.pex_is_evsi(evsi)) {
    if (!is.null(wtp) || !is.null(groups)) {
      stop("pex_enbs(): 'wtp' and 'groups' are for an EVSI estimated elsewhere, given as a ",
           "data frame; a result of pex_evsi() has its own.", call. = FALSE)
    }
  } else if (is.data.frame(evsi) && is.null(attr(evsi, "design"))) {
    evsi <- .pex_given_evsi(evsi, wtp, groups)
  } else {
    stop("pex_enbs(): 'evsi' must be the result of pex_evsi(), or an EVSI estimated ",
         "elsewhere: a data frame of the sizes 'n' and the EVSI per person 'evsi'.",
         call. = FALSE)
  }
  cost_ok <- \(x) is.numeric(x) && length(x) == 1L && is.finite(x) && x >= 0
  if (!cost_ok(setup_cost)) {
    stop("pex_enbs(): 'setup_cost' must be a number of 0 or more.", call. = FALSE)
  }
  if (!cost_ok(cost_per_person)) {
    stop("pex_enbs(): 'cost_per_person' must be a number of 0 or more.", call. = FALSE)
  }
  if (!is.null(setup_cost_range) && !.pex_cost_range_ok(setup_cost_range, setup_cost)) {
    stop("pex_enbs(): 'setup_cost_range' must be NULL or two numbers of 0 or more, the lower ",
         "and upper ends of a 95% interval that holds 'setup_cost'.", call. = FALSE)
  }
  if (!is.null(cost_per_person_range) &&
      !.pex_cost_range_ok(cost_per_person_range, cost_per_person)) {
    stop("pex_enbs(): 'cost_per_person_range' must be NULL or two numbers of 0 or more, the ",
         "lower and upper ends of a 95% interval that holds 'cost_per_person'.", call. = FALSE)
  }
  if (!is.null(population) && !(is.numeric(population) && length(population) == 1L &&
                                is.finite(population) && population > 0)) {
    stop("pex_enbs(): 'population' must be a number above 0.", call. = FALSE)
  }
  # A log-normal cost (D415) has an interval above 0.
  if (costs == "lognormal" && any(c(setup_cost_range, cost_per_person_range) <= 0)) {
    stop("pex_enbs(): a log-normal cost needs a 95% interval above 0.", call. = FALSE)
  }
  if (costs == "lognormal") .pex_check_seed(seed, "pex_enbs")
  if (!isTRUE(smooth) && !isFALSE(smooth)) {
    stop("pex_enbs(): 'smooth' must be TRUE or FALSE.", call. = FALSE)
  }
  if (smooth && length(unique(evsi$n)) < 4L) {
    stop("pex_enbs(): smoothing needs the EVSI of four sizes of study or more.", call. = FALSE)
  }
  own <- attr(evsi, "population")
  if (own == 0) {
    stop("pex_enbs(): 'evsi' was estimated for a population of 0, which keeps no values per ",
         "person; estimate it again with population = 1.", call. = FALSE)
  }
  if (is.null(population)) {
    if (own == 1) {
      stop("pex_enbs(): 'evsi' is per person; give the 'population' the decision affects ",
           "(see pex_population()).", call. = FALSE)
    }
    population <- own
  }
  scale <- population / own
  design <- attr(evsi, "design")
  people <- .pex_study_groups(evsi) * evsi$n
  value <- evsi$evsi * scale
  cost <- setup_cost + cost_per_person * people
  out <- data.frame(n = evsi$n, people = people, evsi = value, cost = cost,
                    enbs = value - cost)
  if (!is.null(evsi[["se"]])) out$se <- evsi[["se"]] * scale
  if (costs == "lognormal" && (!is.null(setup_cost_range) || !is.null(cost_per_person_range))) {
    # Log-normal costs (D415): each the cost given as its median, the
    # interval's log width its spread; the ENBS at the costs' means, and its
    # spread and the chance a study is worth its cost from draws.
    sig <- \(range) if (is.null(range)) 0 else log(range[2L] / range[1L]) / (2 * stats::qnorm(0.975))
    s1 <- sig(setup_cost_range)
    s2 <- sig(cost_per_person_range)
    out$cost <- setup_cost * exp(s1^2 / 2) + cost_per_person * exp(s2^2 / 2) * people
    out$enbs <- out$evsi - out$cost
    restore <- .pex_keep_random()
    on.exit(restore(), add = TRUE)
    set.seed(seed)
    draws <- 1e5L
    z1 <- stats::rnorm(draws)
    z2 <- stats::rnorm(draws)
    ze <- stats::rnorm(draws)
    se <- if (is.null(out[["se"]])) rep(0, nrow(out)) else out$se
    summary_of <- function(k) {
      cost <- setup_cost * exp(s1 * z1) + people[k] * cost_per_person * exp(s2 * z2)
      enbs <- out$evsi[k] + se[k] * ze - cost
      c(stats::sd(cost), stats::sd(enbs), mean(enbs > 0))
    }
    sums <- vapply(seq_len(nrow(out)), summary_of, numeric(3))
    out$cost_sd <- sums[1L, ]
    out$enbs_sd <- sums[2L, ]
    out$p_worth <- sums[3L, ]
  } else if (!is.null(setup_cost_range) || !is.null(cost_per_person_range)) {
    # A cost's 95% interval is taken as a normal distribution's (D109), whose
    # standard deviation is the width over 2 x 1.96. The ENBS's standard
    # deviation adds the population EVSI's standard error, where there is
    # one, and the probability that a study is worth its cost is that of an
    # ENBS above 0: as voi's enbs() works them out, by the same operations.
    sd_of <- \(range) if (is.null(range)) 0 else diff(range) / (2 * stats::qnorm(0.975))
    out$cost_sd <- sqrt(sd_of(setup_cost_range)^2 + people^2 * sd_of(cost_per_person_range)^2)
    se <- if (is.null(out[["se"]])) 0 else out$se
    out$enbs_sd <- sqrt(se^2 + out$cost_sd^2)
    out$p_worth <- stats::pnorm(0, out$enbs, out$enbs_sd, lower.tail = FALSE)
  }
  curve <- NULL
  if (smooth) {
    curve <- .pex_enbs_smooth(out$n, out$enbs)
    out$enbs_smooth <- .pex_enbs_smooth_at(curve, out$n)
    best <- .pex_enbs_smooth_best(curve, out$n)
  } else {
    best <- .pex_enbs_best(out$n, out$enbs)
  }
  structure(out, class = c("pex_enbs", "data.frame"), best_n = best$n,
            best_enbs = best$enbs, near = best$near, smooth = curve, population = population,
            setup_cost = setup_cost, cost_per_person = cost_per_person, costs = costs,
            setup_cost_range = if (!is.null(setup_cost_range)) as.numeric(setup_cost_range),
            cost_per_person_range = if (!is.null(cost_per_person_range)) {
              as.numeric(cost_per_person_range)
            },
            wtp = attr(evsi, "wtp"), evpi = attr(evsi, "evpi") * scale,
            evppi = attr(evsi, "evppi") * scale, design = design,
            groups = attr(evsi, "groups"), parameters = attr(evsi, "parameters"),
            sd = attr(evsi, "sd"), followup = attr(evsi, "followup"), rate = attr(evsi, "rate"),
            seed = attr(evsi, "seed"))
}

# An EVSI estimated elsewhere (D221), such as by voi's evsi(): a data frame
# of the sizes `n` and the EVSI per person `evsi`, with standard errors `se`
# if known and, as voi gives several thresholds, `k`, whose rows at `wtp` are
# kept. Returned in the form of pex_evsi()'s result for a population of 1,
# with the design "given", `groups` groups of n people and no EVPI or EVPPI.
.pex_given_evsi <- function(evsi, wtp, groups) {
  fail <- \(...) stop("pex_enbs(): ", ..., call. = FALSE)
  one <- \(x) is.numeric(x) && length(x) == 1L && is.finite(x)
  if (!all(c("n", "evsi") %in% names(evsi))) {
    fail("'evsi' must be the result of pex_evsi(), or an EVSI estimated elsewhere: a data ",
         "frame of the sizes 'n' and the EVSI per person 'evsi'.")
  }
  if (!is.null(wtp) && !(one(wtp) && wtp >= 0)) fail("'wtp' must be a number of at least 0.")
  k <- evsi[["k"]]
  if (!is.null(k)) {
    if (!is.numeric(k) || anyNA(k)) fail("the thresholds 'k' of 'evsi' must be numbers.")
    thresholds <- unique(k)
    if (is.null(wtp)) {
      if (length(thresholds) > 1L) {
        fail("'evsi' holds the EVSI at ", length(thresholds), " thresholds (its column 'k'); ",
             "choose one with 'wtp'.")
      }
      wtp <- thresholds
    }
    keep <- abs(k - wtp) <= 1e-9 * max(1, abs(wtp))
    if (!any(keep)) fail("'evsi' has no rows at the threshold ", wtp, " in its column 'k'.")
    evsi <- evsi[keep, , drop = FALSE]
  }
  if (is.null(wtp)) fail("give 'wtp', the threshold at which 'evsi' was estimated.")
  groups <- groups %||% 1
  if (!(one(groups) && groups >= 1 && groups == round(groups))) {
    fail("'groups' must be a whole number of at least 1: the number of groups of n people in ",
         "the study.")
  }
  n <- evsi$n
  if (nrow(evsi) == 0L || !is.numeric(n) || !all(is.finite(n) & n >= 1)) {
    fail("the sizes 'n' of 'evsi' must be numbers of at least 1.")
  }
  if (anyDuplicated(n)) {
    fail("'evsi' has more than one row for the size ", n[duplicated(n)][1L], ".")
  }
  if (!is.numeric(evsi$evsi) || !all(is.finite(evsi$evsi))) {
    fail("the EVSI of each size (column 'evsi') must be a number.")
  }
  if (!.pex_se_ok(evsi[["se"]])) {
    fail("the standard errors 'se' of 'evsi' must be numbers of 0 or more, or NA.")
  }
  out <- data.frame(n = as.numeric(n), evsi = as.numeric(evsi$evsi))
  if (!is.null(evsi[["se"]])) out$se <- as.numeric(evsi$se)
  structure(out, wtp = as.numeric(wtp), evpi = NA_real_, evppi = NA_real_, population = 1,
            design = "given", groups = groups)
}

# The number of groups of n people in the study of an EVSI or an ENBS: two
# in a trial, as many as given for an EVSI estimated elsewhere (D221), else
# one.
.pex_study_groups <- function(x) {
  design <- attr(x, "design")
  if (identical(design, "given")) attr(x, "groups") else unname(.pex_evsi_arms[design])
}

# The size with the highest ENBS (the smallest of tied sizes), that ENBS, and
# the smallest and largest sizes whose ENBS is within 5% of it, voi's 'pcut';
# a size at that bound counts, so the best size is always in the range.
.pex_enbs_best <- function(n, enbs) {
  best <- max(enbs)
  list(n = min(n[enbs == best]), enbs = best,
       near = range(n[enbs >= best - abs(0.05 * best)]))
}

# The ENBS `y` smoothed over the sizes `n` (D213), as voi's enbs(smooth =
# TRUE): a penalised cubic regression spline of y on log(n), mgcv's "cr"
# smooth (.pex_cr_basis()), with min(6, sizes - 1) knots at evenly spaced
# distinct sizes and its penalty chosen by generalised cross-validation. The
# spline is set by its values at the knots, so it is returned as those, on
# the log scale: list(knots, values), joined by a natural cubic spline.
.pex_enbs_smooth <- function(n, y) {
  x <- log(n)
  ux <- sort(unique(x))
  K <- min(6L, length(ux) - 1L)
  knots <- ux[unique(round(seq(1, length(ux), length.out = K)))]
  # Knots far closer together than others would make .pex_cr_basis() build
  # the spline on the ranks of the sizes, which the knots cannot redraw.
  if (max(diff(knots)) > 1e6 * min(diff(knots))) {
    stop("pex_enbs(): the sizes are too unevenly spread to smooth the ENBS over them.",
         call. = FALSE)
  }
  basis <- .pex_cr_basis(x, K)
  X <- basis$X
  # As in .pex_smooth_fit(): with X'X = R'R and R'^-1 S R^-1 = U diag(ev) U',
  # the coefficients for penalty lambda are R^-1 U diag(1 / (1 + lambda ev)) z,
  # z = U'R'^-1 X'y, and the GCV score picks lambda (mgcv's, without its
  # factor on the degrees of freedom).
  Ri <- backsolve(chol(crossprod(X)), diag(K))
  eg <- eigen(crossprod(Ri, basis$S %*% Ri), symmetric = TRUE)
  ev <- c(pmax(eg$values[seq_len(K - 2L)], 0), 0, 0)
  RiU <- Ri %*% eg$vectors
  z <- drop(crossprod(RiU, crossprod(X, y)))
  rss_unpenalized <- sum((y - X %*% (RiU %*% z))^2)
  lambda <- c(0, 10^seq(log10(1e-3 / max(ev)), log10(1e3 / min(ev[ev > 0])), by = 0.001))
  shrink <- 1 / (1 + outer(lambda, ev))
  edf <- rowSums(shrink)
  m <- length(y)
  gcv <- m * (drop((1 - shrink)^2 %*% z^2) + rss_unpenalized) / (m - edf)^2
  gcv[m - edf <= 0] <- Inf
  best <- which.min(gcv)
  list(knots = knots, values = drop(RiU %*% (shrink[best, ] * z)))
}

# The smoothed ENBS of a curve from .pex_enbs_smooth() at the sizes `n`.
.pex_enbs_smooth_at <- function(curve, n) {
  stats::splinefun(curve$knots, curve$values, method = "natural")(log(n))
}

# The best size of a smoothed ENBS, as voi reads it: the whole number of
# people from the smallest size `n` to the largest (in steps of more than 1
# only past a million of them) with the highest smoothed ENBS, as
# .pex_enbs_best() reads the sizes estimated.
.pex_enbs_smooth_best <- function(curve, n) {
  lo <- min(n)
  hi <- max(n)
  grid <- unique(c(seq(lo, hi, by = max(1, ceiling((hi - lo) / 1e6))), hi))
  .pex_enbs_best(grid, .pex_enbs_smooth_at(curve, grid))
}

# Whether `range` is the 95% interval of a cost (D109): two finite numbers of
# 0 or more, in order, that hold `cost`.
.pex_cost_range_ok <- function(range, cost) {
  is.numeric(range) && length(range) == 2L && all(is.finite(range)) && range[1L] >= 0 &&
    range[1L] <= cost && cost <= range[2L]
}

# Whether `x` is a whole result of pex_enbs(): its columns with finite values
# (standard errors of 0 or more, or NA), sizes of at least 1 (for the plot's
# log axis) and valid attributes for its print and plot. The columns of
# uncertain costs (D109) come together, with at least one cost's interval,
# and an interval only with them. Changed values print as a data frame.
.pex_is_enbs <- function(x) {
  columns <- c("n", "evsi", "cost", "enbs")
  one <- \(a) is.numeric(a) && length(a) == 1L && is.finite(a)
  design <- attr(x, "design")
  parameters <- attr(x, "parameters")
  if (!inherits(x, "pex_enbs") || !is.data.frame(x) || nrow(x) == 0L ||
      !all(columns %in% names(x)) ||
      !all(vapply(x[columns], \(v) is.numeric(v) && all(is.finite(v)), logical(1))) ||
      !all(x$n >= 1) ||
      !isTRUE(design %in% c(names(.pex_evsi_groups), "given", "own")) ||
      !.pex_se_ok(x[["se"]])) {
    return(FALSE)
  }
  k <- if (design == "given") 1L else if (design == "own") max(1L, length(parameters)) else
    .pex_evsi_groups[[design]]
  groups <- attr(x, "groups")
  # An EVSI estimated elsewhere (D221) names no parameters but its groups.
  study_ok <- if (design == "given") {
    is.null(parameters) && one(groups) && groups >= 1 && groups == round(groups)
  } else {
    is.character(parameters) && length(parameters) == k
  }
  if (!(study_ok &&
        one(attr(x, "wtp")) && one(attr(x, "population")) && attr(x, "population") > 0 &&
        one(attr(x, "setup_cost")) && attr(x, "setup_cost") >= 0 &&
        one(attr(x, "cost_per_person")) && attr(x, "cost_per_person") >= 0 &&
        (design == "given" || .pex_evsi_design_ok(x)))) {
    return(FALSE)
  }
  costs <- c("setup_cost", "cost_per_person")
  given <- vapply(costs, \(a) !is.null(attr(x, paste0(a, "_range"))), logical(1))
  for (a in costs[given]) {
    if (!.pex_cost_range_ok(attr(x, paste0(a, "_range")), attr(x, a))) return(FALSE)
  }
  # A smoothed ENBS (D213): its column with its curve, knots in order and a
  # finite value at each, spanning the sizes.
  curve <- attr(x, "smooth")
  if (is.null(curve) != is.null(x[["enbs_smooth"]])) return(FALSE)
  if (!is.null(curve)) {
    knots <- curve$knots
    if (!(is.list(curve) && is.numeric(knots) && length(knots) >= 3L &&
          all(is.finite(knots)) && all(diff(knots) > 0) && is.numeric(curve$values) &&
          length(curve$values) == length(knots) && all(is.finite(curve$values)) &&
          is.numeric(x$enbs_smooth) && all(is.finite(x$enbs_smooth)) &&
          isTRUE(all.equal(range(knots), log(range(x$n)))))) {
      return(FALSE)
    }
  }
  spread <- c("cost_sd", "enbs_sd", "p_worth") %in% names(x)
  if (!any(spread)) return(!any(given))
  p <- x[["p_worth"]]
  all(spread) && any(given) && is.numeric(x$cost_sd) && all(is.finite(x$cost_sd)) &&
    all(x$cost_sd >= 0) && is.numeric(x$enbs_sd) && .pex_se_ok(x$enbs_sd) &&
    is.numeric(p) && all(is.na(p) | (p >= 0 & p <= 1))
}

#' @export
print.pex_enbs <- function(x, ...) {
  # The best size is worked out from the rows shown, which a change to the
  # values after pex_enbs() would leave out of step with the attributes.
  if (!.pex_is_enbs(x)) return(NextMethod())
  cat("Expected net benefit of sampling (ENBS) at ", .pex_num_label(attr(x, "wtp"), 6),
      " per QALY\nStudy: ", .pex_evsi_study(x), "\nPopulation ",
      .pex_report_num(attr(x, "population")), "; the study costs ",
      .pex_enbs_cost(x, "setup_cost", .pex_report_num), " to set up and ",
      .pex_enbs_cost(x, "cost_per_person", .pex_report_num), " per person",
      .pex_study_groups_text(x), "\n\n", sep = "")
  print(.pex_enbs_table(x), row.names = FALSE, right = TRUE)
  cat("\n", paste(.pex_enbs_best_text(x, \(v) .pex_fmt(v, 0)), collapse = "\n"), "\n", sep = "")
  invisible(x)
}

# Rows or columns of a result of pex_enbs() are plain data: its best size and
# the sizes near it may not be among them.
#' @export
`[.pex_enbs` <- function(x, ...) {
  out <- NextMethod()
  if (!is.data.frame(out)) return(out)
  for (a in setdiff(names(attributes(out)), c("names", "row.names", "class"))) {
    attr(out, a) <- NULL
  }
  class(out) <- "data.frame"
  out
}
