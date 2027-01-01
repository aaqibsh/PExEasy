# PExEasy formula language ---------------------------------------------------
#
# Formulas are R expressions restricted to a whitelist. They are parsed once,
# checked against the whitelist, and evaluated in an environment whose parent
# is a sandbox that only contains the whitelisted functions (its own parent is
# the empty environment). Every value in a formula is a vector over runs (PSA
# samples or DSA variants), so every allowed function must be elementwise.

.pex_operators <- c("+", "-", "*", "/", "^", "%%", "%/%", "(",
                    "==", "!=", "<", ">", "<=", ">=", "&", "|", "!")

.pex_math_funs <- c("exp", "log", "log10", "log2", "log1p", "expm1", "sqrt",
                    "abs", "floor", "ceiling", "round", "trunc", "sign",
                    "pmin", "pmax", "min", "max", "ifelse")

# The gamma, beta and trigonometric functions (item 116), elementwise like
# the others. Unlike those, their names stay free for parameters, as models
# often name one beta or gamma: R looks up the function of a call past any
# value that is not a function.
.pex_special_funs <- c("gamma", "lgamma", "digamma", "beta", "lbeta", "choose", "factorial",
                       "lfactorial", "sin", "cos", "tan", "asin", "acos", "atan",
                       "sinh", "cosh", "tanh")

# The density, distribution and quantile functions of common distributions
# (item 95), such as plogis() for the probability from a logit, as of a
# logistic regression or a cure fraction (D110). Their numbers are
# elementwise over runs; their lower.tail, log and log.p arguments take only
# TRUE or FALSE as written, which is the same in every run (see
# .pex_check_ast()).
.pex_dist_names <- c("norm", "lnorm", "gamma", "beta", "weibull", "exp", "logis", "unif",
                     "binom", "pois")
.pex_stats_funs <- as.vector(outer(c("d", "p", "q"), .pex_dist_names, paste0))
.pex_stats_flags <- c("lower.tail", "log", "log.p")

# Transition probabilities from survival curves, and the curves themselves
# (for partitioned survival models).
.pex_survival_funs <- c("tp_exponential", "tp_weibull", "tp_weibull_ph",
                        "tp_gompertz", "tp_loglogistic", "tp_lognormal",
                        "tp_gamma", "tp_gengamma", "tp_genf", "tp_spline", "tp_spline_odds",
                        "tp_spline_normal", "tp_pwexp", "tp_fp", "tp_polyweibull",
                        "tp_weibull_prob")
.pex_curve_funs <- c("surv_exponential", "surv_weibull", "surv_weibull_ph",
                     "surv_gompertz", "surv_loglogistic", "surv_lognormal",
                     "surv_gamma", "surv_gengamma", "surv_genf", "surv_spline",
                     "surv_spline_odds", "surv_spline_normal", "surv_pwexp", "surv_fp",
                     "surv_polyweibull", "surv_weibull_prob")
# Spline curves take their coefficients and knots as c(...), piecewise
# exponential curves their times and rates (D269), and qcurve() and hcurve()
# a spline's gammas and knots (L48), the only places where formulas allow c()
# (see .pex_check_ast()).
.pex_spline_funs <- c("tp_spline", "tp_spline_odds", "tp_spline_normal",
                      "surv_spline", "surv_spline_odds", "surv_spline_normal")
.pex_vector_args <- c(
  stats::setNames(rep(list(c("gamma", "knots")), length(.pex_spline_funs)), .pex_spline_funs),
  list(tp_pwexp = c("cuts", "rates"), surv_pwexp = c("cuts", "rates"),
       qcurve = c("a", "b"), hcurve = c("a", "b")))

# Arguments of the formulas' functions that can be negative (see
# .pex_signed_parameters()): the survival helpers', the times of waning_hr(),
# and the values and the mean or location of pnorm() and plogis(), which
# cohort formulas give their values alone.
.pex_signed_args <- c(
  stats::setNames(rep(list("gamma"), length(.pex_spline_funs)), .pex_spline_funs),
  list(tp_gompertz = "shape", surv_gompertz = "shape",
       tp_lognormal = "meanlog", surv_lognormal = "meanlog",
       tp_gengamma = c("mu", "Q"), surv_gengamma = c("mu", "Q"),
       tp_genf = c("mu", "Q"), surv_genf = c("mu", "Q"),
       waning_hr = c("time_on_tx", "start"),
       tp_fp = c("b0", "b1", "b2", "p1", "p2"), surv_fp = c("b0", "b1", "b2", "p1", "p2")),
  # The value of a density or a distribution function, and the location of
  # the normal, lognormal, logistic and uniform distributions.
  stats::setNames(lapply(.pex_stats_funs, function(f) {
    c(switch(substr(f, 1L, 1L), d = "x", p = "q", q = character()),
      switch(substring(f, 2L), norm = "mean", lnorm = "meanlog", logis = "location",
             unif = c("min", "max"), character()))
  }), .pex_stats_funs)
)
# The same for the functions that only simulation formulas have: the means
# and locations of the normal, lognormal and logistic distributions, a
# Gompertz shape, also of the conditional Gompertz helpers, which PExEasy's
# copies take of any sign since D114 (calls.md, test question 8), the
# generalised gamma's mu and Q (flexsurv's), and mvrnorm()'s mu. draw_tte()'s
# depend on its distribution, as do qtimecov()'s (.pex_qtimecov_pars).
.pex_des_signed_args <- list(
  qnorm = "mean", rnorm = "mean", qcond_norm = "mean", qlogis = "location",
  rlogis = "location", plnorm = "meanlog", qlnorm = "meanlog", rlnorm = "meanlog",
  qcond_lnorm = "meanlog", pgompertz = "shape", qgompertz = "shape", rgompertz = "shape",
  qcond_gompertz = "shape", pcond_gompertz = "shape", rcond_gompertz = "shape",
  rcond_gompertz_lu = "shape", pgengamma = c("mu", "Q"), qgengamma = c("mu", "Q"),
  rgengamma = c("mu", "Q"), pgenf = c("mu", "Q"), qgenf = c("mu", "Q"), rgenf = c("mu", "Q"),
  mvrnorm = "mu", qcurve = c("a", "c"), hcurve = c("a", "c")
)
# draw_tte()'s distributions, as WARDEN draws them (R/calculator_f.R): what
# each coefficient a distribution uses is and the numbers it takes, "any",
# "positive" (above 0) or "nonnegative" (0 or more), all finite, and those it
# can do without ("poisgamma" without theta is a Poisson process); the numbers
# beta_tx takes, or NA where the draw does not use it ("norm" and "mvnorm"
# subtract it from the mean, the others take its log); and the other
# arguments the draw takes through `...`, which the other draws drop without
# a word, with the values each takes ("flag" TRUE or FALSE, "whole" a whole
# number of 0 or more). The checks of simulations' formulas
# (.pex_draw_tte_refusal()) and pex_validate()'s warnings read it.
.pex_draw_tte_dists <- local({
  shape_scale <- list(coef1 = c("the log of the shape", "any"),
                      coef2 = c("the log of the scale", "any"))
  list(
    lnorm = list(coef = list(coef1 = c("the mean of the log of the time", "any"),
                             coef2 = c("the log of the SD of the log of the time", "any")),
                 beta_tx = "positive"),
    norm = list(coef = list(coef1 = c("the mean", "any"), coef2 = c("the SD", "nonnegative")),
                beta_tx = "any"),
    mvnorm = list(coef = list(coef1 = c("the means", "any"),
                              coef2 = c("the covariance matrix", "nonnegative")),
                  beta_tx = "any", more = c(tol = "nonnegative", empirical = "flag")),
    weibullPH = list(coef = shape_scale, beta_tx = "positive"),
    weibull = list(coef = shape_scale, beta_tx = "positive"),
    llogis = list(coef = shape_scale, beta_tx = "positive"),
    gompertz = list(coef = list(coef1 = c("the shape", "any"),
                                coef2 = c("the log of the rate", "any")),
                    beta_tx = "positive"),
    gengamma = list(coef = list(coef1 = c("mu", "any"), coef2 = c("the log of sigma", "any"),
                                coef3 = c("Q", "any")),
                    beta_tx = "positive"),
    gamma = list(coef = list(coef1 = c("the log of the shape", "any"),
                             coef2 = c("the log of the rate", "any")),
                 beta_tx = "positive"),
    exp = list(coef = list(coef1 = c("the log of the rate", "any")), beta_tx = "positive"),
    beta = list(coef = list(coef1 = c("shape1", "nonnegative"), coef2 = c("shape2", "nonnegative")),
                beta_tx = NA),
    poisgamma = list(coef = list(coef1 = c("the rate of events", "nonnegative"),
                                 coef2 = c("theta, the shape of the gamma mixture", "positive")),
                     optional = "coef2", beta_tx = NA,
                     more = c(obs_time = "positive", t_reps = "whole"))
  )
})
# draw_tte()'s arguments that can be negative for each distribution: the
# coefficients that take any number (on the log scale, a mean, a Gompertz
# shape, the generalised gamma's Q) and beta_tx where it is subtracted from
# the mean (D114).
.pex_draw_tte_signed <- lapply(.pex_draw_tte_dists, function(d) {
  c(names(d$coef)[vapply(d$coef, \(p) p[[2L]] == "any", TRUE)],
    if (identical(d$beta_tx, "any")) "beta_tx")
})

# waning_hr() is WARDEN's hazard ratio that wanes, for formulas; surv_from_tp()
# builds a curve of a partitioned survival model cycle by cycle, and only
# curves can use it (D129).
.pex_he_funs <- c("rate_to_prob", "prob_to_rate", "rescale_prob", "median_to_rate",
                  "prob_to_odds", "odds_to_prob", "apply_hr", "apply_rr",
                  "apply_or", "apply_or_surv", "competing_prob", "combine_prob", "rescale_competing",
                  "pick_value",
                  "waning_hr", "lookup",
                  "lookup_linear", "test_positive", "ppv", "npv",
                  "surv_blend", "blend_weight",
                  .pex_survival_funs, .pex_curve_funs, "surv_from_tp")

.pex_waning_types <- c("linear", "exponential", "instant")

.pex_surv_from_tp_only <- paste(
  "surv_from_tp() builds a survival curve cycle by cycle, so it can only be used in the",
  "survival curves of a partitioned survival model.")

.pex_time_vars <- c("cycle", "time", "cycle_length", "cycle_in_state", "time_in_state")

# Random numbers, quantiles and distribution functions of stats. The
# translation calls them as stats::f, so that no object of the R session can
# take their place.
.pex_des_stats_funs <- as.vector(outer(
  c("r", "q", "p", "d"),
  c("exp", "weibull", "gamma", "lnorm", "norm", "unif", "beta", "binom", "pois", "logis",
    "nbinom"),
  paste0))

# The functions that only simulation formulas have: those of stats above,
# flexsurv's distributions (PExEasy's own copies, R/distributions_f.R, D180),
# MASS's mvrnorm(), WARDEN's helpers and the functions of resources (D90),
# which .pex_check_des_ast() checks apart. Their names are reserved in
# simulations.
# Functions of the values of the other patients of a patient's group (item
# 252), which take the name of an item (group_count() none).
.pex_des_group_funs <- c("group_count", "group_sum", "group_mean", "group_min", "group_max")

.pex_des_sim_funs <- c(
  .pex_des_stats_funs,
  "pgompertz", "qgompertz", "rgompertz", "pllogis", "qllogis", "rllogis", "pweibullPH",
  "qweibullPH", "rweibullPH", "pgengamma", "qgengamma", "rgengamma", "pgenf", "qgenf",
  "rgenf", "mvrnorm",
  "draw_tte", "get_event", "has_event", "luck_adj", "qcond_exp", "qcond_weibull",
  "qcond_weibullPH", "qcond_llogis", "qcond_gompertz", "qcond_lnorm", "qcond_norm",
  "qcond_gamma", "pcond_gompertz", "rcond_gompertz", "rcond_gompertz_lu", "rgamma_mse",
  "qgamma_mse", "rbeta_mse", "qbeta_mse", "rdirichlet", "rdirichlet_prob", "rpoisgamma",
  "draw_categorical", "qcategorical", "qtimecov", "qpiecewise", "hpiecewise", "qcurve",
  "hcurve", "adj_val",
  "next_event_time",
  "patient_value", "paste0", "seize", "n_free", "n_using", "utilization", "queue_size",
  "had_to_queue", "queue_time", "shared_value", "shared_add", "mat_pow", "pick_value",
  # Continuous values between events (item 145) and linked patients (item 252).
  "level_at", "time_to_level", "mean_level", .pex_des_group_funs,
  # A decision that pex_rl() learns (survey F08).
  "decide"
)

# The functions of patient-level simulations' formulas (D86), which WARDEN
# evaluates for one patient at a time, so min() and max() are R's own. An
# item can have the name of a base function, such as c: R skips values that
# are not functions when it looks up the function of a call. unlist() gives
# the values of a list, such as the times "poisgamma" draws, and [[ one of
# its elements (D130).
.pex_des_funs <- c(
  .pex_operators, "&&", "||", "%in%", "if", "[", "[[", ":", .pex_math_funs,
  .pex_special_funs, "is.na", "is.finite", "as.numeric", "as.integer", "unlist",
  "c", "rep", "seq", "seq_len", "length", "sum", "mean", "cumsum", "cumprod", "prod", "rev",
  "which.min", "which.max", "findInterval", "any", "all",
  "matrix", "nrow", "ncol", "t", "diag", "%*%", "solve", "det", "chol", "crossprod",
  "tcrossprod", "outer", "rowSums", "colSums", "kronecker", "sample", "sample.int", "draw_n",
  "random_n", .pex_des_sim_funs
)

# The time spent in the current state. A state whose formulas use these is
# split into tunnel states by the engine (D54).
.pex_state_vars <- c("cycle_in_state", "time_in_state")

.pex_max_formula_chars <- 5000L

.pex_muffle_warning <- function(w) invokeRestart("muffleWarning")

# Health economic helpers (exported) --------------------------------------------

