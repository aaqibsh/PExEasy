# PExEasy survival curves from fitted models (D74) -----------------------------
#
# The fit's elements are read directly and no flexsurv function is called, so
# that the web version, which sources R/pex_*.R without the package's imports,
# loads this file too.

# flexsurv's distributions and the survival helpers with their
# parametrisation.
.pex_fit_helpers <- c(exp = "exponential", weibull = "weibull", weibull.quiet = "weibull",
                      weibullPH = "weibull_ph", gompertz = "gompertz", llogis = "loglogistic",
                      lnorm = "lognormal", gamma = "gamma", gengamma = "gengamma",
                      genf = "genf")

.pex_fit_labels <- c(exponential = "exponential", weibull = "Weibull",
                     weibull_ph = "Weibull, proportional hazards", gompertz = "Gompertz",
                     loglogistic = "log-logistic", lognormal = "lognormal", gamma = "gamma",
                     gengamma = "generalised gamma", genf = "generalised F",
                     polyweibull = "poly-Weibull",
                     spline = "spline, hazard scale",
                     spline_odds = "spline, odds scale", spline_normal = "spline, normal scale")

.pex_software_labels <- c(flexsurv = "flexsurv", survreg = "survival's survreg()",
                          stata_ph = "Stata's streg, proportional hazards metric",
                          stata_aft = "Stata's streg, accelerated failure time metric")

# Other software's parametrisations of a curve (D204): for each software and
# distribution, the curve's helper, the software's estimates as it reports
# them and its covariance matrix holds them, the survival in their terms, and
# for each of the helper's parameters, on flexsurv's scale (the log of a
# positive parameter), the estimate it is (`from`) and its sign. Each is a
# signed permutation, so values, standard errors and covariances convert
# exactly.
.pex_curve_software <- local({
  spec <- function(helper, pars, from, sign, survival) {
    list(helper = helper, pars = pars, from = from, sign = sign, survival = survival)
  }
  aft <- c("intercept", "log_scale")
  list(
    survreg = list(
      exponential = spec("exponential", "intercept", 1L, -1, "S(t) = exp(-t / exp(intercept))"),
      weibull = spec("weibull", aft, 2:1, c(-1, 1),
                     "S(t) = exp(-(t / exp(intercept))^(1 / exp(log_scale)))"),
      loglogistic = spec("loglogistic", aft, 2:1, c(-1, 1),
                         "S(t) = 1 / (1 + (t / exp(intercept))^(1 / exp(log_scale)))"),
      lognormal = spec("lognormal", aft, 1:2, c(1, 1),
                       "S(t) = 1 - Phi((log(t) - intercept) / exp(log_scale))")),
    stata_ph = list(
      exponential = spec("exponential", "cons", 1L, 1, "S(t) = exp(-exp(cons) * t)"),
      weibull = spec("weibull_ph", c("cons", "ln_p"), 2:1, c(1, 1),
                     "S(t) = exp(-exp(cons) * t^exp(ln_p))"),
      gompertz = spec("gompertz", c("cons", "gamma"), 2:1, c(1, 1),
                      "S(t) = exp(-(exp(cons) / gamma) * (exp(gamma * t) - 1))")),
    stata_aft = list(
      exponential = spec("exponential", "cons", 1L, -1, "S(t) = exp(-exp(-cons) * t)"),
      weibull = spec("weibull", c("cons", "ln_p"), 2:1, c(1, 1),
                     "S(t) = exp(-(exp(-cons) * t)^exp(ln_p))"),
      loglogistic = spec("loglogistic", c("cons", "ln_gam"), 2:1, c(-1, 1),
                         "S(t) = 1 / (1 + (exp(-cons) * t)^(1 / exp(ln_gam)))"),
      lognormal = spec("lognormal", c("cons", "ln_sig"), 1:2, c(1, 1),
                       "S(t) = 1 - Phi((log(t) - cons) / exp(ln_sig))"),
      gengamma = spec("gengamma", c("cons", "ln_sig", "kappa"), 1:3, c(1, 1, 1),
                      paste("Stata's generalised gamma: flexsurv's with mu = cons,",
                            "sigma = exp(ln_sig) and Q = kappa")))
  )
})

# The names of other software's estimates as pex_survival_curve() names them
# (D204): survreg's "(Intercept)" and "Log(scale)", and Stata's "_cons",
# "_t:_cons", "/ln_p" and "ln_p:_cons".
.pex_software_names <- function(x) {
  if (is.null(x)) return(NULL)
  x <- sub("^/", "", trimws(x))
  eq <- ifelse(grepl(":", x, fixed = TRUE), sub(":.*$", "", x), "")
  term <- sub("^.*:", "", x)
  x <- ifelse(term == "_cons" & !eq %in% c("", "_t"), eq, term)
  x[x == "_cons"] <- "cons"
  x[x == "(Intercept)"] <- "intercept"
  x[x == "Log(scale)"] <- "log_scale"
  x
}

.pex_fit_supported <- paste0("flexsurvreg() fits with distribution \"exp\", \"weibull\", ",
                             "\"weibullPH\", \"gompertz\", \"llogis\", \"lnorm\", \"gamma\", ",
                             "\"gengamma\" or \"genf\", and flexsurvspline() fits")
.pex_fit_supported_cure <- paste0("cure models of flexsurvcure() with distribution \"exp\", ",
                                  "\"weibull\", \"weibullPH\", \"gompertz\", \"llogis\", ",
                                  "\"lnorm\", \"gamma\", \"gengamma\" or \"genf\"")

# flexsurvcure's links of the cure fraction theta (D110): the name's prefix of
# its parameter, its scale and its link in descriptions, its inverse in
# formulas, of the text of theta with its covariates' effects, its inverse of
# numbers (D111), and the link of numbers (D121).
.pex_cure_links <- list(
  logistic = list(prefix = "logit_", scale = ", on the logit scale", of = "logit(theta)",
                  inverse = \(lp) paste0("plogis(", lp, ")"), inverse_value = stats::plogis,
                  link_value = stats::qlogis),
  loglog = list(prefix = "loglog_", scale = ", on the log(-log) scale", of = "log(-log(theta))",
                inverse = \(lp) paste0("exp(-exp(", lp, "))"), inverse_value = \(x) exp(-exp(x)),
                link_value = \(p) log(-log(p))),
  probit = list(prefix = "probit_", scale = ", on the probit scale", of = "probit(theta)",
                inverse = \(lp) paste0("pnorm(", lp, ")"), inverse_value = stats::pnorm,
                link_value = stats::qnorm),
  identity = list(prefix = "", scale = "", of = "theta",
                  inverse = \(lp) ifelse(grepl(" ", lp, fixed = TRUE), paste0("(", lp, ")"), lp),
                  inverse_value = identity, link_value = identity)
)

