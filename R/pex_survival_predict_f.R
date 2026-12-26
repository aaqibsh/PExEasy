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
#' hazard its slope by central differences (forward at time 0). The hazard
#' ratio of each profile against the `reference` profile divides their
#' hazards draw by draw, so its interval keeps the correlation of the two
#' (item 119); with a group effect on a proportional-hazards curve it is
#' constant, and with an accelerated failure time curve it changes over time.
#' The contrasts `"difference"` and `"ratio"` compare each profile's survival
#' with the reference's draw by draw in the same way, as do
#' `"rmst_difference"` with the restricted means; for a standardized curve
#' they are the contrasts of marginal survival (item 170). `"rmst"` is the
#' restricted mean survival up to each time, the area under the curve, and
#' `"quantile"` the time by which a share `probs` of the people have had the
#' event, such as the median for 0.5, searched up to `max_time` and missing
#' when the curve does not fall that far (as with a cure curve whose cure
#' fraction is above 1 - p); both suit a curve from parameters alone, such as
#' a cure curve of [pex_survival_curve()] with `n_sim = 0` (item 163).
#'
#' @param fit A `pex_survival_fit` from [pex_survival_fit()], or the result
#'   of [pex_fit_survival()], of which the curve with the lowest AIC is used
#'   unless `distribution` names another.
#' @param times Times at which to predict, in the time of the curve's
#'   formulas: years since the start, or since entering the state for a curve
#'   with the clock `"state"`.
#' @param type `"survival"`, `"hazard"` (per year), `"cumhaz"` (the
#'   cumulative hazard), `"hazard_ratio"` (against `reference`; times above
#'   0), `"difference"` or `"ratio"` of survival against `reference`,
#'   `"rmst"` (the restricted mean survival in years to each time),
#'   `"rmst_difference"` against `reference`, or `"quantile"` (the time in
#'   years by which a share `probs` have had the event; `times` not used).
#' @param level Level of the intervals.
#' @param n_sim Number of draws of the parameters for the intervals, up to
#'   100,000; 0 gives the estimates alone.
#' @param seed Random seed of the draws.
#' @param distribution For the result of [pex_fit_survival()], the name of
#'   the curve, such as `"weibull"`.
#' @param reference For the hazard ratio and the contrasts, the profile to
#'   compare with: its row among the curve's formulas (by default the first,
#'   such as the first group) or its group.
#' @param probs For `type = "quantile"`, the shares of people who have had the
#'   event by the quantile, between 0 and 1.
#' @param max_time For `type = "quantile"`, the longest time searched, in
#'   years.
#'
#' @return A data frame of class `pex_survival_predict`, with the columns of
#'   the profile (such as the group), `time`, `estimate`, `lower` and `upper`
#'   (`NA` without draws; `probability` in place of `time` for quantiles),
#'   and attributes `type`, `level`, `n_sim` and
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
pex_survival_predict <- function(fit, times = NULL,
                                 type = c("survival", "hazard", "cumhaz", "hazard_ratio",
                                          "difference", "ratio", "rmst", "rmst_difference",
                                          "quantile"),
                                 level = 0.95, n_sim = 1000L, seed = 12345L,
                                 distribution = NULL, reference = 1L, probs = 0.5,
                                 max_time = 100) {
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
  if (type == "quantile") {
    if (!is.numeric(probs) || length(probs) == 0L || any(!is.finite(probs)) ||
        any(probs <= 0 | probs >= 1)) {
      fail("'probs' must be shares between 0 and 1, such as 0.5 for the median.")
    }
    if (!is.numeric(max_time) || length(max_time) != 1L || !is.finite(max_time) ||
        max_time <= 0) {
      fail("'max_time' must be a number of years above 0.")
    }
    times <- probs
  } else if (!is.numeric(times) || length(times) == 0L || !all(is.finite(times)) ||
             any(times < 0)) {
    fail("'times' must be numbers of at least 0.")
  }
  contrast <- type %in% c("hazard_ratio", "difference", "ratio", "rmst_difference")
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
  profile_cols <- setdiff(names(forms), c("survival", "probability", "cure_fraction"))
  label_of <- function(k) paste(unlist(forms[k, profile_cols]), collapse = ", ")
  ref <- NA_integer_
  if (contrast) {
    if (nrow(forms) < 2L) fail("a comparison needs a curve with two profiles or more.")
    if (type == "hazard_ratio" && any(times <= 0)) {
      fail("'times' must be above 0 for the hazard ratio.")
    }
    ref <- if (is.character(reference) && length(reference) == 1L) {
      match(reference, vapply(seq_len(nrow(forms)), label_of, ""))
    } else if (is.numeric(reference) && length(reference) == 1L && reference == round(reference)) {
      as.integer(reference)
    } else {
      NA_integer_
    }
    if (is.na(ref) || ref < 1L || ref > nrow(forms)) {
      fail("'reference' must be a row of the curve's formulas, 1 to ", nrow(forms),
           ", or a group of the curve.")
    }
  }
  sandbox <- .pex_sandbox()
  probs <- c((1 - level) / 2, (1 + level) / 2)
  # The draws' values of profile k at `times`: a row per draw (the estimate
  # first), a column per time.
  value_matrix <- function(k, what, at = times) {
    where <- paste0("pex_survival_predict(): the survival formula",
                    if (length(profile_cols) > 0L) paste0(" of ", label_of(k)))
    expr <- .pex_parse(forms$survival[k], where)
    env <- new.env(parent = sandbox)
    for (j in seq_len(ncol(values))) assign(colnames(values)[j], values[, j], envir = env)
    cumhaz <- function(t) {
      assign("time", t, envir = env)
      -log(pmax(.pex_eval(expr, env, R, where), .Machine$double.xmin))
    }
    # The restricted mean to each time (item 170): the trapezoid rule over a
    # grid of 2,000 steps to the last time, with the times on it.
    if (what == "rmst") {
      grid <- sort(unique(c(seq(0, max(at), length.out = 2001L), at)))
      s <- value_matrix(k, "survival", grid)
      cum <- matrix(0, R, length(grid))
      for (j in seq_along(grid)[-1L]) {
        cum[, j] <- cum[, j - 1L] + (s[, j] + s[, j - 1L]) / 2 * (grid[j] - grid[j - 1L])
      }
      return(cum[, match(at, grid), drop = FALSE])
    }
    # The time by which a share p has had the event (item 163): where the
    # survival first falls to 1 - p on a grid to max_time, interpolated.
    if (what == "quantile") {
      grid <- c(0, exp(seq(log(max_time * 1e-6), log(max_time), length.out = 4000L)))
      s <- value_matrix(k, "survival", grid)
      first_below <- function(v, p) {
        j <- which(v <= 1 - p)[1L]
        if (is.na(j)) return(NA_real_)
        if (j == 1L) return(0)
        grid[j - 1L] + (v[j - 1L] - (1 - p)) / (v[j - 1L] - v[j]) * (grid[j] - grid[j - 1L])
      }
      q <- vapply(at, function(p) {
        vapply(seq_len(R), \(r) first_below(s[r, ], p), numeric(1))
      }, numeric(R))
      return(matrix(q, R, length(at)))
    }
    est <- vapply(at, function(t) {
      if (what == "hazard") {
        h <- 1e-4 * max(1, t)
        if (t < h) (cumhaz(t + h) - cumhaz(t)) / h else (cumhaz(t + h) - cumhaz(t - h)) / (2 * h)
      } else {
        H <- cumhaz(t)
        if (what == "survival") exp(-H) else H
      }
    }, numeric(R))
    matrix(est, R, length(at))
  }
  frame <- function(k, est) {
    est[!is.finite(est)] <- NA
    interval <- if (n_sim > 0L) {
      apply(est[-1L, , drop = FALSE], 2L, stats::quantile, probs = probs, names = FALSE,
            na.rm = TRUE)
    } else {
      matrix(NA_real_, 2L, length(times))
    }
    d <- data.frame(forms[rep(k, length(times)), profile_cols, drop = FALSE], time = times,
                    estimate = est[1L, ], lower = interval[1L, ], upper = interval[2L, ],
                    row.names = NULL, check.names = FALSE)
    if (type == "quantile") names(d)[names(d) == "time"] <- "probability"
    d
  }
  out <- if (contrast) {
    base <- switch(type, hazard_ratio = "hazard", rmst_difference = "rmst", "survival")
    ref_values <- value_matrix(ref, base)
    lapply(setdiff(seq_len(nrow(forms)), ref), function(k) {
      v <- value_matrix(k, base)
      frame(k, if (type %in% c("hazard_ratio", "ratio")) v / ref_values else v - ref_values)
    })
  } else {
    lapply(seq_len(nrow(forms)), function(k) frame(k, value_matrix(k, type)))
  }
  structure(do.call(rbind, out), class = c("pex_survival_predict", "data.frame"),
            type = type, level = level, n_sim = as.integer(n_sim),
            curve = fit$curve[c("name", "label")], profiles = profile_cols,
            reference = if (contrast) label_of(ref))
}

