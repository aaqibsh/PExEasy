# PExEasy survival distributions of your own (item 210) ------------------------
#
# A distribution given by its cumulative hazard as a formula of t and its
# parameters, fitted by pex_fit_survival() beside the built-in ones. Its
# hazard is the derivative of the cumulative hazard, from stats::D() where R
# can take it, otherwise from central differences; the formulas of the curve
# are the cumulative hazard with the model's time and the curve's parameters
# put in, so the engine needs no function of its own for it.

#' Define a survival distribution of your own
#'
#' Defines a parametric survival distribution by its cumulative hazard, for
#' [pex_fit_survival()] to fit by maximum likelihood beside the built-in
#' distributions and compare by AIC and BIC (item 210). The fitted curve is
#' like any other: its parameters, with their standard errors and
#' correlations, go into a model with [pex_add_survival_fit()], and its
#' formulas are the cumulative hazard written out with the model's time and
#' the curve's parameters.
#'
#' The hazard is the derivative of the cumulative hazard: R's `D()` takes it
#' where it can, otherwise it is computed numerically, unless `hazard` gives
#' it. The cumulative hazard must be 0 at time 0 and rise with time, at least
#' where the data are.
#'
#' @param name A name for the distribution, its name in the results of
#'   [pex_fit_survival()]: letters, digits and underscores, starting with a
#'   letter, and not the name of a distribution PExEasy has.
#' @param cumhaz The cumulative hazard H(t) as a formula of `t`, the time in
#'   the data's unit, and the parameters, such as `"(t / b)^a"`. It can use
#'   the functions of the model's formulas, such as `exp()`, `log()` and
#'   `pnorm()`.
#' @param start The starting values of the parameters, named by them, such as
#'   `c(a = 1, b = 5)`.
#' @param positive The parameters that must be above 0, estimated on the log
#'   scale; all of them by default.
#' @param location The parameter that groups and covariates act on, on its log
#'   scale if it is positive; the first by default.
#' @param hazard Optionally the hazard h(t) as a formula of the same names; by
#'   default the derivative of `cumhaz`.
#' @param label A label for tables and plots; `name` by default.
#'
#' @return A `pex_survival_distribution`, for the `custom` argument of
#'   [pex_fit_survival()].
#' @seealso [pex_fit_survival()]
#' @export
#'
#' @examples
#' # A Weibull written out by hand, which fits as the built-in one does
#' own <- pex_survival_distribution("own_weibull", "(t / b)^a",
#'                                  start = c(a = 1, b = 5))
#' own
#' \donttest{
#' if (requireNamespace("flexsurv", quietly = TRUE)) {
#'   fits <- pex_fit_survival(flexsurv::bc, "recyrs", "censrec", "rfs",
#'                            distributions = "weibull", custom = own)
#'   summary(fits)[, c("distribution", "log_likelihood", "aic")]
#' }
#' }
pex_survival_distribution <- function(name, cumhaz, start, positive = names(start),
                                      location = names(start)[1L], hazard = NULL,
                                      label = name) {
  fn <- "pex_survival_distribution"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  is_name <- \(x) is.character(x) && length(x) == 1L && !is.na(x) &&
    grepl("^[A-Za-z][A-Za-z0-9_]*$", x)
  if (!is_name(name)) {
    refuse("'name' must be one name of letters, digits and underscores, starting with a letter.")
  }
  taken <- c(names(.pex_mle_dists), .pex_spline_fits, names(.pex_fit_labels), "average")
  if (name %in% taken) refuse(.pex_q(name), " is the name of a distribution PExEasy has.")
  if (!is.numeric(start) || length(start) == 0L || is.null(names(start)) ||
      anyDuplicated(names(start)) || any(!is.finite(start))) {
    refuse("'start' must be finite starting values named by the parameters, such as ",
           "c(a = 1, b = 5).")
  }
  pars <- names(start)
  bad <- pars[!vapply(pars, is_name, logical(1)) | pars %in% c("t", "time")]
  if (length(bad) > 0L) {
    refuse(.pex_q(bad[1L]), " cannot name a parameter: use letters, digits and underscores, ",
           "not t or time.")
  }
  if (!is.character(positive) || anyNA(positive) || !all(positive %in% pars)) {
    refuse("'positive' must name parameters of 'start'.")
  }
  low <- positive[start[positive] <= 0]
  if (length(low) > 0L) refuse("the starting value of ", .pex_q(low[1L]), " must be above 0.")
  if (!is.character(location) || length(location) != 1L || !location %in% pars) {
    refuse("'location' must name one parameter of 'start'.")
  }
  if (!is.character(label) || length(label) != 1L || is.na(label) || !nzchar(label)) {
    refuse("'label' must be one piece of text.")
  }
  symbols <- c("t", pars)
  read <- function(text, arg) {
    where <- paste0(fn, "(), '", arg, "'")
    e <- .pex_parse(text, where)
    .pex_check_ast(e, symbols, character(0), where)
    e
  }
  H <- read(cumhaz, "cumhaz")
  if (is.null(hazard)) {
    # D() writes only arithmetic and the functions it differentiates, which
    # formulas allow; one it cannot take leaves the numerical derivative.
    h <- tryCatch(stats::D(H, "t"), error = function(e) NULL)
    if (!is.null(h)) {
      h <- tryCatch({
        .pex_check_ast(h, symbols, character(0), fn)
        h
      }, error = function(e) NULL)
    }
  } else {
    h <- read(hazard, "hazard")
  }
  dist <- structure(list(name = name, label = label, cumhaz = cumhaz,
                         hazard = if (is.null(h)) NA_character_ else .pex_deparse_one(h),
                         pars = pars, start = start, positive = pars %in% positive,
                         location = location, H = H, h = h),
                    class = "pex_survival_distribution")
  v <- tryCatch(.pex_custom_values(dist, as.list(start), c(1e-8, 0.5, 1, 2)),
                error = function(e) refuse("the cumulative hazard cannot be computed at the ",
                                           "starting values: ", conditionMessage(e)))
  if (any(!is.finite(v$H)) || any(!is.finite(v$h)) || any(v$h < 0)) {
    refuse("at the starting values the cumulative hazard must be finite and rise with t; ",
           "check 'cumhaz' and 'start'.")
  }
  # Survival is 1 at time 0, so the cumulative hazard is 0 there: a form such
  # as a Gompertz written without its "- 1" is refused (D417). A form that
  # cannot be computed at 0 itself is left to the checks above.
  h0 <- tryCatch(.pex_custom_values(dist, as.list(start), 0, at = integer(0))$H,
                 error = function(e) NA_real_)
  if (is.finite(h0) && abs(h0) > 1e-9) {
    refuse("the cumulative hazard must be 0 at t = 0, where survival is 1, but at the ",
           "starting values it is ", format(h0, digits = 4), "; check 'cumhaz'.")
  }
  dist
}