#' Survival curves from fitted models
#'
#' Turns a parametric survival curve fitted with flexsurv into PExEasy
#' inputs: a parameter for each estimate, with the standard errors and
#' correlations of the fit, and the formulas of the curve for each covariate
#' pattern, such as each treatment arm. Each curve has a survival formula,
#' for the curves of a partitioned survival model, and a formula of the
#' probability of the event in each cycle, for the transitions of a Markov
#' model. [pex_add_survival_fit()] adds the parameters to a model.
#'
#' Each parameter is on the scale on which flexsurv estimated it. A parameter
#' estimated on the log scale, such as a Weibull shape or scale, is lognormal,
#' with its value (the median) at the exponential of the estimate and its
#' standard error on the log scale. Every other estimate, such as a Gompertz
#' shape, a spline coefficient or a covariate's coefficient, is normal.
#' Parameters fixed in the fit are fixed. With the correlations of the fit's
#' covariance matrix, the probabilistic analysis draws the parameters from
#' the multivariate normal distribution that flexsurv's
#' `normboot.flexsurvreg()` draws them from.
#'
#' Covariates act as in flexsurv: a parameter estimated on the log scale is
#' multiplied by the exponential of each coefficient times the covariate's
#' value, and the others have the coefficient times the value added. The
#' formulas write this out, such as `rfs_scale * exp(rfs_groupPoor)`, so that
#' each one gives flexsurv's survival for its covariate values, at any time.
#' A curve for a group is the curve at the covariate values given, not the
#' average of the curves of the people in the group; with numeric covariates
#' such as age, the two differ (Latimer 2011).
#'
#' A cure model fitted with flexsurvcure's `flexsurvcure()` has a cure
#' fraction theta, the share of people who never have the event, and a curve
#' S(t) for the others. The survival of a mixture model is
#' theta + (1 - theta) S(t), and that of a non-mixture model is
#' theta^(1 - S(t)). The cure fraction is a normal parameter on the scale of
#' the fit's link, such as `rfs_logit_theta` for the logistic link, and the
#' formulas turn it into a share with `plogis()`, `exp(-exp())` or `pnorm()`.
#' As in flexsurvcure, the covariates of the fit's formula act on the cure
#' fraction and those of `anc` on the other parameters. The column
#' `cure_fraction` of `formulas` gives the cure fraction of each curve, and
#' the element `cure_fraction` its value with a 95% interval. A cure fraction
#' is an extrapolation: check that it is plausible (Rutherford et al. 2020).
#' With the logistic, log(-log) or probit link, a cure fraction below 0.0001
#' means that the fit has stopped on its way towards a cure fraction of 0,
#' where the likelihood keeps rising with no maximum and the estimate and its
#' standard error are not reliable; `pex_survival_fit()` then warns.
#'
#' With the identity link, the cure fraction is normal on its own scale, so
#' the probabilistic analysis can draw it below 0 or above 1. A value above 1,
#' or below 0 in a non-mixture model, gives a survival or a probability that
#' is not between 0 and 1, which stops the model; in a mixture model, a value
#' a little below 0 runs until the survival falls below 0, which can be after
#' the time horizon. `pex_survival_fit()` warns when a cure fraction is below
#' 0 or above 1, as a group's can be; when it is exactly 0 or 1 with a
#' standard error, a bound where flexsurvcure's fit stops; and when its
#' distribution gives values outside 0 to 1 in more than 0.1% of the
#' samples. In a model, [pex_validate()] warns when the cure fraction's
#' distribution gives values below 0 in more than 0.1% of the samples. The
#' other links keep the cure fraction between 0 and 1.
#'
#' A spline fit's formulas write its knots out, and its label gives their
#' number, such as "spline, hazard scale, 2 internal knots". Its curve falls
#' at each event, as the likelihood needs, but can rise between events, so
#' that its survival rises where the spline of log time falls; such a curve
#' is not a survival curve, and `pex_survival_fit()` warns of the first
#' covariate pattern where it does, with the knots around the fall.
#'
#' A fit with background hazards (flexsurv's `bhazard`), such as the hazards
#' of a life table, estimates the excess hazard alone: its curve is a relative
#' survival curve, to be combined with the population's survival in the
#' model. `pex_survival_fit()` then warns.
#'
#' @param fit A model fitted with flexsurv's `flexsurvreg()`, with distribution
#'   `"exp"`, `"weibull"`, `"weibullPH"`, `"gompertz"`, `"llogis"`, `"lnorm"`,
#'   `"gamma"` or `"gengamma"`, with `flexsurvspline()` (Royston-Parmar
#'   splines of log time, on the hazard, odds or normal scale), or a mixture or
#'   non-mixture cure model fitted with flexsurvcure's `flexsurvcure()`, with
#'   one of those distributions and the link `"logistic"`, `"loglog"`,
#'   `"probit"` or `"identity"`.
#' @param name Prefix of the parameter names, such as `"os"`: the parameters
#'   are then `os_shape`, `os_scale` and so on, and a covariate's coefficient
#'   is `os_groupPoor` (`os_shape_groupPoor` on an ancillary parameter).
#' @param unit Unit of time of the fit: `"years"`, `"months"`, `"weeks"` or
#'   `"days"`. The formulas convert the model's years to it.
#' @param clock The curve's clock: `"time"`, the time since the start of the
#'   model, or `"time_in_state"`, the time since entering the current state,
#'   for the transitions out of a state of a Markov model (see [pex_model()]).
#' @param newdata A data frame with one row per curve and a column for each
#'   covariate of the fit, such as one row per treatment arm. Without it, a
#'   fit without covariates gives one curve, and a fit whose covariates are
#'   all factors (or text) of the data gives one curve per combination of
#'   their levels; other fits need it. Other columns, such as the strategy
#'   each curve is for, are kept in `formulas`. A covariate or a column cannot
#'   be named `survival`, `probability` or `cure_fraction`, the columns of
#'   `formulas` that hold formulas, nor, in a cure model, `estimate`, `lower`
#'   or `upper`, the columns of the element `cure_fraction`.
#' @param standardize A data frame of people, with a column for each covariate
#'   of the fit, such as the trial's patients: each curve is then the mean of
#'   their curves (a standardised or marginal curve, as flexsurv's
#'   `standsurv()` gives), for a varied population rather than one set of
#'   covariate values. Each row of `newdata` sets the covariates it names for
#'   everyone, such as the treatment arm, who keep their other covariates;
#'   without `newdata`, the one curve is that of the people as they are. The
#'   formulas add up one curve for each different combination of covariates,
#'   weighted by its number of people, and a formula holds at most 5000
#'   characters: round or group continuous covariates, such as age in bands
#'   of 10 years. The probability of a cycle is 1 - S(t + h) / S(t) of the
#'   mean curve, and a cure model's cure fraction is the people's mean,
#'   without an interval.
#'
#' @return A `pex_survival_fit` object, a list with
#'   * `parameters` and `correlations`: rows in the format of [pex_model()];
#'   * `formulas`: a data frame with one row per curve, with the columns of
#'     `newdata` (or the levels of the covariates), `survival` (a
#'     `surv_*()` formula), `probability` (a `tp_*()` formula) and, for a
#'     cure model, `cure_fraction`;
#'   * `curve`: the `name`, `distribution`, `label`, `unit` and `clock`; for
#'     a cure model also `cure` (`"mixture"` or `"non_mixture"`) and `link`;
#'     for a spline, `knots`, its knots on log time; `relative = TRUE`
#'     for a fit with background hazards; and, for standardised curves,
#'     `standardized`, the number of people;
#'   * `statistics`: the number of people `n`, the `events`, the
#'     `log_likelihood`, `aic`, `bic` (with the number of people, as
#'     flexsurv's `BIC()`) and `bic_events` (with the number of events, as
#'     some prefer), or `NULL` if the fit does not keep them;
#'   * for a cure model, `cure_fraction`: a data frame with a row per curve,
#'     the columns of `newdata` (or the levels of the covariates), and the
#'     cure fraction's `estimate` with the `lower` and `upper` ends of its 95%
#'     interval, from the normal distribution of the cure fraction on the
#'     scale of the link.
#' @seealso [pex_survival] for the formulas, [pex_add_survival_fit()], and
#'   [pex_compare_observed()] to compare a model's survival with the data.
#' @references
#' Amdahl J. flexsurvcure: flexible parametric cure models. R package version
#' 1.3.3; 2025.
#'
#' Jackson C. flexsurv: a platform for parametric survival modeling in R.
#' *Journal of Statistical Software*. 2016;70(8):1-33.
#'
#' Latimer N. *NICE DSU Technical Support Document 14: survival analysis for
#' economic evaluations alongside clinical trials - extrapolation with
#' patient-level data*. 2011 (updated 2013).
#'
#' Rutherford MJ, Lambert PC, Sweeting MJ, et al. *NICE DSU Technical Support
#' Document 21: flexible methods for survival analysis*. 2020.
#' @export
#'
#' @examplesIf requireNamespace("flexsurv", quietly = TRUE)
#' fit <- flexsurv::flexsurvreg(survival::Surv(recyrs, censrec) ~ group,
#'                              data = flexsurv::bc, dist = "weibull")
#' pex_survival_fit(fit, "rfs")
#'
#' # Curves for two strategies, with monthly probabilities from the time in
#' # the current state
#' x <- pex_survival_fit(fit, "rfs", clock = "time_in_state",
#'                       newdata = data.frame(strategy = c("Standard", "New"),
#'                                            group = c("Poor", "Medium")))
#' x$formulas
#' x$parameters[, c("name", "value", "dist", "se")]
#'
#' # The curve of all 686 women: the mean of their curves, each with her
#' # prognostic group
#' pex_survival_fit(fit, "rfs", standardize = flexsurv::bc)$formulas
pex_survival_fit <- function(fit, name, unit = "years", clock = "time", newdata = NULL,
                             standardize = NULL) {
  fn <- "pex_survival_fit"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!inherits(fit, "flexsurvreg")) {
    refuse("'fit' must be a model fitted with flexsurv's flexsurvreg() or flexsurvspline().")
  }
  .pex_check_curve_args(name, unit, clock, fn)

  dl <- fit$dlist
  if (!is.list(dl) || !is.character(dl$name) || length(dl$name) != 1L || !is.character(dl$pars)) {
    refuse("PExEasy does not recognise this fit. It reads ", .pex_fit_supported, ".")
  }
  pars <- dl$pars
  knots <- NULL
  cure <- NULL
  if (inherits(fit, "flexsurvcure")) {
    links <- names(.pex_cure_links)
    if (!is.character(fit$link) || length(fit$link) != 1L || !fit$link %in% links) {
      refuse("PExEasy does not recognise the link of this cure model: it reads the links ",
             "\"logistic\", \"loglog\", \"probit\" and \"identity\".")
    }
    # flexsurvcure keeps `mixture` as given and reads it with if(), so a
    # number other than 0 is TRUE and 0 is FALSE.
    mixture <- fit$mixture
    if (!(is.logical(mixture) || is.numeric(mixture)) || length(mixture) != 1L ||
        is.na(mixture)) {
      refuse("PExEasy does not recognise whether this cure model is a mixture model.")
    }
    if (!identical(dl$location, "theta")) {
      refuse("the fit's location parameter is not theta, the cure fraction, as in the cure ",
             "models of flexsurvcure().")
    }
    cure <- list(mixture = as.logical(mixture), link = fit$link)
  }
  if (is.null(cure) && dl$name == "survspline") {
    aux <- fit$aux
    basis <- if (is.null(aux$spline)) "rp" else aux$spline
    if (!identical(basis, "rp")) {
      refuse("the fit's splines are of type ", .pex_q(basis), ", but PExEasy's spline curves ",
             "are Royston-Parmar splines (flexsurvspline()'s default, spline = \"rp\").")
    }
    if (!identical(aux$timescale, "log")) {
      refuse("the fit's splines are of ", .pex_q(aux$timescale), " time, but PExEasy's spline ",
             "curves are of log time (flexsurvspline()'s default, timescale = \"log\").")
    }
    scales <- c(hazard = "spline", odds = "spline_odds", normal = "spline_normal")
    knots <- aux$knots
    if (!is.character(aux$scale) || length(aux$scale) != 1L || !aux$scale %in% names(scales) ||
        !is.numeric(knots) || length(knots) < 2L || !all(is.finite(knots)) ||
        any(diff(knots) <= 0) || !identical(pars, paste0("gamma", seq_along(knots) - 1L))) {
      refuse("PExEasy does not recognise the scale, knots or coefficients of this spline fit.")
    }
    helper <- scales[[aux$scale]]
  } else if (is.null(cure)) {
    if (!dl$name %in% names(.pex_fit_helpers)) {
      refuse("PExEasy has no curve for flexsurv's distribution ", .pex_q(dl$name), ". It reads ",
             .pex_fit_supported, ".")
    }
    helper <- .pex_fit_helpers[[dl$name]]
  } else {
    # flexsurvcure names the distribution <flexsurv's name>_mix, also for a
    # non-mixture model.
    base <- sub("_mix$", "", dl$name)
    if (base == dl$name || !base %in% names(.pex_fit_helpers)) {
      refuse("PExEasy has no curve for flexsurvcure's distribution ", .pex_q(dl$name), ". It ",
             "reads ", .pex_fit_supported_cure, ".")
    }
    helper <- .pex_fit_helpers[[base]]
  }
  if (is.null(knots)) {
    args <- c(if (!is.null(cure)) "theta",
              names(formals(get(paste0("surv_", helper), mode = "function")))[-1L])
    if (!identical(pars, args)) {
      refuse("the fit's parameters (", paste(pars, collapse = ", "), ") are not those of ",
             "PExEasy's ", .pex_fit_label(helper, cure), " curve (",
             paste(args, collapse = ", "), ").")
    }
  }
  if (!is.null(cure) && !.pex_cure_link_ok(dl, cure$link)) {
    refuse("the cure fraction of the fit is estimated on a scale other than that of its link ",
           .pex_q(cure$link), ".")
  }
  # Whether flexsurv estimates each parameter on the log scale or as it is; a
  # cure fraction is on its link's scale, checked above.
  probe <- c(0.5, 2, 7)
  log_scale <- vapply(seq_along(pars), function(j) {
    if (j == 1L && !is.null(cure)) return(FALSE)
    tr <- dl$transforms[[j]]
    inv <- dl$inv.transforms[[j]]
    if (!is.function(tr) || !is.function(inv)) return(NA)
    if (identical(tr(probe), log(probe)) && identical(inv(probe), exp(probe))) return(TRUE)
    if (identical(tr(probe), probe) && identical(inv(probe), probe)) return(FALSE)
    NA
  }, logical(1))
  if (anyNA(log_scale)) {
    refuse("the parameter ", .pex_q(pars[is.na(log_scale)][1L]), " of the fit is estimated on ",
           "a scale other than its own or the log scale.")
  }

  res <- fit$res.t
  n_par <- length(pars)
  if (!is.matrix(res) || !"est" %in% colnames(res) || nrow(res) < n_par ||
      !identical(rownames(res)[seq_len(n_par)], pars)) {
    refuse("PExEasy does not recognise the estimates of this fit.")
  }
  est <- unname(res[, "est"])
  n_est <- length(est)
  opt <- as.integer(fit$optpars)
  if (!identical(sort(c(opt, as.integer(fit$fixedpars))), seq_len(n_est))) {
    refuse("PExEasy does not recognise which estimates of this fit are fixed.")
  }
  v <- fit$cov
  if (length(opt) > 0L && (!is.matrix(v) || !identical(dim(v), rep(length(opt), 2L)) ||
                           !all(is.finite(v)) || any(diag(v) <= 0))) {
    refuse("the fit has no usable covariance matrix, so the uncertainty of its parameters is ",
           "unknown. flexsurv gives none when a fit has not converged: check the fit.")
  }
  coefs <- rownames(res)[-seq_len(n_par)]
  # The fit's statistics, if this version of flexsurv keeps them as numbers.
  number <- function(x) is.numeric(x) && length(x) == 1L && is.finite(x)
  statistics <- NULL
  if (number(fit$N) && number(fit$events) && number(fit$loglik) && number(fit$AIC) &&
      number(fit$npars)) {
    statistics <- list(n = fit$N, events = fit$events, log_likelihood = fit$loglik,
                       aic = fit$AIC, bic = -2 * fit$loglik + fit$npars * log(fit$N),
                       bic_events = -2 * fit$loglik + fit$npars * log(fit$events))
  }
  # A standardised curve (D219) has a curve for each combination of the
  # covariates of its people, which are then averaged.
  std <- if (!is.null(standardize)) .pex_standard_patterns(fit, newdata, standardize, fn)
  patterns <- .pex_fit_patterns(fit, if (is.null(std)) newdata else std$people, coefs,
                                !is.null(cure), fn)
  out <- .pex_fit_curve(list(helper = helper, pars = pars, log_scale = log_scale,
                             estimates = est, opt = opt, cov = v, coefs = coefs,
                             patterns = patterns, knots = knots,
                             statistics = statistics, cure = cure),
                        name, unit, clock, fn)
  if (!is.null(std)) out <- .pex_standard_curve(out, std, clock, fn)
  # A spline that falls between two knots gives a survival that rises there
  # (D112): each covariate pattern's gammas, with its covariates' effects.
  if (!is.null(knots)) {
    gammas <- matrix(est[seq_len(n_par)], nrow(patterns$design), n_par, byrow = TRUE)
    for (j in seq_along(coefs)) {
      on <- match(patterns$owner[j], pars)
      gammas[, on] <- gammas[, on] + patterns$design[, j] * est[n_par + j]
    }
    for (i in seq_len(nrow(gammas))) {
      rise <- .pex_spline_rise(gammas[i, ], knots)
      if (is.null(rise)) next
      times <- vapply(exp(rise), \(x) format(signif(x, 3)), "")
      warning(fn, "(): the curve's survival rises between ", times[1L], " and ", times[2L], " ",
              unit, if (!is.null(std)) " for some of the people of 'standardize'" else
                if (nrow(gammas) > 1L) paste0(" in row ", i, " of the formulas"),
              ", where its spline falls, so it is not a survival curve.", call. = FALSE)
      break
    }
  }
  # A relative survival model: flexsurv keeps the background hazards in the
  # model frame.
  bhazard <- fit$data$m[["(bhazard)"]]
  if (is.numeric(bhazard) && any(bhazard != 0, na.rm = TRUE)) {
    out$curve$relative <- TRUE
    warning(fn, "(): the fit has background hazards (bhazard), so its curve is a relative ",
            "survival curve, of the excess hazard alone: combine it with the population's ",
            "survival in the model, such as a life table's.", call. = FALSE)
  }
  # A link whose scale runs to minus or plus infinity at a cure fraction of 0
  # takes a likelihood that keeps rising towards 0 far out, with a standard
  # error that means nothing (D111).
  low <- which(out$cure_fraction$estimate < 1e-4)
  if (!is.null(cure) && cure$link != "identity" && length(low) > 0L) {
    where <- if (nrow(out$formulas) == 1L) "" else
      paste0(" in ", if (length(low) == 1L) "row " else "rows ", .pex_and(low), " of the formulas")
    warning(fn, "(): the cure fraction is below 0.0001", where, ": the fit has stopped on its ",
            "way towards a cure fraction of 0, so its estimate and standard error are not ",
            "reliable.", call. = FALSE)
  }
  out
}

