# Predictions from a fitted survival curve (item 98) ---------------------------------

#' Survival predicted from a fitted curve, with intervals
#'
#' Survival, hazard or cumulative hazard of each covariate profile of a fitted
#' curve at chosen times, with confidence intervals.
#'
#' The profiles are those of the fit's formulas: each group of
#' [pex_fit_survival()] at the covariates' values `at`, each row of the
#' `newdata` of [pex_survival_fit()], or a standardized curve. For other
#' values of the covariates, fit again with them in `at` or `newdata`. The
#' estimate evaluates the curve's formula at the fitted parameters; the
#' interval gives the quantiles of the formula over `n_sim` draws of the
#' parameters, drawn as the PSA draws them (with the distributions and
#' correlations of the fit). The cumulative hazard is -log S(t), and the
#' hazard its slope by central differences (forward at time 0).
#'
#' @param fit A `pex_survival_fit` from [pex_survival_fit()], or the result
#'   of [pex_fit_survival()], of which the curve with the lowest AIC is used
#'   unless `distribution` names another.
#' @param times Times at which to predict, in the time of the curve's
#'   formulas: years since the start, or since entering the state for a curve
#'   with the clock `"state"`.
#' @param type `"survival"`, `"hazard"` (per year) or `"cumhaz"` (the
#'   cumulative hazard).
#' @param level Level of the intervals.
#' @param n_sim Number of draws of the parameters for the intervals, up to
#'   100,000; 0 gives the estimates alone.
#' @param seed Random seed of the draws.
#' @param distribution For the result of [pex_fit_survival()], the name of
#'   the curve, such as `"weibull"`.
#'
#' @return A data frame of class `pex_survival_predict`, with the columns of
#'   the profile (such as the group), `time`, `estimate`, `lower` and `upper`
#'   (`NA` without draws), and attributes `type`, `level`, `n_sim` and
#'   `curve` (the curve's name and distribution). [pex_plot_survival_predict()]
#'   draws it.
#' @seealso [pex_fit_survival()], [pex_survival_fit()]
#' @export
#'
#' @examples
#' set.seed(1)
#' d <- data.frame(years = rexp(120, rep(c(0.3, 0.2), each = 60)),
#'                 died = rbinom(120, 1, 0.8),
#'                 arm = rep(c("Standard", "New"), each = 60))
#' fits <- pex_fit_survival(d, "years", "died", "os", group = "arm",
#'                          distributions = c("weibull", "lognormal"))
#' p <- pex_survival_predict(fits, times = c(1, 2, 5), n_sim = 500)
#' p
#' pex_plot_survival_predict(pex_survival_predict(fits, seq(0, 10, 0.25),
#'                                                n_sim = 500))
pex_survival_predict <- function(fit, times, type = c("survival", "hazard", "cumhaz"),
                                 level = 0.95, n_sim = 1000L, seed = 12345L,
                                 distribution = NULL) {
  fail <- function(...) stop("pex_survival_predict(): ", ..., call. = FALSE)
  if (inherits(fit, "pex_survival_fits")) {
    curves <- Filter(\(f) inherits(f, "pex_survival_fit"), fit)
    if (is.null(distribution)) {
      aic <- vapply(curves, \(f) f$statistics$aic %||% NA_real_, numeric(1))
      if (!any(is.finite(aic))) fail("no curve of the fit has an AIC.")
      distribution <- names(curves)[which.min(aic)]
    }
    if (!(is.character(distribution) && length(distribution) == 1L &&
          distribution %in% names(curves))) {
      fail("'distribution' must be one of the fitted curves: ",
           paste(.pex_q(names(curves)), collapse = ", "), ".")
    }
    fit <- curves[[distribution]]
  }
  if (!inherits(fit, "pex_survival_fit")) {
    fail("'fit' must be a fit from pex_survival_fit() or pex_fit_survival().")
  }
  type <- match.arg(type)
  if (!is.numeric(times) || length(times) == 0L || !all(is.finite(times)) || any(times < 0)) {
    fail("'times' must be numbers of at least 0.")
  }
  if (!is.numeric(level) || length(level) != 1L || !is.finite(level) || level <= 0 ||
      level >= 1) {
    fail("'level' must be a number between 0 and 1.")
  }
  if (!(is.numeric(n_sim) && length(n_sim) == 1L && is.finite(n_sim) && n_sim >= 0 &&
        n_sim == round(n_sim) && n_sim <= 1e5)) {
    fail("'n_sim' must be 0 or a whole number of draws up to 100,000.")
  }
  pars <- fit$parameters
  values <- matrix(pars$value, 1L, nrow(pars), dimnames = list(NULL, pars$name))
  if (n_sim > 0L) {
    bare <- .pex_as_model(list(parameters = pars, correlations = fit$correlations))
    values <- rbind(values, pex_sample_parameters(bare, as.integer(n_sim), seed)[, pars$name,
                                                                                 drop = FALSE])
  }
  R <- nrow(values)
  forms <- fit$formulas
  profile_cols <- setdiff(names(forms), c("survival", "probability"))
  sandbox <- .pex_sandbox()
  probs <- c((1 - level) / 2, (1 + level) / 2)
  out <- lapply(seq_len(nrow(forms)), function(k) {
    where <- paste0("pex_survival_predict(): the survival formula",
                    if (length(profile_cols) > 0L) {
                      paste0(" of ", paste(unlist(forms[k, profile_cols]), collapse = ", "))
                    })
    expr <- .pex_parse(forms$survival[k], where)
    env <- new.env(parent = sandbox)
    for (j in seq_len(ncol(values))) assign(colnames(values)[j], values[, j], envir = env)
    cumhaz <- function(t) {
      assign("time", t, envir = env)
      -log(pmax(.pex_eval(expr, env, R, where), .Machine$double.xmin))
    }
    est <- vapply(times, function(t) {
      if (type == "hazard") {
        h <- 1e-4 * max(1, t)
        if (t < h) (cumhaz(t + h) - cumhaz(t)) / h else (cumhaz(t + h) - cumhaz(t - h)) / (2 * h)
      } else {
        H <- cumhaz(t)
        if (type == "survival") exp(-H) else H
      }
    }, numeric(R))
    est <- matrix(est, R, length(times))
    interval <- if (n_sim > 0L) {
      apply(est[-1L, , drop = FALSE], 2L, stats::quantile, probs = probs, names = FALSE)
    } else {
      matrix(NA_real_, 2L, length(times))
    }
    data.frame(forms[rep(k, length(times)), profile_cols, drop = FALSE], time = times,
               estimate = est[1L, ], lower = interval[1L, ], upper = interval[2L, ],
               row.names = NULL, check.names = FALSE)
  })
  structure(do.call(rbind, out), class = c("pex_survival_predict", "data.frame"),
            type = type, level = level, n_sim = as.integer(n_sim),
            curve = fit$curve[c("name", "label")], profiles = profile_cols)
}