# Checks that x is in the range from lower to upper and returns it. A value
# within .pex_tol_cell outside a limit it may take (a closed one) is a
# rounding step, such as 0.34 + 0.56 + 0.1 above 1, which the engine also
# takes in a transition: it is returned as the limit, as the formulas would
# give NaN beyond it (D148). Beyond an open limit nothing is taken.
.pex_check_num <- function(x, arg, fn, lower = -Inf, upper = Inf,
                           lower_open = FALSE, upper_open = FALSE) {
  if (!is.numeric(x) || anyNA(x)) {
    stop(fn, "(): '", arg, "' must be a number.", call. = FALSE)
  }
  out_low <- if (lower_open) x <= lower else x < lower
  out_high <- if (upper_open) x >= upper else x > upper
  if (any(out_low) || any(out_high)) {
    near <- (!lower_open & out_low & x >= lower - .pex_tol_cell) |
      (!upper_open & out_high & x <= upper + .pex_tol_cell)
    bad <- (out_low | out_high) & !near
    if (any(bad)) {
      range_txt <- paste0(if (lower_open) "(" else "[", lower, ", ", upper,
                          if (upper_open) ")" else "]")
      stop(fn, "(): '", arg, "' must be in ", range_txt, ", but ",
           format(x[which(bad)[1L]], digits = 15), " was given.", call. = FALSE)
    }
    if (any(out_low)) x[out_low] <- lower
    if (any(out_high)) x[out_high] <- upper
  }
  x
}

#' Convert between rates, probabilities and odds
#'
#' Standard conversions for health economic models. They are vectorised and
#' are available inside PExEasy formulas.
#'
#' * `rate_to_prob()`: \eqn{p = 1 - e^{-r t}}, assuming a constant rate.
#' * `prob_to_rate()`: \eqn{r = -\log(1 - p) / t}.
#' * `rescale_prob()`: converts a probability over a period `from` to a period
#'   `to` (same units), \eqn{1 - (1 - p)^{to / from}}. For example, an annual
#'   probability of 0.2 for monthly cycles is
#'   `rescale_prob(0.2, from = 1, to = 1/12)`.
#' * `prob_to_odds()` and `odds_to_prob()`: \eqn{o = p / (1 - p)} and back.
#' * `apply_hr()`: applies a hazard ratio to a probability assuming constant
#'   hazards within the period, \eqn{1 - (1 - p)^{HR}}.
#' * `apply_rr()`: multiplies a probability by a relative risk. The result
#'   can exceed 1; PExEasy stops if it is used as a transition probability.
#' * `apply_or()`: applies an odds ratio, `odds_to_prob(prob_to_odds(p) * or)`.
#' * `apply_or_surv()`: applies an odds ratio to the odds of the event by a time
#'   on a reference curve, `S / (S + or * (1 - S))`, the proportional odds
#'   curve of survival `S` (item 165); the probability of the event in a cycle
#'   is then `1 - apply_or_surv(S(time + cycle_length), or) /
#'   apply_or_surv(S(time), or)`, written with the reference curve.
#' * `competing_prob()`: for a state with two or more ways out, the
#'   probability of leaving by the first way in a cycle, from each way's
#'   probability alone, the probability of leaving by it in the cycle if it
#'   were the only way out (as a curve fitted with the other ways censored
#'   gives it), the way's own first. The probability of leaving,
#'   \eqn{1 - \prod_k (1 - p_k)}, is shared between the ways in proportion
#'   to their cumulative hazards in the cycle, \eqn{H_k = -\log(1 - p_k)}.
#'   This is exact when the hazards keep the same ratio within the cycle, as
#'   constant hazards do; the probabilities used as they are would count some
#'   people twice. Ways that are certain on their own (a probability of 1)
#'   share the probability of leaving equally. Write one for each way, with
#'   the same probabilities: `competing_prob(p1, p2)` and
#'   `competing_prob(p2, p1)`.
#' * `combine_prob()`: the probability of an event from two or more
#'   independent probabilities of it, \eqn{1 - \prod_k (1 - p_k)}{1 - (1 -
#'   p1)(1 - p2)...}, such as the risk of a fall from two causes (item 131).
#' * `pick_value()`: the value at a position among values given in order,
#'   such as a cost for each year after diagnosis, `pick_value(cycle, c1, c2,
#'   c3)`: a parameter that is a vector, each of its elements a parameter
#'   with its own distribution (item 224). The position is a whole number of
#'   at least 1; past the last value, the last one stays.
#' * `rescale_competing()`: the same from the shares of a cohort that left
#'   by each way over a period `from`, observed with the ways competing, for
#'   a period `to`: with constant hazards, the probability of leaving,
#'   \eqn{1 - (1 - Q)^{to / from}} with \eqn{Q} the sum of the shares, split
#'   in proportion to the shares. Each share converted on its own with
#'   `rescale_prob()` would not give the shares back (Gidwani and Russell
#'   2020). With `alone = TRUE`, it gives the first way's probability alone
#'   in a period `to`, \eqn{1 - (1 - Q)^{(q_1 / Q)(to / from)}}, which
#'   `apply_hr()` can change before `competing_prob()` combines the ways.
#'   `from` and `to` must be named. Shares that add up to more than 1 are
#'   refused: in a PSA, draw the share that left and each way's part of it
#'   rather than each share on its own.
#' * `test_positive()`, `ppv()` and `npv()`: Bayes' revision of a probability
#'   by a test, from the prevalence \eqn{p}, the sensitivity \eqn{se} and the
#'   specificity \eqn{sp}: the probability of a positive result,
#'   \eqn{se\,p + (1 - sp)(1 - p)}; of the condition after a positive result,
#'   \eqn{se\,p / (se\,p + (1 - sp)(1 - p))}; and of no condition after a
#'   negative result, \eqn{sp(1 - p) / (sp(1 - p) + (1 - se)p)}. They give
#'   the branches of a test in a decision tree; where no one has a result,
#'   the probability after it is 0.
#'
#' A value within 1e-9 of a limit it may take counts as that limit, as a
#' transition probability does: `1 - 0.32 - 0.68`, which a computer works
#' out as -1.1e-16, is 0 to `apply_hr()`, and `0.34 + 0.56 + 0.1` is 1.
#' Values further out are refused.
#'
#' @param rate Non-negative rate per unit of time.
#' @param prob Probability in \[0, 1\] (\[0, 1) for `prob_to_odds()`). For
#'   `competing_prob()`, the first way's probability alone; for
#'   `rescale_competing()`, its share over the period `from`.
#' @param ... For `competing_prob()`, the probabilities of the other ways
#'   out alone; for `rescale_competing()`, their shares over the period
#'   `from`. In any order. For `pick_value()`, the values to pick from.
#' @param i For `pick_value()`, the position of the value to pick: a whole
#'   number of at least 1 (past the last value, the last one), or a vector of
#'   them, such as the cycle of each row.
#' @param odds Non-negative odds (`Inf` gives 1).
#' @param time Length of the period the probability or rate refers to.
#' @param from,to Length of the original and the target period.
#' @param hr Non-negative hazard ratio.
#' @param rr Non-negative relative risk.
#' @param or Non-negative odds ratio.
#' @param alone `TRUE` for the first way's probability alone in a period
#'   `to`, rather than with the other ways competing.
#' @param prevalence,sensitivity,specificity The probability of the condition
#'   before the test, and the test's sensitivity and specificity.
#'
#' @return A numeric vector.
#'
#' @references Fleurence RL, Hollenbeak CS. Rates and probabilities in
#'   economic modelling: transformation, translation and appropriate
#'   application. *PharmacoEconomics*. 2007;25(1):3-6.
#'
#'   Gidwani R, Russell LB. Estimating transition probabilities from
#'   published evidence: a tutorial for decision modelers.
#'   *PharmacoEconomics*. 2020;38(11):1153-1164.
#'   \doi{10.1007/s40273-020-00937-z}
#'
#' @examples
#' rate_to_prob(0.1)
#' prob_to_rate(0.2, time = 5)
#' rescale_prob(0.2, from = 1, to = 1 / 12)
#' median_to_rate(4) # an exponential curve with a median of 4 years
#' apply_hr(0.2, hr = 0.7)
#' apply_or(0.2, or = 1.5)
#'
#' # Progression and death, with their probabilities alone in a cycle
#' competing_prob(0.2, 0.1) # to progression
#' competing_prob(0.1, 0.2) # to death
#'
#' # Of 124 candidates for a transplant, 92 had one and 23 died within 3
#' # years (Gidwani and Russell 2020): the probabilities in a year
#' rescale_competing(92 / 124, 23 / 124, from = 3, to = 1)
#' rescale_competing(23 / 124, 92 / 124, from = 3, to = 1)
#' # A test of sensitivity 0.9 and specificity 0.8 at a prevalence of 0.1
#' test_positive(0.1, 0.9, 0.8)
#' ppv(0.1, 0.9, 0.8)
#' npv(0.1, 0.9, 0.8)
#'
#' @name pex_conversions
NULL

#' @rdname pex_conversions
#' @export
test_positive <- function(prevalence, sensitivity, specificity) {
  b <- .pex_bayes_args(prevalence, sensitivity, specificity, "test_positive")
  b$se * b$p + (1 - b$sp) * (1 - b$p)
}

#' @rdname pex_conversions
#' @export
ppv <- function(prevalence, sensitivity, specificity) {
  b <- .pex_bayes_args(prevalence, sensitivity, specificity, "ppv")
  true <- b$se * b$p
  all <- true + (1 - b$sp) * (1 - b$p)
  ifelse(all > 0, true / pmax(all, .Machine$double.xmin), 0)
}

#' @rdname pex_conversions
#' @export
npv <- function(prevalence, sensitivity, specificity) {
  b <- .pex_bayes_args(prevalence, sensitivity, specificity, "npv")
  true <- b$sp * (1 - b$p)
  all <- true + (1 - b$se) * b$p
  ifelse(all > 0, true / pmax(all, .Machine$double.xmin), 0)
}

# The prevalence, sensitivity and specificity of test_positive(), ppv() and
# npv(), each checked to be a probability.
.pex_bayes_args <- function(prevalence, sensitivity, specificity, fn) {
  list(p = .pex_check_num(prevalence, "prevalence", fn, lower = 0, upper = 1),
       se = .pex_check_num(sensitivity, "sensitivity", fn, lower = 0, upper = 1),
       sp = .pex_check_num(specificity, "specificity", fn, lower = 0, upper = 1))
}

#' @rdname pex_conversions
#' @export
rate_to_prob <- function(rate, time = 1) {
  rate <- .pex_check_num(rate, "rate", "rate_to_prob", lower = 0)
  time <- .pex_check_num(time, "time", "rate_to_prob", lower = 0)
  1 - exp(-rate * time)
}

#' @rdname pex_conversions
#' @export
prob_to_rate <- function(prob, time = 1) {
  prob <- .pex_check_num(prob, "prob", "prob_to_rate", lower = 0, upper = 1)
  time <- .pex_check_num(time, "time", "prob_to_rate", lower = 0, lower_open = TRUE)
  -log1p(-prob) / time
}

#' @rdname pex_conversions
#' @export
rescale_prob <- function(prob, from = 1, to = 1) {
  prob <- .pex_check_num(prob, "prob", "rescale_prob", lower = 0, upper = 1)
  from <- .pex_check_num(from, "from", "rescale_prob", lower = 0, lower_open = TRUE)
  to <- .pex_check_num(to, "to", "rescale_prob", lower = 0)
  1 - (1 - prob)^(to / from)
}

#' @rdname pex_conversions
#' @param median Median time to the event, in years (or any unit: the rate is
#'   per the same unit).
#' @export
median_to_rate <- function(median) {
  median <- .pex_check_num(median, "median", "median_to_rate", lower = 0, lower_open = TRUE)
  log(2) / median
}

#' @rdname pex_conversions
#' @export
prob_to_odds <- function(prob) {
  prob <- .pex_check_num(prob, "prob", "prob_to_odds", lower = 0, upper = 1,
                         upper_open = TRUE)
  prob / (1 - prob)
}

#' @rdname pex_conversions
#' @export
odds_to_prob <- function(odds) {
  odds <- .pex_check_num(odds, "odds", "odds_to_prob", lower = 0, upper = Inf)
  out <- odds / (1 + odds)
  out[is.infinite(odds)] <- 1
  out
}

#' @rdname pex_conversions
#' @export
apply_hr <- function(prob, hr) {
  prob <- .pex_check_num(prob, "prob", "apply_hr", lower = 0, upper = 1)
  hr <- .pex_check_num(hr, "hr", "apply_hr", lower = 0)
  1 - (1 - prob)^hr
}

#' @rdname pex_conversions
#' @export
apply_rr <- function(prob, rr) {
  prob <- .pex_check_num(prob, "prob", "apply_rr", lower = 0, upper = 1)
  rr <- .pex_check_num(rr, "rr", "apply_rr", lower = 0)
  prob * rr
}

#' @rdname pex_conversions
#' @export
apply_or <- function(prob, or) {
  prob <- .pex_check_num(prob, "prob", "apply_or", lower = 0, upper = 1)
  or <- .pex_check_num(or, "or", "apply_or", lower = 0)
  odds <- prob / (1 - prob)
  out <- odds * or / (1 + odds * or)
  out[prob == 1] <- 1
  out
}

#' @rdname pex_conversions
#' @param surv The survival of a reference curve at a time, such as
#'   `surv_weibull(time, shape, scale)`.
#' @export
apply_or_surv <- function(surv, or) {
  surv <- .pex_check_num(surv, "surv", "apply_or_surv", lower = 0, upper = 1)
  or <- .pex_check_num(or, "or", "apply_or_surv", lower = 0)
  out <- surv / (surv + or * (1 - surv))
  out[surv == 1] <- 1
  out
}

# The probabilities or shares of the ways out of a state, the way's own
# first, each a number in [0, 1] named by its place; the ways back, checked.
.pex_check_ways <- function(ways, fn) {
  for (i in seq_along(ways)) {
    ways[[i]] <- .pex_check_num(ways[[i]], paste("probability", i), fn, lower = 0, upper = 1)
  }
  ways
}