#' Survival curves from published parameters
#'
#' Makes a survival curve from a distribution and the values of its
#' parameters, such as those of a publication, of a submission's appendix or
#' of a fit made elsewhere. The curve is the one [pex_survival_fit()] gives
#' for a fit with these estimates: a parameter for each estimate, the formula
#' of the survival, for the curves of a partitioned survival model, and the
#' formula of the probability of the event in each cycle, for the
#' transitions of a Markov model. With the covariance matrix of the
#' estimates, the parameters also get the distributions and correlations of
#' a fit's, for the probabilistic analysis. [pex_add_survival_fit()] adds
#' the parameters to a model.
#'
#' The parameters are those of flexsurv and of PExEasy's survival helpers
#' (see [pex_survival]), each on its own scale: a Weibull's `shape` and
#' `scale`, a Gompertz's `shape` and `rate`, a generalized gamma's `mu`,
#' `sigma` and `Q`, and so on. A spline curve has one coefficient per knot,
#' `gamma0`, `gamma1` (above 0, for the curve to start at 1) and so on, and
#' its `knots` on log time, as flexsurv's `flexsurvspline()` gives them. A
#' cure model has a cure fraction `theta`, the share of people who never
#' have the event, between 0 and 1 (0 and 1 themselves only with the
#' identity link and without `cov`). Other software parametrizes some
#' distributions otherwise: `software` takes their estimates (see below).
#' Covariates are not part of the curve: write a treatment effect, such as a
#' hazard ratio, in the model's formulas with the curve's parameters.
#'
#' With `software`, the parameters are another software's estimates, as it
#' estimates them and its covariance matrix holds them, converted exactly to
#' flexsurv's parameters (each is one of them, on its scale, or minus one):
#' with `"survreg"`, those of survival's `survreg()` without covariates, its
#' `intercept` (`coef(fit)`) and `log_scale` (`log(fit$scale)`, shown by
#' `summary(fit)` as `Log(scale)`) of an `"exponential"` (intercept only),
#' `"weibull"`, `"loglogistic"` or `"lognormal"` curve, with `vcov(fit)` as
#' `cov`. SAS's PROC LIFEREG reports the same intercept and the scale itself,
#' whose log is `log_scale` (check the scale of its covariance matrix: `cov`
#' needs the log of the scale). With `"stata_ph"`, those of Stata's `streg`
#' in its proportional hazards metric: the constant `cons` of an
#' `"exponential"`, `"weibull"` (with `ln_p`) or `"gompertz"` (with `gamma`)
#' curve; with `"stata_aft"`, its accelerated failure time metric: the
#' constant `cons` of an `"exponential"`, `"weibull"` (with `ln_p`),
#' `"loglogistic"` (with `ln_gam`), `"lognormal"` (with `ln_sig`) or
#' `"gengamma"` (with `ln_sig` and `kappa`) curve, with `e(V)` as `cov`.
#' `cons` is the constant itself, as `e(b)` holds it: when Stata reports
#' hazard ratios or time ratios, its table can show the exponential of the
#' constant instead (the baseline hazard or time), whose log is `cons`. The
#' rows and columns of `cov`, and the names in `se`, can be named after these
#' estimates or as the software names them, such as `(Intercept)` and
#' `Log(scale)`, or `_cons` and `/ln_p`. Stata's proportional hazards Weibull
#' is flexsurv's `"weibull_ph"`. Cure models and splines are given in
#' flexsurv's parametrization.
#'
#' `cov` is the covariance matrix of the estimates on the scale flexsurv
#' estimates them on, as `vcov()` of a flexsurv or flexsurvcure fit gives
#' it: the log of a positive parameter, such as a Weibull's shape and scale
#' or a lognormal's `sdlog`; a cure fraction on the scale of its link, such
#' as the logit of `theta`; any other parameter, such as a Gompertz shape, a
#' lognormal's `meanlog` or a spline coefficient, as it is. With it, the
#' parameters on the log scale are lognormal and the others normal, with the
#' standard errors and correlations of the matrix, as those of
#' [pex_survival_fit()]. Without it, every parameter is fixed, unless `se`
#' gives the standard errors of the estimates on the same scale: the
#' parameters are then drawn independently, with a warning, as the estimates
#' of a curve's parameters are usually strongly correlated, so that
#' independent draws can exaggerate or understate the uncertainty of the
#' curve (D121). With the identity link, the cure fraction is normal on its own
#' scale, and a warning says when its distribution gives values outside 0 to
#' 1 in more than 0.1% of the samples of a probabilistic analysis.
#'
#' @param name Prefix of the parameter names, such as `"os"`: the parameters
#'   are then `os_shape`, `os_scale` and so on, and a cure fraction, on its
#'   link's scale, `os_logit_theta` (`os_loglog_theta`, `os_probit_theta`, or
#'   `os_theta` with the identity link).
#' @param distribution The distribution: `"exponential"`, `"weibull"`,
#'   `"weibull_ph"` (Weibull with proportional hazards), `"gompertz"`,
#'   `"loglogistic"`, `"lognormal"`, `"gamma"`, `"gengamma"` (generalised
#'   gamma), or a spline of log time on the hazard (`"spline"`), odds
#'   (`"spline_odds"`) or normal (`"spline_normal"`) scale. flexsurv's names
#'   `"exp"`, `"weibullPH"`, `"llogis"` and `"lnorm"` are also accepted.
#' @param ... The parameters of the curve, each by name and once, in any
#'   order, such as `shape = 1.2, scale = 18`, with `theta` for a cure model.
#' @param knots For a spline curve, its knots on log time: at least two
#'   numbers in increasing order, such as a flexsurv fit's `knots`.
#' @param cure `"none"`, or `"mixture"` or `"non_mixture"` for a cure model,
#'   whose survival is theta + (1 - theta) S(t) or theta^(1 - S(t)) (see
#'   [pex_survival_fit()]).
#' @param link The link of the cure fraction, on whose scale `cov` gives its
#'   variance: `"logistic"`, `"loglog"`, `"probit"` or `"identity"`, as in
#'   flexsurvcure.
#' @param unit Unit of time of the parameters: `"years"`, `"months"`,
#'   `"weeks"` or `"days"`. The formulas convert the model's years to it.
#' @inheritParams pex_survival_fit
#' @param cov `NULL`, or the covariance matrix of the estimates (see
#'   Details), with a row and a column for each parameter, named after them in
#'   any order, or unnamed and in the order of the parameters, `theta` first.
#' @param se `NULL`, or, without `cov`, the standard errors of the estimates
#'   on the scale of `cov`, one for each parameter, named after them in any
#'   order, or unnamed and in the order of the parameters, `theta` first.
#' @param software `"flexsurv"`, the default, for flexsurv's parametrisation,
#'   or the software whose estimates the parameters, `cov` and `se` are,
#'   converted to flexsurv's (see Details): `"survreg"` (also for SAS's PROC
#'   LIFEREG), `"stata_ph"` or `"stata_aft"`.
#'
#' @return A `pex_survival_fit` object, as [pex_survival_fit()] returns, with
#'   `statistics` `NULL` and `source = "parameters"` in `curve`, and, with
#'   another `software`, its name in `software` and the estimates given in
#'   `reported`. Without `cov`, the interval of a cure model's
#'   `cure_fraction` is the estimate itself.
#' @seealso [pex_survival] for the formulas, [pex_survival_fit()] for curves
#'   fitted with flexsurv, [pex_fit_survival()] to fit curves to data, and
#'   [pex_add_survival_fit()].
#' @export
#'
#' @examples
#' # A Weibull curve of overall survival with its parameters in months
#' x <- pex_survival_curve("os", "weibull", shape = 1.2, scale = 18,
#'                         unit = "months")
#' x$formulas
#'
#' # With the covariance matrix of the estimates, on the log scale, for the
#' # probabilistic analysis
#' v <- matrix(c(0.004, -0.001, -0.001, 0.006), 2, 2,
#'             dimnames = list(c("shape", "scale"), c("shape", "scale")))
#' x <- pex_survival_curve("os", "weibull", shape = 1.2, scale = 18,
#'                         unit = "months", cov = v)
#' x$parameters[, c("name", "value", "dist", "se")]
#' x$correlations
#'
#' # A mixture cure model in which 20% of people are cured
#' pex_survival_curve("os", "weibull", shape = 1.2, scale = 18, theta = 0.2,
#'                    cure = "mixture", unit = "months")
#'
#' # The first curve from the estimates of survival's survreg(): its intercept
#' # and the log of its scale
#' pex_survival_curve("os", "weibull", intercept = log(18),
#'                    log_scale = -log(1.2), unit = "months",
#'                    software = "survreg")
#'
#' # A Weibull curve from Stata's streg in its proportional hazards metric
#' pex_survival_curve("os", "weibull", cons = -3.9, ln_p = 0.26,
#'                    unit = "months", software = "stata_ph")
pex_survival_curve <- function(name, distribution, ..., knots = NULL, cure = "none",
                               link = "logistic", unit = "years", clock = "time", cov = NULL,
                               se = NULL, software = "flexsurv") {
  fn <- "pex_survival_curve"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  .pex_check_curve_args(name, unit, clock, fn)
  helpers <- names(.pex_fit_labels)
  if (!is.character(distribution) || length(distribution) != 1L ||
      !distribution %in% c(helpers, names(.pex_fit_helpers))) {
    flexsurv_names <- setdiff(names(.pex_fit_helpers), c(helpers, "weibull.quiet"))
    refuse(if (is.character(distribution) && length(distribution) == 1L) {
      paste0(.pex_q(distribution), " is not a distribution PExEasy has a curve for")
    } else {
      "'distribution' must name a distribution"
    }, ": use one of ", paste(.pex_q(helpers), collapse = ", "), " (or flexsurv's names ",
    .pex_and(.pex_q(flexsurv_names)), ").")
  }
  if (!is.character(cure) || length(cure) != 1L || !cure %in% c("none", "mixture", "non_mixture")) {
    refuse("'cure' must be 'none', 'mixture' or 'non_mixture'.")
  }
  if (!is.character(link) || length(link) != 1L || !link %in% names(.pex_cure_links)) {
    refuse("'link' must be 'logistic', 'loglog', 'probit' or 'identity'.")
  }
  if (!is.character(software) || length(software) != 1L ||
      !software %in% names(.pex_software_labels)) {
    refuse("'software' must be 'flexsurv', 'survreg', 'stata_ph' or 'stata_aft'.")
  }
  helper <- if (distribution %in% helpers) distribution else .pex_fit_helpers[[distribution]]
  # Another software's estimates (D204): its curve's helper, and its
  # estimates checked by their own names, as numbers of any sign, then
  # converted to flexsurv's after the checks of cov and se.
  other <- software != "flexsurv"
  if (other) {
    soft <- .pex_curve_software[[software]]
    family <- if (helper == "weibull_ph" && software == "stata_ph") "weibull" else helper
    if (!family %in% names(soft)) {
      refuse(.pex_software_labels[[software]], " gives no ", .pex_q(distribution),
             " curve here: its curves are ", .pex_and(.pex_q(names(soft))), ".")
    }
    if (cure != "none") {
      refuse("a cure model is given in flexsurvcure's parametrisation, with software = ",
             "\"flexsurv\".")
    }
    soft <- soft[[family]]
    helper <- soft$helper
  }
  spline <- startsWith(helper, "spline")
  if (spline && cure != "none") refuse("spline curves have no cure model.")
  if (!spline && !is.null(knots)) refuse("'knots' are given only for spline curves.")
  if (spline) {
    if (is.null(knots)) refuse("a spline curve needs its 'knots', on log time.")
    if (!is.numeric(knots) || length(knots) < 2L || !all(is.finite(knots)) ||
        any(diff(knots) <= 0)) {
      refuse("'knots' must be at least two finite numbers in increasing order.")
    }
    knots <- as.double(knots)
  }

  # The parameters in the order of the helper's arguments, a cure fraction
  # first as in flexsurvcure, and whether flexsurv estimates each on the log
  # scale: by name, as pex_fit_survival() fits them, and both of weibullPH's,
  # as the Weibull's (D121).
  if (spline) {
    pars <- paste0("gamma", seq_along(knots) - 1L)
    log_scale <- rep(FALSE, length(pars))
  } else {
    pars <- names(formals(get(paste0("surv_", helper), mode = "function")))[-1L]
    spec <- .pex_mle_dists[[if (helper == "weibull_ph") "weibull" else helper]]
    log_scale <- spec$log_scale[match(pars, spec$pars)]
  }
  if (cure != "none") {
    pars <- c("theta", pars)
    log_scale <- c(FALSE, log_scale)
  }
  if (other) {
    flexsurv_pars <- pars
    flexsurv_log <- log_scale
    pars <- soft$pars
    log_scale <- rep(FALSE, length(pars))
  }
  values <- list(...)
  given <- names(values)
  if (length(values) > 0L && (is.null(given) || !all(nzchar(given)))) {
    refuse("give each parameter of the curve by name, as in ", setdiff(pars, "theta")[1L],
           " = 1.2.")
  }
  repeated <- given[duplicated(given)]
  if (length(repeated) > 0L) refuse(.pex_q(repeated[1L]), " is given more than once.")
  are <- paste0(if (length(pars) == 1L) "parameter is " else "parameters are ",
                .pex_and(.pex_q(pars)))
  extra <- setdiff(given, pars)
  if (length(extra) > 0L) {
    hint <- if (extra[1L] == "theta" && cure == "none") {
      if (spline) "; spline curves have no cure model" else
        "; a cure fraction needs cure = \"mixture\" or \"non_mixture\""
    }
    refuse(.pex_q(extra[1L]), " is not a parameter of the curve, whose ", are, hint, ".")
  }
  absent <- setdiff(pars, given)
  if (length(absent) > 0L) {
    refuse("the curve's parameter ", .pex_q(absent[1L]), " is missing",
           if (length(pars) > 1L) paste0(": its ", are), ".")
  }
  values <- values[pars]
  for (j in seq_along(pars)) {
    x <- values[[j]]
    if (!is.numeric(x) || length(x) != 1L || !is.finite(x)) {
      refuse(.pex_q(pars[j]), " must be a single finite number.")
    }
    if (log_scale[j] && x <= 0) refuse(.pex_q(pars[j]), " must be above 0.")
    # As surv_spline() requires, so that the curve has a value.
    if (spline && pars[j] == "gamma1" && x <= 0) {
      refuse("'gamma1' must be above 0 for the curve to start at 1.")
    }
    # A link other than the identity has no value at a cure fraction of 0 or
    # 1, and a covariance would draw a cure fraction of 0 or 1 beyond it in
    # half the samples (D121).
    if (j == 1L && cure != "none") {
      open <- link != "identity" || !is.null(cov) || !is.null(se)
      if (if (open) x <= 0 || x >= 1 else x < 0 || x > 1) {
        refuse("'theta', the cure fraction, must be between 0 and 1",
               if (link != "identity") paste0(", and not 0 or 1 with the ", link, " link")
               else if (open) ", and not 0 or 1 with a covariance matrix or standard errors",
               ".")
      }
    }
  }
  values <- vapply(values, as.double, numeric(1), USE.NAMES = FALSE)
  estimates <- values
  estimates[log_scale] <- log(values[log_scale])
  if (cure != "none") estimates[1L] <- .pex_cure_links[[link]]$link_value(values[1L])

  n_par <- length(pars)
  # Standard errors alone make a covariance matrix without correlations
  # (D121, D143).
  if (!is.null(se)) {
    if (!is.null(cov)) refuse("give 'cov' or 'se', not both.")
    if (!is.numeric(se) || length(se) != n_par || !all(is.finite(se)) || any(se <= 0)) {
      refuse("'se' must be ", if (n_par == 1L) "a standard error above 0 for the curve's " else
               paste0(n_par, " standard errors above 0, one for each of the curve's "),
             if (n_par == 1L) "parameter." else "parameters.")
    }
    if (other) names(se) <- .pex_software_names(names(se))
    if (!is.null(names(se))) {
      if (anyDuplicated(names(se)) || !setequal(names(se), pars)) {
        refuse("name the standard errors in 'se' after the curve's parameters (",
               .pex_and(.pex_q(pars)), "), or leave them unnamed.")
      }
      se <- se[pars]
    }
    cov <- diag(as.double(se)^2, n_par)
    warning(fn, "(): the curve's parameters are drawn independently, from their standard ",
            "errors alone; the estimates of a curve's parameters are usually correlated, so ",
            "the probabilistic analysis can exaggerate or understate its uncertainty. Give ",
            "their covariance matrix ('cov') if it is known.", call. = FALSE)
  }
  opt <- integer(0)
  if (is.null(cov)) {
    cov <- matrix(0, 0L, 0L)
  } else {
    if (!is.matrix(cov) || !is.numeric(cov) || !identical(dim(cov), c(n_par, n_par)) ||
        !all(is.finite(cov))) {
      refuse("'cov' must be a square matrix of finite numbers with a row and a column ",
             if (n_par == 1L) "for the curve's parameter." else
               paste0("for each of the curve's ", n_par, " parameters."))
    }
    rows <- rownames(cov)
    cols <- colnames(cov)
    if (other) {
      rows <- .pex_software_names(rows)
      cols <- .pex_software_names(cols)
      dimnames(cov) <- list(rows, cols)
    }
    named <- \(x) !is.null(x) && !anyDuplicated(x) && setequal(x, pars)
    if (!(is.null(rows) && is.null(cols)) && !(named(rows) && named(cols))) {
      refuse("name the rows and columns of 'cov' alike, after the curve's parameters (",
             .pex_and(.pex_q(pars)), "), or leave them unnamed.")
    }
    if (!is.null(rows)) cov <- cov[pars, pars, drop = FALSE]
    dimnames(cov) <- NULL
    # As pex_set_covariance() checks a covariance matrix.
    j <- match(TRUE, diag(cov) <= 0)
    if (!is.na(j)) refuse("the variance of ", .pex_q(pars[j]), " in 'cov' must be above 0.")
    r <- stats::cov2cor(cov)
    pairs <- which(upper.tri(r), arr.ind = TRUE)
    pairs <- pairs[order(pairs[, 1L], pairs[, 2L]), , drop = FALSE]
    j <- match(TRUE, abs(r[pairs] - r[pairs[, 2:1, drop = FALSE]]) > 1e-8)
    if (!is.na(j)) {
      a <- pairs[j, 1L]
      b <- pairs[j, 2L]
      refuse("'cov' is not symmetric: row ", .pex_q(pars[a]), ", column ", .pex_q(pars[b]),
             " holds ", format(cov[a, b]), " but row ", .pex_q(pars[b]), ", column ",
             .pex_q(pars[a]), " holds ", format(cov[b, a]), ".")
    }
    cov <- (cov + t(cov)) / 2
    if (inherits(tryCatch(chol(stats::cov2cor(cov)), error = identity), "error")) {
      refuse("'cov' is not positive definite: no parameters can have all of these variances ",
             "and covariances at once.")
    }
    opt <- seq_len(n_par)
  }
  reported <- NULL
  if (other) {
    reported <- stats::setNames(estimates, pars)
    estimates <- soft$sign * estimates[soft$from]
    if (length(opt) > 0L) {
      cov <- cov[soft$from, soft$from, drop = FALSE] * outer(soft$sign, soft$sign)
    }
    pars <- flexsurv_pars
    log_scale <- flexsurv_log
    values <- ifelse(log_scale, exp(estimates), estimates)
    j <- match(TRUE, !is.finite(values) | (log_scale & values <= 0))
    if (!is.na(j)) {
      refuse("the estimates give the curve a ", pars[j], " of ", format(values[j]),
             " in flexsurv's parametrisation: check them.")
    }
  }

  out <- .pex_fit_curve(list(helper = helper, pars = pars, log_scale = log_scale,
                             estimates = estimates, opt = opt, cov = cov, coefs = character(0),
                             patterns = list(labels = data.frame(row.names = 1L),
                                             design = matrix(0, 1L, 0L), owner = character(0),
                                             column = character(0)),
                             knots = knots, statistics = NULL,
                             cure = if (cure != "none") list(mixture = cure == "mixture",
                                                             link = link)),
                        name, unit, clock, fn)
  # The values as given, rather than the exponential of their logarithm.
  out$parameters$value[log_scale] <- values[log_scale]
  out$curve$source <- "parameters"
  if (other) {
    out$curve$software <- software
    out$curve$reported <- reported
  }
  # A spline that falls between two knots gives a survival that rises there
  # (D112).
  rise <- if (spline) .pex_spline_rise(estimates, knots)
  if (!is.null(rise)) {
    times <- vapply(exp(rise), \(x) format(signif(x, 3)), "")
    warning(fn, "(): the curve's survival rises between ", times[1L], " and ", times[2L], " ",
            unit, ", where its spline falls, so it is not a survival curve.", call. = FALSE)
  }
  out
}