#' @export
print.pex_survival_distribution <- function(x, ...) {
  cat("Survival distribution ", .pex_q(x$name), if (x$label != x$name) paste0(" (", x$label, ")"),
      "\n", sep = "")
  cat("  cumulative hazard H(t) = ", x$cumhaz, "\n", sep = "")
  cat("  hazard h(t) = ", if (is.na(x$hazard)) "its numerical derivative" else x$hazard, "\n",
      sep = "")
  scale <- ifelse(x$positive, " (above 0)", "")
  cat("  parameters: ", paste0(x$pars, scale, " starting at ", format(x$start), collapse = ", "),
      "\n", sep = "")
  cat("  groups and covariates act on: ", x$location, "\n", sep = "")
  invisible(x)
}

# One line of text for an expression.
.pex_deparse_one <- function(e) paste(deparse(e, width.cutoff = 500L), collapse = " ")

# The cumulative hazard and hazard of a distribution of one's own at times
# `t`, its parameters `p` a list of numbers or of vectors as long as `t`;
# `at` the positions where the hazard is needed (all by default).
.pex_custom_values <- function(dist, p, t, at = seq_along(t)) {
  env <- new.env(parent = .pex_sandbox())
  for (nm in dist$pars) assign(nm, p[[nm]], envir = env)
  env$t <- t
  H <- rep_len(eval(dist$H, env), length(t))
  h <- numeric(0)
  if (length(at) > 0L) {
    pa <- lapply(p[dist$pars], \(v) if (length(v) > 1L) v[at] else v)
    for (nm in dist$pars) assign(nm, pa[[nm]], envir = env)
    ta <- t[at]
    if (!is.null(dist$h)) {
      env$t <- ta
      h <- rep_len(eval(dist$h, env), length(ta))
    } else {
      # Central differences with a step relative to each time.
      e <- 1e-5 * pmax(ta, 1e-8)
      env$t <- ta + e
      up <- eval(dist$H, env)
      env$t <- pmax(ta - e, 0)
      down <- eval(dist$H, env)
      h <- rep_len((up - down) / (ta + e - pmax(ta - e, 0)), length(ta))
    }
  }
  list(H = H, h = h)
}