# Values recycled to the longest, as a formula's values are (one per run, or
# per run and cycle); lengths that do not divide the longest are refused.
# Values of the longest length are kept as they are, so that the result keeps
# their names and dimensions, as R's arithmetic does. NULL if a value is empty.
.pex_recycle <- function(values, fn, what) {
  len <- lengths(values)
  if (any(len == 0L)) return(NULL)
  n <- max(len)
  if (any(n %% len != 0L)) stop(fn, "(): the ", what, " have incompatible lengths.", call. = FALSE)
  lapply(values, \(v) if (length(v) < n) rep_len(v, n) else v)
}

#' @rdname pex_conversions
#' @export
competing_prob <- function(prob, ...) {
  ways <- if (missing(prob)) list(...) else list(prob, ...)
  if (length(ways) < 2L) {
    stop("competing_prob() needs the probabilities of two or more ways out: the way's own ",
         "first, then the others'.", call. = FALSE)
  }
  ways <- .pex_check_ways(ways, "competing_prob")
  ways <- .pex_recycle(ways, "competing_prob", "probabilities")
  if (is.null(ways)) return(numeric(0))
  h <- lapply(ways, \(p) -log1p(-p))
  total <- Reduce(`+`, h)
  out <- -expm1(-total) * h[[1L]] / total
  out[total == 0] <- 0
  # Ways certain on their own share the cohort equally.
  inf <- which(is.infinite(total))
  if (length(inf) > 0L) {
    certain <- Reduce(`+`, lapply(ways, \(p) p[inf] == 1))
    out[inf] <- (ways[[1L]][inf] == 1) / certain
  }
  out
}

#' @rdname pex_conversions
#' @export
pick_value <- function(i, ...) {
  values <- list(...)
  if (length(values) == 0L) {
    stop("pick_value() needs a position and one or more values.", call. = FALSE)
  }
  # The checks are written out, not left to PExEasy's internal helpers, so
  # that the copy of this function a simulation's R script holds runs on its
  # own, with WARDEN too.
  if (!is.numeric(i) || anyNA(i)) {
    stop("pick_value(): 'position' must be a number.", call. = FALSE)
  }
  i[i < 1 & i >= 1 - 1e-9] <- 1
  if (any(i < 1)) {
    stop("pick_value(): 'position' must be in [1, Inf], but ",
         format(i[which(i < 1)[1L]], digits = 15), " was given.", call. = FALSE)
  }
  if (any(i != round(i))) {
    stop("pick_value(): the position must be a whole number of at least 1.", call. = FALSE)
  }
  for (k in seq_along(values)) {
    if (!is.numeric(values[[k]]) || anyNA(values[[k]])) {
      stop("pick_value(): 'value ", k, "' must be a number.", call. = FALSE)
    }
  }
  n <- max(length(i), lengths(values))
  at <- pmin(rep_len(i, n), length(values))
  out <- numeric(n)
  for (k in unique(at)) {
    sel <- at == k
    out[sel] <- rep_len(values[[k]], n)[sel]
  }
  out
}

# A matrix to a whole power of at least 0, by repeated squaring (item 208),
# for simulation formulas, which get it among their inputs.
.pex_mat_pow <- function(m, k) {
  if (!is.matrix(m) || nrow(m) != ncol(m)) stop("mat_pow() needs a square matrix.", call. = FALSE)
  if (!is.numeric(k) || length(k) != 1L || k < 0 || k != round(k)) {
    stop("mat_pow(): the power must be a whole number of at least 0.", call. = FALSE)
  }
  out <- diag(nrow(m))
  while (k > 0) {
    if (k %% 2 == 1) out <- out %*% m
    m <- m %*% m
    k <- k %/% 2
  }
  out
}

#' @rdname pex_conversions
#' @export
combine_prob <- function(...) {
  ways <- list(...)
  if (length(ways) < 2L) {
    stop("combine_prob() needs two or more probabilities of the same event.", call. = FALSE)
  }
  for (i in seq_along(ways)) {
    ways[[i]] <- .pex_check_num(ways[[i]], paste("probability", i), "combine_prob", lower = 0,
                                upper = 1)
  }
  ways <- .pex_recycle(ways, "combine_prob", "probabilities")
  if (is.null(ways)) return(numeric(0))
  # 1 - (1 - p1)(1 - p2)..., as a sum of logs of 1 - p (item 131).
  -expm1(Reduce(`+`, lapply(ways, \(p) log1p(-p))))
}

#' Blended survival curves
#'
#' `surv_blend()` blends two survival curves over a window of time (D301; Che,
#' Green and Baio, 2023): the first until `from`, the second after `to`, and
#' between them \eqn{S(t) = S_1(t)^{1 - w(t)} S_2(t)^{w(t)}}{S(t) = S1(t)^(1 -
#' w(t)) S2(t)^w(t)}, whose weight \eqn{w(t)}, from `blend_weight()`, rises
#' from 0 to 1 as the beta distribution function of `(time - from) / (to -
#' from)` with shapes `shape1` and `shape2` (1 and 1, a straight line). A
#' trial's curve thus hands over to long-term data, such as a registry's
#' curve from a lookup table or the general population's; the blended curve is
#' a survival curve for a partitioned survival model, and a Markov model's
#' probability in a cycle is `1 - S(time + cycle_length) / S(time)`, each from
#' `surv_blend()`.
#'
#' @param s1,s2 The two curves' survival at `time`: the trial's, then the
#'   long-term one's.
#' @param time The time.
#' @param from,to The window over which the weight rises from 0 to 1.
#' @param shape1,shape2 The beta distribution's shapes.
#' @return The blended survival (`surv_blend()`) or the weight of the second
#'   curve (`blend_weight()`) at each time.
#' @references Che Z, Green N, Baio G. Blended survival curves: a new approach
#'   to extrapolation for time-to-event outcomes from clinical trials in health
#'   technology assessment. Med Decis Making. 2023;43(3):299-310.
#' @export
#' @examples
#' t <- 0:20
#' trial <- surv_weibull(t, shape = 1.2, scale = 6)
#' registry <- exp(-0.08 * t)
#' round(surv_blend(trial, registry, t, from = 5, to = 12), 3)
surv_blend <- function(s1, s2, time, from, to, shape1 = 1, shape2 = 1) {
  if (!is.numeric(s1) || !is.numeric(s2) || any(s1 < 0 | s1 > 1, na.rm = TRUE) ||
      any(s2 < 0 | s2 > 1, na.rm = TRUE)) {
    stop("surv_blend(): s1 and s2 must be survival probabilities, from 0 to 1.", call. = FALSE)
  }
  w <- blend_weight(time, from, to, shape1, shape2)
  # 0^0 is 1: a curve at 0 counts only where its weight is above 0.
  s1^(1 - w) * s2^w
}

#' @rdname surv_blend
#' @export
blend_weight <- function(time, from, to, shape1 = 1, shape2 = 1) {
  ok <- \(x) is.numeric(x) && length(x) == 1L && is.finite(x)
  if (!is.numeric(time) || !ok(from) || !ok(to) || !(to > from)) {
    stop("blend_weight(): 'from' and 'to' must be numbers with 'to' after 'from'.",
         call. = FALSE)
  }
  if (!ok(shape1) || !ok(shape2) || shape1 <= 0 || shape2 <= 0) {
    stop("blend_weight(): the shapes must be numbers above 0.", call. = FALSE)
  }
  stats::pbeta(pmin(pmax((time - from) / (to - from), 0), 1), shape1, shape2)
}

#' @rdname pex_conversions
#' @export
rescale_competing <- function(prob, ..., from, to, alone = FALSE) {
  if (missing(from) || missing(to)) {
    stop("rescale_competing(): give the periods by name, as in ",
         "rescale_competing(0.74, 0.19, from = 3, to = 1).", call. = FALSE)
  }
  ways <- if (missing(prob)) list(...) else list(prob, ...)
  if (length(ways) < 2L) {
    stop("rescale_competing() needs the shares of two or more ways out: the way's own first, ",
         "then the others' (for one way, use rescale_prob()).", call. = FALSE)
  }
  ways <- .pex_check_ways(ways, "rescale_competing")
  from <- .pex_check_num(from, "from", "rescale_competing", lower = 0, lower_open = TRUE)
  to <- .pex_check_num(to, "to", "rescale_competing", lower = 0)
  if (!is.logical(alone) || length(alone) != 1L || is.na(alone)) {
    stop("rescale_competing(): 'alone' must be TRUE or FALSE.", call. = FALSE)
  }
  k <- length(ways)
  v <- .pex_recycle(c(ways, list(from, to)), "rescale_competing", "shares and periods")
  if (is.null(v)) return(numeric(0))
  total <- Reduce(`+`, v[seq_len(k)])
  over <- total > 1 + .pex_tol_cell
  if (any(over)) {
    stop("rescale_competing(): the shares add up to more than 1 (",
         format(total[which(over)[1L]], digits = 15), ").", call. = FALSE)
  }
  share <- v[[1L]] / total
  share[total == 0] <- 0
  # The log of the share that stays over `from`, -Inf where no one stays,
  # times the cycle's part of the period.
  r <- v[[k + 2L]] / v[[k + 1L]]
  log_stay <- log1p(-pmin(total, 1))
  out <- if (alone) -expm1(log_stay * share * r) else share * -expm1(log_stay * r)
  out[share == 0 | r == 0] <- 0
  out
}

# WARDEN's waning_hr() (R/utilities.R) for formulas (D129): the arguments are
# recycled to the longest and each element gets WARDEN's value, by the same
# arithmetic. `base_hr` holds until `start`, then moves to 1, which it reaches
# at `start + duration`: linearly, linearly on the log scale ("exponential")
# or at once ("instant").
.pex_waning_hr <- function(base_hr, time_on_tx, start, duration, type = "linear") {
  if (!is.character(type) || length(type) != 1L || !type %in% .pex_waning_types) {
    stop('waning_hr(): type must be "linear", "exponential" or "instant".', call. = FALSE)
  }
  base_hr <- .pex_check_num(base_hr, "base_hr", "waning_hr", lower = 0,
                            lower_open = type == "exponential")
  time_on_tx <- .pex_check_num(time_on_tx, "time_on_tx", "waning_hr")
  start <- .pex_check_num(start, "start", "waning_hr")
  duration <- .pex_check_num(duration, "duration", "waning_hr", lower = 0)
  n <- max(length(base_hr), length(time_on_tx), length(start), length(duration))
  base_hr <- rep_len(base_hr, n)
  time_on_tx <- rep_len(time_on_tx, n)
  start <- rep_len(start, n)
  duration <- rep_len(duration, n)
  out <- rep(1, n)
  before <- time_on_tx <= start
  out[before] <- base_hr[before]
  if (type != "instant") {
    w <- !before & time_on_tx < start + duration
    frac <- (time_on_tx[w] - start[w]) / duration[w]
    b <- base_hr[w]
    out[w] <- if (type == "linear") b + frac * (1 - b) else b * exp(frac * log(1 / b))
  }
  out
}

# The engine replaces surv_from_tp() in the curves (D129); a formula that
# reaches this one is not a curve.
.pex_surv_from_tp <- function(p) stop(.pex_surv_from_tp_only, call. = FALSE)

# Survival curves (exported) ----------------------------------------------------

