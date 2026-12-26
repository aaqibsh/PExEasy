# PExEasy regressions fitted to data and statistics of a table (items 214, 228) --------

# The functions a regression's formula may use when it is given as text: the
# terms of a formula and the plain transformations of a column (item 214).
.pex_regression_calls <- c("~", "+", "-", "*", ":", "(", "I", "log", "exp", "sqrt", "^", "/")

.pex_regression_formula <- function(formula, fn) {
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (is.character(formula) && length(formula) == 1L && !is.na(formula)) {
    e <- tryCatch(str2lang(formula), error = function(e) NULL)
    check <- function(x) {
      if (is.call(x)) {
        head <- x[[1L]]
        if (!is.name(head) || !as.character(head) %in% .pex_regression_calls) {
          refuse("the formula may use only names of columns, numbers, + - * : / ^ ( ) and ",
                 "I(), log(), exp() and sqrt().")
        }
        for (a in as.list(x)[-1L]) check(a)
      } else if (!(is.name(x) || is.numeric(x))) {
        refuse("the formula may use only names of columns and numbers.")
      }
    }
    if (is.null(e)) refuse("'formula' cannot be read as a formula, such as \"event ~ age\".")
    check(e)
    formula <- eval(e, baseenv())
  }
  if (!inherits(formula, "formula") || length(formula) != 3L) {
    refuse("'formula' must be a formula with an outcome, such as event ~ age + sex.")
  }
  formula
}

#' Regressions fitted to patient data
#'
#' Fits a linear, logistic or Poisson regression to a table of patients (item
#' 214) by base R's [stats::glm()], for risk equations and other relations of
#' a model's inputs to the patients' characteristics: the probability of an
#' event by age and sex, a cost by severity, the events per year.
#' [pex_add_regression()] puts its coefficients into a model as parameters,
#' with their covariance for the PSA, and its prediction as a calculation.
#'
#' @param data A data frame with a row per patient.
#' @param formula The regression: a formula, or text such as
#'   `"event ~ age + sex"` that uses only the names of columns, numbers,
#'   `+ - * : / ^ ( )` and `I()`, `log()`, `exp()` and `sqrt()`. Columns of
#'   text become indicators of each value against the first.
#' @param family `"linear"` (normal errors, the identity link),
#'   `"logistic"` (an outcome of 0 and 1, the logit link) or `"poisson"`
#'   (counts, the log link).
#' @param exposure For `"poisson"` only: the name of a column of each
#'   patient's time at risk, whose logarithm is an offset, so that the
#'   prediction is a rate per unit of that time.
#' @param weights The name of a column of weights, or `NULL`.
#'
#' @return A `pex_regression`: `coefficients`, `vcov` (their covariance),
#'   `family`, `formula`, `n`, `df` (the residual degrees of freedom),
#'   `aic`, `deviance`, `null_deviance`, `sigma` (a linear regression's
#'   residual standard deviation, else `NA`), `exposure`, and `terms` and
#'   `xlevels`, which give the columns of a profile of patients.
#' @seealso [pex_add_regression()], [pex_describe_data()]
#' @export
#'
#' @examples
#' set.seed(1)
#' d <- data.frame(age = round(runif(500, 40, 80)),
#'                 sex = sample(c("F", "M"), 500, TRUE))
#' d$event <- rbinom(500, 1, plogis(-6 + 0.07 * d$age + 0.4 * (d$sex == "M")))
#' fit <- pex_fit_regression(d, "event ~ age + sex", "logistic")
#' fit
pex_fit_regression <- function(data, formula, family = c("linear", "logistic", "poisson"),
                               exposure = NULL, weights = NULL) {
  fn <- "pex_fit_regression"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  family <- match.arg(family)
  if (!is.data.frame(data) || nrow(data) == 0L) refuse("'data' must be a data frame of rows.")
  f <- .pex_regression_formula(formula, fn)
  one_name <- function(x, arg) {
    if (is.null(x)) return(NULL)
    if (!is.character(x) || length(x) != 1L || !x %in% names(data)) {
      refuse("'", arg, "' must name a column of 'data'.")
    }
    if (!is.numeric(data[[x]]) || any(!is.finite(data[[x]])) || any(data[[x]] < 0)) {
      refuse("the column ", .pex_q(x), " must hold numbers of 0 or more, none missing.")
    }
    x
  }
  exposure <- one_name(exposure, "exposure")
  weights <- one_name(weights, "weights")
  if (!is.null(exposure) && family != "poisson") {
    refuse("'exposure' is for a Poisson regression only.")
  }
  if (!is.null(exposure) && any(data[[exposure]] <= 0)) {
    refuse("the times at risk in ", .pex_q(exposure), " must be above 0.")
  }
  vars <- all.vars(f)
  missing <- setdiff(vars, names(data))
  if (length(missing) > 0L) refuse("'data' has no column ", .pex_q(missing[1L]), ".")
  for (v in vars) {
    if (anyNA(data[[v]])) refuse("the column ", .pex_q(v), " has missing values; leave out ",
                                 "those rows first.")
  }
  # The outcome as glm() reads it.
  y <- stats::model.response(stats::model.frame(f, data))
  if (!is.numeric(y) && !is.logical(y)) refuse("the outcome must be numbers.")
  y <- as.numeric(y)
  if (family == "logistic" && !all(y %in% c(0, 1))) {
    refuse("a logistic regression needs an outcome of 0 and 1.")
  }
  if (family == "poisson" && any(y < 0 | y != round(y))) {
    refuse("a Poisson regression needs counts: whole numbers of 0 or more.")
  }
  args <- list(formula = f, data = data,
               family = switch(family, linear = stats::gaussian(), logistic = stats::binomial(),
                               poisson = stats::poisson()))
  if (!is.null(weights)) args$weights <- data[[weights]]
  if (!is.null(exposure)) args$offset <- log(data[[exposure]])
  fit <- withCallingHandlers(
    tryCatch(do.call(stats::glm, args), error = function(e) {
      refuse("the regression cannot be fitted: ", conditionMessage(e))
    }),
    warning = function(w) {
      warning(fn, "(): ", conditionMessage(w), call. = FALSE)
      invokeRestart("muffleWarning")
    })
  co <- stats::coef(fit)
  if (anyNA(co)) {
    refuse("the coefficients of ", paste(.pex_q(names(co)[is.na(co)]), collapse = ", "),
           " cannot be estimated: a column is a copy or a sum of others, or does not vary.")
  }
  structure(list(coefficients = co, vcov = stats::vcov(fit), family = family,
                 formula = paste(deparse(f, width.cutoff = 500L), collapse = " "),
                 terms = stats::delete.response(stats::terms(fit)), xlevels = fit$xlevels,
                 n = stats::nobs(fit), df = fit$df.residual, aic = fit$aic,
                 deviance = fit$deviance, null_deviance = fit$null.deviance,
                 sigma = if (family == "linear") sqrt(summary(fit)$dispersion) else NA_real_,
                 exposure = exposure),
            class = "pex_regression")
}