# The labels of the predictions' types, for print() and the plot.
.pex_predict_labels <- c(survival = "Survival", hazard = "Hazard per year",
                         cumhaz = "Cumulative hazard", hazard_ratio = "Hazard ratio",
                         difference = "Difference in survival", ratio = "Ratio of survival",
                         rmst = "Restricted mean survival (years)",
                         rmst_difference = "Difference in restricted mean survival (years)",
                         quantile = "Time by which a share had the event (years)")

#' @export
print.pex_survival_predict <- function(x, ...) {
  what <- .pex_predict_labels[[attr(x, "type")]]
  if (!is.null(attr(x, "reference"))) {
    what <- paste0(what, " against ", .pex_q(attr(x, "reference")))
  }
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
  if (type == "quantile") {
    stop("quantiles are not drawn over time: print them instead.", call. = FALSE)
  }
  banded <- attr(p, "n_sim") > 0L
  ratio <- type %in% c("hazard_ratio", "ratio")
  ylab <- .pex_predict_labels[[type]]
  if (!is.null(attr(p, "reference"))) {
    ylab <- paste0(ylab, " against ", attr(p, "reference"), if (ratio) " (log scale)")
  }
  ytop <- max(if (banded) p$upper else p$estimate, na.rm = TRUE)
  ybottom <- min(if (banded) p$lower else p$estimate, na.rm = TRUE)
  ylim <- if (type == "survival") c(0, 1) else c(min(0, ybottom * 1.05),
                                                  if (ytop > 0) ytop * 1.05 else 1)
  if (ratio) {
    shown <- c(p$estimate, if (banded) c(p$lower, p$upper), 1)
    shown <- shown[is.finite(shown) & shown > 0]
    ylim <- range(shown) * c(0.9, 1.1)
  }
  lg <- if (length(keys) > 1L) .pex_legend_grid(keys) else list(nrow = 0L)
  op <- .pex_par(c(4.3 + 1.2 * lg$nrow, 5, 2.5, 1))
  on.exit(graphics::par(op))
  curve <- attr(p, "curve")
  .pex_frame(range(p$time), ylim,
             paste0(curve$label, " curve ", .pex_q(curve$name),
                    if (banded) paste0(", with ", round(100 * attr(p, "level")), "% intervals")),
             "Years", ylab, ylog = ratio)
  if (ratio) graphics::abline(h = 1, col = .pex_ink[["secondary"]], lty = 2)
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