#' Transition probabilities and survival from parametric survival curves
#'
#' The `tp_*()` functions give the probability of the event during a cycle,
#' among those who have not had it, from a parametric survival curve
#' \eqn{S(t)}:
#' \deqn{tp = 1 - S(t + h) / S(t),}
#' where \eqn{t} (`time`) is the time on the curve's clock at the start of the
#' cycle and \eqn{h} (`cycle_length`) is the length of the cycle (Briggs et al.
#' 2006). The functions are vectorised and are available inside PExEasy
#' formulas, where `time` is usually `time` (time since the start of the model)
#' or `time_in_state` (time since entering the state).
#'
#' The parameters are those of flexsurv (Jackson 2016), so the estimates of a
#' `flexsurvreg()` fit can be entered as they are; the name of each
#' distribution in flexsurv is in brackets:
#'
#' * `tp_exponential()` (`"exp"`):
#'   \eqn{S(t) = e^{-rate \cdot t}}{S(t) = exp(-rate * t)}.
#' * `tp_weibull()` (`"weibull"`, the accelerated failure time form of
#'   [stats::pweibull()]):
#'   \eqn{S(t) = e^{-(t / scale)^{shape}}}{S(t) = exp(-(t / scale)^shape)}.
#' * `tp_weibull_ph()` (`"weibullPH"`, the proportional hazards form):
#'   \eqn{S(t) = e^{-scale \cdot t^{shape}}}{S(t) = exp(-scale * t^shape)};
#'   here `scale` multiplies the cumulative hazard (it is often written
#'   \eqn{\lambda}{lambda}).
#' * `tp_gompertz()` (`"gompertz"`): hazard
#'   \eqn{rate \cdot e^{shape \cdot t}}{rate * exp(shape * t)}, so
#'   \eqn{S(t) = e^{-(rate / shape)(e^{shape \cdot t} - 1)}}{S(t) =
#'   exp(-(rate / shape) * (exp(shape * t) - 1))}. The shape can be negative:
#'   the hazard then falls and part of the cohort never has the event. With
#'   shape 0 it is the exponential.
#' * `tp_loglogistic()` (`"llogis"`):
#'   \eqn{S(t) = 1 / (1 + (t / scale)^{shape})}{S(t) = 1 / (1 + (t /
#'   scale)^shape)}.
#' * `tp_lognormal()` (`"lnorm"`):
#'   \eqn{S(t) = 1 - \Phi((\log t - meanlog) / sdlog)}{S(t) = 1 - Phi((log(t)
#'   - meanlog) / sdlog)}.
#' * `tp_gamma()` (`"gamma"`): one minus the gamma distribution function with
#'   `shape` and `rate`, as [stats::pgamma()].
#' * `tp_gengamma()` (`"gengamma"`, the generalised gamma of Prentice 1974):
#'   with \eqn{w = (\log t - mu) / sigma}{w = (log(t) - mu) / sigma} and
#'   \eqn{u = e^{Q w} / Q^2}{u = exp(Q * w) / Q^2}, the upper tail at u of a
#'   gamma distribution with shape \eqn{1 / Q^2}{1 / Q^2} when Q > 0, its
#'   lower tail when Q < 0, and the lognormal with `meanlog = mu` and
#'   `sdlog = sigma` when Q = 0.
#' * `tp_genf()` (`"genf"`, the generalised F of Prentice 1975): with
#'   \eqn{\delta = \sqrt{Q^2 + 2P}}{delta = sqrt(Q^2 + 2 * P)},
#'   \eqn{s_1 = 2 / (\delta (\delta + Q))}{s1 = 2 / (delta * (delta + Q))}
#'   and \eqn{s_2 = 2 / (\delta (\delta - Q))}{s2 = 2 / (delta * (delta -
#'   Q))}, log T is mu plus sigma / delta times the log of an F variable with
#'   \eqn{2 s_1}{2 * s1} and \eqn{2 s_2}{2 * s2} degrees of freedom; P must
#'   be above 0. It is the generalised gamma as P falls to 0, and the
#'   log-logistic with scale \eqn{e^{mu}}{exp(mu)} and shape
#'   \eqn{\sqrt 2 / sigma}{sqrt(2) / sigma} at Q = 0, P = 1.
#' * `tp_weibull_prob()` (item 212): the Weibull of a given `shape` whose
#'   probability of the event over `period` years is `p`, its scale
#'   \eqn{period / (-\log(1 - p))^{1 / shape}}{period / (-log(1 - p))^(1 /
#'   shape)}, as when a fixed probability is turned into a hazard that changes
#'   with time before the shape is calibrated; shape 1 is the constant rate.
#' * `tp_polyweibull()` (the poly-Weibull of Demiris, Lunn and Sharples 2015:
#'   two Weibull hazards added together, item 209):
#'   \eqn{S(t) = e^{-(t / scale1)^{shape1} - (t / scale2)^{shape2}}}{S(t) =
#'   exp(-(t / scale1)^shape1 - (t / scale2)^shape2)}, whose hazard can fall
#'   and then rise, as after surgery.
#' * `tp_spline()`, `tp_spline_odds()` and `tp_spline_normal()`
#'   (`flexsurvspline()`, the flexible parametric models of Royston and Parmar
#'   2002): a natural cubic spline of log time,
#'   \eqn{s(x) = \gamma_0 + \gamma_1 x + \sum_j \gamma_{j+1} v_j(x)}{s(x) =
#'   gamma0 + gamma1 * x + sum_j gamma_(j+1) * v_j(x)} with
#'   \eqn{x = \log t}{x = log(t)} and flexsurv's term \eqn{v_j}{v_j} for each
#'   internal knot, is the log cumulative hazard (flexsurv's default
#'   `scale = "hazard"`: \eqn{S(t) = e^{-e^{s(x)}}}{S(t) = exp(-exp(s(x)))}),
#'   the log cumulative odds (`scale = "odds"`:
#'   \eqn{S(t) = 1 / (1 + e^{s(x)})}{S(t) = 1 / (1 + exp(s(x)))}) or the
#'   probit (`scale = "normal"`: \eqn{S(t) = \Phi(-s(x))}{S(t) =
#'   Phi(-s(x))}). Without internal knots they are the Weibull, log-logistic
#'   and lognormal curves.
#'
#' `time`, `cycle_length` and the parameters must use the same unit of time:
#' for a curve fitted in months in a model in years, use `time * 12` and
#' `cycle_length * 12`. A hazard ratio on a proportional hazards curve is
#' [apply_hr()] of the probability, which is exact
#' (\eqn{S(t)^{HR}}{S(t)^HR} gives \eqn{1 - (1 - tp)^{HR}}{1 - (1 - tp)^HR});
#' an acceleration factor divides the scale of an accelerated failure time
#' curve.
#'
#' For the PSA, enter the parameters of a fitted curve on the scale on which
#' they were estimated, usually the log scale: for example `log_shape` and
#' `log_scale` as normal parameters with their standard errors and the
#' correlation between them from the fit's covariance matrix (see
#' [pex_model()]), with `exp(log_shape)` and `exp(log_scale)` in the formula.
#'
#' A spline curve takes its coefficients `gamma` (`gamma0`, `gamma1`, ... of
#' `coef(fit)`) and its knots on log time `knots` (`fit$knots`), two vectors
#' of the same length: two values without internal knots and one more for
#' each internal knot. In a formula, write each as `c()` of numbers or
#' formulas, for example
#' `surv_spline(time, c(gamma0, gamma1, gamma2), c(-6.68, -0.24, 2.28))`, the
#' only place where formulas allow `c()`; each run keeps its own values. In
#' R, they can also be matrices with one row per value of `time`, as in
#' flexsurv. A covariate with coefficient \eqn{\beta}{beta} adds
#' \eqn{\beta}{beta} to `gamma0`; on the hazard scale this is the hazard
#' ratio \eqn{e^{\beta}}{exp(beta)}. For the PSA, give the coefficients normal
#' distributions with the fit's covariance matrix `vcov(fit)`, which
#' [pex_set_covariance()] turns into standard errors and correlations. A
#' spline with sampled coefficients can decrease somewhere, so that the
#' survival would go up; the model then stops and names the run.
#'
#' A fractional polynomial curve (`tp_fp()`, `surv_fp()`; item 159) is one
#' whose log hazard is \eqn{b_0 + b_1 f(t, p_1) + b_2 g(t)}{b0 + b1 f(t, p1)
#' + b2 g(t)}, with \eqn{f(t, p) = t^p}{f(t, p) = t^p}, or \eqn{\log t}{log(t)}
#' for p = 0, and \eqn{g(t) = f(t, p_2)}{g(t) = f(t, p2)}, or
#' \eqn{f(t, p_1) \log t}{f(t, p1) log(t)} when \eqn{p_2 = p_1}{p2 = p1}: the
#' curves of fractional polynomial network meta-analyses (Jansen 2011), whose
#' coefficients are the reference's plus a treatment's differences; a
#' first-order curve has b2 = 0. The cumulative hazard sums the hazard at the
#' middles of equal steps of at most `step` (one unit of the curve's time by
#' default), as those analyses derive survival, so the hazard is never taken
#' at time 0; `tp_fp()` sums over the cycle and `surv_fp()` from time 0. In a
#' partitioned survival model, `surv_from_tp(tp_fp(...))` builds the curve
#' cycle by cycle, faster than `surv_fp()` at every cycle.
#'
#' A mixture cure curve, in which a share `cure` of the cohort never has the
#' event, is `cure + (1 - cure) * surv_weibull(time, shape, scale)`, or the
#' same with any other curve for those not cured; the probability of the event
#' in a cycle is 1 - S(time + cycle_length) / S(time) written with that curve,
#' as in the examples.
#'
#' The probability is computed from the difference of the logarithms of the
#' survival at both ends of the cycle, so it stays accurate where the survival
#' itself is too small to represent.
#'
#' The `surv_*()` functions give the survival \eqn{S(t)} itself, with the
#' same parameters: `surv_weibull(time, shape, scale)` is
#' \eqn{e^{-(time / scale)^{shape}}}{exp(-(time / scale)^shape)}, and so on.
#' They are the curves of partitioned survival models (see [pex_model()]),
#' where a formula gives the share of the cohort in a state or an earlier one
#' at each time, such as `surv_weibull(time, shape, scale)` for
#' progression-free survival; a hazard ratio on a proportional hazards curve
#' is then a power, `surv_weibull(time, shape, scale)^hr`. They can also be
#' used in any other formula, for example for the share of the cohort still
#' on treatment.
#'
#' @param time Time on the curve's clock at the start of the cycle (0 or
#'   more; a time within 1e-9 below 0, a rounding step, counts as 0).
#' @param cycle_length Length of the cycle (above 0), in the same unit.
#' @param rate Rate (0 or more for the exponential, above 0 otherwise).
#' @param shape Shape (above 0; any number for the Gompertz).
#' @param scale Scale (above 0).
#' @param meanlog,sdlog Mean and standard deviation (above 0) of the logarithm
#'   of the time.
#' @param mu,sigma,Q Location, scale (above 0) and shape of the generalised
#'   gamma and the generalised F.
#' @param P The generalised F's second shape (above 0).
#' @param p,period For `tp_weibull_prob()`, the probability of the event
#'   (above 0 and below 1) over a period of `period` years (above 0).
#' @param shape1,scale1,shape2,scale2 The shapes and scales (above 0) of the
#'   poly-Weibull's two Weibull hazards.
#' @param gamma Coefficients of a spline curve, `gamma0`, `gamma1` (above 0)
#'   and one more per internal knot: a vector, or a matrix with one row per
#'   value of `time`.
#' @param knots Knots of a spline curve on log time, increasing, as many as
#'   coefficients: a vector, or a matrix with one row per value of `time`.
#'
#' @return A numeric vector of probabilities: of the event in the cycle for
#'   `tp_*()`, of no event by `time` for `surv_*()`.
#'
#' @references
#' Briggs A, Claxton K, Sculpher M. *Decision Modelling for Health Economic
#' Evaluation*. Oxford University Press; 2006.
#'
#' Jackson C. flexsurv: a platform for parametric survival modeling in R.
#' *Journal of Statistical Software*. 2016;70(8):1-33.
#'
#' Jansen JP. Network meta-analysis of survival data with fractional
#' polynomials. *BMC Medical Research Methodology*. 2011;11:61.
#'
#' Latimer N. *NICE DSU Technical Support Document 14: survival analysis for
#' economic evaluations alongside clinical trials - extrapolation with
#' patient-level data*. 2011 (updated 2013).
#'
#' Prentice RL. A log gamma model and its maximum likelihood estimation.
#' *Biometrika*. 1974;61(3):539-544.
#'
#' Royston P, Parmar MKB. Flexible parametric proportional-hazards and
#' proportional-odds models for censored survival data, with application to
#' prognostic modelling and estimation of treatment effects. *Statistics in
#' Medicine*. 2002;21(15):2175-2197.
#'
#' Rutherford MJ, Lambert PC, Sweeting MJ, et al. *NICE DSU Technical Support
#' Document 21: flexible methods for survival analysis*. 2020.
#'
#' @examples
#' # Probability of the event in each of the first five annual cycles
#' tp_weibull(0:4, cycle_length = 1, shape = 1.4, scale = 12)
#' # The same from the survival function
#' S <- function(t) pweibull(t, 1.4, 12, lower.tail = FALSE)
#' 1 - S(1:5) / S(0:4)
#' # Monthly cycles in a model in years
#' tp_gompertz((0:5) / 12, cycle_length = 1 / 12, shape = 0.08, rate = 0.02)
#' # A hazard ratio of 0.7 on a proportional hazards curve
#' apply_hr(tp_weibull_ph(0:4, 1, shape = 1.3, scale = 0.03), hr = 0.7)
#' # Survival at 0 to 4 years, and with the hazard ratio
#' surv_weibull_ph(0:4, shape = 1.3, scale = 0.03)
#' surv_weibull_ph(0:4, shape = 1.3, scale = 0.03)^0.7
#' # A spline with one internal knot, as coef(fit) and fit$knots give it for
#' # flexsurvspline(..., k = 1); in a formula,
#' # tp_spline(time, cycle_length, c(0.119, 1.062, 0.0018), c(-6.68, -0.24, 2.28))
#' gamma <- c(0.119, 1.062, 0.0018)
#' knots <- c(-6.68, -0.24, 2.28)
#' surv_spline(0:4, gamma, knots)
#' tp_spline(0:4, cycle_length = 1, gamma, knots)
#' # A mixture cure curve with 20% cured
#' S <- function(t) 0.2 + 0.8 * surv_weibull(t, shape = 1.2, scale = 3)
#' 1 - S(1:5) / S(0:4)
#'
#' @name pex_survival
NULL

# Checks shared by the survival helpers. The time comes back, as a time a
# rounding step below 0 comes back as 0 (D148).
.pex_check_tp <- function(time, cycle_length, fn) {
  time <- .pex_check_num(time, "time", fn, lower = 0, upper_open = TRUE)
  .pex_check_num(cycle_length, "cycle_length", fn, lower = 0, lower_open = TRUE,
                 upper_open = TRUE)
  time
}

.pex_check_positive <- function(x, arg, fn) {
  .pex_check_num(x, arg, fn, lower = 0, lower_open = TRUE, upper_open = TRUE)
}

.pex_check_finite <- function(x, arg, fn) {
  .pex_check_num(x, arg, fn, lower = -Inf, lower_open = TRUE, upper_open = TRUE)
}

#' @rdname pex_survival
#' @export
tp_exponential <- function(time, cycle_length, rate) {
  time <- .pex_check_tp(time, cycle_length, "tp_exponential")
  rate <- .pex_check_num(rate, "rate", "tp_exponential", lower = 0, upper_open = TRUE)
  # The hazard is constant, so time only sets the length of the result.
  -expm1(-rate * cycle_length) + 0 * time
}

#' @rdname pex_survival
#' @export
tp_weibull <- function(time, cycle_length, shape, scale) {
  time <- .pex_check_tp(time, cycle_length, "tp_weibull")
  .pex_check_positive(shape, "shape", "tp_weibull")
  .pex_check_positive(scale, "scale", "tp_weibull")
  log_s <- function(t) -(t / scale)^shape
  -expm1(log_s(time + cycle_length) - log_s(time))
}

#' @rdname pex_survival
#' @export
tp_weibull_ph <- function(time, cycle_length, shape, scale) {
  time <- .pex_check_tp(time, cycle_length, "tp_weibull_ph")
  .pex_check_positive(shape, "shape", "tp_weibull_ph")
  .pex_check_positive(scale, "scale", "tp_weibull_ph")
  log_s <- function(t) -scale * t^shape
  -expm1(log_s(time + cycle_length) - log_s(time))
}

#' @rdname pex_survival
#' @export
tp_gompertz <- function(time, cycle_length, shape, rate) {
  time <- .pex_check_tp(time, cycle_length, "tp_gompertz")
  .pex_check_finite(shape, "shape", "tp_gompertz")
  .pex_check_positive(rate, "rate", "tp_gompertz")
  # The cumulative hazard over the cycle, H(t + h) - H(t), is
  # rate * exp(shape * t) * h * g(shape * h) with g(x) = (exp(x) - 1) / x,
  # whose limit g(0) = 1 gives the exponential when the shape is 0.
  x <- shape * cycle_length
  g <- expm1(x) / x
  g[x == 0] <- 1
  -expm1(-rate * exp(shape * time) * cycle_length * g)
}

