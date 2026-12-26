# A formula's value over time (item 112, D342) --------------------------------------

#' A formula's value over time
#'
#' Computes a formula of a Markov or partitioned survival model in each cycle,
#' with every parameter at its base value, to see how a transition
#' probability, a cost, a utility, a calculation or any other formula changes
#' with time. `cycle_in_state` and `time_in_state` are taken as `cycle` and
#' `time`, as for someone in the state from the start. `pex_plot_formula()`
#' draws it. With `psa`, the formula is also computed with each sample's
#' values of the parameters the model shares with the PSA, and its mean and
#' interval over the samples are added (item 118).
#'
#' @param model A `pex_model` from [pex_model()], a Markov or partitioned
#'   survival model.
#' @param formula The formula, as text, such as `"p_death * hr"`, or the name
#'   of a calculation.
#' @param cycles The cycles, counted from 1; by default every cycle of the
#'   time horizon.
#' @param psa A PSA of the model from [pex_run_psa()], for the formula's
#'   interval over its samples; `NULL` for the base values alone.
#' @param level The level of the interval.
#'
#' @return A data frame with `cycle`, `time` (years from the start to the
#'   start of the cycle) and `value`; with `psa`, also `mean`, `lower` and
#'   `upper` over the samples, and the attributes `level` and `n_sim`.
#' @export
#' @examples
#' m <- pex_example("sick_sicker_time")
#' head(pex_formula_over_time(m, "r_S1S2_cycle"))
#' pex_plot_formula(m, "rate_to_prob(r_S1S2_cycle)")
pex_formula_over_time <- function(model, formula, cycles = NULL, psa = NULL, level = 0.95) {
  model <- .pex_read_model(model, "pex_formula_over_time")
  fn <- "pex_formula_over_time(): "
  if (!model$type %in% c("markov", "psm")) {
    stop(fn, "only Markov and partitioned survival models have cycles; a decision tree ",
         "has no time and a simulation's formulas are its patients' own.", call. = FALSE)
  }
  if (!is.character(formula) || length(formula) != 1L || is.na(formula) ||
      !nzchar(trimws(formula))) {
    stop(fn, "'formula' must be one formula, as text.", call. = FALSE)
  }
  n <- model$settings$n_cycles
  if (is.null(cycles)) cycles <- seq_len(n)
  if (!is.numeric(cycles) || length(cycles) == 0L || anyNA(cycles) || any(cycles < 1) ||
      any(cycles != round(cycles))) {
    stop(fn, "'cycles' must be whole numbers from 1.", call. = FALSE)
  }
  where <- paste0(fn, "the formula")
  e <- .pex_parse(formula, where)
  e <- .pex_expand_functions(e, .pex_function_defs(model), where)
  .pex_check_ast(e, c(model$parameters$name, model$calculations$name, .pex_time_vars),
                 unique(model$tables$name), where)
  env <- .pex_base_env(model, cycles)
  missing <- setdiff(intersect(all.vars(e), c(model$parameters$name,
                                              model$calculations$name)), ls(env))
  if (length(missing) > 0L) {
    stop(where, ": ", .pex_q(missing[1L]), " has no value.", call. = FALSE)
  }
  v <- eval(e, env)
  if (!(is.numeric(v) || is.logical(v)) || !length(v) %in% c(1L, length(cycles))) {
    stop(where, " does not give one number per cycle.", call. = FALSE)
  }
  h <- model$settings$cycle_length
  ct <- .pex_varying_times(model$settings)
  start <- (cycles - 1) * h
  if (!is.null(ct)) start[cycles < length(ct)] <- ct[cycles[cycles < length(ct)]]
  out <- data.frame(cycle = as.integer(cycles), time = start,
                    value = rep_len(as.numeric(v), length(cycles)))
  if (is.null(psa)) return(out)
  if (!inherits(psa, "pex_psa")) {
    stop(fn, "'psa' must be NULL or the result of pex_run_psa().", call. = FALSE)
  }
  if (!is.numeric(level) || length(level) != 1L || !is.finite(level) || level <= 0 ||
      level >= 1) {
    stop(fn, "'level' must be a number between 0 and 1.", call. = FALSE)
  }
  P <- psa$params
  shared <- intersect(colnames(P), model$parameters$name)
  at <- match(shared, model$parameters$name)
  draws <- matrix(NA_real_, nrow(P), length(cycles))
  sampled <- model
  for (s in seq_len(nrow(P))) {
    sampled$parameters$value[at] <- unname(P[s, shared])
    vs <- eval(e, .pex_base_env(sampled, cycles))
    draws[s, ] <- rep_len(suppressWarnings(as.numeric(vs)), length(cycles))
  }
  draws[!is.finite(draws)] <- NA
  q <- apply(draws, 2L, stats::quantile, probs = c((1 - level) / 2, (1 + level) / 2),
             names = FALSE, na.rm = TRUE)
  out$mean <- colMeans(draws, na.rm = TRUE)
  out$lower <- q[1L, ]
  out$upper <- q[2L, ]
  attr(out, "level") <- level
  attr(out, "n_sim") <- nrow(P)
  out
}

