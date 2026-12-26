# Cycles that change length within a model (item 137) ------------------------------

# Whether a model's cycles change length: `cycle_after` gives the years.
.pex_varying_cycles <- function(s) {
  after <- s$cycle_after
  length(after) > 0L && !all(is.na(after))
}

# The cycle boundaries in years, from 0: n_cycles + 1 times. With cycles of
# one length, (0:N) * cycle_length, as the engine has always computed them.
# With changes, each period's boundaries are its start plus whole cycles of
# its length, so the times are exact at every change.
.pex_cycle_times <- function(s) {
  N <- as.integer(s$n_cycles)
  h <- s$cycle_length
  if (!.pex_varying_cycles(s)) return((0:N) * h)
  starts <- c(0, s$cycle_after)
  lens <- c(h, rep_len(s$cycle_length_after, length(s$cycle_after)))
  out <- 0
  for (k in seq_along(starts)) {
    done <- length(out) - 1L
    if (done >= N) break
    m <- if (k < length(starts)) round((starts[k + 1L] - starts[k]) / lens[k]) else N - done
    m <- min(m, N - done)
    out <- c(out, starts[k] + seq_len(m) * lens[k])
  }
  out
}

# The boundaries when the cycles change length, else NULL (callers then keep
# their arithmetic of equal cycles).
.pex_varying_times <- function(s) if (.pex_varying_cycles(s)) .pex_cycle_times(s)

# The time horizon in years.
.pex_horizon_years <- function(s) {
  if (.pex_varying_cycles(s)) utils::tail(.pex_cycle_times(s), 1L) else s$n_cycles * s$cycle_length
}

# The number of cycles of a model's schedule that reach `years` (the first
# boundary at or after it), for a horizon given in years.
.pex_cycles_for_years <- function(s, years) {
  if (!.pex_varying_cycles(s)) return(years / s$cycle_length)
  big <- s
  big$n_cycles <- .pex_max_cycles
  times <- .pex_cycle_times(big)
  vapply(years, function(y) {
    if (!is.finite(y)) return(NA_real_)
    k <- which(times >= y - 1e-9 * max(1, y))[1L]
    if (is.na(k)) NA_real_ else k - 1
  }, numeric(1))
}

# The checks of the changes of cycle length (item 137): years above 0 in
# increasing order, a length above 0 for each, each change on a cycle
# boundary; Markov and partitioned survival models only, without Simpson's
# rule, which needs equal cycles. Tunnels are refused where the time in a
# state is known (.pex_check_structure()).
.pex_check_cycle_changes <- function(log, model) {
  s <- model$settings
  if (!.pex_varying_cycles(s)) return(invisible(NULL))
  after <- s$cycle_after
  lens <- s$cycle_length_after %||% NA_real_
  fail <- function(...) log$add("error", "Settings", "cycle_after", ...)
  if (!model$type %in% c("markov", "psm")) {
    return(fail("Cycles that change length are for Markov and partitioned survival models."))
  }
  if (anyNA(after) || any(!is.finite(after)) || any(after <= 0) || is.unsorted(after, TRUE)) {
    return(fail("The years at which the cycle length changes must be numbers above 0, each ",
                "above the one before, or empty for cycles of one length."))
  }
  if (!length(lens) %in% c(1L, length(after)) || anyNA(lens) || any(!is.finite(lens)) ||
      any(lens <= 0)) {
    return(log$add("error", "Settings", "cycle_length_after", "Give the cycle length from ",
                   "each change, a number of years above 0: one, or one for each of the ",
                   length(after), " changes."))
  }
  h <- s$cycle_length
  if (!(is.numeric(h) && length(h) == 1L && is.finite(h) && h > 0)) return(invisible(NULL))
  starts <- c(0, after)
  len_all <- c(h, rep_len(lens, length(after)))
  for (k in seq_along(after)) {
    m <- (starts[k + 1L] - starts[k]) / len_all[k]
    if (abs(m - round(m)) > 1e-9 * max(1, m)) {
      fail("The cycle length changes at ", .pex_num_label(after[k], 6), " years, which is not ",
           "a whole number of cycles of ", .pex_num_label(len_all[k], 6), " years after ",
           if (k == 1L) "the start" else paste(.pex_num_label(starts[k], 6), "years"),
           ": changes must fall on a cycle boundary.")
      return(invisible(NULL))
    }
  }
  if (identical(s$correction, "simpson")) {
    fail("Simpson's rule needs cycles of one length: choose the trapezoid, start or end ",
         "correction for cycles that change length.")
  }
  if (is.numeric(s$n_cycles) && length(s$n_cycles) == 1L && is.finite(s$n_cycles) &&
      s$n_cycles >= 1 && s$n_cycles <= .pex_max_cycles &&
      after[1L] >= .pex_horizon_years(s) - 1e-9) {
    log$add("warning", "Settings", "cycle_after", "The cycle length changes at ",
            .pex_num_label(after[1L], 6), " years, at or after the time horizon (",
            .pex_num_label(.pex_horizon_years(s), 6), " years), so it never changes.")
  }
  invisible(NULL)
}

# With cycles that change length (item 137), the transitions given as
# probabilities and the values per cycle that do not change with the cycle's
# length, directly or through calculations, are the same in a cycle of any
# length: a warning for each, which the user may intend.
.pex_check_cycle_values <- function(log, model, comp) {
  s <- model$settings
  if (!.pex_varying_cycles(s) || !model$type %in% c("markov", "psm")) return(invisible(NULL))
  calc_names <- model$calculations$name
  calc_vars <- lapply(comp$calc_expr, \(e) if (is.null(e)) character() else all.vars(e))
  order <- .pex_calc_order(calc_names, calc_vars)$order
  timed <- .pex_calc_depends(calc_names, calc_vars, order, c("cycle_length", "time", "cycle"))
  uses_length <- function(e) {
    if (is.null(e)) return(TRUE)
    v <- all.vars(e)
    any(v %in% c("cycle_length", "time", "cycle")) ||
      any(timed[match(intersect(v, calc_names), calc_names)])
  }
  if (model$type == "markov" && !.pex_rates_model(model)) {
    tr <- model$transitions
    for (k in which(!comp$tr_comp & tr$from != tr$to)) {
      if (uses_length(comp$tr_expr[[k]])) next
      log$add("warning", "Transitions", comp$tr_where[k], comp$tr_where[k], ": the cycles ",
              "change length, but this probability does not change with cycle_length, so ",
              "it is the same in a short and a long cycle. Write it from a rate, such as ",
              "rate_to_prob(rate, cycle_length), or give the transitions as yearly rates.")
    }
  }
  per_cycle <- model$cost_categories$name[.pex_cost_units(model) != "year"]
  sv <- model$state_values
  for (k in which(sv$value %in% per_cycle)) {
    if (uses_length(comp$sv_expr[[k]])) next
    log$add("warning", "Costs & utilities", comp$sv_where[k], comp$sv_where[k], ": the ",
            "cycles change length, but this cost per cycle does not change with ",
            "cycle_length, so a short and a long cycle cost the same. Give its category ",
            "costs per year, or write it with cycle_length.")
  }
  invisible(NULL)
}