#' @export
print.pex_regression <- function(x, ...) {
  what <- c(linear = "Linear", logistic = "Logistic", poisson = "Poisson")[[x$family]]
  cat(what, " regression of ", x$n, " rows: ", x$formula,
      if (!is.null(x$exposure)) paste0(" (time at risk: ", x$exposure, ")"), "\n\n", sep = "")
  print(.pex_regression_table(x), row.names = FALSE)
  cat("\nAIC ", format(round(x$aic, 2)), "; deviance ", format(round(x$deviance, 2)),
      " (", format(round(x$null_deviance, 2)), " without covariates)",
      if (is.finite(x$sigma)) paste0("; residual standard deviation ", signif(x$sigma, 4)),
      "\n", sep = "")
  invisible(x)
}

# The coefficients of a regression with their standard errors, 95% intervals
# and p-values (t for a linear regression, normal otherwise), and their ratios
# for a logistic (odds) or Poisson (rate) regression.
.pex_regression_table <- function(x) {
  se <- sqrt(diag(x$vcov))
  co <- x$coefficients
  z <- co / se
  linear <- x$family == "linear"
  q <- if (linear) stats::qt(0.975, x$df) else stats::qnorm(0.975)
  p <- if (linear) 2 * stats::pt(-abs(z), x$df) else 2 * stats::pnorm(-abs(z))
  out <- data.frame(term = names(co), estimate = unname(co), se = unname(se),
                    lower = unname(co - q * se), upper = unname(co + q * se),
                    p_value = unname(p))
  if (!linear) {
    out$ratio <- exp(out$estimate)
    names(out)[names(out) == "ratio"] <- if (x$family == "logistic") "odds_ratio" else
      "rate_ratio"
  }
  out
}