#' A formula's parts at one cycle
#'
#' A formula debugger (item 244): every part of a formula of a Markov or
#' partitioned survival model, or of a decision tree, computed at a chosen
#' cycle with every parameter at its base value (or at the values given), to
#' find which part gives an unexpected value. The whole formula comes first,
#' then each call and each name it uses, in the order they are written; a
#' part's `depth` says how deep it lies. Numbers written in the formula are
#' not listed. A simulation's formulas are its patients' own, with their
#' random draws: follow a patient with [pex_patient_history()].
#'
#' @inheritParams pex_formula_over_time
#' @param cycle The cycle, counted from 1 (not used by a tree).
#' @param cycle_in_state The cycle in the state, for formulas that use
#'   `cycle_in_state` or `time_in_state`; by default `cycle`, as for someone
#'   in the state from the start.
#' @param values Values of parameters in place of their base values: a named
#'   list or vector of numbers, such as `list(hr = 0.8)`.
#'
#' @return A data frame of class `pex_formula_parts` with `part` (the part's
#'   text), `depth` (0 for the whole formula) and `value` (`NA` where the part
#'   is not one number) and `shown` (the value as text, a vector's values or
#'   the error a part gives); the attributes `cycle` and `cycle_in_state`.
#' @export
#' @examples
#' m <- pex_example("sick_sicker_time")
#' pex_formula_parts(m, "rate_to_prob(r_S1S2_cycle)", cycle = 5)
pex_formula_parts <- function(model, formula, cycle = 1L, cycle_in_state = cycle,
                              values = NULL) {
  model <- .pex_read_model(model, "pex_formula_parts")
  fn <- "pex_formula_parts(): "
  if (identical(model$type, "des")) {
    stop(fn, "a simulation's formulas are its patients' own, with their random draws; ",
         "follow a patient with pex_patient_history().", call. = FALSE)
  }
  if (!is.character(formula) || length(formula) != 1L || is.na(formula) ||
      !nzchar(trimws(formula))) {
    stop(fn, "'formula' must be one formula, as text.", call. = FALSE)
  }
  tree <- identical(model$type, "decision_tree")
  whole <- function(x, arg) {
    if (!is.numeric(x) || length(x) != 1L || !is.finite(x) || x < 1 || x != round(x)) {
      stop(fn, "'", arg, "' must be a whole number from 1.", call. = FALSE)
    }
    as.integer(x)
  }
  if (tree) {
    cycle <- 1L
    cycle_in_state <- 1L
  } else {
    cycle <- whole(cycle, "cycle")
    cycle_in_state <- whole(cycle_in_state, "cycle_in_state")
    if (cycle_in_state > cycle) {
      stop(fn, "'cycle_in_state' cannot be more than 'cycle'.", call. = FALSE)
    }
  }
  par <- model$parameters$name
  if (!is.null(values)) {
    values <- as.list(values)
    ok <- !is.null(names(values)) && all(names(values) %in% par) &&
      all(vapply(values, \(v) is.numeric(v) && length(v) == 1L && is.finite(v), logical(1)))
    if (!ok) stop(fn, "'values' must give parameters of the model one number each.",
                  call. = FALSE)
  }
  where <- paste0(fn, "the formula")
  e <- .pex_parse(formula, where)
  e <- .pex_expand_functions(e, .pex_function_defs(model), where)
  known <- c(par, model$calculations$name, if (!tree) .pex_time_vars)
  .pex_check_ast(e, known, unique(model$tables$name), where)
  env <- .pex_base_env(model, cycle, values, in_state = if (!tree) cycle_in_state)
  rows <- list()
  add <- function(x, depth) {
    v <- tryCatch(suppressWarnings(eval(x, env)), error = function(err) err)
    shown <- if (inherits(v, "error")) {
      paste("error:", conditionMessage(v))
    } else if ((is.numeric(v) || is.logical(v)) && length(v) >= 1L) {
      paste(format(signif(as.numeric(utils::head(v, 6L)), 6)), collapse = ", ")
    } else {
      "not a number"
    }
    one <- !inherits(v, "error") && (is.numeric(v) || is.logical(v)) && length(v) == 1L
    rows[[length(rows) + 1L]] <<- data.frame(
      part = paste(deparse(x, width.cutoff = 500L), collapse = " "), depth = depth,
      value = if (one) as.numeric(v) else NA_real_, shown = shown, stringsAsFactors = FALSE)
  }
  walk <- function(x, depth) {
    if (is.call(x)) {
      # Brackets add nothing: their inside is the part.
      if (identical(x[[1L]], as.name("("))) return(walk(x[[2L]], depth))
      add(x, depth)
      for (a in as.list(x)[-1L]) walk(a, depth + 1L)
    } else if (is.name(x) && as.character(x) %in% known) {
      add(x, depth)
    }
  }
  walk(e, 0L)
  out <- if (length(rows) > 0L) do.call(rbind, rows) else
    data.frame(part = formula, depth = 0L, value = NA_real_, shown = "not a number")
  rownames(out) <- NULL
  attr(out, "cycle") <- cycle
  attr(out, "cycle_in_state") <- cycle_in_state
  class(out) <- c("pex_formula_parts", "data.frame")
  out
}