#' @rdname pex_survival
#' @export
tp_loglogistic <- function(time, cycle_length, shape, scale) {
  time <- .pex_check_tp(time, cycle_length, "tp_loglogistic")
  .pex_check_positive(shape, "shape", "tp_loglogistic")
  .pex_check_positive(scale, "scale", "tp_loglogistic")
  log_s <- function(t) -log1p((t / scale)^shape)
  -expm1(log_s(time + cycle_length) - log_s(time))
}

#' @rdname pex_survival
#' @export
tp_lognormal <- function(time, cycle_length, meanlog, sdlog) {
  time <- .pex_check_tp(time, cycle_length, "tp_lognormal")
  .pex_check_finite(meanlog, "meanlog", "tp_lognormal")
  .pex_check_positive(sdlog, "sdlog", "tp_lognormal")
  log_s <- function(t) {
    stats::pnorm((log(t) - meanlog) / sdlog, lower.tail = FALSE, log.p = TRUE)
  }
  -expm1(log_s(time + cycle_length) - log_s(time))
}

#' @rdname pex_survival
#' @export
tp_gamma <- function(time, cycle_length, shape, rate) {
  time <- .pex_check_tp(time, cycle_length, "tp_gamma")
  .pex_check_positive(shape, "shape", "tp_gamma")
  .pex_check_positive(rate, "rate", "tp_gamma")
  log_s <- function(t) {
    stats::pgamma(t, shape = shape, rate = rate, lower.tail = FALSE,
                  log.p = TRUE)
  }
  -expm1(log_s(time + cycle_length) - log_s(time))
}

#' @rdname pex_survival
#' @export
tp_gengamma <- function(time, cycle_length, mu, sigma, Q) {
  time <- .pex_check_tp(time, cycle_length, "tp_gengamma")
  .pex_check_finite(mu, "mu", "tp_gengamma")
  .pex_check_positive(sigma, "sigma", "tp_gengamma")
  .pex_check_finite(Q, "Q", "tp_gengamma")
  # A gamma tail, upper for Q > 0 and lower for Q < 0, or the lognormal for
  # Q = 0; q is Q with its zeros replaced, so that 1 / q^2 stays finite.
  q <- Q
  q[Q == 0] <- 1
  log_s <- function(t) {
    w <- (log(t) - mu) / sigma
    u <- exp(q * w) / q^2
    out <- stats::pgamma(u, shape = 1 / q^2, lower.tail = FALSE, log.p = TRUE)
    n <- length(out)
    neg <- rep_len(Q < 0, n)
    out[neg] <- stats::pgamma(u, shape = 1 / q^2, log.p = TRUE)[neg]
    zero <- rep_len(Q == 0, n)
    lognormal <- stats::pnorm(w, lower.tail = FALSE, log.p = TRUE)
    out[zero] <- rep_len(lognormal, n)[zero]
    out
  }
  -expm1(log_s(time + cycle_length) - log_s(time))
}

# The generalised F of Prentice 1975 in flexsurv's parametrisation (item
# 141): log T = mu + (sigma / delta) log F, F an F variable with 2 s1 and
# 2 s2 degrees of freedom, delta = sqrt(Q^2 + 2 P), s1 = 2 / (delta (delta +
# Q)) and s2 = 2 / (delta (delta - Q)), as in flexsurv's qgenf(). delta - Q
# (Q > 0) and delta + Q (Q < 0) are 2 P / (delta + |Q|), which keeps their
# digits where P is small.
.pex_genf_shapes <- function(Q, P) {
  delta <- sqrt(Q^2 + 2 * P)
  small <- 2 * P / (delta + abs(Q))
  plus <- ifelse(Q < 0, small, delta + Q)
  minus <- ifelse(Q > 0, small, delta - Q)
  list(delta = delta, s1 = 2 / (delta * plus), s2 = 2 / (delta * minus),
       log_ratio = log(minus) - log(plus))
}

# Log survival and log density of the generalised F: with r = log(s1 / s2) +
# delta (log t - mu) / sigma, B = plogis(r) is the beta(s1, s2) variable
# s1 F / (s1 F + s2) at t, so S = 1 - pbeta(plogis(r), s1, s2), taken as the
# lower tail of beta(s2, s1) at plogis(-r) where r > 0, and
# log f = log(delta / (sigma t)) + s1 r - (s1 + s2) log(1 + e^r) - lbeta(s1, s2).
.pex_genf_logS <- function(t, mu, sigma, Q, P) {
  n <- max(length(t), length(mu), length(sigma), length(Q), length(P))
  sh <- .pex_genf_shapes(rep_len(Q, n), rep_len(P, n))
  r <- sh$log_ratio + sh$delta * (log(rep_len(t, n)) - rep_len(mu, n)) / rep_len(sigma, n)
  out <- numeric(n)
  up <- !is.na(r) & r > 0
  out[up] <- stats::pbeta(stats::plogis(-r[up]), sh$s2[up], sh$s1[up], log.p = TRUE)
  out[!up] <- stats::pbeta(stats::plogis(r[!up]), sh$s1[!up], sh$s2[!up], lower.tail = FALSE,
                           log.p = TRUE)
  out
}

.pex_genf_logf <- function(t, mu, sigma, Q, P) {
  n <- max(length(t), length(mu), length(sigma), length(Q), length(P))
  t <- rep_len(t, n)
  sigma <- rep_len(sigma, n)
  sh <- .pex_genf_shapes(rep_len(Q, n), rep_len(P, n))
  r <- sh$log_ratio + sh$delta * (log(t) - rep_len(mu, n)) / sigma
  log(sh$delta / (sigma * t)) + sh$s1 * r - (sh$s1 + sh$s2) * .pex_log1pexp(r) -
    lbeta(sh$s1, sh$s2)
}

#' @rdname pex_survival
#' @export
tp_genf <- function(time, cycle_length, mu, sigma, Q, P) {
  time <- .pex_check_tp(time, cycle_length, "tp_genf")
  .pex_check_finite(mu, "mu", "tp_genf")
  .pex_check_positive(sigma, "sigma", "tp_genf")
  .pex_check_finite(Q, "Q", "tp_genf")
  .pex_check_positive(P, "P", "tp_genf")
  -expm1(.pex_genf_logS(time + cycle_length, mu, sigma, Q, P) -
           .pex_genf_logS(time, mu, sigma, Q, P))
}

# The Royston-Parmar spline of log time, as flexsurv builds it: with knots
# k_min < k_1 < ... < k_m < k_max on log time and x = log(time),
# s(x) = gamma0 + gamma1 * x + sum_j gamma_(j+1) * v_j(x), where
# v_j(x) = (x - k_j)_+^3 - l_j * (x - k_min)_+^3 - (1 - l_j) * (x - k_max)_+^3
# and l_j = (k_max - k_j) / (k_max - k_min). `gamma` and `knots` are vectors
# (one curve) or matrices with one row per value, recycled with `time`. At
# time 0, s is -Inf because gamma1 > 0, so that S(0) = 1 on every scale.
.pex_spline <- function(time, gamma, knots, fn) {
  if (!is.matrix(gamma)) gamma <- matrix(gamma, nrow = 1L)
  if (!is.matrix(knots)) knots <- matrix(knots, nrow = 1L)
  .pex_check_finite(gamma, "gamma", fn)
  .pex_check_finite(knots, "knots", fn)
  k <- ncol(knots)
  if (ncol(gamma) < 2L || k < 2L) {
    stop(fn, "(): 'gamma' and 'knots' need at least two values each.", call. = FALSE)
  }
  if (ncol(gamma) != k) {
    stop(fn, "(): 'gamma' and 'knots' need the same number of values (", ncol(gamma),
         " and ", k, ").", call. = FALSE)
  }
  if (any(knots[, -1L] <= knots[, -k])) {
    stop(fn, "(): 'knots' must increase.", call. = FALSE)
  }
  if (any(gamma[, 2L] <= 0)) {
    stop(fn, "(): gamma1, the second value of 'gamma', must be above 0 for the curve ",
         "to start at 1, but ", format(gamma[which(gamma[, 2L] <= 0)[1L], 2L]),
         " was given.", call. = FALSE)
  }
  lens <- c(length(time), nrow(gamma), nrow(knots))
  if (any(lens == 0L)) return(numeric(0))
  n <- max(lens)
  if (any(n %% lens != 0L)) {
    stop(fn, "(): the lengths of 'time' (", lens[1L], ") and of the rows of 'gamma' (",
         lens[2L], ") and 'knots' (", lens[3L], ") do not match.", call. = FALSE)
  }
  # A column, as one number when it is the same for every value.
  column <- function(m, j) if (nrow(m) == 1L) m[1L, j] else rep_len(m[, j], n)
  cube <- function(z) pmax(z, 0)^3
  x <- rep_len(log(time), n)
  k_min <- column(knots, 1L)
  k_max <- column(knots, k)
  cube_min <- cube(x - k_min)
  cube_max <- cube(x - k_max)
  s <- column(gamma, 1L) + column(gamma, 2L) * x
  for (j in seq_len(k - 2L)) {
    k_j <- column(knots, j + 1L)
    l_j <- (k_max - k_j) / (k_max - k_min)
    s <- s + column(gamma, j + 2L) * (cube(x - k_j) - l_j * cube_min - (1 - l_j) * cube_max)
  }
  s
}

#' @rdname pex_survival
#' @export
tp_weibull_prob <- function(time, cycle_length, p, period, shape) {
  time <- .pex_check_tp(time, cycle_length, "tp_weibull_prob")
  scale <- .pex_weibull_prob_scale(p, period, shape, "tp_weibull_prob")
  tp_weibull(time, cycle_length, shape, scale)
}

# The scale of the Weibull with `shape` whose probability over `period` is p
# (item 212).
.pex_weibull_prob_scale <- function(p, period, shape, fn) {
  .pex_check_num(p, "p", fn, lower = 0, upper = 1, lower_open = TRUE, upper_open = TRUE)
  .pex_check_positive(period, "period", fn)
  .pex_check_positive(shape, "shape", fn)
  period / (-log1p(-p))^(1 / shape)
}

#' @rdname pex_survival
#' @export
tp_polyweibull <- function(time, cycle_length, shape1, scale1, shape2, scale2) {
  time <- .pex_check_tp(time, cycle_length, "tp_polyweibull")
  .pex_check_positive(shape1, "shape1", "tp_polyweibull")
  .pex_check_positive(scale1, "scale1", "tp_polyweibull")
  .pex_check_positive(shape2, "shape2", "tp_polyweibull")
  .pex_check_positive(scale2, "scale2", "tp_polyweibull")
  log_s <- function(t) -(t / scale1)^shape1 - (t / scale2)^shape2
  -expm1(log_s(time + cycle_length) - log_s(time))
}

#' @rdname pex_survival
#' @export
tp_spline <- function(time, cycle_length, gamma, knots) {
  time <- .pex_check_tp(time, cycle_length, "tp_spline")
  log_s <- function(t) -exp(.pex_spline(t, gamma, knots, "tp_spline"))
  -expm1(log_s(time + cycle_length) - log_s(time))
}

#' @rdname pex_survival
#' @export
tp_spline_odds <- function(time, cycle_length, gamma, knots) {
  time <- .pex_check_tp(time, cycle_length, "tp_spline_odds")
  # -log(1 + exp(s)), written so that a large s does not overflow.
  log_s <- function(t) {
    s <- .pex_spline(t, gamma, knots, "tp_spline_odds")
    -(pmax(s, 0) + log1p(exp(-abs(s))))
  }
  -expm1(log_s(time + cycle_length) - log_s(time))
}

#' @rdname pex_survival
#' @export
tp_spline_normal <- function(time, cycle_length, gamma, knots) {
  time <- .pex_check_tp(time, cycle_length, "tp_spline_normal")
  log_s <- function(t) {
    stats::pnorm(.pex_spline(t, gamma, knots, "tp_spline_normal"), lower.tail = FALSE,
                 log.p = TRUE)
  }
  -expm1(log_s(time + cycle_length) - log_s(time))
}

.pex_check_time <- function(time, fn) {
  .pex_check_num(time, "time", fn, lower = 0, upper_open = TRUE)
}

#' @rdname pex_survival
#' @export
surv_exponential <- function(time, rate) {
  time <- .pex_check_time(time, "surv_exponential")
  rate <- .pex_check_num(rate, "rate", "surv_exponential", lower = 0, upper_open = TRUE)
  exp(-rate * time)
}

#' @rdname pex_survival
#' @export
surv_weibull <- function(time, shape, scale) {
  time <- .pex_check_time(time, "surv_weibull")
  .pex_check_positive(shape, "shape", "surv_weibull")
  .pex_check_positive(scale, "scale", "surv_weibull")
  exp(-(time / scale)^shape)
}

#' @rdname pex_survival
#' @export
surv_weibull_ph <- function(time, shape, scale) {
  time <- .pex_check_time(time, "surv_weibull_ph")
  .pex_check_positive(shape, "shape", "surv_weibull_ph")
  .pex_check_positive(scale, "scale", "surv_weibull_ph")
  exp(-scale * time^shape)
}

#' @rdname pex_survival
#' @export
surv_gompertz <- function(time, shape, rate) {
  time <- .pex_check_time(time, "surv_gompertz")
  .pex_check_finite(shape, "shape", "surv_gompertz")
  .pex_check_positive(rate, "rate", "surv_gompertz")
  # The cumulative hazard (rate / shape) * (exp(shape * t) - 1) is
  # rate * t * g(shape * t) with g(x) = (exp(x) - 1) / x and g(0) = 1.
  x <- shape * time
  g <- expm1(x) / x
  g[x == 0] <- 1
  exp(-rate * time * g)
}

#' @rdname pex_survival
#' @export
surv_loglogistic <- function(time, shape, scale) {
  time <- .pex_check_time(time, "surv_loglogistic")
  .pex_check_positive(shape, "shape", "surv_loglogistic")
  .pex_check_positive(scale, "scale", "surv_loglogistic")
  1 / (1 + (time / scale)^shape)
}

