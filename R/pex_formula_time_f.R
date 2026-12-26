# A formula's value over time (item 112, D342) --------------------------------------

#' A formula's value over time
#'
#' Computes a formula of a Markov or partitioned survival model in each cycle,
#' with every parameter at its base value, to see how a transition
#' probability, a cost, a utility, a calculation or any other formula changes
#' with time. `cycle_in_state` and `time_in_state` are taken as `cycle` and
#' `time`, as for someone in the state from the start. `pex_plot_formula()`
#' draws it.
#'
#' @param model A `pex_model` from [pex_model()], a Markov or partitioned
#'   survival model.
#' @param formula The formula, as text, such as `"p_death * hr"`, or the name
#'   of a calculation.
#' @param cycles The cycles, counted from 1; by default every cycle of the
#'   time horizon.
#'
#' @return A data frame with `cycle`, `time` (years from the start to the
#'   start of the cycle) and `value`.
#' @export
#' @examples
#' m <- pex_example("sick_sicker_time")
#' head(pex_formula_over_time(m, "r_S1S2_cycle"))
#' pex_plot_formula(m, "rate_to_prob(r_S1S2_cycle)")
pex_formula_over_time <- function(model, formula, cycles = NULL) {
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
  data.frame(cycle = as.integer(cycles), time = (cycles - 1) * h,
             value = rep_len(as.numeric(v), length(cycles)))
}

#' @rdname pex_formula_over_time
#' @export
pex_plot_formula <- function(model, formula, cycles = NULL) {
  d <- pex_formula_over_time(model, formula, cycles)
  ok <- is.finite(d$value)
  y <- if (any(ok)) range(d$value[ok]) else c(0, 1)
  if (diff(y) == 0) y <- y + c(-1, 1) * max(abs(y[1L]) * 0.1, 0.1)
  op <- .pex_par(c(4.3, 5, 2.5, 1))
  on.exit(graphics::par(op))
  .pex_frame(range(d$time), y, formula, "Years from the start", "Value")
  graphics::lines(d$time[ok], d$value[ok], col = .pex_series_col(1L), lwd = 2)
  if (nrow(d) <= 60L) graphics::points(d$time[ok], d$value[ok], col = .pex_series_col(1L),
                                       pch = 16, cex = 0.7)
  invisible(d)
}