#' @export
print.pex_formula_parts <- function(x, ...) {
  cat("A formula's parts at cycle ", attr(x, "cycle"),
      if (!identical(attr(x, "cycle"), attr(x, "cycle_in_state"))) {
        paste0(" (cycle ", attr(x, "cycle_in_state"), " in the state)")
      }, ":\n", sep = "")
  text <- paste0(strrep("  ", x$depth), x$part)
  width <- min(max(nchar(text)), 70L)
  text <- ifelse(nchar(text) > width, paste0(substr(text, 1L, width - 3L), "..."), text)
  cat(paste0(formatC(text, width = -width), "  ", x$shown), sep = "\n")
  invisible(x)
}

#' @rdname pex_formula_over_time
#' @export
pex_plot_formula <- function(model, formula, cycles = NULL, psa = NULL, level = 0.95) {
  d <- pex_formula_over_time(model, formula, cycles, psa, level)
  ok <- is.finite(d$value)
  banded <- !is.null(d$lower)
  shown <- c(d$value[ok], if (banded) c(d$lower, d$upper))
  shown <- shown[is.finite(shown)]
  y <- if (length(shown) > 0L) range(shown) else c(0, 1)
  if (diff(y) == 0) y <- y + c(-1, 1) * max(abs(y[1L]) * 0.1, 0.1)
  op <- .pex_par(c(4.3, 5, 2.5, 1))
  on.exit(graphics::par(op))
  .pex_frame(range(d$time), y,
             if (banded) paste0(formula, ", with ", round(100 * attr(d, "level")),
                                "% interval of the PSA") else formula,
             "Years from the start", "Value")
  if (banded) {
    band <- is.finite(d$lower) & is.finite(d$upper)
    graphics::polygon(c(d$time[band], rev(d$time[band])), c(d$lower[band], rev(d$upper[band])),
                      border = NA, col = grDevices::adjustcolor(.pex_series_col(1L), 0.2))
  }
  graphics::lines(d$time[ok], d$value[ok], col = .pex_series_col(1L), lwd = 2)
  if (nrow(d) <= 60L) graphics::points(d$time[ok], d$value[ok], col = .pex_series_col(1L),
                                       pch = 16, cex = 0.7)
  invisible(d)
}