# A curve's label, such as "Weibull" or, for a cure model, "mixture cure,
# Weibull".
.pex_fit_label <- function(helper, cure = NULL, knots = NULL) {
  label <- .pex_fit_labels[[helper]]
  if (!is.null(knots)) {
    n <- length(knots) - 2L
    label <- paste0(label, ", ", n, " internal knot", if (n != 1L) "s")
  }
  if (is.null(cure)) return(label)
  paste0(if (cure$mixture) "mixture" else "non-mixture", " cure, ", label)
}

# Whether a cure model's theta is estimated on the scale of its link, as
# flexsurvcure builds it: its transform and its inverse give the link's values
# exactly at a few values.
.pex_cure_link_ok <- function(dl, link) {
  tr <- dl$transforms[[1L]]
  inv <- dl$inv.transforms[[1L]]
  if (!is.function(tr) || !is.function(inv)) return(FALSE)
  p <- c(0.1, 0.5, 0.9)
  x <- c(-2, 0.5, 3)
  want <- switch(link,
                 logistic = list(stats::qlogis(p), stats::plogis(x)),
                 loglog = list(log(-log(p)), exp(-exp(x))),
                 probit = list(stats::qnorm(p), stats::pnorm(x)),
                 identity = list(p, x))
  identical(tryCatch(list(tr(p), inv(x)), error = function(e) NULL), want)
}

# Checks of the arguments that name a curve and give its time scale, shared by
# pex_survival_fit(), pex_fit_survival() and pex_survival_curve().
.pex_check_curve_args <- function(name, unit, clock, fn) {
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!is.character(name) || length(name) != 1L || is.na(name)) {
    refuse("'name' must be a single name, such as \"os\".")
  }
  if (!grepl("^[A-Za-z][A-Za-z0-9_.]*$", name)) {
    refuse(.pex_q(name), " is not a valid name: start with a letter and use only letters, ",
           "numbers, '_' and '.'.")
  }
  units <- names(.pex_unit_per_year)
  if (!is.character(unit) || length(unit) != 1L || !unit %in% units) {
    refuse("'unit' must be one of ", paste(.pex_q(units), collapse = ", "), ".")
  }
  clocks <- c("time", "time_in_state")
  if (!is.character(clock) || length(clock) != 1L || !clock %in% clocks) {
    refuse("'clock' must be ", paste(.pex_q(clocks), collapse = " or "), ".")
  }
  invisible(TRUE)
}

# A curve's parameters, correlations and formulas from its estimates, shared by
# pex_survival_fit(), pex_fit_survival() and pex_survival_curve() (D121).
# `est` holds the survival helper, the base parameters and whether each was
# estimated on the log scale, the estimates on the scale they were estimated
# on (base parameters, then coefficients), the indices of the estimated (not
# fixed) ones and their covariance matrix, the coefficients' names, the
# covariate patterns of .pex_fit_patterns(), the spline knots (or NULL), the
# fit's statistics (or NULL) and, for a cure model whose first parameter is
# the cure fraction theta, `cure`: whether it is a mixture model and its link
# (D110).
# No curve in a standardised curve's sum is written in fewer than 25
# characters, so more combinations of covariates than this cannot fit in a
# formula.
.pex_max_standard_patterns <- .pex_max_formula_chars %/% 25L

# Refuses a standardised curve whose `k` combinations of covariates (for row
# `row` of `rows` of newdata) make formulas too long for a model.
.pex_standard_refuse <- function(fn, k, row, rows) {
  stop(fn, "(): 'standardize' gives ", k, " different combinations of the covariates",
       if (rows > 1L) paste0(" for row ", row, " of 'newdata'"), ": a standardised curve ",
       "adds up a curve for each, and its formulas would be longer than the ",
       .pex_max_formula_chars, " characters a formula may have. Round or group continuous ",
       "covariates, such as age in bands of 10 years.", call. = FALSE)
}