#' @rdname pex_survival
#' @export
surv_lognormal <- function(time, meanlog, sdlog) {
  time <- .pex_check_time(time, "surv_lognormal")
  .pex_check_finite(meanlog, "meanlog", "surv_lognormal")
  .pex_check_positive(sdlog, "sdlog", "surv_lognormal")
  stats::pnorm((log(time) - meanlog) / sdlog, lower.tail = FALSE)
}

#' @rdname pex_survival
#' @export
surv_gamma <- function(time, shape, rate) {
  time <- .pex_check_time(time, "surv_gamma")
  .pex_check_positive(shape, "shape", "surv_gamma")
  .pex_check_positive(rate, "rate", "surv_gamma")
  stats::pgamma(time, shape = shape, rate = rate, lower.tail = FALSE)
}

#' @rdname pex_survival
#' @export
surv_gengamma <- function(time, mu, sigma, Q) {
  time <- .pex_check_time(time, "surv_gengamma")
  .pex_check_finite(mu, "mu", "surv_gengamma")
  .pex_check_positive(sigma, "sigma", "surv_gengamma")
  .pex_check_finite(Q, "Q", "surv_gengamma")
  # As in tp_gengamma(): an upper gamma tail for Q > 0, a lower one for Q < 0,
  # the lognormal for Q = 0.
  q <- Q
  q[Q == 0] <- 1
  w <- (log(time) - mu) / sigma
  u <- exp(q * w) / q^2
  out <- stats::pgamma(u, shape = 1 / q^2, lower.tail = FALSE)
  n <- length(out)
  neg <- rep_len(Q < 0, n)
  out[neg] <- stats::pgamma(u, shape = 1 / q^2)[neg]
  zero <- rep_len(Q == 0, n)
  out[zero] <- rep_len(stats::pnorm(w, lower.tail = FALSE), n)[zero]
  out
}

#' @rdname pex_survival
#' @export
surv_genf <- function(time, mu, sigma, Q, P) {
  time <- .pex_check_time(time, "surv_genf")
  .pex_check_finite(mu, "mu", "surv_genf")
  .pex_check_positive(sigma, "sigma", "surv_genf")
  .pex_check_finite(Q, "Q", "surv_genf")
  .pex_check_positive(P, "P", "surv_genf")
  exp(.pex_genf_logS(time, mu, sigma, Q, P))
}

# The cumulative hazard of a piecewise exponential curve (D269): the rates
# hold from each time in `cuts` (the first 0) to the next, the last for ever.
# `cuts` and `rates` are vectors (one curve) or matrices with one row per
# value, as c() gives them, recycled with `time`.
.pex_pwexp_cumhaz <- function(time, cuts, rates, fn) {
  if (!is.matrix(cuts)) cuts <- matrix(cuts, nrow = 1L)
  if (!is.matrix(rates)) rates <- matrix(rates, nrow = 1L)
  .pex_check_finite(cuts, "cuts", fn)
  .pex_check_finite(rates, "rates", fn)
  k <- ncol(cuts)
  if (ncol(rates) != k) {
    stop(fn, "(): 'cuts' and 'rates' need the same number of values (", k, " and ",
         ncol(rates), ").", call. = FALSE)
  }
  if (any(cuts[, 1L] != 0) || (k > 1L && any(cuts[, -1L] <= cuts[, -k]))) {
    stop(fn, "(): 'cuts' must start at 0 and increase.", call. = FALSE)
  }
  if (any(rates < 0)) stop(fn, "(): the 'rates' must be 0 or more.", call. = FALSE)
  lens <- c(length(time), nrow(cuts), nrow(rates))
  if (any(lens == 0L)) return(numeric(0))
  n <- max(lens)
  if (any(n %% lens != 0L)) {
    stop(fn, "(): the lengths of 'time' and of the rows of 'cuts' and 'rates' do not match.",
         call. = FALSE)
  }
  column <- function(m, j) if (nrow(m) == 1L) m[1L, j] else rep_len(m[, j], n)
  t <- rep_len(time, n)
  h <- numeric(n)
  for (j in seq_len(k)) {
    end <- if (j < k) column(cuts, j + 1L) else Inf
    h <- h + column(rates, j) * pmax(pmin(t, end) - column(cuts, j), 0)
  }
  h
}

#' @rdname pex_survival
#' @param cuts,rates For a piecewise exponential curve (D269): the times at
#'   which each constant hazard starts, the first 0, and the hazards, both as
#'   `c()` of the same number of values.
#' @export
tp_pwexp <- function(time, cycle_length, cuts, rates) {
  time <- .pex_check_tp(time, cycle_length, "tp_pwexp")
  -expm1(-(.pex_pwexp_cumhaz(time + cycle_length, cuts, rates, "tp_pwexp") -
             .pex_pwexp_cumhaz(time, cuts, rates, "tp_pwexp")))
}

#' @rdname pex_survival
#' @export
surv_pwexp <- function(time, cuts, rates) {
  time <- .pex_check_time(time, "surv_pwexp")
  exp(-.pex_pwexp_cumhaz(time, cuts, rates, "surv_pwexp"))
}

# The cumulative hazard of a fractional polynomial curve (item 159) from
# `from` to `to`: log h(u) = b0 + b1 f(u, p1) + b2 g(u), with f(u, p) = u^p,
# or log(u) for p = 0, and g(u) = f(u, p2), or f(u, p1) log(u) for a repeated
# power. The hazard is summed at the middles of equal steps of at most `step`,
# as fractional polynomial network meta-analyses derive survival (Jansen
# 2011). The coefficients are recycled with the times; the powers are numbers.
.pex_fp_cumhaz <- function(from, to, b0, b1, b2, p1, p2, step, fn) {
  .pex_check_finite(b0, "b0", fn)
  .pex_check_finite(b1, "b1", fn)
  .pex_check_finite(b2, "b2", fn)
  for (p in list(p1 = p1, p2 = p2, step = step)) {
    if (!is.numeric(p) || length(p) != 1L || !is.finite(p)) {
      stop(fn, "(): the powers and 'step' must be single numbers.", call. = FALSE)
    }
  }
  if (step <= 0) stop(fn, "(): 'step' must be above 0.", call. = FALSE)
  lens <- c(length(from), length(to), length(b0), length(b1), length(b2))
  if (any(lens == 0L)) return(numeric(0))
  n <- max(lens)
  from <- rep_len(from, n)
  width <- rep_len(to, n) - from
  b0 <- rep_len(b0, n)
  b1 <- rep_len(b1, n)
  b2 <- rep_len(b2, n)
  basis <- function(u, p) if (p == 0) log(u) else u^p
  steps <- pmax(1, ceiling(width / step - 1e-9))
  out <- numeric(n)
  for (k in unique(steps[width > 0])) {
    i <- which(steps == k & width > 0)
    dt <- width[i] / k
    u <- from[i] + outer(dt, seq_len(k) - 0.5)
    second <- if (p2 == p1) basis(u, p1) * log(u) else basis(u, p2)
    out[i] <- rowSums(exp(b0[i] + b1[i] * basis(u, p1) + b2[i] * second)) * dt
  }
  out
}

#' @rdname pex_survival
#' @param b0,b1,b2 Coefficients of a fractional polynomial curve's log hazard
#'   (any numbers; `b2 = 0` for a first-order curve).
#' @param p1,p2 Its powers, numbers such as -2, -1, -0.5, 0 (the logarithm),
#'   0.5, 1, 2 or 3; `p2` equal to `p1` is a repeated power.
#' @param step Longest step of the sum of a fractional polynomial curve's
#'   hazard, in the curve's unit of time.
#' @export
tp_fp <- function(time, cycle_length, b0, b1, b2 = 0, p1, p2 = p1, step = 1) {
  time <- .pex_check_tp(time, cycle_length, "tp_fp")
  -expm1(-.pex_fp_cumhaz(time, time + cycle_length, b0, b1, b2, p1, p2, step, "tp_fp"))
}

#' @rdname pex_survival
#' @export
surv_fp <- function(time, b0, b1, b2 = 0, p1, p2 = p1, step = 1) {
  time <- .pex_check_time(time, "surv_fp")
  exp(-.pex_fp_cumhaz(0, time, b0, b1, b2, p1, p2, step, "surv_fp"))
}

#' @rdname pex_survival
#' @export
surv_weibull_prob <- function(time, p, period, shape) {
  time <- .pex_check_time(time, "surv_weibull_prob")
  surv_weibull(time, shape, .pex_weibull_prob_scale(p, period, shape, "surv_weibull_prob"))
}

#' @rdname pex_survival
#' @export
surv_polyweibull <- function(time, shape1, scale1, shape2, scale2) {
  time <- .pex_check_time(time, "surv_polyweibull")
  .pex_check_positive(shape1, "shape1", "surv_polyweibull")
  .pex_check_positive(scale1, "scale1", "surv_polyweibull")
  .pex_check_positive(shape2, "shape2", "surv_polyweibull")
  .pex_check_positive(scale2, "scale2", "surv_polyweibull")
  exp(-(time / scale1)^shape1 - (time / scale2)^shape2)
}

#' @rdname pex_survival
#' @export
surv_spline <- function(time, gamma, knots) {
  time <- .pex_check_time(time, "surv_spline")
  exp(-exp(.pex_spline(time, gamma, knots, "surv_spline")))
}

#' @rdname pex_survival
#' @export
surv_spline_odds <- function(time, gamma, knots) {
  time <- .pex_check_time(time, "surv_spline_odds")
  1 / (1 + exp(.pex_spline(time, gamma, knots, "surv_spline_odds")))
}

#' @rdname pex_survival
#' @export
surv_spline_normal <- function(time, gamma, knots) {
  time <- .pex_check_time(time, "surv_spline_normal")
  stats::pnorm(.pex_spline(time, gamma, knots, "surv_spline_normal"), lower.tail = FALSE)
}

# Sandbox internals -------------------------------------------------------------

# Elementwise ifelse(): unlike base::ifelse(), the result always has the length
# of the longest argument, so a scalar test (e.g. `cycle <= 2`) combined with
# PSA vectors keeps one value per run. Shorter arguments must divide the
# longest one (one value per run recycled over a block of cycles).
.pex_ifelse <- function(test, yes, no) {
  lens <- c(length(test), length(yes), length(no))
  n <- max(lens)
  if (any(lens == 0L) || any(n %% lens != 0L)) {
    stop("ifelse(): arguments have incompatible lengths.", call. = FALSE)
  }
  test <- rep_len(as.logical(test), n)
  out <- rep_len(as.numeric(no), n)
  sel <- which(test)
  out[sel] <- rep_len(as.numeric(yes), n)[sel]
  out[is.na(test)] <- NA_real_
  out
}

# c() in formulas groups the coefficients or the knots of a spline curve, and
# nothing else (.pex_check_ast()). Each element is one value per run, or per
# run and cycle; the result has one row per value and one column per element,
# so that each run keeps its own coefficients.
.pex_formula_c <- function(...) {
  x <- list(...)
  len <- lengths(x)
  n <- max(len)
  if (any(n %% len != 0L)) {
    stop("c(): the values have incompatible lengths.", call. = FALSE)
  }
  matrix(unlist(lapply(x, rep_len, length.out = n), use.names = FALSE), nrow = n)
}

.pex_table <- function(x, y, name = "table", by = NULL) {
  # A second key (item 195): each of its values has a table of its own.
  by <- suppressWarnings(as.numeric(by))
  if (length(by) > 0L && !all(is.na(by))) {
    if (length(by) != length(x) || !all(is.finite(by))) {
      stop("Table '", name, "': give the second key (by) in every row, or in none.",
           call. = FALSE)
    }
    groups <- sort(unique(by))
    parts <- lapply(groups, \(g) .pex_table(x[by == g], y[by == g], paste0(name, " (by ", g, ")")))
    return(structure(list(name = name, by = groups, parts = parts), class = "pex_table"))
  }
  x <- suppressWarnings(as.numeric(x))
  y <- suppressWarnings(as.numeric(y))
  if (length(x) == 0L || length(x) != length(y)) {
    stop("Table '", name, "' needs at least one row with a key and a value.",
         call. = FALSE)
  }
  if (any(!is.finite(x)) || any(!is.finite(y))) {
    stop("Table '", name, "': keys and values must be finite numbers.",
         call. = FALSE)
  }
  if (any(diff(x) <= 0)) {
    stop("Table '", name, "': keys must be strictly increasing.", call. = FALSE)
  }
  structure(list(name = name, x = x, y = y), class = "pex_table")
}

.pex_lookup <- function(table, x, by = NULL) {
  if (!inherits(table, "pex_table")) {
    stop("lookup(): the first argument must be a table name.", call. = FALSE)
  }
  if (!is.null(table$parts) || !is.null(by)) {
    return(.pex_lookup_by(table, x, by, .pex_lookup, "lookup"))
  }
  if (!is.numeric(x) || anyNA(x)) {
    stop("lookup(", table$name, "): the value to look up must be a number.",
         call. = FALSE)
  }
  idx <- findInterval(x, table$x)
  if (any(idx == 0L)) {
    stop("lookup(", table$name, "): value ", format(x[which(idx == 0L)[1L]]),
         " is below the first key (", format(table$x[1L]), ").", call. = FALSE)
  }
  table$y[idx]
}

# A table read between its keys by straight lines (item 94): below the first
# key is refused, as lookup() refuses it; beyond the last key, the last value.
.pex_lookup_linear <- function(table, x, by = NULL) {
  if (!inherits(table, "pex_table")) {
    stop("lookup_linear(): the first argument must be a table name.", call. = FALSE)
  }
  if (!is.null(table$parts) || !is.null(by)) {
    return(.pex_lookup_by(table, x, by, .pex_lookup_linear, "lookup_linear"))
  }
  if (!is.numeric(x) || anyNA(x)) {
    stop("lookup_linear(", table$name, "): the value to look up must be a number.",
         call. = FALSE)
  }
  if (any(x < table$x[1L])) {
    stop("lookup_linear(", table$name, "): value ", format(x[which(x < table$x[1L])[1L]]),
         " is below the first key (", format(table$x[1L]), ").", call. = FALSE)
  }
  if (length(table$x) == 1L) return(rep(table$y, length(x)))
  stats::approx(table$x, table$y, xout = x, rule = 2L, ties = "ordered")$y
}