# The log densities at the events and log survival at the rows `s`, as
# .pex_mle_logfs() gives them for the built-in distributions.
.pex_custom_logfs <- function(dist) {
  force(dist)
  function(p, dat, s) {
    e <- dat$ev
    v <- .pex_custom_values(dist, p, dat$t, e)
    list(f = log(v$h) - v$H[e], S = -v$H[s])
  }
}

# The starting values of a fit: the distribution's, on the log scale for its
# positive parameters, and 0 for the coefficients of groups and covariates.
.pex_custom_start <- function(dist, n_coef) {
  unname(c(ifelse(dist$positive, log(dist$start), dist$start), rep(0, n_coef)))
}

# The distributions of one's own given to pex_fit_survival(), as a list named
# by their names.
.pex_custom_list <- function(custom, fn) {
  if (is.null(custom)) return(list())
  if (inherits(custom, "pex_survival_distribution")) custom <- list(custom)
  ok <- is.list(custom) && length(custom) > 0L &&
    all(vapply(custom, inherits, logical(1), "pex_survival_distribution"))
  if (!ok) {
    stop(fn, "(): 'custom' must be a distribution from pex_survival_distribution(), or a list ",
         "of them.", call. = FALSE)
  }
  names(custom) <- vapply(custom, `[[`, "", "name")
  twice <- names(custom)[duplicated(names(custom))]
  if (length(twice) > 0L) {
    stop(fn, "(): two distributions in 'custom' are named ", .pex_q(twice[1L]), ".",
         call. = FALSE)
  }
  custom
}

# The survival and probability formulas of a fitted distribution of one's own
# for each covariate pattern: H written with the time `start_text` or
# `end_text` and each parameter's text with its coefficients (`par_text(i, j)`
# for pattern i and parameter j), S = exp(-H(t)) and the probability in a
# cycle 1 - exp(H(t) - H(t + h)).
.pex_custom_formulas <- function(dist, rows, par_text, start_text, end_text) {
  H_at <- function(i, time_text) {
    sub <- c(list(t = str2lang(paste0("(", time_text, ")"))),
             stats::setNames(lapply(seq_along(dist$pars), function(j) {
               str2lang(paste0("(", par_text(i, j), ")"))
             }), dist$pars))
    .pex_deparse_one(do.call(substitute, list(dist$H, sub)))
  }
  h0 <- vapply(rows, \(i) H_at(i, start_text), "")
  h1 <- vapply(rows, \(i) H_at(i, end_text), "")
  list(survival = paste0("exp(-(", h0, "))"),
       probability = paste0("1 - exp((", h0, ") - (", h1, "))"))
}