#' A regression's coefficients and prediction in a model
#'
#' Puts the fit of [pex_fit_regression()] into a model (item 214): a
#' parameter for each coefficient, normally distributed with its standard
#' error and correlated with the others by their covariance for the PSA; a
#' fixed parameter for each column of the profile of the cohort (`x_` and the
#' column); and the calculations of the linear predictor and of the
#' prediction, the regression's inverse link of it: the mean of a linear
#' regression, the probability of a logistic one and the rate of a Poisson
#' one (per unit of the time at risk). Formulas then use the calculation
#' `name`, as a risk equation. A linear regression also gives a fixed
#' parameter of its residual standard deviation (`sigma_` and `name`).
#'
#' @param model A PExEasy model.
#' @param fit The result of [pex_fit_regression()].
#' @param name The name of the prediction's calculation, such as `"p_event"`;
#'   the parameters are named `b_<name>_<term>`, `x_<name>_<column>` and the
#'   linear predictor `eta_<name>`.
#' @param profile The cohort's characteristics, named by the data's columns:
#'   a number for a column of numbers and a value for a column of text. A
#'   column of numbers that enters the regression only as itself (not
#'   transformed or in an interaction) may instead have a formula of the
#'   model's inputs, such as `"start_age + time"`.
#'
#' @return The model with the parameters, correlations and calculations.
#' @seealso [pex_fit_regression()], [pex_set_covariance()]
#' @export
#'
#' @examples
#' set.seed(1)
#' d <- data.frame(age = round(runif(500, 40, 80)),
#'                 sex = sample(c("F", "M"), 500, TRUE))
#' d$event <- rbinom(500, 1, plogis(-6 + 0.07 * d$age + 0.4 * (d$sex == "M")))
#' fit <- pex_fit_regression(d, "event ~ age + sex", "logistic")
#' m <- pex_add_regression(pex_example("hiv"), fit, "p_event",
#'                         profile = list(age = 60, sex = "M"))
#' m$calculations[m$calculations$name %in% c("eta_p_event", "p_event"), ]
pex_add_regression <- function(model, fit, name, profile = list()) {
  fn <- "pex_add_regression"
  model <- .pex_read_model(model, fn)
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!inherits(fit, "pex_regression")) {
    refuse("'fit' must be the result of pex_fit_regression().")
  }
  if (!is.character(name) || length(name) != 1L || !grepl("^[A-Za-z][A-Za-z0-9_]*$", name)) {
    refuse("'name' must be a name of letters, digits and underscores, starting with a letter.")
  }
  tt <- fit$terms
  factors <- attr(tt, "factors")
  labels <- attr(tt, "term.labels")
  columns <- unique(unlist(lapply(rownames(factors) %||% character(0),
                                  \(e) all.vars(str2lang(e)))))
  profile <- as.list(profile)
  lacking <- setdiff(columns, names(profile))
  if (length(lacking) > 0L) {
    refuse("'profile' must give the cohort's value of ", .pex_q(lacking[1L]), ".")
  }
  # The columns given a formula of the model's inputs, which enter the
  # regression only as themselves.
  formula_cols <- columns[vapply(columns, function(cl) {
    is.character(profile[[cl]]) && !cl %in% names(fit$xlevels)
  }, logical(1))]
  newdata <- as.data.frame(lapply(columns, function(cl) {
    v <- profile[[cl]]
    if (length(v) != 1L) refuse("each value of 'profile' must be one value.")
    if (cl %in% formula_cols) return(0)
    if (cl %in% names(fit$xlevels)) {
      if (!as.character(v) %in% fit$xlevels[[cl]]) {
        refuse(.pex_q(as.character(v)), " is not a value of ", .pex_q(cl), " in the data: ",
               paste(.pex_q(fit$xlevels[[cl]]), collapse = ", "), ".")
      }
      return(factor(as.character(v), levels = fit$xlevels[[cl]]))
    }
    if (!is.numeric(v) || !is.finite(v)) {
      refuse("the value of ", .pex_q(cl), " in 'profile' must be a number or a formula.")
    }
    v
  }), col.names = columns)
  names(newdata) <- columns
  if (length(columns) == 0L) newdata <- data.frame(matrix(nrow = 1L, ncol = 0L))
  mm <- stats::model.matrix(tt, newdata, xlev = fit$xlevels)
  design <- colnames(mm)
  if (!identical(design, names(fit$coefficients))) {
    refuse("the profile does not give the regression's columns.")
  }
  assign <- attr(mm, "assign")
  ids <- ifelse(design == "(Intercept)", "int", .pex_safe_id(design))
  b_names <- paste0("b_", name, "_", ids)
  # Each column of the design: a fixed value of the profile, or a formula for
  # a column that enters the regression as itself.
  value_of <- vapply(seq_along(design), function(j) {
    if (assign[j] == 0L) return("")
    used <- rownames(factors)[factors[, labels[assign[j]]] > 0]
    cols <- unique(unlist(lapply(used, \(e) all.vars(str2lang(e)))))
    given <- intersect(cols, formula_cols)
    if (length(given) == 0L) return(NA_character_)
    if (!identical(design[j], given) || !identical(used, given)) {
      refuse("the column ", .pex_q(given[1L]), " is transformed or in an interaction in the ",
             "regression, so its value in 'profile' must be a number.")
    }
    paste0("(", profile[[given]], ")")
  }, character(1))
  fixed <- which(is.na(value_of))
  x_names <- paste0("x_", name, "_", ids)
  what <- c(linear = "linear", logistic = "logistic", poisson = "Poisson")[[fit$family]]
  params <- data.frame(
    name = b_names, value = unname(fit$coefficients), dist = "normal",
    se = sqrt(diag(fit$vcov)),
    description = paste0("Coefficient of ", design, " in the ", what, " regression of ",
                         sub(" ~.*", "", fit$formula)),
    source = paste0("Regression of ", fit$n, " rows (", fit$formula, ")"),
    stringsAsFactors = FALSE)
  if (length(fixed) > 0L) {
    params <- rbind(params, data.frame(
      name = x_names[fixed], value = unname(mm[1L, fixed]), dist = "fixed", se = NA_real_,
      description = paste0("The cohort's value of ", design[fixed], " in ", name),
      source = "Profile of the cohort", stringsAsFactors = FALSE))
  }
  if (fit$family == "linear") {
    params <- rbind(params, data.frame(
      name = paste0("sigma_", name), value = fit$sigma, dist = "fixed", se = NA_real_,
      description = paste0("Residual standard deviation of the regression of ", name),
      source = paste0("Regression of ", fit$n, " rows"), stringsAsFactors = FALSE))
  }
  terms_text <- vapply(seq_along(design), function(j) {
    if (assign[j] == 0L) return(b_names[j])
    paste(b_names[j], "*", if (is.na(value_of[j])) x_names[j] else value_of[j])
  }, character(1))
  eta <- paste0("eta_", name)
  calcs <- data.frame(
    name = c(eta, name),
    description = c(paste0("Linear predictor of the regression of ", name),
                    paste0("Prediction of the ", what, " regression (", fit$formula, ")")),
    expression = c(paste(terms_text, collapse = " + "),
                   switch(fit$family, linear = eta, logistic = paste0("1 / (1 + exp(-", eta, "))"),
                          poisson = paste0("exp(", eta, ")"))),
    stringsAsFactors = FALSE)
  x <- .pex_add_rows(model, params = params, calcs = calcs, fn = fn)
  vc <- fit$vcov
  dimnames(vc) <- list(b_names, b_names)
  pex_set_covariance(.pex_as_model(x), vc)
}