#' @export
print.pex_survival_predict <- function(x, ...) {
  what <- c(survival = "Survival", hazard = "Hazard per year",
            cumhaz = "Cumulative hazard")[[attr(x, "type")]]
  curve <- attr(x, "curve")
  cat(what, " of the ", curve$label, " curve ", .pex_q(curve$name),
      if (attr(x, "n_sim") > 0L) {
        paste0(", with ", round(100 * attr(x, "level")), "% intervals from ",
               format(attr(x, "n_sim"), big.mark = ","), " draws of its parameters")
      }, "\n", sep = "")
  shown <- as.data.frame(unclass(x), check.names = FALSE)
  for (nm in c("estimate", "lower", "upper")) shown[[nm]] <- signif(shown[[nm]], 4)
  if (attr(x, "n_sim") == 0L) shown$lower <- shown$upper <- NULL
  print(shown, row.names = FALSE)
  invisible(x)
}

#' Plot survival predicted from a fitted curve
#'
#' Each profile's predicted survival, hazard or cumulative hazard over time,
#' with its interval as a band.
#'
#' @param predict A `pex_survival_predict` object from
#'   [pex_survival_predict()], best over a grid of times.
#'
#' @return `predict`, invisibly.
#' @seealso [pex_survival_predict()]
#' @export
#'
#' @examples
#' set.seed(1)
#' d <- data.frame(years = rexp(120, rep(c(0.3, 0.2), each = 60)),
#'                 died = rbinom(120, 1, 0.8),
#'                 arm = rep(c("Standard", "New"), each = 60))
#' fits <- pex_fit_survival(d, "years", "died", "os", group = "arm",
#'                          distributions = "weibull")
#' pex_plot_survival_predict(pex_survival_predict(fits, seq(0, 10, 0.25),
#'                                                n_sim = 500))
pex_plot_survival_predict <- function(predict) {
  if (!inherits(predict, "pex_survival_predict")) {
    stop("'predict' must be the result of pex_survival_predict().", call. = FALSE)
  }
  p <- predict
  cols <- attr(p, "profiles")
  key <- if (length(cols) > 0L) {
    do.call(paste, c(lapply(cols, \(nm) as.character(p[[nm]])), sep = ", "))
  } else {
    rep(attr(p, "curve")$name, nrow(p))
  }
  keys <- unique(key)
  type <- attr(p, "type")
  banded <- attr(p, "n_sim") > 0L
  ylab <- c(survival = "Survival", hazard = "Hazard per year",
            cumhaz = "Cumulative hazard")[[type]]
  ytop <- max(if (banded) p$upper else p$estimate, na.rm = TRUE)
  ylim <- if (type == "survival") c(0, 1) else c(0, if (ytop > 0) ytop * 1.05 else 1)
  lg <- if (length(keys) > 1L) .pex_legend_grid(keys) else list(nrow = 0L)
  op <- .pex_par(c(4.3 + 1.2 * lg$nrow, 5, 2.5, 1))
  on.exit(graphics::par(op))
  curve <- attr(p, "curve")
  .pex_frame(range(p$time), ylim,
             paste0(curve$label, " curve ", .pex_q(curve$name),
                    if (banded) paste0(", with ", round(100 * attr(p, "level")), "% intervals")),
             "Years", ylab)
  for (k in seq_along(keys)) {
    d <- p[key == keys[k], , drop = FALSE]
    d <- d[order(d$time), , drop = FALSE]
    col <- .pex_series_col(k)
    if (banded) {
      graphics::polygon(c(d$time, rev(d$time)), c(d$lower, rev(d$upper)), border = NA,
                        col = grDevices::adjustcolor(col, alpha.f = 0.2))
    }
    graphics::lines(d$time, d$estimate, col = col, lwd = 2)
  }
  if (length(keys) > 1L) {
    .pex_legend(legend = keys, col = .pex_series_col(seq_along(keys)), lwd = 2,
                ncol = lg$ncol)
  }
  invisible(predict)
}