#' Survival curves and state shares with their PSA interval
#'
#' The share of each strategy's cohort in each health state, and alive, at
#' each cycle boundary, at the base values and over the samples of a PSA of a
#' Markov or partitioned survival model (item 118): the mean and an interval
#' of the samples beside the base case. In a partitioned survival model the
#' share alive is overall survival and the first state's share is, as a rule,
#' progression-free survival. `pex_plot_psa_curves()` draws them.
#'
#' @param psa A PSA of a Markov or partitioned survival model from
#'   [pex_run_psa()].
#' @param level The level of the intervals.
#' @param chunk The number of samples run together, to keep memory small.
#'
#' @return A data frame with `strategy`, `curve` (a state, or `"Alive"`),
#'   `cycle` (0 at the start), `time` (years), `base`, `mean`, `lower` and
#'   `upper`, and the attributes `level` and `n_sim`.
#' @seealso [pex_formula_over_time()] for any formula with its PSA interval.
#' @export
#'
#' @examples
#' psa <- pex_run_psa(pex_example("cancer_psm"), n_sim = 100)
#' curves <- pex_psa_curves(psa)
#' head(curves)
#' pex_plot_psa_curves(curves)
pex_psa_curves <- function(psa, level = 0.95, chunk = 250L) {
  fn <- "pex_psa_curves(): "
  if (!inherits(psa, "pex_psa")) {
    stop(fn, "'psa' must be the result of pex_run_psa().", call. = FALSE)
  }
  model <- psa$model
  if (!isTRUE(model$type %in% c("markov", "psm"))) {
    stop(fn, "only Markov and partitioned survival models have curves over time.",
         call. = FALSE)
  }
  if (!is.numeric(level) || length(level) != 1L || !is.finite(level) || level <= 0 ||
      level >= 1) {
    stop(fn, "'level' must be a number between 0 and 1.", call. = FALSE)
  }
  if (!(is.numeric(chunk) && length(chunk) == 1L && chunk >= 1)) {
    stop(fn, "'chunk' must be a number of at least 1.", call. = FALSE)
  }
  prep <- .pex_prepare(model)
  base <- .pex_base_values(model)
  P <- psa$params
  shared <- intersect(colnames(P), names(base))
  R <- nrow(P)
  states <- prep$states
  alive <- !states %in% model$states$name[model$states$dead %in% TRUE]
  curve_names <- c(states, "Alive")
  # The shares of a strategy's trace (runs x boundaries x states) for each
  # curve: a matrix of runs x boundaries per curve.
  shares <- function(tr) {
    c(lapply(seq_along(states), \(j) matrix(tr[, , j], nrow = dim(tr)[1L])),
      list(matrix(apply(tr[, , alive, drop = FALSE], c(1L, 2L), sum), nrow = dim(tr)[1L])))
  }
  base_pm <- matrix(base, 1L, length(base), dimnames = list(NULL, names(base)))
  base_tr <- .pex_engine(prep, base_pm, run_labels = "the base case", keep_trace = TRUE)$traces
  n_b <- prep$N + 1L
  draws <- lapply(prep$strategies, \(k) lapply(curve_names, \(cv) matrix(NA_real_, R, n_b)))
  names(draws) <- prep$strategies
  for (from in seq.int(1L, R, by = as.integer(chunk))) {
    rows <- from:min(R, from + as.integer(chunk) - 1L)
    pm <- matrix(base, length(rows), length(base), byrow = TRUE,
                 dimnames = list(NULL, names(base)))
    pm[, shared] <- P[rows, shared, drop = FALSE]
    tr <- .pex_engine(prep, pm, run_labels = \(i) paste("PSA sample", rows[i]),
                      keep_trace = TRUE)$traces
    for (k in prep$strategies) {
      part <- shares(tr[[k]])
      for (j in seq_along(curve_names)) draws[[k]][[j]][rows, ] <- part[[j]]
    }
  }
  probs <- c((1 - level) / 2, (1 + level) / 2)
  out <- do.call(rbind, lapply(prep$strategies, function(k) {
    b <- shares(base_tr[[k]])
    do.call(rbind, lapply(seq_along(curve_names), function(j) {
      d <- draws[[k]][[j]]
      q <- apply(d, 2L, stats::quantile, probs = probs, names = FALSE, na.rm = TRUE)
      data.frame(strategy = k, curve = curve_names[j], cycle = seq_len(n_b) - 1L,
                 time = (seq_len(n_b) - 1L) * prep$h, base = b[[j]][1L, ],
                 mean = colMeans(d, na.rm = TRUE), lower = q[1L, ], upper = q[2L, ],
                 stringsAsFactors = FALSE)
    }))
  }))
  rownames(out) <- NULL
  structure(out, level = level, n_sim = R)
}