# The people of `standardize` for each curve of a standardised fit (D219):
# each row of `newdata` (one curve without it) sets the covariates it names
# for everyone, who keep their other covariates. Returns `people`, the
# different combinations of the covariates of each curve stacked, their
# `count` of people, the `group` (curve) of each, the curves' `labels` and
# the number of people `n`.
.pex_standard_patterns <- function(fit, newdata, standardize, fn) {
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!is.data.frame(standardize) || nrow(standardize) == 0L) {
    refuse("'standardize' must be a data frame with a row per person.")
  }
  covariates <- unique(fit$covdata$covnames)
  if (length(covariates) == 0L) {
    refuse("the fit has no covariates, so its curve is the same for everyone: leave out ",
           "'standardize'.")
  }
  labels <- if (is.null(newdata)) data.frame(row.names = 1L) else
    as.data.frame(newdata, stringsAsFactors = FALSE)
  if (nrow(labels) == 0L) refuse("'newdata' has no rows.")
  set <- intersect(names(labels), covariates)
  own <- setdiff(covariates, set)
  missing <- setdiff(own, names(standardize))
  if (length(missing) > 0L) {
    refuse("'standardize' has no column for the covariate ", .pex_q(missing[1L]), " of the fit.")
  }
  na_rows <- which(rowSums(is.na(standardize[own])) > 0L)
  if (length(na_rows) > 0L) {
    refuse("row ", na_rows[1L], " of 'standardize' has a missing covariate value.")
  }
  pieces <- lapply(seq_len(nrow(labels)), function(r) {
    people <- standardize[own]
    for (v in set) people[[v]] <- rep(labels[[v]][r], nrow(people))
    people <- people[covariates]
    key <- do.call(paste, c(lapply(people, as.character), sep = "\r"))
    first <- !duplicated(key)
    list(people = people[first, , drop = FALSE],
         count = tabulate(match(key, key[first]), sum(first)))
  })
  sizes <- vapply(pieces, \(p) nrow(p$people), 1L)
  big <- which(sizes > .pex_max_standard_patterns)
  if (length(big) > 0L) .pex_standard_refuse(fn, sizes[big[1L]], big[1L], nrow(labels))
  people <- do.call(rbind, lapply(pieces, `[[`, "people"))
  row.names(people) <- NULL
  list(people = people, count = unlist(lapply(pieces, `[[`, "count")),
       group = rep(seq_along(pieces), sizes), labels = labels, n = nrow(standardize))
}

# The standardised curves (D219) from `out`, which has a curve for each
# combination of covariates of `std`: each curve's survival is the mean of
# its combinations' survivals weighted by their numbers of people, its
# probability 1 - S(t + h) / S(t) of that mean, and a cure model's cure
# fraction the mean of theirs, without an interval. A curve whose people all
# have the same covariates keeps the formulas of that combination.
.pex_standard_curve <- function(out, std, clock, fn) {
  f <- out$formulas
  # A term of a sum: a call such as surv_weibull(...) as it is, else in
  # parentheses.
  term <- function(x) {
    vapply(x, function(text) {
      e <- str2lang(text)
      head <- if (is.call(e) && is.name(e[[1L]])) as.character(e[[1L]]) else ""
      if (head == "(" || (nzchar(head) && make.names(head) == head)) text else
        paste0("(", text, ")")
    }, "", USE.NAMES = FALSE)
  }
  weigh <- \(x, n) paste(ifelse(n == 1L, x, paste0(n, " * ", x)), collapse = " + ")
  end <- stats::setNames(paste0("(", clock, " + cycle_length)"), clock)
  groups <- split(seq_along(std$group), std$group)
  mean_of <- function(x, i) {
    if (length(i) == 1L) return(x[i])
    paste0("(", weigh(term(x[i]), std$count[i]), ") / ", sum(std$count[i]))
  }
  formulas <- std$labels
  formulas$survival <- vapply(groups, \(i) mean_of(f$survival, i), "", USE.NAMES = FALSE)
  formulas$probability <- vapply(groups, function(i) {
    if (length(i) == 1L) return(f$probability[i])
    n <- std$count[i]
    # The survival of the mean falls to 0 only far out, where everyone has
    # died: the probability is then 1.
    paste0("1 - (", weigh(term(.pex_rename_symbols(f$survival[i], end)), n), ") / pmax(",
           weigh(term(f$survival[i]), n), ", 1e-300)")
  }, "", USE.NAMES = FALSE)
  if (!is.null(f$cure_fraction)) {
    formulas$cure_fraction <- vapply(groups, \(i) mean_of(f$cure_fraction, i), "",
                                     USE.NAMES = FALSE)
    cf <- out$cure_fraction
    one <- \(x) vapply(groups, \(i) if (length(i) == 1L) x[i] else NA_real_, 1)
    out$cure_fraction <- cbind(std$labels, estimate = vapply(groups, function(i) {
      sum(std$count[i] * cf$estimate[i]) / sum(std$count[i])
    }, 1), lower = one(cf$lower), upper = one(cf$upper))
    row.names(out$cure_fraction) <- NULL
  }
  row.names(formulas) <- NULL
  texts <- c("survival", "probability", "cure_fraction")
  long <- which(apply(nchar(as.matrix(formulas[intersect(texts, names(formulas))])), 1L, max) >
                  .pex_max_formula_chars)
  if (length(long) > 0L) {
    .pex_standard_refuse(fn, length(groups[[long[1L]]]), long[1L], length(groups))
  }
  out$formulas <- formulas
  out$curve$standardized <- std$n
  out
}

.pex_fit_curve <- function(est, name, unit, clock, fn) {
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  helper <- est$helper
  pars <- est$pars
  n_par <- length(pars)
  log_scale <- est$log_scale
  coefs <- est$coefs
  patterns <- est$patterns
  opt <- est$opt
  v <- est$cov
  knots <- est$knots
  estimates <- est$estimates
  # A Bayesian fit (item 147): the posterior medians and covariance.
  if (!is.null(est$bayes)) {
    estimates <- apply(est$bayes$draws, 2L, stats::median)
    v <- stats::cov(est$bayes$draws[, opt, drop = FALSE])
  }
  n_est <- length(estimates)
  cure <- est$cure
  link <- if (!is.null(cure)) .pex_cure_links[[cure$link]]

  # Names: <name>_<parameter> and <name>_<coefficient made a valid name>; a
  # cure fraction's says the scale of its link, as its value is on it.
  par_suffix <- pars
  if (!is.null(cure)) par_suffix[1L] <- paste0(link$prefix, "theta")
  suffix <- c(par_suffix, gsub("^_+|_+$", "", gsub("[^A-Za-z0-9.]+", "_", coefs)))
  par_names <- paste0(name, "_", suffix)
  dup <- which(duplicated(par_names))
  if (length(dup) > 0L) {
    first <- match(par_names[dup[1L]], par_names)
    refuse("the fit's estimates ", .pex_q(c(pars, coefs)[first]), " and ",
           .pex_q(c(pars, coefs)[dup[1L]]), " would both be named ", .pex_q(par_names[first]),
           ": rename the covariate in the data.")
  }
  long <- par_names[nchar(par_names) > .pex_max_name_chars]
  if (length(long) > 0L) {
    refuse("the parameter name ", .pex_q(long[1L]), " is longer than ", .pex_max_name_chars,
           " characters: choose a shorter 'name'.")
  }
  reserved <- par_names[par_names %in% .pex_reserved_names()]
  if (length(reserved) > 0L) {
    refuse(.pex_q(reserved[1L]), " is a reserved name: choose another 'name'.")
  }

  label <- est$label %||% .pex_fit_label(helper, cure, knots)
  on_log <- c(log_scale, rep(FALSE, length(coefs)))
  coef_text <- character(0)
  if (length(coefs) > 0L) {
    owner_log <- log_scale[match(patterns$owner, pars)]
    owner_text <- ifelse(owner_log, paste0("log(", patterns$owner, ")"), patterns$owner)
    if (!is.null(cure)) owner_text[patterns$owner == pars[1L]] <- link$of
    coef_text <- paste0("coefficient of ", patterns$column, " on ", owner_text)
  }
  par_text <- pars
  if (!is.null(cure)) par_text[1L] <- paste0("theta, the cure fraction", link$scale)
  description <- paste0(name, " (", label, "): ", c(par_text, coef_text))
  fixed <- !seq_len(n_est) %in% opt
  se <- rep(NA_real_, n_est)
  se[opt] <- sqrt(diag(v))
  parameters <- data.frame(
    name = par_names, description = description,
    value = ifelse(on_log, exp(estimates), estimates),
    dist = ifelse(fixed, "fixed", ifelse(on_log, "lognormal", "normal")),
    se = se, min = NA_real_, max = NA_real_, dsa_low = NA_real_, dsa_high = NA_real_,
    source = "", unit = "", confidential = FALSE
  )
  correlations <- data.frame(parameter_1 = character(0), parameter_2 = character(0),
                             correlation = numeric(0))
  if (length(opt) > 1L) {
    r <- stats::cov2cor(v)
    pairs <- which(upper.tri(r), arr.ind = TRUE)
    pairs <- pairs[order(pairs[, 1L], pairs[, 2L]), , drop = FALSE]
    rho <- r[pairs]
    kept <- rho != 0
    correlations <- data.frame(parameter_1 = par_names[opt][pairs[kept, 1L]],
                               parameter_2 = par_names[opt][pairs[kept, 2L]],
                               correlation = rho[kept])
  }

  per_year <- c(years = "", months = " * 12", weeks = " * 365.25 / 7", days = " * 365.25")[[unit]]
  coef_names <- par_names[-seq_len(n_par)]
  rows <- seq_len(nrow(patterns$design))
  # Parameter j of row i with its covariates' effects.
  parameter_text <- function(i, j) {
    k <- which(patterns$owner == pars[j])
    .pex_fit_parameter_text(par_names[j], coef_names[k], patterns$design[i, k], log_scale[j])
  }
  curve_pars <- if (is.null(cure)) seq_along(pars) else seq_along(pars)[-1L]
  arguments <- vapply(rows, function(i) {
    text <- vapply(curve_pars, \(j) parameter_text(i, j), "")
    if (is.null(knots)) return(paste(text, collapse = ", "))
    paste0("c(", paste(text, collapse = ", "), "), c(",
           paste(.pex_num_text(knots), collapse = ", "), ")")
  }, "")
  formulas <- patterns$labels
  surv_at_start <- paste0("surv_", helper, "(", clock, per_year, ", ", arguments, ")")
  if (!is.null(est$custom)) {
    # A distribution of one's own (item 210): its cumulative hazard written
    # out with the model's time and the parameters.
    end <- if (nzchar(per_year)) paste0("(", clock, " + cycle_length)", per_year) else
      paste0(clock, " + cycle_length")
    own <- .pex_custom_formulas(est$custom, rows, parameter_text, paste0(clock, per_year), end)
    formulas$survival <- own$survival
    formulas$probability <- own$probability
  } else if (is.null(cure)) {
    formulas$survival <- surv_at_start
    formulas$probability <- paste0("tp_", helper, "(", clock, per_year, ", cycle_length",
                                   per_year, ", ", arguments, ")")
  } else {
    # The cure fraction, and 1 - S(t + h) / S(t) from the curve at the start
    # and at the end of the cycle, as no tp_*() helper has a cure fraction.
    theta <- link$inverse(vapply(rows, \(i) parameter_text(i, 1L), ""))
    end <- if (nzchar(per_year)) paste0("(", clock, " + cycle_length)", per_year) else
      paste0(clock, " + cycle_length")
    surv_at_end <- paste0("surv_", helper, "(", end, ", ", arguments, ")")
    if (cure$mixture) {
      mixture <- function(s) paste0(theta, " + (1 - ", theta, ") * ", s)
      formulas$survival <- mixture(surv_at_start)
      formulas$probability <- paste0("1 - (", mixture(surv_at_end), ") / (",
                                     mixture(surv_at_start), ")")
    } else {
      formulas$survival <- paste0(theta, "^(1 - ", surv_at_start, ")")
      formulas$probability <- paste0("1 - ", theta, "^(", surv_at_start, " - ", surv_at_end, ")")
    }
    formulas$cure_fraction <- theta
  }
  row.names(formulas) <- NULL
  out <- list(parameters = parameters, correlations = correlations, formulas = formulas)
  curve <- list(name = name, distribution = helper, label = label, unit = unit, clock = clock)
  if (!is.null(knots)) curve$knots <- unname(knots)
  if (!is.null(est$custom)) {
    curve$custom <- est$custom[c("name", "label", "cumhaz", "hazard", "pars", "location")]
  }
  if (!is.null(est$bayes)) {
    b <- est$bayes
    draws <- b$draws[, opt, drop = FALSE]
    colnames(draws) <- par_names[opt]
    natural <- draws
    natural[, on_log[opt]] <- exp(draws[, on_log[opt]])
    out$samples <- as.data.frame(natural)
    chains <- array(draws, c(b$n_draws, b$n_chains, length(opt)),
                    dimnames = list(NULL, NULL, par_names[opt]))
    out$bayes <- list(chains = chains, acceptance = b$acceptance, rhat = .pex_rhat(chains),
                      ess = .pex_ess(chains), dic = b$dic, p_d = b$p_d, prior = b$prior)
  }
  if (!is.null(cure)) {
    curve$cure <- if (cure$mixture) "mixture" else "non_mixture"
    curve$link <- cure$link
    # The cure fraction of each row with its 95% interval (D111), from the
    # normal distribution of its linear predictor on the link's scale, which
    # the PSA draws from: the cure fraction and its coefficients, a row of
    # the design `a` over all estimates. The bounds are sorted, as the
    # log(-log) link decreases.
    on_theta <- patterns$owner == pars[1L]
    a <- cbind(1, matrix(0, length(rows), n_par - 1L),
               patterns$design * rep(on_theta, each = length(rows)))
    lp <- drop(a %*% estimates)
    a_opt <- a[, opt, drop = FALSE]
    sd <- if (length(opt) > 0L) sqrt(pmax(rowSums((a_opt %*% v) * a_opt), 0)) else 0 * lp
    z <- stats::qnorm(0.975)
    ends <- cbind(link$inverse_value(lp - z * sd), link$inverse_value(lp + z * sd))
    cure_fraction <- patterns$labels
    cure_fraction$estimate <- link$inverse_value(lp)
    cure_fraction$lower <- pmin(ends[, 1L], ends[, 2L])
    cure_fraction$upper <- pmax(ends[, 1L], ends[, 2L])
    row.names(cure_fraction) <- NULL
    out$cure_fraction <- cure_fraction
    if (cure$link == "identity") .pex_warn_identity_cure(lp, sd, fn)
  }
  structure(c(out, list(curve = curve, statistics = est$statistics)),
            class = "pex_survival_fit")
}

