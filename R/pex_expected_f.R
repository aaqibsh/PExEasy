# Results a model is expected to give, kept with it (item 128) ---------------------

# The results an expected row can name: the totals of pex_run()'s summary,
# discounted and not, each cost category's discounted cost and each outcome
# counted in its own units.
.pex_expected_outcomes <- function(model) {
  unique(c("cost", "qaly", "ly", "cost_undisc", "qaly_undisc", "ly_undisc",
           model$cost_categories$name, model$natural_outcomes$name))
}

# A result of `results` for a strategy, NA if the model does not give it.
.pex_expected_value <- function(results, strategy, outcome) {
  sm <- results$summary
  if (outcome %in% names(sm) && outcome != "strategy") {
    return(sm[[outcome]][match(strategy, sm$strategy)])
  }
  cc <- results$costs_by_category
  if (!is.null(cc) && outcome %in% cc$category) {
    return(cc$cost[cc$strategy == strategy & cc$category == outcome][1L])
  }
  no <- results$natural_outcomes
  if (!is.null(no) && nrow(no) > 0L) {
    col <- intersect(c("outcome", "name"), names(no))[1L]
    if (!is.na(col) && outcome %in% no[[col]]) {
      return(no$value[no$strategy == strategy & no[[col]] == outcome][1L])
    }
  }
  NA_real_
}

#' Results a model is expected to give
#'
#' A model can keep the results it is expected to give, in its `expected`
#' table ([pex_model()]), as checks to rerun after every change, as automated
#' tests of code are (item 128). `pex_check_expected()` runs the model, or
#' takes its results, and compares each expected value with the result.
#' `pex_set_expected()` fills the table in from the model's current results,
#' to keep them as the values expected from now on.
#'
#' A result holds when it differs from the expected value by at most the
#' row's `tolerance`, or, with a blank tolerance, by at most half a unit in
#' the expected value's sixth significant digit (so the six digits shown
#' agree).
#'
#' @param model A `pex_model`.
#' @param results The model's results from [pex_run()]; by default the model
#'   is run.
#' @param outcomes For `pex_set_expected()`, the results to keep for every
#'   strategy: any of `"cost"`, `"qaly"`, `"ly"`, the same with `_undisc`,
#'   the names of cost categories and of outcomes in their own units.
#' @param tolerance For `pex_set_expected()`, the tolerance of every row
#'   (`NA` for six significant digits).
#'
#' @return `pex_check_expected()`: a data frame of class `pex_expected`, one
#'   row per expected result, with `strategy`, `outcome`, `expected`, `result`,
#'   `difference`, `tolerance` (as applied), `holds` and `note`; printing it
#'   says how many hold and lists those that do not. `pex_set_expected()`:
#'   the model with its `expected` table replaced.
#' @export
#' @examples
#' m <- pex_set_expected(pex_example("hiv"))
#' pex_check_expected(m)
#' m$parameters$value[1] <- m$parameters$value[1] * 1.1
#' pex_check_expected(m)
pex_check_expected <- function(model, results = NULL) {
  model <- .pex_read_model(model, "pex_check_expected")
  ex <- model$expected
  if (is.null(ex) || nrow(ex) == 0L) {
    stop("pex_check_expected(): the model has no expected results; add them to its ",
         "'expected' table or with pex_set_expected().", call. = FALSE)
  }
  if (is.null(results)) results <- pex_run(model)
  if (!inherits(results, "pex_results")) {
    stop("pex_check_expected(): 'results' must be NULL or the results of pex_run().",
         call. = FALSE)
  }
  got <- mapply(.pex_expected_value, ex$strategy, ex$outcome,
                MoreArgs = list(results = results), USE.NAMES = FALSE)
  got <- as.numeric(got)
  tol <- ifelse(is.na(ex$tolerance),
                0.5 * 10^(floor(log10(pmax(abs(ex$value), .Machine$double.xmin))) - 5),
                ex$tolerance)
  tol[is.finite(ex$value) & ex$value == 0 & is.na(ex$tolerance)] <- 0
  diff <- got - ex$value
  holds <- is.finite(diff) & abs(diff) <= tol * (1 + 1e-12)
  structure(data.frame(strategy = ex$strategy, outcome = ex$outcome, expected = ex$value,
                       result = got, difference = diff, tolerance = tol, holds = holds,
                       note = ex$note, stringsAsFactors = FALSE),
            class = c("pex_expected", "data.frame"))
}

#' @rdname pex_check_expected
#' @export
pex_set_expected <- function(model, results = NULL, outcomes = c("cost", "qaly", "ly"),
                             tolerance = NA) {
  model <- .pex_read_model(model, "pex_set_expected")
  known <- .pex_expected_outcomes(model)
  if (!is.character(outcomes) || length(outcomes) == 0L || !all(outcomes %in% known)) {
    stop("pex_set_expected(): 'outcomes' must be among ", paste(.pex_q(known), collapse = ", "),
         ".", call. = FALSE)
  }
  if (!is.numeric(tolerance) && !(is.logical(tolerance) && is.na(tolerance)) ||
      length(tolerance) != 1L || (!is.na(tolerance) && !(tolerance >= 0))) {
    stop("pex_set_expected(): 'tolerance' must be NA or a number of at least 0.", call. = FALSE)
  }
  if (is.null(results)) results <- pex_run(model)
  strategies <- model$strategies$name
  grid <- expand.grid(outcome = outcomes, strategy = strategies, stringsAsFactors = FALSE)
  value <- as.numeric(mapply(.pex_expected_value, grid$strategy, grid$outcome,
                             MoreArgs = list(results = results), USE.NAMES = FALSE))
  # A strategy the results leave out (left out of the analyses) has no row.
  keep <- !is.na(value)
  x <- unclass(model)
  x$expected <- data.frame(strategy = grid$strategy[keep], outcome = grid$outcome[keep],
                           value = value[keep], tolerance = rep(as.numeric(tolerance), sum(keep)),
                           note = rep("", sum(keep)), stringsAsFactors = FALSE)
  .pex_as_model(x)
}

#' @export
print.pex_expected <- function(x, ...) {
  n <- nrow(x)
  ok <- sum(x$holds)
  cat(ok, " of ", n, " expected result", if (n != 1L) "s", " hold", if (n == 1L) "s", ".\n",
      sep = "")
  bad <- which(!x$holds)
  if (length(bad) > 0L) {
    d <- data.frame(Strategy = x$strategy[bad], Result = x$outcome[bad],
                    Expected = signif(x$expected[bad], 8), Now = signif(x$result[bad], 8),
                    Difference = signif(x$difference[bad], 3), check.names = FALSE)
    print(d, row.names = FALSE)
  }
  invisible(x)
}
