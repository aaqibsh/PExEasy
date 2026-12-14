# PEx Easy survival curves from fitted models (D74) -----------------------------
#
# The fit's elements are read directly and no flexsurv function is called, so
# that the web version, which sources R/pex_*.R without the package's imports,
# loads this file too.

# flexsurv's distributions and the survival helpers with their
# parametrization.
.pex_fit_helpers <- c(exp = "exponential", weibull = "weibull", weibull.quiet = "weibull",
                      weibullPH = "weibull_ph", gompertz = "gompertz", llogis = "loglogistic",
                      lnorm = "lognormal", gamma = "gamma", gengamma = "gengamma")

.pex_fit_labels <- c(exponential = "exponential", weibull = "Weibull",
                     weibull_ph = "Weibull, proportional hazards", gompertz = "Gompertz",
                     loglogistic = "log-logistic", lognormal = "lognormal", gamma = "gamma",
                     gengamma = "generalized gamma", spline = "spline, hazard scale",
                     spline_odds = "spline, odds scale", spline_normal = "spline, normal scale")

.pex_fit_supported <- paste0("flexsurvreg() fits with distribution \"exp\", \"weibull\", ",
                             "\"weibullPH\", \"gompertz\", \"llogis\", \"lnorm\", \"gamma\" ",
                             "or \"gengamma\", and flexsurvspline() fits")
.pex_fit_supported_cure <- paste0("cure models of flexsurvcure() with distribution \"exp\", ",
                                  "\"weibull\", \"weibullPH\", \"gompertz\", \"llogis\", ",
                                  "\"lnorm\", \"gamma\" or \"gengamma\"")

# flexsurvcure's links of the cure fraction theta (D110): the name's prefix of
# its parameter, its scale and its link in descriptions, its inverse in
# formulas, of the text of theta with its covariates' effects, and its inverse
# of numbers (D111).
.pex_cure_links <- list(
  logistic = list(prefix = "logit_", scale = ", on the logit scale", of = "logit(theta)",
                  inverse = \(lp) paste0("plogis(", lp, ")"), inverse_value = stats::plogis),
  loglog = list(prefix = "loglog_", scale = ", on the log(-log) scale", of = "log(-log(theta))",
                inverse = \(lp) paste0("exp(-exp(", lp, "))"), inverse_value = \(x) exp(-exp(x))),
  probit = list(prefix = "probit_", scale = ", on the probit scale", of = "probit(theta)",
                inverse = \(lp) paste0("pnorm(", lp, ")"), inverse_value = stats::pnorm),
  identity = list(prefix = "", scale = "", of = "theta",
                  inverse = \(lp) ifelse(grepl(" ", lp, fixed = TRUE), paste0("(", lp, ")"), lp),
                  inverse_value = identity)
)