# Warnings of the cure fractions of a cure model with the identity link
# (D122), which the PSA draws from normal distributions on their own scale:
# `theta` holds each row's cure fraction and `sd` its standard deviation in
# the PSA (0 if fixed). A cure fraction below 0 or above 1 gives a curve that
# is not a survival curve; one of exactly 0 or 1 that the PSA draws is where
# flexsurvcure's optimiser stops at a bound; and a cure fraction inside 0 to 1
# whose draws fall outside it in more than 0.1% of samples, pex_validate()'s
# threshold for values below 0, gives such curves in those samples.
.pex_warn_identity_cure <- function(theta, sd, fn) {
  where <- function(i) {
    if (length(theta) == 1L) return("")
    paste0(" in ", if (length(i) == 1L) "row " else "rows ", .pex_and(i), " of the formulas")
  }
  their <- \(i, one, several) if (length(i) == 1L) one else several
  drawn <- sd > 0
  share <- numeric(length(theta))
  share[drawn] <- stats::pnorm(0, theta[drawn], sd[drawn]) +
    stats::pnorm(1, theta[drawn], sd[drawn], lower.tail = FALSE)
  in_samples <- function(i) {
    paste0(if (length(i) > 1L) "up to ", signif(100 * max(share[i]), 2), "% of PSA samples")
  }
  logistic <- "; the logistic link keeps cure fractions between 0 and 1."
  outside <- which(theta < 0 | theta > 1)
  if (length(outside) > 0L) {
    side <- if (all(theta[outside] < 0)) {
      "below 0"
    } else if (all(theta[outside] > 1)) {
      "above 1"
    } else {
      "outside 0 to 1"
    }
    warning(fn, "(): the cure fraction is ", side, where(outside), " (",
            .pex_and(signif(theta[outside], 3)), "), so ",
            their(outside, "its curve is not a survival curve",
                  "their curves are not survival curves"), logistic, call. = FALSE)
  }
  bound <- which(drawn & (theta == 0 | theta == 1))
  if (length(bound) > 0L) {
    value <- if (all(theta[bound] == 0)) "0" else if (all(theta[bound] == 1)) "1" else "0 or 1"
    warning(fn, "(): the cure fraction is ", value, where(bound), ", the bound of its range ",
            "with the identity link, where the fit has stopped: ",
            their(bound, "its standard error is", "their standard errors are"),
            " not reliable, and ",
            their(bound, "its normal distribution", "their normal distributions"),
            " would give values outside 0 to 1, whose curves are not survival curves, in ",
            in_samples(bound), ".", call. = FALSE)
  }
  inside <- which(theta > 0 & theta < 1 & share > 0.001)
  if (length(inside) > 0L) {
    warning(fn, "(): with the identity link, ",
            their(inside, "the normal distribution of the cure fraction",
                  "the normal distributions of the cure fractions"),
            where(inside), " would give values outside 0 to 1, ",
            "whose curves are not survival curves, in ", in_samples(inside), logistic,
            call. = FALSE)
  }
}

# The covariate patterns of the curves: `labels` (newdata, or every
# combination of the levels of factor covariates), `design` (one row per
# pattern, one column per coefficient of the fit, as flexsurv's
# form.model.matrix() builds it) and, for each coefficient, the parameter it
# acts on (`owner`) and its covariate column (`column`). `cure_model` says
# whether the fit is a cure model, whose labels go beside its cure fractions.
.pex_fit_patterns <- function(fit, newdata, coefs, cure_model, fn) {
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (is.null(newdata) && length(coefs) == 0L) {
    return(list(labels = data.frame(row.names = 1L), design = matrix(0, 1L, 0L),
                owner = character(0), column = character(0)))
  }
  terms <- stats::delete.response(fit$covdata$terms)
  if (length(coefs) > 0L && (!inherits(terms, "terms") || !is.list(fit$all.formulae))) {
    refuse("PExEasy does not recognise the covariates of this fit.")
  }
  # The columns of `formulas` that hold formulas: a column of labels cannot
  # take their names, in any fit, so that a cure model's cure fraction is
  # never mistaken for one; nor, in a cure model, those of the element
  # `cure_fraction` that hold its estimate and interval (D111).
  reserved <- c("survival", "probability", "cure_fraction")
  interval <- if (cure_model) c("estimate", "lower", "upper") else character(0)
  if (is.null(newdata)) {
    vars <- as.list(attr(terms, "variables"))[-1L]
    var_names <- vapply(vars, \(v) paste(deparse(v), collapse = ""), "")
    taken <- intersect(var_names, reserved)
    if (length(taken) > 0L) {
      refuse("the fit's covariate ", .pex_q(taken[1L]), " has the name of a column that holds ",
             "the formulas: rename it in the data and fit the curve again.")
    }
    taken <- intersect(var_names, interval)
    if (length(taken) > 0L) {
      refuse("the fit's covariate ", .pex_q(taken[1L]), " has the name of a column of the ",
             "element 'cure_fraction', which holds each cure fraction with its 95% interval: ",
             "rename it in the data and fit the curve again.")
    }
    xlev <- fit$covdata$xlev
    classes <- attr(terms, "dataClasses")[var_names]
    factor_var <- vapply(vars, is.name, logical(1)) & var_names %in% names(xlev) &
      classes %in% c("factor", "character")
    if (!all(factor_var)) {
      refuse("give the values of the fit's covariates in 'newdata', one row per curve: ",
             "without it, only fits whose covariates are all factors of the data have a ",
             "curve for each combination of levels, and ", .pex_q(var_names[!factor_var][1L]),
             " is not one.")
    }
    # The first covariate varies slowest.
    newdata <- expand.grid(rev(xlev[var_names]), KEEP.OUT.ATTRS = FALSE,
                           stringsAsFactors = FALSE)[var_names]
  } else {
    if (!is.data.frame(newdata)) newdata <- as.data.frame(newdata, stringsAsFactors = FALSE)
    if (nrow(newdata) == 0L) refuse("'newdata' has no rows.")
    taken <- intersect(names(newdata), reserved)
    if (length(taken) > 0L) {
      refuse("'newdata' cannot have a column named ", .pex_q(taken[1L]), ", which holds the ",
             "formulas.")
    }
    taken <- intersect(names(newdata), interval)
    if (length(taken) > 0L) {
      refuse("'newdata' cannot have a column named ", .pex_q(taken[1L]), " in a cure model, ",
             "whose element 'cure_fraction' holds each cure fraction with its 95% interval in ",
             "columns 'estimate', 'lower' and 'upper'.")
    }
  }
  if (length(coefs) == 0L) {
    return(list(labels = newdata, design = matrix(0, nrow(newdata), 0L),
                owner = character(0), column = character(0)))
  }
  covariates <- unique(fit$covdata$covnames)
  missing <- setdiff(covariates, names(newdata))
  if (length(missing) > 0L) {
    refuse("'newdata' has no column for the covariate ", .pex_q(missing[1L]), " of the fit.")
  }
  na_rows <- which(rowSums(is.na(newdata[covariates])) > 0L)
  if (length(na_rows) > 0L) {
    refuse("row ", na_rows[1L], " of 'newdata' has a missing covariate value.")
  }
  frame <- tryCatch({
    mf <- stats::model.frame(terms, newdata, xlev = fit$covdata$xlev, na.action = stats::na.pass)
    classes <- attr(terms, "dataClasses")
    if (!is.null(classes)) stats::.checkMFClasses(classes, mf)
    mf
  }, error = function(e) {
    refuse("the covariates in 'newdata' cannot be read as in the fit (", conditionMessage(e), ").")
  })
  # As flexsurv's compress.model.matrices(): the first column (the intercept)
  # of each formula's model matrix is dropped, and the coefficients of an
  # ancillary parameter are named parameter(column).
  forms <- fit$all.formulae
  forms[[1L]] <- stats::delete.response(stats::terms(forms[[1L]]))
  design <- owner <- column <- NULL
  for (i in seq_along(forms)) {
    x <- stats::model.matrix(forms[[i]], frame, contrasts.arg = fit$all.contrasts[[i]])
    x <- x[, -1L, drop = FALSE]
    column <- c(column, colnames(x))
    owner <- c(owner, rep(names(forms)[i], ncol(x)))
    if (i > 1L) colnames(x) <- paste0(names(forms)[i], "(", colnames(x), ")")
    design <- cbind(design, x)
  }
  same_mx <- vapply(fit$dlist$pars, \(p) identical(which(owner == p), as.integer(fit$mx[[p]])),
                    logical(1))
  if (!identical(colnames(design), coefs) || nrow(design) != nrow(newdata) || !all(same_mx)) {
    refuse("PExEasy does not recognise the covariates of this fit.")
  }
  bad <- which(rowSums(!is.finite(design)) > 0L)
  if (length(bad) > 0L) {
    refuse("the covariates of row ", bad[1L], " of 'newdata' give a value that is not a ",
           "finite number.")
  }
  list(labels = newdata, design = design, owner = owner, column = column)
}

# A parameter of a curve with its covariates' effects, on the scale on which
# flexsurv estimated it: `scale * exp(groupPoor + age * 62.5)` on the log
# scale, `mu + groupPoor` on its own. A covariate's value is written as a
# factor unless it is 1, and left out when it is 0.
.pex_fit_parameter_text <- function(parameter, coefficients, values, log_scale) {
  used <- values != 0
  if (!any(used)) return(parameter)
  values <- values[used]
  value_text <- .pex_num_text(values)
  value_text[values < 0] <- paste0("(", value_text[values < 0], ")")
  effects <- ifelse(values == 1, coefficients[used],
                    paste0(coefficients[used], " * ", value_text))
  effects <- paste(effects, collapse = " + ")
  if (log_scale) paste0(parameter, " * exp(", effects, ")") else paste0(parameter, " + ", effects)
}

# "686 people, 299 events", for the print methods.
.pex_fit_data_text <- function(n, events, entry = FALSE) {
  # With entry times, a row may be a part of a person's follow-up, such as
  # the intervals of pex_ipcw()'s data, so rows are counted, not people.
  who <- if (entry) {
    paste0(if (n == 1) " row" else " rows", " (each followed from its entry time), ")
  } else if (n == 1) " person, " else " people, "
  paste0(format(n, big.mark = ","), who, format(events, big.mark = ","),
         if (events == 1) " event" else " events")
}