#' @rdname pex_psa_curves
#' @param curves The result of `pex_psa_curves()`.
#' @param which The curves to draw, a panel each: states, or `"Alive"`; by
#'   default the first state and the share alive.
#' @export
pex_plot_psa_curves <- function(curves, which = NULL) {
  if (!is.data.frame(curves) || !all(c("strategy", "curve", "base", "lower", "upper") %in%
                                     names(curves))) {
    stop("pex_plot_psa_curves(): 'curves' must be the result of pex_psa_curves().",
         call. = FALSE)
  }
  all_curves <- unique(curves$curve)
  if (is.null(which)) which <- unique(c(all_curves[1L], "Alive"))
  if (!is.character(which) || length(which) == 0L || !all(which %in% all_curves)) {
    stop("pex_plot_psa_curves(): 'which' must name curves of 'curves': ",
         paste(.pex_q(all_curves), collapse = ", "), ".", call. = FALSE)
  }
  strategies <- unique(curves$strategy)
  lg <- .pex_legend_grid(strategies)
  op <- .pex_par()
  on.exit(graphics::par(op))
  op2 <- graphics::par(mfrow = c(1L, length(which)), oma = c(1.8 + 1.2 * lg$nrow, 0, 0, 0))
  on.exit(graphics::par(op2), add = TRUE, after = FALSE)
  if (length(which) <= 3L) graphics::par(cex = 1)
  level <- attr(curves, "level") %||% 0.95
  for (cv in which) {
    d <- curves[curves$curve == cv, , drop = FALSE]
    main <- paste0(if (cv == "Alive") "Alive" else cv, ", ", round(100 * level), "% interval")
    .pex_frame(range(d$time), c(0, 1), main, "Years from the start", "Share of the cohort",
               ypct = TRUE)
    for (i in seq_along(strategies)) {
      di <- d[d$strategy == strategies[i], , drop = FALSE]
      col <- .pex_series_col(i)
      graphics::polygon(c(di$time, rev(di$time)), c(di$lower, rev(di$upper)), border = NA,
                        col = grDevices::adjustcolor(col, alpha.f = 0.2))
      graphics::lines(di$time, di$base, col = col, lwd = 2)
    }
    .pex_readout_panel(lapply(seq_along(strategies), function(i) {
      di <- d[d$strategy == strategies[i], , drop = FALSE]
      list(name = strategies[i], x = di$time, y = di$base)
    }), \(x) paste("At", .pex_readout_n(x, "year", "years")), "percent", name = main)
  }
  graphics::par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE)
  graphics::plot.new()
  .pex_legend(legend = strategies, col = .pex_series_col(seq_along(strategies)), lwd = 2,
              ncol = lg$ncol)
  invisible(curves)
}