# A table with a second key read at each value of `by` (item 195), by the
# lookup `fun` of the table of that value; `by` matches a key exactly.
.pex_lookup_by <- function(table, x, by, fun, fname) {
  if (is.null(table$parts)) {
    stop(fname, "(", table$name, "): the table has one key; leave out the third argument.",
         call. = FALSE)
  }
  if (is.null(by)) {
    stop(fname, "(", table$name, "): the table has a second key; give its value as the third ",
         "argument, such as ", fname, "(", table$name, ", age, sex).", call. = FALSE)
  }
  if (!is.numeric(by) || anyNA(by)) {
    stop(fname, "(", table$name, "): the second key must be a number.", call. = FALSE)
  }
  n <- max(length(x), length(by))
  x <- rep_len(x, n)
  by <- rep_len(by, n)
  k <- match(by, table$by)
  if (anyNA(k)) {
    stop(fname, "(", table$name, "): the second key has no value ", format(by[is.na(k)][1L]),
         "; its values are ", paste(format(table$by), collapse = ", "), ".", call. = FALSE)
  }
  out <- numeric(n)
  for (g in unique(k)) {
    w <- k == g
    out[w] <- fun(table$parts[[g]], x[w])
  }
  out
}

.pex_sandbox <- function() {
  env <- new.env(parent = emptyenv())
  base_funs <- c(.pex_operators,
                 setdiff(.pex_math_funs, c("min", "max", "ifelse")), .pex_special_funs)
  for (f in base_funs) assign(f, get(f, envir = baseenv()), envir = env)
  env$min <- pmin
  env$max <- pmax
  env$ifelse <- .pex_ifelse
  env$rate_to_prob <- rate_to_prob
  env$prob_to_rate <- prob_to_rate
  env$test_positive <- test_positive
  env$ppv <- ppv
  env$npv <- npv
  env$rescale_prob <- rescale_prob
  env$median_to_rate <- median_to_rate
  env$prob_to_odds <- prob_to_odds
  env$odds_to_prob <- odds_to_prob
  env$apply_hr <- apply_hr
  env$apply_rr <- apply_rr
  env$apply_or <- apply_or
  env$apply_or_surv <- apply_or_surv
  env$competing_prob <- competing_prob
  env$combine_prob <- combine_prob
  env$pick_value <- pick_value
  env$tp_weibull_prob <- tp_weibull_prob
  env$surv_weibull_prob <- surv_weibull_prob
  env$rescale_competing <- rescale_competing
  env$surv_blend <- surv_blend
  env$blend_weight <- blend_weight
  env$waning_hr <- .pex_waning_hr
  env$surv_from_tp <- .pex_surv_from_tp
  for (f in .pex_stats_funs) assign(f, getExportedValue("stats", f), envir = env)
  env$tp_exponential <- tp_exponential
  env$tp_weibull <- tp_weibull
  env$tp_weibull_ph <- tp_weibull_ph
  env$tp_gompertz <- tp_gompertz
  env$tp_loglogistic <- tp_loglogistic
  env$tp_lognormal <- tp_lognormal
  env$tp_gamma <- tp_gamma
  env$tp_gengamma <- tp_gengamma
  env$tp_genf <- tp_genf
  env$tp_polyweibull <- tp_polyweibull
  env$tp_spline <- tp_spline
  env$tp_spline_odds <- tp_spline_odds
  env$tp_spline_normal <- tp_spline_normal
  env$surv_exponential <- surv_exponential
  env$surv_weibull <- surv_weibull
  env$surv_weibull_ph <- surv_weibull_ph
  env$surv_gompertz <- surv_gompertz
  env$surv_loglogistic <- surv_loglogistic
  env$surv_lognormal <- surv_lognormal
  env$surv_gamma <- surv_gamma
  env$surv_gengamma <- surv_gengamma
  env$surv_genf <- surv_genf
  env$surv_polyweibull <- surv_polyweibull
  env$surv_spline <- surv_spline
  env$surv_spline_odds <- surv_spline_odds
  env$surv_spline_normal <- surv_spline_normal
  env$tp_pwexp <- tp_pwexp
  env$surv_pwexp <- surv_pwexp
  env$tp_fp <- tp_fp
  env$surv_fp <- surv_fp
  env$c <- .pex_formula_c
  env$lookup <- .pex_lookup
  env$lookup_linear <- .pex_lookup_linear
  lockEnvironment(env, bindings = TRUE)
  env
}

.pex_parse <- function(text, where) {
  if (!is.character(text) || length(text) != 1L || is.na(text)) {
    stop(where, ": the formula must be a single piece of text.", call. = FALSE)
  }
  if (!nzchar(trimws(text))) {
    stop(where, ": the formula is empty.", call. = FALSE)
  }
  if (nchar(text) > .pex_max_formula_chars) {
    stop(where, ": the formula is longer than ", .pex_max_formula_chars,
         " characters.", call. = FALSE)
  }
  exprs <- tryCatch(parse(text = text, keep.source = FALSE),
                    error = function(e) {
                      msg <- strsplit(conditionMessage(e), "\n", fixed = TRUE)[[1L]][1L]
                      msg <- sub("^<text>:[0-9]+:[0-9]+: ", "", msg)
                      stop(where, ": the formula cannot be read (", msg, ").",
                           call. = FALSE)
                    })
  if (length(exprs) != 1L) {
    stop(where, ": write exactly one formula (found ", length(exprs), ").",
         call. = FALSE)
  }
  # The checks walk a formula by recursion, which a long chain of operators
  # (p + p + ... + p) would overflow with an unclear message (D417).
  if (.pex_expr_depth(exprs[[1L]]) > .pex_max_formula_depth) {
    stop(where, ": the formula has more than ", .pex_max_formula_depth, " operations inside ",
         "one another, such as a long sum; split it with calculations or use sum().",
         call. = FALSE)
  }
  exprs[[1L]]
}

.pex_max_formula_depth <- 200L

# The depth of a formula, walked without recursion.
.pex_expr_depth <- function(e) {
  stack <- list(e)
  depths <- 1L
  best <- 0L
  while (length(stack) > 0L) {
    n <- length(stack)
    x <- stack[[n]]
    d <- depths[n]
    stack[[n]] <- NULL
    depths <- depths[-n]
    best <- max(best, d)
    if (is.call(x) && length(x) > 1L) {
      kids <- as.list(x)[-1L]
      kids <- kids[!vapply(kids, \(k) identical(k, quote(expr = )), logical(1))]
      stack <- c(stack, kids)
      depths <- c(depths, rep(d + 1L, length(kids)))
    }
  }
  best
}

# Renames names in formulas. R's own reading of each formula finds the names,
# so argument names (`to =`), quoted text and longer names that contain an old
# name are left alone, and so is the layout. `map` gives the new name of each
# old name; all are replaced at once, so two names can be swapped. A formula
# that cannot be read is returned unchanged.
#
# With `event_calls`, the names of `map` are events, which a formula also
# names in quotes in get_event() and has_event(): those are renamed too.
.pex_rename_symbols <- function(text, map, event_calls = FALSE) {
  .pex_rename_tokens(text, function(pd) {
    hit <- pd[pd$token == "SYMBOL" & pd$text %in% names(map), , drop = FALSE]
    found <- list(tokens = hit, new = unname(map[hit$text]))
    if (event_calls) found <- .pex_rename_texts(found, .pex_pd_event_texts(pd), map)
    found
  })
}

# Renames the strategies of `map` (old names as names, new names as values)
# where a formula compares `strategy` with them in quotes, keeping the rest
# of the text as it is.
.pex_rename_strategy_strings <- function(text, map) {
  .pex_rename_tokens(text, function(pd) {
    .pex_rename_texts(list(tokens = pd[0L, ], new = character()),
                      .pex_pd_strategy_texts(pd), map)
  })
}

# Replaces tokens of each formula: `find(pd)` takes the formula's parse data
# and gives the tokens to replace (rows of the parse data) and their new
# texts. Formulas that cannot be read stay as they are.
.pex_rename_tokens <- function(text, find) {
  out <- text
  for (i in which(!is.na(text) & nzchar(text))) {
    # R's parse data counts a tab as several columns; a space keeps every
    # position and the meaning.
    plain <- gsub("[\t\r]", " ", text[i])
    pd <- tryCatch(utils::getParseData(parse(text = plain, keep.source = TRUE)),
                   error = function(e) NULL)
    if (is.null(pd)) next
    found <- find(pd)
    hit <- found$tokens
    if (nrow(hit) == 0L) next
    newlines <- gregexpr("\n", plain, fixed = TRUE)[[1L]]
    line_start <- c(0L, newlines[newlines > 0L])
    start <- line_start[hit$line1] + hit$col1
    s <- text[i]
    # From the last token to the first, so the earlier positions stay valid.
    for (k in order(start, decreasing = TRUE)) {
      s <- paste0(substr(s, 1L, start[k] - 1L), found$new[k],
                  substr(s, start[k] + nchar(hit$text[k]), nchar(s)))
    }
    out[i] <- s
  }
  out
}

# Adds to `found` the text tokens `texts` whose value is a name of `map`,
# with the new name in the same quotes. A raw string is left alone.
.pex_rename_texts <- function(found, texts, map) {
  quote <- substr(texts$text, 1L, 1L)
  value <- vapply(texts$text, \(t) as.character(parse(text = t)[[1L]]), "", USE.NAMES = FALSE)
  keep <- quote %in% c("\"", "'") & value %in% names(map)
  q <- quote[keep]
  name <- unname(map[value[keep]])
  escaped <- vapply(seq_along(name), function(j) {
    gsub(q[j], paste0("\\", q[j]), gsub("\\", "\\\\", name[j], fixed = TRUE), fixed = TRUE)
  }, "")
  list(tokens = rbind(found$tokens, texts[keep, , drop = FALSE]),
       new = c(found$new, paste0(q, escaped, q)))
}

# The rows of parse data `pd` directly under the expression `id`, in the
# order they are written.
.pex_pd_children <- function(pd, id) {
  ch <- pd[pd$parent == id, , drop = FALSE]
  ch[order(ch$line1, ch$col1), , drop = FALSE]
}

# Whether the expression `id` is the symbol `name` and nothing else.
.pex_pd_is_symbol <- function(pd, id, name) {
  ch <- .pex_pd_children(pd, id)
  nrow(ch) == 1L && ch$token == "SYMBOL" && ch$text == name
}

# The function the expression `id` calls by name ("" if it is not such a
# call).
.pex_pd_call_name <- function(pd, id) {
  ch <- .pex_pd_children(pd, id)
  if (nrow(ch) < 3L || ch$token[1L] != "expr" || ch$token[2L] != "'('") return("")
  fn <- .pex_pd_children(pd, ch$id[1L])
  if (nrow(fn) == 1L && fn$token == "SYMBOL_FUNCTION_CALL") fn$text else ""
}

# The expression that holds the expression `id` (0 at the top).
.pex_pd_parent <- function(pd, id) pd$parent[pd$id == id]

# The text tokens that name an event: the first argument of get_event() and
# has_event().
.pex_pd_event_texts <- function(pd) {
  str <- which(pd$token == "STR_CONST")
  keep <- vapply(str, function(k) {
    arg <- pd$parent[k]
    call <- .pex_pd_parent(pd, arg)
    if (call == 0L || !.pex_pd_call_name(pd, call) %in% c("get_event", "has_event")) {
      return(FALSE)
    }
    ch <- .pex_pd_children(pd, call)
    args <- ch$id[ch$token == "expr"][-1L]
    length(args) >= 1L && args[1L] == arg
  }, logical(1))
  pd[str[keep], , drop = FALSE]
}

# The text tokens a formula compares with `strategy`: in strategy == "A",
# "A" != strategy, strategy %in% "A" and strategy %in% c("A", "B").
.pex_pd_strategy_texts <- function(pd) {
  str <- which(pd$token == "STR_CONST")
  keep <- vapply(str, function(k) {
    arg <- pd$parent[k]
    up <- .pex_pd_parent(pd, arg)
    if (up != 0L && .pex_pd_call_name(pd, up) == "c") {
      arg <- up
      up <- .pex_pd_parent(pd, arg)
    }
    if (up == 0L) return(FALSE)
    ch <- .pex_pd_children(pd, up)
    if (nrow(ch) != 3L || !arg %in% ch$id[c(1L, 3L)]) return(FALSE)
    op <- ch$text[2L]
    if (op %in% c("==", "!=")) {
      return(.pex_pd_is_symbol(pd, setdiff(ch$id[c(1L, 3L)], arg), "strategy"))
    }
    op == "%in%" && ch$id[3L] == arg && .pex_pd_is_symbol(pd, ch$id[1L], "strategy")
  }, logical(1))
  pd[str[keep], , drop = FALSE]
}