#' Survival curves from fitted models
#'
#' Turns a parametric survival curve fitted with flexsurv into PEx Easy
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
#' the time horizon. [pex_validate()] warns when the cure fraction's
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
#'
#' @return A `pex_survival_fit` object, a list with
#'   * `parameters` and `correlations`: rows in the format of [pex_model()];
#'   * `formulas`: a data frame with one row per curve, with the columns of
#'     `newdata` (or the levels of the covariates), `survival` (a
#'     `surv_*()` formula), `probability` (a `tp_*()` formula) and, for a
#'     cure model, `cure_fraction`;
#'   * `curve`: the `name`, `distribution`, `label`, `unit` and `clock`; for
#'     a cure model also `cure` (`"mixture"` or `"non_mixture"`) and `link`;
#'     for a spline, `knots`, its knots on log time; and `relative = TRUE`
#'     for a fit with background hazards;
#'   * `statistics`: the number of people `n`, the `events`, the
#'     `log_likelihood`, `aic` and `bic` (with the number of people, as
#'     flexsurv's `BIC()`), or `NULL` if the fit does not keep them;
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
#' @examples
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
pex_survival_fit <- function(fit, name, unit = "years", clock = "time", newdata = NULL) {
  fn <- "pex_survival_fit"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!inherits(fit, "flexsurvreg")) {
    refuse("'fit' must be a model fitted with flexsurv's flexsurvreg() or flexsurvspline().")
  }
  .pex_check_curve_args(name, unit, clock, fn)

  dl <- fit$dlist
  if (!is.list(dl) || !is.character(dl$name) || length(dl$name) != 1L || !is.character(dl$pars)) {
    refuse("PEx Easy does not recognize this fit. It reads ", .pex_fit_supported, ".")
  }
  pars <- dl$pars
  knots <- NULL
  cure <- NULL
  if (inherits(fit, "flexsurvcure")) {
    links <- names(.pex_cure_links)
    if (!is.character(fit$link) || length(fit$link) != 1L || !fit$link %in% links) {
      refuse("PEx Easy does not recognize the link of this cure model: it reads the links ",
             "\"logistic\", \"loglog\", \"probit\" and \"identity\".")
    }
    # flexsurvcure keeps `mixture` as given and reads it with if(), so a
    # number other than 0 is TRUE and 0 is FALSE.
    mixture <- fit$mixture
    if (!(is.logical(mixture) || is.numeric(mixture)) || length(mixture) != 1L ||
        is.na(mixture)) {
      refuse("PEx Easy does not recognize whether this cure model is a mixture model.")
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
      refuse("the fit's splines are of type ", .pex_q(basis), ", but PEx Easy's spline curves ",
             "are Royston-Parmar splines (flexsurvspline()'s default, spline = \"rp\").")
    }
    if (!identical(aux$timescale, "log")) {
      refuse("the fit's splines are of ", .pex_q(aux$timescale), " time, but PEx Easy's spline ",
             "curves are of log time (flexsurvspline()'s default, timescale = \"log\").")
    }
    scales <- c(hazard = "spline", odds = "spline_odds", normal = "spline_normal")
    knots <- aux$knots
    if (!is.character(aux$scale) || length(aux$scale) != 1L || !aux$scale %in% names(scales) ||
        !is.numeric(knots) || length(knots) < 2L || !all(is.finite(knots)) ||
        any(diff(knots) <= 0) || !identical(pars, paste0("gamma", seq_along(knots) - 1L))) {
      refuse("PEx Easy does not recognize the scale, knots or coefficients of this spline fit.")
    }
    helper <- scales[[aux$scale]]
  } else if (is.null(cure)) {
    if (!dl$name %in% names(.pex_fit_helpers)) {
      refuse("PEx Easy has no curve for flexsurv's distribution ", .pex_q(dl$name), ". It reads ",
             .pex_fit_supported, ".")
    }
    helper <- .pex_fit_helpers[[dl$name]]
  } else {
    # flexsurvcure names the distribution <flexsurv's name>_mix, also for a
    # non-mixture model.
    base <- sub("_mix$", "", dl$name)
    if (base == dl$name || !base %in% names(.pex_fit_helpers)) {
      refuse("PEx Easy has no curve for flexsurvcure's distribution ", .pex_q(dl$name), ". It ",
             "reads ", .pex_fit_supported_cure, ".")
    }
    helper <- .pex_fit_helpers[[base]]
  }
  if (is.null(knots)) {
    args <- c(if (!is.null(cure)) "theta",
              names(formals(get(paste0("surv_", helper), mode = "function")))[-1L])
    if (!identical(pars, args)) {
      refuse("the fit's parameters (", paste(pars, collapse = ", "), ") are not those of ",
             "PEx Easy's ", .pex_fit_label(helper, cure), " curve (",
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
    refuse("PEx Easy does not recognize the estimates of this fit.")
  }
  est <- unname(res[, "est"])
  n_est <- length(est)
  opt <- as.integer(fit$optpars)
  if (!identical(sort(c(opt, as.integer(fit$fixedpars))), seq_len(n_est))) {
    refuse("PEx Easy does not recognize which estimates of this fit are fixed.")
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
                       aic = fit$AIC, bic = -2 * fit$loglik + fit$npars * log(fit$N))
  }
  patterns <- .pex_fit_patterns(fit, newdata, coefs, !is.null(cure), fn)
  out <- .pex_fit_curve(list(helper = helper, pars = pars, log_scale = log_scale,
                             estimates = est, opt = opt, cov = v, coefs = coefs,
                             patterns = patterns, knots = knots,
                             statistics = statistics, cure = cure),
                        name, unit, clock, fn)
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
              unit, if (nrow(gammas) > 1L) paste0(" in row ", i, " of the formulas"),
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
# pex_survival_fit() and pex_fit_survival().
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
# pex_survival_fit() and pex_fit_survival(). `est` holds the survival helper,
# the base parameters and whether each was estimated on the log scale, the
# estimates on the scale they were estimated on (base parameters, then
# coefficients), the indices of the estimated (not fixed) ones and their
# covariance matrix, the coefficients' names, the covariate patterns of
# .pex_fit_patterns(), the spline knots (or NULL), the fit's statistics (or
# NULL) and, for a cure model whose first parameter is the cure fraction
# theta, `cure`: whether it is a mixture model and its link (D110).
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

  label <- .pex_fit_label(helper, cure, knots)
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
    se = se, min = NA_real_, max = NA_real_, dsa_low = NA_real_, dsa_high = NA_real_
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
  if (is.null(cure)) {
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
  }
  structure(c(out, list(curve = curve, statistics = est$statistics)),
            class = "pex_survival_fit")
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
    refuse("PEx Easy does not recognize the covariates of this fit.")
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
    refuse("PEx Easy does not recognize the covariates of this fit.")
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
.pex_fit_data_text <- function(n, events) {
  paste0(format(n, big.mark = ","), if (n == 1) " person, " else " people, ",
         format(events, big.mark = ","), if (events == 1) " event" else " events")
}

#' @export
print.pex_survival_fit <- function(x, ...) {
  cv <- x$curve
  cat("Survival curve ", .pex_q(cv$name), ": ", cv$label, ", fitted in ", cv$unit,
      "; formulas on the clock ", .pex_q(cv$clock), "\n", sep = "")
  if (isTRUE(cv$relative)) {
    cat("Relative survival: combine the curve with the population's survival.\n")
  }
  st <- x$statistics
  if (!is.null(st)) {
    cat(.pex_fit_data_text(st$n, st$events), "; log-likelihood ",
        format(round(st$log_likelihood, 2), nsmall = 2), ", AIC ",
        format(round(st$aic, 2), nsmall = 2), ", BIC ", format(round(st$bic, 2), nsmall = 2),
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
      cf <- x$cure_fraction
      interval <- if (!is.null(cf)) {
        paste0(" (95% interval ", signif(cf$lower[i], 4), " to ", signif(cf$upper[i], 4), ")")
      }
      cat("  ", tags[3], f$cure_fraction[i], " = ", signif(cure[[i]], 4), interval, "\n", sep = "")
    }
  }
  invisible(x)
}

#' Add a fitted survival curve to a model
#'
#' Adds the parameters and correlations of a curve from [pex_survival_fit()]
#' to a model. A parameter that the model already has is replaced in its
#' place, so a refitted curve updates a model without changing its formulas,
#' and the model's correlations between two of the curve's parameters are
#' replaced by the curve's. The formulas are not added: put
#' `x$formulas$survival` in the model's curves, or `x$formulas$probability`
#' in its transitions, where the model does not have them yet.
#'
#' @param model A `pex_model`.
#' @param x A curve from [pex_survival_fit()].
#'
#' @return The model with the curve's parameters and correlations.
#' @seealso [pex_survival_fit()], [pex_model()]
#' @export
#'
#' @examples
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
  if (!inherits(x, "pex_survival_fit")) {
    stop("pex_add_survival_fit(): 'x' must be a curve from pex_survival_fit().", call. = FALSE)
  }
  p <- x$parameters
  used <- intersect(p$name, c(model$calculations$name, model$tables$name))
  if (length(used) > 0L) {
    stop("pex_add_survival_fit(): ", .pex_q(used[1L]), " is already the name of a calculation ",
         "or table of the model: rename it, or give the curve another name in ",
         "pex_survival_fit().", call. = FALSE)
  }
  out <- unclass(model)
  k <- match(p$name, out$parameters$name)
  out$parameters[k[!is.na(k)], names(p)] <- p[!is.na(k), , drop = FALSE]
  out$parameters <- rbind(out$parameters, p[is.na(k), , drop = FALSE])
  cr <- out$correlations
  among <- cr$parameter_1 %in% p$name & cr$parameter_2 %in% p$name
  out$correlations <- rbind(cr[!among, , drop = FALSE], x$correlations)
  .pex_as_model(out)
}
