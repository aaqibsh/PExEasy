# PEx Easy formula language ---------------------------------------------------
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

.pex_he_funs <- c("rate_to_prob", "prob_to_rate", "rescale_prob",
                  "prob_to_odds", "odds_to_prob", "apply_hr", "apply_rr",
                  "apply_or", "lookup")

.pex_time_vars <- c("cycle", "time", "cycle_length", "cycle_in_state", "time_in_state")

# The time spent in the current state. A state whose formulas use these is
# split into tunnel states by the engine (D54).
.pex_state_vars <- c("cycle_in_state", "time_in_state")

.pex_max_formula_chars <- 5000L

.pex_muffle_warning <- function(w) invokeRestart("muffleWarning")

# Health economic helpers (exported) --------------------------------------------

.pex_check_num <- function(x, arg, fn, lower = -Inf, upper = Inf,
                           lower_open = FALSE, upper_open = FALSE) {
  if (!is.numeric(x) || anyNA(x)) {
    stop(fn, "(): '", arg, "' must be a number.", call. = FALSE)
  }
  too_low <- if (lower_open) x <= lower else x < lower
  too_high <- if (upper_open) x >= upper else x > upper
  bad <- too_low | too_high
  if (any(bad)) {
    range_txt <- paste0(if (lower_open) "(" else "[", lower, ", ", upper,
                        if (upper_open) ")" else "]")
    stop(fn, "(): '", arg, "' must be in ", range_txt, ", but ",
         format(x[which(bad)[1L]]), " was given.", call. = FALSE)
  }
  invisible(x)
}

#' Convert between rates, probabilities and odds
#'
#' Standard conversions for health economic models. They are vectorized and
#' are available inside PEx Easy formulas.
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
#'   can exceed 1; PEx Easy stops if it is used as a transition probability.
#' * `apply_or()`: applies an odds ratio, `odds_to_prob(prob_to_odds(p) * or)`.
#'
#' @param rate Non-negative rate per unit of time.
#' @param prob Probability in \[0, 1\] (\[0, 1) for `prob_to_odds()`).
#' @param odds Non-negative odds (`Inf` gives 1).
#' @param time Length of the period the probability or rate refers to.
#' @param from,to Length of the original and the target period.
#' @param hr Non-negative hazard ratio.
#' @param rr Non-negative relative risk.
#' @param or Non-negative odds ratio.
#'
#' @return A numeric vector.
#'
#' @references Fleurence RL, Hollenbeak CS. Rates and probabilities in
#'   economic modelling: transformation, translation and appropriate
#'   application. *PharmacoEconomics*. 2007;25(1):3-6.
#'
#' @examples
#' rate_to_prob(0.1)
#' prob_to_rate(0.2, time = 5)
#' rescale_prob(0.2, from = 1, to = 1 / 12)
#' apply_hr(0.2, hr = 0.7)
#' apply_or(0.2, or = 1.5)
#'
#' @name pex_conversions
NULL

#' @rdname pex_conversions
#' @export
rate_to_prob <- function(rate, time = 1) {
  .pex_check_num(rate, "rate", "rate_to_prob", lower = 0)
  .pex_check_num(time, "time", "rate_to_prob", lower = 0)
  1 - exp(-rate * time)
}

#' @rdname pex_conversions
#' @export
prob_to_rate <- function(prob, time = 1) {
  .pex_check_num(prob, "prob", "prob_to_rate", lower = 0, upper = 1)
  .pex_check_num(time, "time", "prob_to_rate", lower = 0, lower_open = TRUE)
  -log1p(-prob) / time
}

#' @rdname pex_conversions
#' @export
rescale_prob <- function(prob, from = 1, to = 1) {
  .pex_check_num(prob, "prob", "rescale_prob", lower = 0, upper = 1)
  .pex_check_num(from, "from", "rescale_prob", lower = 0, lower_open = TRUE)
  .pex_check_num(to, "to", "rescale_prob", lower = 0)
  1 - (1 - prob)^(to / from)
}

#' @rdname pex_conversions
#' @export
prob_to_odds <- function(prob) {
  .pex_check_num(prob, "prob", "prob_to_odds", lower = 0, upper = 1,
                 upper_open = TRUE)
  prob / (1 - prob)
}

#' @rdname pex_conversions
#' @export
odds_to_prob <- function(odds) {
  .pex_check_num(odds, "odds", "odds_to_prob", lower = 0, upper = Inf)
  out <- odds / (1 + odds)
  out[is.infinite(odds)] <- 1
  out
}

#' @rdname pex_conversions
#' @export
apply_hr <- function(prob, hr) {
  .pex_check_num(prob, "prob", "apply_hr", lower = 0, upper = 1)
  .pex_check_num(hr, "hr", "apply_hr", lower = 0)
  1 - (1 - prob)^hr
}

