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
#' @param fit A model fitted with flexsurv's `flexsurvreg()`, with distribution
#'   `"exp"`, `"weibull"`, `"weibullPH"`, `"gompertz"`, `"llogis"`, `"lnorm"`,
#'   `"gamma"` or `"gengamma"`, or with `flexsurvspline()` (Royston-Parmar
#'   splines of log time, on the hazard, odds or normal scale).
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
#'   each curve is for, are kept in `formulas`.
#'
#' @return A `pex_survival_fit` object, a list with
#'   * `parameters` and `correlations`: rows in the format of [pex_model()];
#'   * `formulas`: a data frame with one row per curve, with the columns of
#'     `newdata` (or the levels of the covariates), `survival` (a
#'     `surv_*()` formula) and `probability` (a `tp_*()` formula);
#'   * `curve`: the `name`, `distribution`, `label`, `unit` and `clock`;
#'   * `statistics`: the number of people `n`, the `events`, the
#'     `log_likelihood`, `aic` and `bic` (with the number of people, as
#'     flexsurv's `BIC()`), or `NULL` if the fit does not keep them.
#' @seealso [pex_survival] for the formulas, [pex_add_survival_fit()], and
#'   [pex_compare_observed()] to compare a model's survival with the data.
#' @references
#' Jackson C. flexsurv: a platform for parametric survival modeling in R.
#' *Journal of Statistical Software*. 2016;70(8):1-33.
#'
#' Latimer N. *NICE DSU Technical Support Document 14: survival analysis for
#' economic evaluations alongside clinical trials - extrapolation with
#' patient-level data*. 2011 (updated 2013).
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
  if (dl$name == "survspline") {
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
  } else {
    if (!dl$name %in% names(.pex_fit_helpers)) {
      refuse("PEx Easy has no curve for flexsurv's distribution ", .pex_q(dl$name), ". It reads ",
             .pex_fit_supported, ".")
    }
    helper <- .pex_fit_helpers[[dl$name]]
    args <- names(formals(get(paste0("surv_", helper), mode = "function")))[-1L]
    if (!identical(pars, args)) {
      refuse("the fit's parameters (", paste(pars, collapse = ", "), ") are not those of ",
             "PEx Easy's ", .pex_fit_labels[[helper]], " curve (", paste(args, collapse = ", "),
             ").")
    }
  }
  # Whether flexsurv estimates each parameter on the log scale or as it is.
  probe <- c(0.5, 2, 7)
  log_scale <- vapply(seq_along(pars), function(j) {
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
  .pex_fit_curve(list(helper = helper, pars = pars, log_scale = log_scale, estimates = est,
                      opt = opt, cov = v, coefs = coefs,
                      patterns = .pex_fit_patterns(fit, newdata, coefs, fn), knots = knots,
                      statistics = statistics),
                 name, unit, clock, fn)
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
# .pex_fit_patterns(), the spline knots (or NULL) and the fit's statistics
# (or NULL).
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

  # Names: <name>_<parameter> and <name>_<coefficient made a valid name>.
  suffix <- c(pars, gsub("^_+|_+$", "", gsub("[^A-Za-z0-9.]+", "_", coefs)))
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

  label <- .pex_fit_labels[[helper]]
  on_log <- c(log_scale, rep(FALSE, length(coefs)))
  coef_text <- character(0)
  if (length(coefs) > 0L) {
    owner_log <- log_scale[match(patterns$owner, pars)]
    coef_text <- paste0("coefficient of ", patterns$column, " on ",
                        ifelse(owner_log, paste0("log(", patterns$owner, ")"), patterns$owner))
  }
  description <- paste0(name, " (", label, "): ", c(pars, coef_text))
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
  arguments <- vapply(seq_len(nrow(patterns$design)), function(i) {
    text <- vapply(seq_along(pars), function(j) {
      k <- which(patterns$owner == pars[j])
      .pex_fit_parameter_text(par_names[j], coef_names[k], patterns$design[i, k], log_scale[j])
    }, "")
    if (is.null(knots)) return(paste(text, collapse = ", "))
    paste0("c(", paste(text, collapse = ", "), "), c(",
           paste(.pex_num_text(knots), collapse = ", "), ")")
  }, "")
  formulas <- patterns$labels
  formulas$survival <- paste0("surv_", helper, "(", clock, per_year, ", ", arguments, ")")
  formulas$probability <- paste0("tp_", helper, "(", clock, per_year, ", cycle_length", per_year,
                                 ", ", arguments, ")")
  row.names(formulas) <- NULL
  structure(list(parameters = parameters, correlations = correlations, formulas = formulas,
                 curve = list(name = name, distribution = helper, label = label, unit = unit,
                              clock = clock),
                 statistics = est$statistics),
            class = "pex_survival_fit")
}

# The covariate patterns of the curves: `labels` (newdata, or every
# combination of the levels of factor covariates), `design` (one row per
# pattern, one column per coefficient of the fit, as flexsurv's
# form.model.matrix() builds it) and, for each coefficient, the parameter it
# acts on (`owner`) and its covariate column (`column`).
.pex_fit_patterns <- function(fit, newdata, coefs, fn) {
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (is.null(newdata) && length(coefs) == 0L) {
    return(list(labels = data.frame(row.names = 1L), design = matrix(0, 1L, 0L),
                owner = character(0), column = character(0)))
  }
  terms <- stats::delete.response(fit$covdata$terms)
  if (length(coefs) > 0L && (!inherits(terms, "terms") || !is.list(fit$all.formulae))) {
    refuse("PEx Easy does not recognize the covariates of this fit.")
  }
  if (is.null(newdata)) {
    vars <- as.list(attr(terms, "variables"))[-1L]
    var_names <- vapply(vars, \(v) paste(deparse(v), collapse = ""), "")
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
    taken <- intersect(names(newdata), c("survival", "probability"))
    if (length(taken) > 0L) {
      refuse("'newdata' cannot have a column named ", .pex_q(taken[1L]), ", which holds the ",
             "formulas.")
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
  labels <- f[setdiff(names(f), c("survival", "probability"))]
  for (i in seq_len(nrow(f))) {
    cat("\n")
    if (ncol(labels) > 0L) {
      values <- vapply(labels, \(col) as.character(col[i]), "")
      cat(paste0(names(labels), " = ", values, collapse = ", "), "\n", sep = "")
    }
    cat("  survival:    ", f$survival[i], "\n  probability: ", f$probability[i], "\n", sep = "")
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