#' Statistics of a table of data
#'
#' Summarizes each column of a table (item 228): for numbers, how many,
#' missing, the mean, standard deviation, minimum, quartiles and maximum; for
#' text, how many distinct values and the most common. The attribute
#' `correlations` holds the Pearson correlations of the columns of numbers,
#' each pair over the rows where both are known.
#'
#' @param data A data frame.
#'
#' @return A data frame with a row per column: `column`, `type` (`"number"`
#'   or `"text"`), `n`, `missing`, `mean`, `sd`, `min`, `q1`, `median`, `q3`,
#'   `max`, `distinct` and `most_common` (text only), with the attribute
#'   `correlations`.
#' @seealso [pex_test_data()], [pex_fit_regression()]
#' @export
#'
#' @examples
#' d <- data.frame(age = c(61, 70, 55, 68), sex = c("F", "M", "F", "F"))
#' pex_describe_data(d)
pex_describe_data <- function(data) {
  if (!is.data.frame(data) || ncol(data) == 0L) {
    stop("pex_describe_data(): 'data' must be a data frame with columns.", call. = FALSE)
  }
  rows <- lapply(names(data), function(cl) {
    v <- data[[cl]]
    known <- v[!is.na(v)]
    num <- is.numeric(v) || is.logical(v)
    q <- if (num && length(known)) stats::quantile(as.numeric(known), c(0, 0.25, 0.5, 0.75, 1),
                                                   names = FALSE) else rep(NA_real_, 5L)
    top <- if (!num && length(known)) {
      tb <- sort(table(as.character(known)), decreasing = TRUE)
      paste0(names(tb)[1L], " (", tb[[1L]], ")")
    } else NA_character_
    data.frame(column = cl, type = if (num) "number" else "text", n = length(known),
               missing = sum(is.na(v)),
               mean = if (num && length(known)) mean(as.numeric(known)) else NA_real_,
               sd = if (num && length(known) > 1L) stats::sd(as.numeric(known)) else NA_real_,
               min = q[1L], q1 = q[2L], median = q[3L], q3 = q[4L], max = q[5L],
               distinct = length(unique(known)), most_common = top, stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows)
  nums <- names(data)[vapply(data, \(v) is.numeric(v) || is.logical(v), logical(1))]
  attr(out, "correlations") <- if (length(nums) >= 2L) {
    suppressWarnings(stats::cor(as.data.frame(lapply(data[nums], as.numeric)),
                                use = "pairwise.complete.obs"))
  }
  out
}

#' A statistical test of columns of a table
#'
#' Runs a standard test of one or two columns of a table (item 228), by base
#' R's functions, leaving out the rows where a column used is missing. With
#' `test = "auto"`, the test follows the columns: one column of numbers, the
#' mean's confidence interval (a one-sample t-test against `mu`); one of
#' text, a chi-squared test of equal shares; two of numbers, Pearson's
#' correlation; numbers in groups of a column of text, Welch's t-test for two
#' groups and Welch's one-way analysis of variance for more; two of text, a
#' chi-squared test of independence, or Fisher's exact test when an expected
#' count is below 5.
#'
#' @param data A data frame.
#' @param x,y The names of the columns; `y` may be `NULL` for a test of one
#'   column. With numbers and groups, either may be the groups.
#' @param test `"auto"`, `"t"` (Welch's t-test of two groups), `"wilcoxon"`
#'   (rank-sum test of two groups), `"anova"` (Welch's one-way analysis of
#'   variance), `"kruskal"` (Kruskal-Wallis test), `"chisq"`, `"fisher"`,
#'   `"pearson"`, `"spearman"`, `"shapiro"` (Shapiro-Wilk test of normality
#'   of one column) or `"one_t"` (one-sample t-test).
#' @param mu For `"one_t"`: the mean tested against.
#'
#' @return A one-row data frame with `test`, `statistic`, `df` (and `df2`,
#'   the second degrees of freedom of an analysis of variance), `p_value`,
#'   `estimate` (what the test estimates, as `estimate_of` says), `lower` and
#'   `upper` (its 95% confidence interval) and `n` (the rows used).
#' @seealso [pex_describe_data()]
#' @export
#'
#' @examples
#' d <- data.frame(cost = c(1200, 950, 3100, 2200, 1800, 2600, 900, 3000),
#'                 arm = rep(c("A", "B"), 4))
#' pex_test_data(d, "cost", "arm")
pex_test_data <- function(data, x, y = NULL,
                          test = c("auto", "t", "wilcoxon", "anova", "kruskal", "chisq",
                                   "fisher", "pearson", "spearman", "shapiro", "one_t"),
                          mu = 0) {
  fn <- "pex_test_data"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  test <- match.arg(test)
  if (!is.data.frame(data)) refuse("'data' must be a data frame.")
  for (cl in c(x, y)) {
    if (!is.character(cl) || length(cl) != 1L || !cl %in% names(data)) {
      refuse("'x' and 'y' must name columns of 'data'.")
    }
  }
  if (!is.numeric(mu) || length(mu) != 1L || !is.finite(mu)) refuse("'mu' must be a number.")
  used <- data[c(x, y)]
  used <- used[stats::complete.cases(used), , drop = FALSE]
  n <- nrow(used)
  is_num <- vapply(used, is.numeric, logical(1))
  a <- used[[1L]]
  b <- if (!is.null(y)) used[[2L]]
  # Numbers in groups: the numbers first.
  if (!is.null(y) && xor(is_num[1L], is_num[2L]) && !is_num[1L]) {
    tmp <- a
    a <- b
    b <- tmp
  }
  kind <- if (is.null(y)) {
    if (is_num[1L]) "one_num" else "one_text"
  } else if (all(is_num)) "two_num" else if (any(is_num)) "groups" else "two_text"
  groups <- if (kind == "groups") length(unique(b)) else NA_integer_
  if (test == "auto") {
    test <- switch(kind, one_num = "one_t", one_text = "chisq", two_num = "pearson",
                   groups = if (groups == 2L) "t" else "anova",
                   two_text = {
                     e <- suppressWarnings(stats::chisq.test(table(a, b))$expected)
                     if (any(e < 5)) "fisher" else "chisq"
                   })
  }
  needs <- list(t = "groups", wilcoxon = "groups", anova = "groups", kruskal = "groups",
                pearson = "two_num", spearman = "two_num", shapiro = "one_num",
                one_t = "one_num", fisher = "two_text", chisq = c("one_text", "two_text"))
  if (!kind %in% needs[[test]]) {
    refuse("the test ", .pex_q(test), " does not fit these columns: ",
           switch(kind, one_num = "one column of numbers", one_text = "one column of text",
                  two_num = "two columns of numbers", groups = "numbers in groups",
                  two_text = "two columns of text"), ".")
  }
  if (test %in% c("t", "wilcoxon") && groups != 2L) {
    refuse("the test ", .pex_q(test), " compares two groups; ", .pex_q(y), " and ",
           .pex_q(x), " give ", groups, ".")
  }
  if (kind == "groups" && groups < 2L) refuse("the groups have only one value.")
  g <- if (kind == "groups") factor(b)
  r <- tryCatch(switch(test,
    t = stats::t.test(a ~ g),
    wilcoxon = stats::wilcox.test(a ~ g, conf.int = TRUE, exact = FALSE),
    anova = stats::oneway.test(a ~ g),
    kruskal = stats::kruskal.test(a ~ g),
    chisq = if (kind == "one_text") stats::chisq.test(table(a)) else
      suppressWarnings(stats::chisq.test(table(a, b))),
    fisher = {
      tb <- table(a, b)
      if (all(dim(tb) == 2L)) stats::fisher.test(tb) else {
        # A table larger than 2 x 2: the p-value by 10,000 simulated tables,
        # seeded so that it is the same each time.
        restore <- .pex_keep_random()
        tryCatch({
          set.seed(1)
          stats::fisher.test(tb, simulate.p.value = TRUE, B = 10000)
        }, finally = restore())
      }
    },
    pearson = stats::cor.test(a, b),
    spearman = suppressWarnings(stats::cor.test(a, b, method = "spearman", exact = FALSE)),
    shapiro = stats::shapiro.test(a),
    one_t = stats::t.test(a, mu = mu)), error = function(e) {
      refuse("the test cannot be run: ", conditionMessage(e))
    })
  est <- unname(r$estimate)
  if (test == "t") est <- est[1L] - est[2L]
  est_of <- switch(test, t = paste0("difference in means (", levels(g)[1L], " minus ",
                                    levels(g)[2L], ")"),
                   wilcoxon = "difference in location", pearson = "correlation",
                   spearman = "rank correlation", one_t = "mean",
                   fisher = if (length(est)) "odds ratio" else NA_character_, NA_character_)
  ci <- r$conf.int %||% c(NA_real_, NA_real_)
  dfs <- c(unname(r$parameter), NA_real_, NA_real_)
  data.frame(test = trimws(gsub("[[:space:]]+", " ", r$method)),
             statistic = unname(r$statistic %||% NA_real_)[1L],
             df = dfs[1L], df2 = dfs[2L],
             p_value = r$p.value, estimate = if (length(est)) est[1L] else NA_real_,
             estimate_of = est_of, lower = ci[1L], upper = ci[2L], n = n,
             stringsAsFactors = FALSE)
}