#' @rdname pex_conversions
#' @export
apply_rr <- function(prob, rr) {
  .pex_check_num(prob, "prob", "apply_rr", lower = 0, upper = 1)
  .pex_check_num(rr, "rr", "apply_rr", lower = 0)
  prob * rr
}

#' @rdname pex_conversions
#' @export
apply_or <- function(prob, or) {
  .pex_check_num(prob, "prob", "apply_or", lower = 0, upper = 1)
  .pex_check_num(or, "or", "apply_or", lower = 0)
  odds <- prob / (1 - prob)
  out <- odds * or / (1 + odds * or)
  out[prob == 1] <- 1
  out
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

.pex_table <- function(x, y, name = "table") {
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

.pex_lookup <- function(table, x) {
  if (!inherits(table, "pex_table")) {
    stop("lookup(): the first argument must be a table name.", call. = FALSE)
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

.pex_sandbox <- function() {
  env <- new.env(parent = emptyenv())
  base_funs <- c(.pex_operators,
                 setdiff(.pex_math_funs, c("min", "max", "ifelse")))
  for (f in base_funs) assign(f, get(f, envir = baseenv()), envir = env)
  env$min <- pmin
  env$max <- pmax
  env$ifelse <- .pex_ifelse
  env$rate_to_prob <- rate_to_prob
  env$prob_to_rate <- prob_to_rate
  env$rescale_prob <- rescale_prob
  env$prob_to_odds <- prob_to_odds
  env$odds_to_prob <- odds_to_prob
  env$apply_hr <- apply_hr
  env$apply_rr <- apply_rr
  env$apply_or <- apply_or
  env$lookup <- .pex_lookup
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
  exprs[[1L]]
}

# Renames names in formulas. R's own reading of each formula finds the names,
# so argument names (`to =`), quoted text and longer names that contain an old
# name are left alone, and so is the layout. `map` gives the new name of each
# old name; all are replaced at once, so two names can be swapped. A formula
# that cannot be read is returned unchanged.
.pex_rename_symbols <- function(text, map) {
  out <- text
  for (i in which(!is.na(text) & nzchar(text))) {
    # R's parse data counts a tab as several columns; a space keeps every
    # position and the meaning.
    plain <- gsub("[\t\r]", " ", text[i])
    pd <- tryCatch(utils::getParseData(parse(text = plain, keep.source = TRUE)),
                   error = function(e) NULL)
    if (is.null(pd)) next
    hit <- pd[pd$token == "SYMBOL" & pd$text %in% names(map), , drop = FALSE]
    if (nrow(hit) == 0L) next
    newlines <- gregexpr("\n", plain, fixed = TRUE)[[1L]]
    line_start <- c(0L, newlines[newlines > 0L])
    start <- line_start[hit$line1] + hit$col1
    s <- text[i]
    # From the last name to the first, so the earlier positions stay valid.
    for (k in order(start, decreasing = TRUE)) {
      s <- paste0(substr(s, 1L, start[k] - 1L), map[[hit$text[k]]],
                  substr(s, start[k] + nchar(hit$text[k]), nchar(s)))
    }
    out[i] <- s
  }
  out
}

.pex_check_ast <- function(expr, symbols, tables, where) {
  allowed_calls <- c(.pex_operators, .pex_math_funs, .pex_he_funs)
  fail <- function(...) stop(where, ": ", ..., call. = FALSE)
  walk <- function(e) {
    if (is.numeric(e)) {
      if (length(e) != 1L || !is.finite(e)) fail("numbers must be finite.")
    } else if (is.logical(e)) {
      if (length(e) != 1L || is.na(e)) fail("NA is not allowed.")
    } else if (is.symbol(e)) {
      nm <- as.character(e)
      if (nm %in% tables) {
        fail("table '", nm, "' can only be used inside lookup(), e.g. lookup(",
             nm, ", age).")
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
      if (fname == "lookup") {
        if (length(args) != 2L || !is.symbol(args[[1L]])) {
          fail("lookup() needs a table name and a value, e.g. lookup(my_table, age).")
        }
        if (!as.character(args[[1L]]) %in% tables) {
          fail("unknown table '", as.character(args[[1L]]), "' in lookup().")
        }
        walk(args[[2L]])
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

# Evaluates a checked formula for `n` values (runs, or runs x cycles in a block
# or a tunnel, ordered run-fastest). A shorter result with a whole number of
# values per run (`n_runs`), such as one value per run, or per run and cycle of
# a block in a tunnel, is recycled over the rest. `run_labels` is NULL, a
# character vector or a function of the index, used only to describe a failing
# value.
.pex_eval <- function(expr, env, n, where, run_labels = NULL, n_runs = n) {
  val <- tryCatch(
    withCallingHandlers(eval(expr, env), warning = .pex_muffle_warning),
    error = function(e) stop(where, ": ", conditionMessage(e), call. = FALSE)
  )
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