# Each cycle's matrix of transitions (item 128) --------------------------------------

#' Each cycle's matrix of transitions and calculations
#'
#' Shows the workings of a Markov model's base case cycle by cycle (item
#' 128): each strategy's matrix of transitions in each cycle, as the model
#' used it (with complements, rates turned into probabilities, the general
#' population's risk of death as the lowest), its trace, and each calculation's
#' value in each cycle. The trace at the end of a cycle is the trace at its
#' start times the cycle's matrix; `check` is the largest difference, which
#' only rounding makes. In a state with a limit on the time in it (a tunnel),
#' a row is the share of the people in the state who go to each state, over
#' their cycles in it.
#'
#' @param model A `pex_model` from [pex_model()], a Markov model.
#'
#' @return A list of class `pex_cycle_matrices`: `matrices`, per strategy an
#'   array of states x states x cycles (from, to, cycle); `trace`, per
#'   strategy the shares in each state at each cycle boundary (the start
#'   first); `calculations`, a data frame of `cycle`, `time` and each
#'   calculation's value (as for someone in a state from the start); and
#'   `check`. Printing it shows each strategy's first matrix.
#' @export
#' @examples
#' cm <- pex_cycle_matrices(pex_example("hiv"))
#' cm
#' cm$matrices$Combination[, , 2]
pex_cycle_matrices <- function(model) {
  model <- .pex_read_model(model, "pex_cycle_matrices")
  if (model$type != "markov") {
    stop("pex_cycle_matrices(): only a Markov model has matrices of transitions; a ",
         "partitioned survival model takes its shares from its curves (see pex_run()'s ",
         "trace).", call. = FALSE)
  }
  checks <- .pex_check_structure(model)
  .pex_stop_on_errors(checks)
  prep <- .pex_prepare(model)
  out <- .pex_engine(prep, rbind(.pex_base_values(model)), run_labels = "base case",
                     keep_cycles = TRUE, keep_matrices = TRUE)
  n <- prep$N
  check <- max(vapply(names(out$matrices), function(s) {
    tr <- out$trace[[s]]
    P <- out$matrices[[s]]
    max(vapply(seq_len(n), \(t) max(abs(tr[t, ] %*% P[, , t] - tr[t + 1L, ])), 0))
  }, 0))
  env <- .pex_base_env(model, seq_len(n))
  calcs <- model$calculations$name
  calc_values <- lapply(calcs, function(nm) {
    v <- if (exists(nm, envir = env, inherits = FALSE)) get(nm, envir = env) else NA_real_
    if (!(is.numeric(v) || is.logical(v)) || !length(v) %in% c(1L, n)) v <- NA_real_
    rep_len(as.numeric(v), n)
  })
  names(calc_values) <- calcs
  calculations <- data.frame(cycle = seq_len(n), time = prep$times[seq_len(n)])
  for (nm in calcs) calculations[[nm]] <- calc_values[[nm]]
  structure(list(matrices = out$matrices, trace = out$trace, calculations = calculations,
                 check = check), class = "pex_cycle_matrices")
}

#' @export
print.pex_cycle_matrices <- function(x, ...) {
  for (s in names(x$matrices)) {
    cat("Transitions of ", s, " in cycle 1 (of ", dim(x$matrices[[s]])[3L], "):\n", sep = "")
    print(round(x$matrices[[s]][, , 1L], 6))
    cat("\n")
  }
  cat("Largest difference between the trace and the trace before times the matrix: ",
      format(signif(x$check, 3)), "\n", sep = "")
  invisible(x)
}