#' @export
print.pex_survival_fit <- function(x, ...) {
  cv <- x$curve
  cat("Survival curve ", .pex_q(cv$name), ": ", cv$label,
      if (identical(cv$source, "parameters")) ", parameters in " else ", fitted in ", cv$unit,
      if (!is.null(cv$software)) paste0(", converted from ", .pex_software_labels[[cv$software]]),
      "; formulas on the clock ", .pex_q(cv$clock), "\n", sep = "")
  if (isTRUE(cv$relative)) {
    cat("Relative survival: combine the curve with the population's survival.\n")
  }
  if (!is.null(cv$standardized)) {
    cat("Standardised: each curve is the mean of the curves of ",
        prettyNum(cv$standardized, big.mark = ","), " people\n", sep = "")
  }
  # An average of curves (D253): its weights.
  if (!is.null(x$weights)) {
    wt <- x$weights
    cat("Weights: ", paste0(wt$label, " ", format(round(wt$weight, 3), nsmall = 3),
                            collapse = ", "), "\n", sep = "")
  }
  if (!is.null(x$bayes)) {
    b <- x$bayes
    cat("Bayesian fit: ", dim(b$chains)[2L], " chains of ",
        prettyNum(dim(b$chains)[1L], big.mark = ","), " draws, ",
        format(round(100 * mean(b$acceptance))), "% accepted; largest R-hat ",
        format(round(max(b$rhat), 3), nsmall = 3), ", smallest effective sample size ",
        prettyNum(round(min(b$ess)), big.mark = ","), "; DIC ", format(round(b$dic, 2), nsmall = 2),
        "; values are posterior medians\n", sep = "")
  }
  st <- x$statistics
  if (!is.null(st)) {
    cat(.pex_fit_data_text(st$n, st$events), "; log-likelihood ",
        format(round(st$log_likelihood, 2), nsmall = 2), ", AIC ",
        format(round(st$aic, 2), nsmall = 2), ", BIC ", format(round(st$bic, 2), nsmall = 2),
        " counting people, ", format(round(st$bic_events, 2), nsmall = 2), " counting events",
        "\n", sep = "")
  }
  cat("\n")
  p <- x$parameters
  print(data.frame(name = p$name, dist = p$dist, value = signif(p$value, 6),
                   se = signif(p$se, 6)), row.names = FALSE)
  n_cor <- nrow(x$correlations)
  cat("\n", n_cor, if (n_cor == 1L) " correlation" else " correlations",
      " between the parameters\n", sep = "")
  f <- x$formulas
  labels <- f[setdiff(names(f), c("survival", "probability", "cure_fraction"))]
  cure <- NULL
  if (!is.null(f$cure_fraction)) {
    env <- new.env(parent = .pex_sandbox())
    for (j in seq_len(nrow(p))) assign(p$name[j], p$value[j], envir = env)
    cure <- vapply(f$cure_fraction, \(text) .pex_eval(.pex_parse(text, "print"), env, 1L, "print"),
                   numeric(1))
  }
  tags <- c("survival:", "probability:", if (!is.null(cure)) "cure fraction:")
  tags <- formatC(tags, width = -max(nchar(tags)) - 1L)
  for (i in seq_len(nrow(f))) {
    cat("\n")
    if (ncol(labels) > 0L) {
      values <- vapply(labels, \(col) as.character(col[i]), "")
      cat(paste0(names(labels), " = ", values, collapse = ", "), "\n", sep = "")
    }
    cat("  ", tags[1], f$survival[i], "\n  ", tags[2], f$probability[i], "\n", sep = "")
    if (!is.null(cure)) {
      # A curve with fixed parameters has no interval (D121).
      cf <- x$cure_fraction
      interval <- if (!is.null(cf) && isTRUE(cf$lower[i] < cf$upper[i])) {
        paste0(" (95% interval ", signif(cf$lower[i], 4), " to ", signif(cf$upper[i], 4), ")")
      }
      cat("  ", tags[3], f$cure_fraction[i], " = ", signif(cure[[i]], 4), interval, "\n", sep = "")
    }
  }
  invisible(x)
}

#' A Kaplan-Meier curve with a parametric tail
#'
#' Joins the Kaplan-Meier curve of the data a curve was fitted to with the
#' fitted curve at a chosen time: the observed curve during follow-up and the
#' fitted curve after it, as many submissions to NICE do (NICE DSU TSD 14).
#' The Kaplan-Meier curve becomes a lookup table of the model, and the
#' formulas follow it before `at` and the fitted curve, scaled to meet it,
#' from `at` on: S(t) = KM(t) for t < `at`, and KM(`at`) S_fit(t) /
#' S_fit(`at`) after. With `fit = "after"`, the tail is instead fitted again
#' to the data after `at` only, as many appraisals do: to the people still at
#' risk at `at`, in the time since `at`, so that S(t) = KM(`at`) S_after(t -
#' `at`) after `at`.
#'
#' @param x The curve to follow from `at` on: curves from
#'   [pex_fit_survival()], which keep their data, with `distribution` naming
#'   one of them, or one curve from [pex_survival_fit()],
#'   [pex_fit_survival()] or [pex_survival_curve()] with its patient data in
#'   `data`.
#' @param at The time, in the curve's unit, at which the fitted curve takes
#'   over: within the follow-up of each group, before its Kaplan-Meier curve
#'   reaches 0.
#' @param distribution For curves from [pex_fit_survival()], the curve to
#'   follow, such as `"weibull"`, or `"average"` for the average of all the
#'   fitted curves ([pex_average_curves()], D415), weighted by `weights`; it
#'   can be left out when there is only one.
#' @param data For one curve, the patient data: a data frame with the times,
#'   in the curve's unit, in the column `time`, the events (1 or `TRUE` for an
#'   event, 0 or `FALSE` for censoring) in the column `event` and, for a curve
#'   with a formula per group, the groups in the column of the curve's
#'   formulas that names them.
#' @param fit `"all"` (the default) for the curve as fitted to all the data,
#'   scaled to meet the Kaplan-Meier curve at `at`, or `"after"` for the same
#'   distribution fitted again, by [pex_fit_survival()] with the same groups,
#'   unit, clock and cure model, to the times after `at` of the people still
#'   at risk at `at`, measured from `at`. Its parameters are named
#'   `<name>_tail_...`, so that they differ from those of the curve fitted to
#'   all the data; each group needs an event after `at`. Only for curves from
#'   [pex_fit_survival()], which keep their data. With `distribution =
#'   "average"`, each distribution is fitted again and the refitted curves
#'   averaged.
#' @param weights With `distribution = "average"`, the weights of the curves
#'   in the average, as [pex_average_curves()] takes them: `"aic"` (the
#'   default), `"bic"`, `"best"` or numbers.
#'
#' @details A Markov model's probability of the transition in the cycle from
#'   t to t + h is 1 - S(t + h) / S(t) of the joined curve: from the
#'   Kaplan-Meier curve while t + h is at most `at`, the fitted curve's own
#'   formula once t is at least `at`, and both in the cycle that crosses
#'   `at`. The Kaplan-Meier tables are fixed in the probabilistic analysis,
#'   where the fitted curve's parameters vary as they do without them, and
#'   the curve meets the table at `at` in every sample. With `fit = "after"`,
#'   the tail's formulas take the time since `at`, `pmax(t - at, 0)`, so that
#'   the tail starts at 1 and needs no scaling.
#'
#' @return A `pex_survival_fit` object, as [pex_survival_fit()] returns, with
#'   the fitted curve's parameters and correlations, its `formulas` joined to
#'   the Kaplan-Meier tables, `tables` (rows of a model's `tables`: `name`,
#'   `x`, `y`, a table per group named `<name>_km` or `<name>_km_<group>`,
#'   from 0 to the last event time at or before `at`), and `km_at` and
#'   `km_fit` (`fit`) in `curve`; with `fit = "after"`, the parameters,
#'   correlations and `statistics` are those of the curve fitted to the later
#'   data.
#'   [pex_add_survival_fit()] adds the parameters, correlations and tables to
#'   a model.
#' @seealso [pex_fit_survival()], [pex_add_survival_fit()]
#' @references
#' Latimer N. *NICE DSU Technical Support Document 14: survival analysis for
#' economic evaluations alongside clinical trials - extrapolation with
#' patient-level data*. 2011 (updated 2013).
#' @export
#'
#' @examples
#' # Times to death of 200 people followed for up to 4 years, simulated here
#' set.seed(1)
#' t <- rweibull(200, shape = 1.2, scale = 5)
#' trial <- data.frame(years = pmin(t, 4), died = t <= 4)
#' fits <- pex_fit_survival(trial, "years", "died", "os",
#'                          distributions = c("weibull", "lognormal"))
#' # The Kaplan-Meier curve for 3 years, then the Weibull curve
#' x <- pex_km_tail(fits, at = 3, distribution = "weibull")
#' x$formulas$survival
#' head(x$tables)
#' # The Kaplan-Meier curve for 2 years, then a Weibull curve fitted to the
#' # people still alive at 2 years, in the time since then
#' later <- pex_km_tail(fits, at = 2, distribution = "weibull", fit = "after")
#' later$parameters[, c("name", "value", "se")]
pex_km_tail <- function(x, at, distribution = NULL, data = NULL, fit = "all",
                        weights = "aic") {
  fn <- "pex_km_tail"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!is.numeric(at) || length(at) != 1L || !is.finite(at) || at <= 0) {
    refuse("'at' must be a time above 0, in the curve's unit.")
  }
  if (!is.character(fit) || length(fit) != 1L || is.na(fit) || !fit %in% c("all", "after")) {
    refuse("'fit' must be \"all\", for the curve fitted to all the data, or \"after\", for ",
           "the curve fitted again to the data after 'at'.")
  }
  after <- fit == "after"
  average <- identical(distribution, "average")
  if (inherits(x, "pex_survival_fits")) {
    fitted <- names(x)
    if (length(fitted) == 0L) refuse("no curve of 'x' converged, so there is none to follow.")
    if (is.null(distribution) && length(fitted) == 1L) distribution <- fitted
    if (average && length(fitted) < 2L) {
      refuse("an average needs two or more fitted curves; ", length(fitted), " converged.")
    }
    if (!average && (!is.character(distribution) || length(distribution) != 1L ||
                     !distribution %in% fitted)) {
      refuse("'distribution' must name the curve to follow: one of ",
             paste(.pex_q(fitted), collapse = ", "), ", or \"average\".")
    }
    dat <- attr(x, "data")
    # The average of the fitted curves as the tail (D415).
    x <- if (average) pex_average_curves(x, weights = weights) else x[[distribution]]
    t <- dat$time
    d <- dat$event
    # The fit's case weights and entry times (item 122), which its
    # Kaplan-Meier curve and the fit after `at` take too (D417).
    w <- dat$weights
    e <- dat$entry
    group_name <- dat$group_name
    g <- if (is.null(group_name)) NULL else dat$levels[dat$group]
  } else if (inherits(x, "pex_survival_fit")) {
    if (after) {
      refuse("fit = \"after\" fits the curve again, which needs curves from ",
             "pex_fit_survival(): they keep their data and how they were fitted.")
    }
    if (!is.data.frame(data) || !all(c("time", "event") %in% names(data))) {
      refuse("'data' must be the patient data the curve was fitted to: a data frame with the ",
             "columns 'time' and 'event'.")
    }
    t <- data$time
    d <- data$event
    w <- e <- NULL
    if (is.logical(d)) d <- as.numeric(d)
    if (!is.numeric(t) || anyNA(t) || any(!is.finite(t) | t <= 0)) {
      refuse("the column 'time' of 'data' must hold times above 0.")
    }
    if (!is.numeric(d) || anyNA(d) || any(d != 0 & d != 1)) {
      refuse("the column 'event' of 'data' must hold 1 (event) or 0 (censored), or TRUE and ",
             "FALSE.")
    }
    labels <- setdiff(names(x$formulas), c("survival", "probability", "cure_fraction"))
    group_name <- NULL
    g <- NULL
    if (nrow(x$formulas) > 1L) {
      if (length(labels) != 1L) {
        refuse("the curve has a formula for each combination of several covariates; a ",
               "Kaplan-Meier curve can be joined to curves with a formula for each group of one ",
               "column.")
      }
      group_name <- labels
      if (!group_name %in% names(data)) {
        refuse("'data' has no column ", .pex_q(group_name), ", which names the groups of the ",
               "curve's formulas.")
      }
      g <- as.character(data[[group_name]])
    }
  } else {
    refuse("'x' must be curves from pex_fit_survival(), or a curve from pex_survival_fit(), ",
           "pex_fit_survival() or pex_survival_curve().")
  }
  cv <- x$curve
  if (isTRUE(cv$relative)) {
    refuse("a relative survival curve is combined with the population's survival, so it ",
           "cannot be joined to the Kaplan-Meier curve of all deaths.")
  }

  fm <- x$formulas
  groups <- if (is.null(group_name)) NA_character_ else as.character(fm[[group_name]])
  suffix <- gsub("^_+|_+$", "", gsub("[^A-Za-z0-9.]+", "_", groups))
  bad <- !nzchar(suffix) | duplicated(suffix)
  suffix[bad] <- seq_along(suffix)[bad]
  km_names <- if (is.null(group_name)) paste0(cv$name, "_km") else
    paste0(cv$name, "_km_", suffix)
  unit_text <- c(years = "", months = " * 12", weeks = " * 365.25 / 7",
                 days = " * 365.25")[[cv$unit]]
  clock <- cv$clock
  now <- paste0(clock, unit_text)
  then <- if (nzchar(unit_text)) paste0("(", clock, " + cycle_length)", unit_text) else
    paste0(clock, " + cycle_length")
  a <- .pex_num_text(at)
  # A formula whose outermost call is an operator, such as a cure model's,
  # in parentheses.
  wrap <- function(s) {
    e <- parse(text = s, keep.source = FALSE)[[1L]]
    if (!is.call(e) || grepl("^[A-Za-z.(]", as.character(e[[1L]]))) s else paste0("(", s, ")")
  }
  # `at` in the model's years, the unit of the formulas' clock.
  at_years <- .pex_num_text(at / .pex_unit_per_year[[cv$unit]])
  tables <- vector("list", nrow(fm))
  for (k in seq_len(nrow(fm))) {
    of_group <- if (is.null(group_name)) "" else paste0(" of the group ", .pex_q(groups[k]))
    rows <- if (is.null(group_name)) rep(TRUE, length(t)) else g == groups[k]
    if (!any(rows)) refuse("'data' has no rows", of_group, ".")
    last <- max(t[rows])
    if (at > last) {
      refuse("'at' (", format(at), ") is beyond the follow-up", of_group, ", which ends at ",
             format(last), ": the Kaplan-Meier curve says nothing after it.")
    }
    km <- .pex_kaplan_meier(t[rows], d[rows], if (!is.null(w)) w[rows], if (!is.null(e)) e[rows])
    km <- km[km$time <= at, , drop = FALSE]
    if (nrow(km) > 0L && km$survival[nrow(km)] <= 0) {
      refuse("the Kaplan-Meier curve", of_group, " reaches 0 at ",
             format(km$time[match(TRUE, km$survival <= 0)]), ", before 'at' (", format(at),
             "): join the curves at an earlier time.")
    }
    if (after && !any(d[rows & t > at] == 1)) {
      refuse("the data", of_group, " have no events after 'at' (", format(at), "), so no ",
             "curve can be fitted to them: join the curves at an earlier time.")
    }
    tables[[k]] <- data.frame(name = km_names[k], x = c(0, km$time), y = c(1, km$survival),
                              by = NA_real_)
  }
  if (after) {
    # The same distribution fitted again to the people still at risk at `at`,
    # in the time since `at`, with the groups in their order (D236).
    # With entry times, a person who enters after `at` enters the later
    # fit at their entry time less `at`; their weights stay theirs.
    later <- t > at
    cols <- make.unique(c(group_name, "time", "event", "weight", "entry"))
    n_cols <- length(cols)
    tail_data <- stats::setNames(data.frame(t[later] - at, d[later]), cols[n_cols - 3:2])
    if (!is.null(w)) tail_data[[cols[n_cols - 1L]]] <- w[later]
    if (!is.null(e)) tail_data[[cols[n_cols]]] <- pmax(e[later] - at, 0)
    if (!is.null(group_name)) tail_data[[group_name]] <- factor(g[later], levels = dat$levels)
    refit <- pex_fit_survival(tail_data, cols[n_cols - 3L], cols[n_cols - 2L],
                              paste0(cv$name, "_tail"), group = group_name,
                              distributions = if (average) fitted else distribution,
                              unit = cv$unit, clock = clock, cure = dat$cure,
                              weights = if (!is.null(w)) cols[n_cols - 1L],
                              entry = if (!is.null(e)) cols[n_cols])
    if (average) {
      # Each distribution fitted again, and the refitted curves averaged.
      if (length(refit) < 2L) {
        refuse("fewer than two curves fitted to the data after 'at' (", format(at), ") ",
               "converged, so they cannot be averaged: join the curves at an earlier time.")
      }
      x <- pex_average_curves(refit, weights = weights)
      fm <- x$formulas
    } else if (!distribution %in% names(refit)) {
      note <- attr(refit, "table")$note[1L]
      if (is.na(note) || !nzchar(note)) note <- "did not converge"
      refuse("the curve ", .pex_q(distribution), " fitted to the data after 'at' (", format(at),
             ") ", note, ": choose another distribution or time.")
    } else {
      x <- refit[[distribution]]
      fm <- x$formulas
    }
  }
  shift <- function(s, plus = "") {
    .pex_rename_symbols(s, stats::setNames(paste0("pmax(", clock, plus, " - ", at_years, ", 0)"),
                                           clock))
  }
  for (k in seq_len(nrow(fm))) {
    lookup <- function(time) paste0("lookup(", km_names[k], ", ", time, ")")
    s <- fm$survival[k]
    if (after) {
      # The tail is a curve of the time since `at`, which starts at 1.
      tail_now <- wrap(shift(s))
      tail_prob <- shift(fm$probability[k])
      tail_then <- wrap(shift(s, " + cycle_length"))
    } else {
      s_at <- wrap(.pex_rename_symbols(s, stats::setNames(at_years, clock)))
      tail_now <- paste0(wrap(s), " / ", s_at)
      tail_prob <- fm$probability[k]
      tail_then <- paste0(wrap(.pex_rename_symbols(
        s, stats::setNames(paste0("(", clock, " + cycle_length)"), clock))), " / ", s_at)
    }
    fm$survival[k] <- paste0("ifelse(", now, " < ", a, ", ", lookup(now), ", ", lookup(a), " * ",
                             tail_now, ")")
    fm$probability[k] <- paste0("ifelse(", then, " <= ", a, ", 1 - ", lookup(then), " / ",
                                lookup(now), ", ifelse(", now, " >= ", a, ", ", tail_prob,
                                ", 1 - ", lookup(a), " * ", tail_then, " / ", lookup(now), "))")
  }
  fm$cure_fraction <- NULL
  x$formulas <- fm
  x$cure_fraction <- NULL
  x$tables <- do.call(rbind, tables)
  x$curve$label <- paste0("Kaplan-Meier curve up to ", format(at), " ", cv$unit, ", then ",
                          x$curve$label, if (after) " fitted to the data after it")
  x$curve$km_at <- at
  x$curve$km_fit <- fit
  x
}