# `curve` is TRUE for the curves of a partitioned survival model, the only
# formulas that can use surv_from_tp() (D129).
.pex_check_ast <- function(expr, symbols, tables, where, curve = FALSE) {
  allowed_calls <- c(.pex_operators, .pex_math_funs, .pex_special_funs, .pex_stats_funs,
                     .pex_he_funs)
  fail <- function(...) stop(where, ": ", ..., call. = FALSE)
  walk <- function(e) {
    if (is.numeric(e)) {
      if (length(e) != 1L || !is.finite(e)) fail("numbers must be finite.")
    } else if (is.logical(e)) {
      if (length(e) != 1L || is.na(e)) fail("NA is not allowed.")
    } else if (is.symbol(e)) {
      nm <- as.character(e)
      if (nm %in% tables) {
        fail("table '", nm, "' can only be used inside lookup() or lookup_linear(), ",
             "e.g. lookup(", nm, ", age).")
      }
      if (!nm %in% symbols) fail("unknown name '", nm, "'.")
    } else if (is.call(e)) {
      fn <- e[[1L]]
      if (!is.symbol(fn)) fail("this kind of expression is not allowed.")
      fname <- as.character(fn)
      if (!fname %in% allowed_calls) {
        fail("'", fname, "' is not allowed in formulas. See the formula ",
             "reference for the functions you can use.")
      }
      if (any(as.character(e)[-1L] == "")) fail("a function argument is missing.")
      args <- as.list(e)[-1L]
      if (fname %in% c("lookup", "lookup_linear")) {
        # A table with a second key takes its value third (item 195).
        if (!length(args) %in% 2:3 || !is.symbol(args[[1L]]) || !is.null(names(args))) {
          fail(fname, "() needs a table name and a value, e.g. ", fname, "(my_table, age), ",
               "and for a table with a second key its value, e.g. ", fname,
               "(my_table, age, sex).")
        }
        if (!as.character(args[[1L]]) %in% tables) {
          fail("unknown table '", as.character(args[[1L]]), "' in ", fname, "().")
        }
        walk(args[[2L]])
        if (length(args) == 3L) walk(args[[3L]])
      } else if (fname %in% names(.pex_vector_args)) {
        # A spline's coefficients and knots, or a piecewise curve's times and
        # rates (D269), each as c() of two or more formulas, the same number in
        # both.
        m <- tryCatch(as.list(match.call(get(fname, mode = "function"), e))[-1L],
                      error = function(err) NULL)
        if (is.null(m)) fail(fname, "(): an argument is unknown, extra or given twice.")
        vec <- .pex_vector_args[[fname]]
        examples <- c(gamma = "c(gamma0, gamma1, gamma2)", knots = "c(-1.2, 0.5, 2.1)",
                      cuts = "c(0, 1, 3)", rates = "c(rate1, rate2, rate3)")
        for (nm in vec) {
          a <- m[[nm]]
          if (!is.call(a) || !identical(a[[1L]], as.name("c")) || length(a) < 3L) {
            fail(fname, "(): write '", nm, "' as c() of at least two values, e.g. ",
                 examples[[nm]], ".")
          }
          if (any(as.character(a)[-1L] == "")) fail("a function argument is missing.")
        }
        if (length(m[[vec[1L]]]) != length(m[[vec[2L]]])) {
          fail(fname, "(): '", vec[1L], "' and '", vec[2L], "' need the same number of values (",
               length(m[[vec[1L]]]) - 1L, " and ", length(m[[vec[2L]]]) - 1L, ").")
        }
        for (nm in names(m)) {
          values <- if (nm %in% vec) as.list(m[[nm]])[-1L] else list(m[[nm]])
          for (a in values) walk(a)
        }
      } else if (fname %in% .pex_stats_funs) {
        f <- getExportedValue("stats", fname)
        m <- tryCatch(as.list(match.call(f, e))[-1L], error = function(err) NULL)
        if (is.null(m)) fail(fname, "(): an argument is unknown, extra or given twice.")
        needed <- names(Filter(\(v) identical(v, quote(expr = )), formals(f)))
        if (any(!needed %in% names(m))) {
          fail(fname, "() needs its argument '", setdiff(needed, names(m))[1L], "'.")
        }
        for (nm in names(m)) {
          if (nm %in% .pex_stats_flags) {
            if (!(is.logical(m[[nm]]) && length(m[[nm]]) == 1L && !is.na(m[[nm]]))) {
              fail(fname, "(): ", nm, " must be TRUE or FALSE, as written.")
            }
          } else {
            walk(m[[nm]])
          }
        }
      } else if (fname == "waning_hr") {
        # Four values, and a type in quotes, the only text formulas take.
        m <- tryCatch(as.list(match.call(.pex_waning_hr, e))[-1L], error = \(err) NULL)
        if (is.null(m)) fail("waning_hr(): an argument is unknown, extra or given twice.")
        values <- c("base_hr", "time_on_tx", "start", "duration")
        for (nm in values) {
          if (is.null(m[[nm]])) fail("waning_hr() needs its argument '", nm, "'.")
        }
        type <- m[["type"]]
        if (!is.null(type) &&
            !(is.character(type) && length(type) == 1L && type %in% .pex_waning_types)) {
          fail('waning_hr(): type must be "linear", "exponential" or "instant", in quotes.')
        }
        for (nm in values) walk(m[[nm]])
      } else if (fname == "surv_from_tp") {
        if (!curve) fail(.pex_surv_from_tp_only)
        if (length(args) != 1L || !(is.null(names(args)) || identical(names(args), "p"))) {
          fail("surv_from_tp() takes one value, the probability of leaving the curve in a ",
               "cycle, such as surv_from_tp(tp_weibull(time, cycle_length, shape, scale)).")
        }
        if ("surv_from_tp" %in% all.names(args[[1L]])) {
          fail("surv_from_tp() cannot hold another surv_from_tp().")
        }
        walk(args[[1L]])
      } else if (fname %in% c("competing_prob", "rescale_competing")) {
        # The ways out unnamed (the first can be named prob), two or more;
        # rescale_competing()'s periods by name and `alone` as TRUE or FALSE.
        fun <- if (fname == "competing_prob") competing_prob else rescale_competing
        m <- tryCatch(as.list(match.call(fun, e))[-1L], error = \(err) NULL)
        if (is.null(m)) fail(fname, "(): an argument is unknown, extra or given twice.")
        nms <- names(m) %||% rep("", length(m))
        named <- c("from", "to", "alone")
        if (fname == "competing_prob" && any(nms %in% named)) {
          fail("competing_prob() takes probabilities only; for the shares of a period, use ",
               "rescale_competing(..., from = , to = ).")
        }
        if (!all(nms %in% c("", "prob", named))) {
          fail(fname, "(): an argument is unknown, extra or given twice.")
        }
        if (fname == "rescale_competing" && !all(c("from", "to") %in% nms)) {
          fail("rescale_competing(): give the periods by name, as in ",
               "rescale_competing(0.74, 0.19, from = 3, to = 1).")
        }
        if (sum(nms %in% c("", "prob")) < 2L) {
          if (fname == "competing_prob") {
            fail("competing_prob() needs the probabilities of two or more ways out: the way's ",
                 "own first, then the others'.")
          }
          fail("rescale_competing() needs the shares of two or more ways out: the way's own ",
               "first, then the others' (for one way, use rescale_prob()).")
        }
        alone <- m[["alone"]]
        if (!is.null(alone) && !(is.logical(alone) && length(alone) == 1L && !is.na(alone))) {
          fail("rescale_competing(): 'alone' must be TRUE or FALSE, written as such.")
        }
        for (a in m) walk(a)
      } else {
        for (a in args) walk(a)
      }
    } else {
      fail("text values and other constants are not allowed.")
    }
    invisible(NULL)
  }
  walk(expr)
  invisible(TRUE)
}

# The times of the formulas while pex_profile() runs (item 242).
.pex_timer <- new.env(parent = emptyenv())

# Evaluates a checked formula for `n` values (runs, or runs x cycles in a block
# or a tunnel, ordered run-fastest). A shorter result with a whole number of
# values per run (`n_runs`), such as one value per run, or per run and cycle of
# a block in a tunnel, is recycled over the rest. `run_labels` is NULL, a
# character vector or a function of the index, used only to describe a failing
# value.
.pex_eval <- function(expr, env, n, where, run_labels = NULL, n_runs = n) {
  # pex_profile() times each formula (item 242); otherwise one test.
  timing <- isTRUE(.pex_timer$on)
  if (timing) started <- proc.time()[["elapsed"]]
  val <- tryCatch(
    withCallingHandlers(eval(expr, env), warning = .pex_muffle_warning),
    error = function(e) stop(where, ": ", conditionMessage(e), call. = FALSE)
  )
  if (timing) {
    .pex_timer$seconds[[where]] <- (.pex_timer$seconds[[where]] %||% 0) +
      proc.time()[["elapsed"]] - started
    .pex_timer$calls[[where]] <- (.pex_timer$calls[[where]] %||% 0L) + 1L
  }
  if (is.logical(val)) storage.mode(val) <- "double"
  if (!is.numeric(val)) {
    stop(where, ": the formula did not return a number.", call. = FALSE)
  }
  len <- length(val)
  if (len != n) {
    if (len == 1L) {
      val <- rep.int(val, n)
    } else if (len > 0L && len %% n_runs == 0L && n %% len == 0L) {
      val <- rep.int(val, n %/% len)
    } else {
      stop(where, ": the formula returned a result of length ", len,
           "; expected length 1 or ", n, ".", call. = FALSE)
    }
  }
  if (!all(is.finite(val))) {
    i <- which(!is.finite(val))[1L]
    stop(where, ": the result is not a finite number (", format(val[i]),
         ") for ", .pex_label_fun(run_labels)(i), ".", call. = FALSE)
  }
  attributes(val) <- NULL
  as.double(val)
}

# The values that a base case's formulas see in the cycles `cycles`: every
# parameter at its base value, the tables, the time (one value per cycle;
# cycle_in_state and time_in_state as cycle and time, as for someone in the
# state from the start, unless `in_state` gives the cycle in the state; none
# in a tree) and the calculations, in their order. A calculation that cannot
# be computed is left out.
.pex_base_env <- function(model, cycles = 1L, values = NULL, in_state = NULL) {
  par <- model$parameters$name
  calc <- model$calculations$name
  env <- new.env(parent = .pex_sandbox())
  scale <- .pex_par_scale(model)
  for (k in seq_along(par)) {
    # `values` gives some parameters vectors of values, such as a PSA's
    # samples (item 173).
    v <- if (par[k] %in% names(values)) values[[par[k]]] else
      suppressWarnings(as.numeric(model$parameters$value[k]))
    if (par[k] %in% names(scale)) v <- v * scale[[par[k]]]
    assign(par[k], v, envir = env)
  }
  if (!identical(model$type, "decision_tree")) {
    h <- model$settings$cycle_length %||% 1
    time <- (cycles - 1) * h
    # Cycles that change length (item 137): each cycle's start and length.
    if (is.list(model$settings) && .pex_varying_cycles(model$settings)) {
      ct <- .pex_cycle_times(model$settings)
      inside <- cycles >= 1 & cycles < length(ct)
      time[inside] <- ct[cycles[inside]]
      h <- rep(h, length(cycles))
      h[inside] <- diff(ct)[cycles[inside]]
    }
    assign("cycle", cycles, envir = env)
    assign("time", time, envir = env)
    assign("cycle_length", h, envir = env)
    assign("cycle_in_state", cycles, envir = env)
    assign("time_in_state", time, envir = env)
    # The cycle in the state chosen (item 244), counted as cycles are.
    if (!is.null(in_state)) {
      assign("cycle_in_state", in_state, envir = env)
      assign("time_in_state", get("time", envir = .pex_base_env(model, in_state)),
             envir = env)
    }
  }
  for (nm in unique(model$tables$name)) {
    rows <- model$tables$name == nm
    tb <- tryCatch(.pex_table(model$tables$x[rows], model$tables$y[rows], nm,
                              by = model$tables$by[rows]),
                   error = function(err) NULL)
    if (!is.null(tb)) assign(nm, tb, envir = env)
  }
  defs <- .pex_function_defs(model)
  calc_expr <- lapply(model$calculations$expression, function(x) {
    tryCatch(.pex_expand_functions(.pex_parse(x, "A calculation"), defs, "A calculation"),
             error = function(err) NULL)
  })
  for (k in .pex_calc_order(calc, lapply(calc_expr, all.vars))$order) {
    if (is.null(calc_expr[[k]])) next
    v <- tryCatch(withCallingHandlers(eval(calc_expr[[k]], env),
                                      warning = function(w) invokeRestart("muffleWarning")),
                  error = function(err) NULL)
    if (!is.null(v)) assign(calc[k], v, envir = env)
  }
  env
}

# What the app shows under a formula cell as it is typed (D308): whether the
# formula can be read and names only what the model has, and its value in the
# first cycle with every parameter at its base value, or why it has none. A
# simulation's formulas are only read: their names are the simulation's own.
# Returns list(ok, message) for a mistake, or list(ok = TRUE, value).
.pex_formula_probe <- function(model, text, curve = FALSE) {
  where <- "This formula"
  if (!nzchar(trimws(text)) || text %in% c("C", "#")) return(list(ok = TRUE, value = ""))
  fail <- function(err) list(ok = FALSE, message = conditionMessage(err))
  e <- tryCatch(.pex_parse(text, where), error = function(err) err)
  if (inherits(e, "error")) return(fail(e))
  if (identical(model$type, "des")) return(list(ok = TRUE, value = ""))
  tree <- identical(model$type, "decision_tree")
  par <- model$parameters$name
  calc <- model$calculations$name
  tbl <- unique(model$tables$name)
  symbols <- c(par, calc, if (!tree) .pex_time_vars)
  checked <- tryCatch({
    e <- .pex_expand_functions(e, .pex_function_defs(model), where)
    .pex_check_ast(e, symbols, tbl, where, curve = curve)
  }, error = function(err) err)
  if (inherits(checked, "error")) return(fail(checked))
  # The first cycle's environment, as the engine builds it for a base case.
  env <- .pex_base_env(model, 1L)
  quiet <- function(x) {
    withCallingHandlers(eval(x, env), warning = function(w) invokeRestart("muffleWarning"))
  }
  missing <- setdiff(intersect(all.vars(e), c(par, calc)), ls(env))
  if (length(missing) > 0L) {
    return(list(ok = TRUE, value = paste0("No value yet: ", .pex_q(missing[1L]),
                                         " has none.")))
  }
  v <- tryCatch(quiet(e), error = function(err) err)
  if (inherits(v, "error")) {
    return(list(ok = TRUE, value = paste("No value:", conditionMessage(v))))
  }
  if (!is.numeric(v) && !is.logical(v) || length(v) == 0L) return(list(ok = TRUE, value = ""))
  v <- as.numeric(v)
  shown <- if (length(v) == 1L || all(v == v[1L], na.rm = TRUE)) {
    format(signif(v[1L], 6), big.mark = ",")
  } else {
    paste(format(signif(range(v, na.rm = TRUE), 6), big.mark = ","), collapse = " to ")
  }
  when <- if (tree) "with the base values" else "in the first cycle, with the base values"
  list(ok = TRUE, value = paste0("= ", shown, " (", when, ")"))
}

# The names the grid suggests in formula cells (D308): the model's, then
# these functions.
.pex_formula_functions <- function() {
  sort(unique(c(setdiff(.pex_math_funs, .pex_operators), .pex_special_funs, .pex_stats_funs,
                .pex_he_funs)))
}