#' Combine a relative survival curve with the population's survival
#'
#' Turns a relative survival curve, which models the excess hazard of death
#' on top of the general population's (from [pex_fit_survival()] with
#' `background`, or a flexsurv fit with `bhazard` read by
#' [pex_survival_fit()]), into a curve of all deaths (L43): its survival
#' formulas are multiplied by the population's survival from the model's
#' start, and its probabilities are combined with the population's
#' probability of death in each cycle, \eqn{1 - (1 - p)(1 - g)}. The
#' population's yearly probability of death at each age comes from a lookup
#' table of the model, such as [pex_add_life_table()]'s, at the age at the
#' start plus the time since the start, and is made a cycle's with
#' [rescale_prob()]. Use it for curves of death from any cause (overall
#' survival).
#'
#' @param x A relative survival curve from [pex_fit_survival()] (one of its
#'   curves) or [pex_survival_fit()].
#' @param table The name of the model's lookup table of yearly probabilities
#'   of death by age.
#' @param age The age at the start: a number, or the name of a parameter or
#'   calculation of the model.
#'
#' @return `x` with formulas of all deaths, no longer marked as relative.
#' @seealso [pex_add_life_table()], [pex_add_survival_fit()]
#' @export
#'
#' @examples
#' set.seed(1)
#' d <- data.frame(years = rweibull(300, 1.3, 6), age = rnorm(300, 60, 5))
#' d$event <- d$years < 5
#' d$years <- pmin(d$years, 5)
#' # Each person's background hazard of death at the end of follow-up
#' d$hazard <- 0.01 * exp(0.08 * (d$age + d$years - 60))
#' fits <- pex_fit_survival(d, "years", "event", distributions = "weibull",
#'                          background = "hazard", name = "os")
#' x <- pex_combine_relative(fits[["weibull"]], "life_table", 60)
#' x$formulas$survival
pex_combine_relative <- function(x, table = "life_table", age) {
  fn <- "pex_combine_relative"
  if (!inherits(x, "pex_survival_fit")) {
    stop(fn, "(): 'x' must be a curve from pex_fit_survival() or pex_survival_fit().",
         call. = FALSE)
  }
  if (!isTRUE(x$curve$relative)) {
    stop(fn, "(): 'x' is not a relative survival curve: it already gives all deaths.",
         call. = FALSE)
  }
  is_name <- \(v) is.character(v) && length(v) == 1L && grepl("^[A-Za-z][A-Za-z0-9_.]*$", v)
  if (!is_name(table)) {
    stop(fn, "(): 'table' must be the name of a lookup table of the model.", call. = FALSE)
  }
  if (missing(age) || !(is_name(age) || (is.numeric(age) && length(age) == 1L &&
                                         is.finite(age) && age >= 0))) {
    stop(fn, "(): 'age' must be the age at the start: a number, or the name of a ",
         "parameter or calculation.", call. = FALSE)
  }
  age_text <- if (is.numeric(age)) format(age, digits = 15) else age
  g <- paste0("rescale_prob(lookup(", table, ", ", age_text, " + time), 1, cycle_length)")
  fm <- x$formulas
  fm$survival <- paste0("(", fm$survival, ") * surv_from_tp(", g, ")")
  fm$probability <- paste0("1 - (1 - (", fm$probability, ")) * (1 - ", g, ")")
  x$formulas <- fm
  x$curve$relative <- NULL
  x$curve$label <- paste0(x$curve$label, ", combined with the population's survival (",
                          table, " from age ", age_text, ")")
  x
}

#' Add a fitted survival curve to a model
#'
#' Adds the parameters and correlations of a curve from [pex_survival_fit()],
#' [pex_fit_survival()], [pex_survival_curve()] or [pex_km_tail()] to a model,
#' with the Kaplan-Meier tables of a curve from [pex_km_tail()]. A parameter
#' or table that the model already has is replaced in its place, so a
#' refitted curve updates a model without changing its formulas, and the
#' model's correlations between two of the curve's parameters are replaced by
#' the curve's. The formulas are not added: put `x$formulas$survival` in the
#' model's curves, or `x$formulas$probability` in its transitions, where the
#' model does not have them yet.
#'
#' @param model A `pex_model`.
#' @param x A curve from [pex_survival_fit()], [pex_fit_survival()],
#'   [pex_survival_curve()] or [pex_km_tail()].
#'
#' @return The model with the curve's parameters, correlations and tables.
#' @seealso [pex_survival_fit()], [pex_survival_curve()], [pex_model()]
#' @export
#'
#' @examplesIf requireNamespace("flexsurv", quietly = TRUE)
#' m <- pex_example("cancer_psm")
#' m$curves
#' # Times to progression or death of 300 people with standard care, simulated
#' # here, followed for up to 3 years
#' set.seed(1)
#' t <- rweibull(300, shape = 1.3, scale = 1.2)
#' trial <- data.frame(years = pmin(t, 3), event = t <= 3)
#' fit <- flexsurv::flexsurvreg(survival::Surv(years, event) ~ 1, data = trial,
#'                              dist = "weibull")
#' # The curve's parameters are pfs_shape and pfs_scale, so they replace the
#' # model's and the formulas stay as they are
#' x <- pex_survival_fit(fit, "pfs")
#' m <- pex_add_survival_fit(m, x)
#' m$parameters[1:2, c("name", "value", "dist", "se")]
#' m$correlations
#' pex_run(m)$summary
pex_add_survival_fit <- function(model, x) {
  model <- .pex_read_model(model, "pex_add_survival_fit")
  if (!inherits(x, c("pex_survival_fit", "pex_competing_fit"))) {
    stop("pex_add_survival_fit(): 'x' must be a curve from pex_survival_fit(), ",
         "pex_fit_survival() or pex_survival_curve(), or a fit from pex_fit_competing().",
         call. = FALSE)
  }
  p <- x$parameters
  used <- intersect(p$name, c(model$calculations$name, model$tables$name))
  if (length(used) > 0L) {
    stop("pex_add_survival_fit(): ", .pex_q(used[1L]), " is already the name of a calculation ",
         "or table of the model: rename it, or give the curve another name.", call. = FALSE)
  }
  out <- unclass(model)
  k <- match(p$name, out$parameters$name)
  # A parameter the model has keeps its source (D234).
  again <- setdiff(names(p), "source")
  out$parameters[k[!is.na(k)], again] <- p[!is.na(k), again, drop = FALSE]
  out$parameters <- rbind(out$parameters, .pex_df(p[is.na(k), , drop = FALSE], "parameters"))
  cr <- out$correlations
  among <- cr$parameter_1 %in% p$name & cr$parameter_2 %in% p$name
  out$correlations <- rbind(cr[!among, , drop = FALSE], .pex_df(x$correlations, "correlations"))
  # The Kaplan-Meier tables of a curve from pex_km_tail() (D184).
  tb <- x$tables
  if (!is.null(tb)) {
    clash <- intersect(unique(tb$name), c(out$parameters$name, out$calculations$name))
    if (length(clash) > 0L) {
      stop("pex_add_survival_fit(): ", .pex_q(clash[1L]), " is already the name of a parameter ",
           "or calculation of the model: rename it, or give the curve another name.",
           call. = FALSE)
    }
    old <- out$tables
    out$tables <- rbind(old[!old$name %in% tb$name, , drop = FALSE],
                        .pex_df(tb[c("name", "x", "y")], "tables"))
  }
  out <- .pex_as_model(out)
  # A Bayesian curve's posterior draws (item 147): a set of samples for the
  # PSA, named after the curve.
  if (!is.null(x$samples)) out <- pex_set_samples(out, x$samples, set = x$curve$name)
  out
}
