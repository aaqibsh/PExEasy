# Simulations run step by step (items 254, 258, 260): a patient-level
# simulation's base case that stops between events, shows where it is, takes
# values changed from then on, and is saved to a file and resumed.

#' Run a simulation step by step
#'
#' Runs a patient-level simulation's base case in steps: start it, run some
#' of its events, see where it is, change a value from then on, save it to a
#' file to go on later, and finish it.
#'
#' The run is the base case that [pex_run()] runs, with the same patients and
#' random numbers, so a run finished in steps gives the results [pex_run()]
#' gives, however often it stopped and wherever it was saved and loaded,
#' unless values were changed as it ran. Its strategies run one after the
#' other.
#'
#' With `clock = "model"`, the patients run as the model runs them: one at a
#' time, each through all its strategies, unless the model has resources,
#' whose patients run together on one clock. With `clock = "shared"`, all the
#' patients of a strategy run together on one clock, their events in the
#' order of their times. The results are then those of the model's own runs,
#' except where a patient keeps a stream of random numbers from one strategy
#' to the next: on one clock, each strategy starts the stream again.
#'
#' `pex_simulation_change()` gives a parameter or an item a new value from the
#' run's current time on, for every patient (item 258), as a row of the
#' model's `timed_changes` would. A parameter's formula is computed for each
#' patient and the calculations are computed again from it; an item's formula
#' is computed for each patient with the patient's own values. Values computed
#' before, such as the times of events already drawn or items set at a
#' patient's start, keep their values until the model sets them again.
#' Patients and strategies run before the change are not run again: the
#' change is kept in the run (the `changes` of `pex_simulation_state()`), to
#' put in the model's `timed_changes` and run the model again.
#'
#' Breakpoints (survey M14): `at` stops the run after the next event of the
#' names it gives, and `when` after the next event at which its formula, of
#' the values of the patient whose event it was, is true, such as
#' `"cost > 5000 & time < 2"`. The formula is a model formula (the
#' simulation's items, outcomes, parameters and calculations, `time` and
#' `patient`, and the functions of the formula reference), checked as one;
#' a name the patient has no value for yet makes it false. Given together, the
#' run stops at the first event of `at` at which `when` is true. With
#' [pex_formula_parts()], a formula's parts can then be looked at.
#'
#' A saved run is a JSON file of plain values: the model, the changes made,
#' the random numbers, each patient's values, the events waiting and the
#' resources. Loading it translates the model again, as running it does, and
#' runs nothing from the file. Load it with the version of PExEasy that saved
#' it.
#'
#' @param model A patient-level simulation (`type = "des"`), as for
#'   [pex_run()].
#' @param clock `"model"` (the default) or `"shared"`: see Details.
#' @param patients,seed Optional: the number of patients and the seed of the
#'   run, in place of the model's settings.
#' @param run A run from `pex_simulation_start()` or `pex_simulation_load()`.
#' @param events The most events to run: a whole number of at least 1, or
#'   `Inf` for all of them. By default one event, or with `until` or `patient`
#'   all the events before that stop.
#' @param until On one clock: stop before the first event after this time, on
#'   the simulation's clock; the run also stops where a strategy ends.
#' @param patient In `pex_simulation_step()`, with one patient at a time: stop
#'   before this patient starts. In `pex_simulation_state()`: the patient
#'   whose values to show (by default the patient of the last event).
#' @param at Event names: stop after the next event of one of them.
#' @param when A formula, as text: stop after the next event at which it is
#'   true for the patient whose event it was (see Details).
#' @param n The number of next events to show.
#' @param input The name of a parameter or an item of the model.
#' @param value Its new value: a formula, as text, or a number.
#' @param file A path to write or read.
#'
#' @return `pex_simulation_start()` and `pex_simulation_load()` return the run,
#'   an object of class `pex_simulation_run` that changes as it runs;
#'   `pex_simulation_step()` and `pex_simulation_change()` return it
#'   invisibly. `pex_simulation_state()` returns a list of class
#'   `pex_simulation_state`: `status` (the clock, the strategy being run, its
#'   time, the events run, the patient, whether the run has finished),
#'   `next_events` (`patient`, `event`, `time`), `patient` (a patient's
#'   values: `name`, `value`), `resources` and `changes` (`time`, `input`,
#'   `value`). `pex_simulation_finish()` returns the results, as [pex_run()]
#'   does. `pex_simulation_save()` returns the path invisibly.
#'
#' @seealso [pex_run()], [pex_patient_history()]
#' @examples
#' \donttest{
#' run <- pex_simulation_start(pex_example("ssd_sim"), patients = 50)
#' pex_simulation_step(run, events = 20)
#' pex_simulation_state(run)
#' pex_simulation_step(run, at = "death", when = "time < 5")
#' pex_simulation_change(run, "cost.sicker", "cost.sicker * 0.5")
#' path <- tempfile(fileext = ".json")
#' pex_simulation_save(run, path)
#' later <- pex_simulation_load(path)
#' pex_simulation_finish(later)
#' }
#' @export
pex_simulation_start <- function(model, clock = c("model", "shared"), patients = NULL,
                                 seed = NULL) {
  fn <- "pex_simulation_start"
  model <- .pex_read_model(model, fn, analysis = TRUE)
  clock <- match.arg(clock)
  if (!identical(model$type, "des")) {
    stop(fn, "(): the model must be a patient-level simulation (type \"des\").", call. = FALSE)
  }
  if (!is.null(patients)) {
    if (!.pex_step_whole(patients, 1)) {
      stop(fn, "(): 'patients' must be a whole number of at least 1.", call. = FALSE)
    }
    model$settings$patients <- as.integer(patients)
  }
  if (!is.null(seed)) {
    if (!.pex_step_whole(seed, -.Machine$integer.max)) {
      stop(fn, "(): 'seed' must be a whole number.", call. = FALSE)
    }
    model$settings$simulation_seed <- as.integer(seed)
  }
  if (clock == "shared") model$settings$constrained <- TRUE
  .pex_step_new(model, fn)
}

# A whole number of at least `lowest` that R holds as an integer.
.pex_step_whole <- function(x, lowest) {
  is.numeric(x) && length(x) == 1L && is.finite(x) && x == round(x) && x >= lowest &&
    abs(x) <= .Machine$integer.max
}

# A run of the model's base case, stopped before its first event: run_sim()
# sets it up as for pex_run() and hands the engine's arguments to the run
# (the option pexeasy.engine_hook), which keeps the engine's state.
.pex_step_new <- function(model, fn) {
  checks <- .pex_check_structure(model)
  .pex_stop_on_errors(checks)
  prep <- .pex_des_prepare(model, change_event = TRUE)
  .pex_des_engine_current(prep, steps = TRUE)
  res_log <- if (isTRUE(prep$constrained) && any(prep$resource_kinds == "units")) {
    new.env(parent = emptyenv())
  }
  args <- .pex_des_args(prep, rbind(.pex_base_values(model)), "base case", "sens", ipd = 1L,
                        psa_bool = FALSE, res_log = res_log)
  old <- options(pexeasy.engine_hook = function(x) structure(x, class = "pex_engine_args"))
  on.exit(options(old), add = TRUE)
  called <- .pex_des_call(args, "base case", "sens")
  a <- called$result
  if (!inherits(a, "pex_engine_args")) {
    stop(fn, "(): the simulation engine did not stop at the start of the run.", call. = FALSE)
  }
  w <- .pex_warden()
  quiet <- function(...) invisible(NULL)
  state <- if (isTRUE(a$constrained)) {
    w$engine_run_new(a$arm_list, a$common_pt_inputs, a$unique_pt_inputs, a$input_list, quiet,
                     a$pt_stream, a$.warden_ctx)
  } else {
    w$engine_pt_new(a$arm_list, a$common_pt_inputs, a$unique_pt_inputs, a$input_list, quiet,
                    a$pt_stream, a$n_sens_before_common_pt, a$n_sens_before_unique_pt,
                    a$.warden_ctx)
  }
  run <- new.env(parent = emptyenv())
  run$model <- model
  run$prep <- prep
  run$checks <- checks
  run$shared <- isTRUE(a$constrained)
  run$state <- state
  run$res_log <- res_log
  run$sens_name <- a$sens_name_used
  run$sens <- a$sens
  run$simulation <- a$simulation
  # The engine's random numbers between steps (.Random.seed), the events run,
  # the warnings, the changes made, an error that stopped the run, and the
  # results once it has finished.
  run$seed <- NULL
  run$events <- 0
  run$warnings <- called$warnings
  run$changes <- data.frame(time = numeric(0), input = character(0), value = character(0),
                            stringsAsFactors = FALSE)
  run$error <- NULL
  run$results <- NULL
  class(run) <- "pex_simulation_run"
  run
}

.pex_step_check <- function(run, fn) {
  if (!inherits(run, "pex_simulation_run") || !is.environment(run)) {
    stop(fn, "(): 'run' must be a run from pex_simulation_start() or pex_simulation_load().",
         call. = FALSE)
  }
  invisible(NULL)
}

#' @rdname pex_simulation_start
#' @export
pex_simulation_step <- function(run, events = NULL, until = NULL, patient = NULL, at = NULL,
                                when = NULL) {
  fn <- "pex_simulation_step"
  .pex_step_check(run, fn)
  breakpoint <- !is.null(at) || !is.null(when)
  events <- events %||% if (is.null(until) && is.null(patient) && !breakpoint) 1 else Inf
  if (!(is.numeric(events) && length(events) == 1L && !is.na(events) && events >= 1 &&
        (is.infinite(events) || events == round(events)))) {
    stop(fn, "(): 'events' must be a whole number of at least 1, or Inf.", call. = FALSE)
  }
  if (!is.null(until)) {
    if (!run$shared) {
      stop(fn, "(): 'until' is for patients on one clock: start the run with clock = ",
           "\"shared\", or give 'patient'.", call. = FALSE)
    }
    if (!(is.numeric(until) && length(until) == 1L && is.finite(until))) {
      stop(fn, "(): 'until' must be a finite number.", call. = FALSE)
    }
  }
  if (!is.null(patient)) {
    if (run$shared) {
      stop(fn, "(): 'patient' is for one patient at a time; on one clock, give 'until'.",
           call. = FALSE)
    }
    if (!.pex_step_whole(patient, 1)) {
      stop(fn, "(): 'patient' must be a whole number of at least 1.", call. = FALSE)
    }
  }
  stop_at <- if (breakpoint) .pex_step_breakpoint(run, at, when, fn)
  run$breakpoint <- FALSE
  if (isTRUE(run$state$finished)) return(invisible(run))
  step <- function(k) {
    n <- .pex_step_engine(run, function(w, state) {
      if (run$shared) {
        w$engine_run_step(state, max_events = k, until = until %||% Inf,
                          cross_arms = is.null(until))
      } else {
        w$engine_pt_step(state, max_events = k, patient = patient %||% Inf)
      }
    }, fn)
    run$events <- run$events + n
    n
  }
  if (!breakpoint) {
    step(events)
    return(invisible(run))
  }
  done <- 0
  while (done < events && !isTRUE(run$state$finished)) {
    if (step(1) == 0L) break
    done <- done + 1
    if (stop_at()) {
      run$breakpoint <- TRUE
      break
    }
  }
  invisible(run)
}

# The test of a breakpoint (survey M14), after each event: the event is one
# of `at` (if given) and `when`, a model formula of the values of the patient
# whose event it was, is true (if given). `when` is read and checked once.
.pex_step_breakpoint <- function(run, at, when, fn) {
  if (!is.null(at) && !(is.character(at) && length(at) >= 1L && !anyNA(at))) {
    stop(fn, "(): 'at' must be event names.", call. = FALSE)
  }
  known <- c(run$model$events$name, ".pex_change")
  if (!is.null(at) && !all(at %in% known)) {
    stop(fn, "(): the model has no event ", .pex_q(setdiff(at, known)[1L]), ".", call. = FALSE)
  }
  test <- NULL
  if (!is.null(when)) {
    if (!(is.character(when) && length(when) == 1L && !is.na(when) && nzchar(trimws(when)))) {
      stop(fn, "(): 'when' must be one formula, as text.", call. = FALSE)
    }
    m <- run$model
    symbols <- unique(c(m$items$name, run$prep$outcomes$variable, m$parameters$name,
                        m$calculations$name, "time", "patient"))
    expr <- .pex_parse(when, "the breakpoint's formula")
    .pex_check_ast(expr, symbols, character(0), "the breakpoint's formula")
    names_used <- setdiff(all.vars(expr), c("time", "patient"))
    sandbox <- .pex_sandbox()
    test <- function() {
      s <- run$state
      p <- s$last$patient
      env <- if (run$shared) s$patient_arm_environments[[p]] else s$input_list_arm
      # The time as model formulas see it: since the patient's arrival, where
      # patients arrive over time (D330, D417).
      arrival <- if (!is.null(env)) get0("arrival", envir = as.environment(env), inherits = FALSE)
      at_time <- s$last$time - if (is.numeric(arrival) && length(arrival) == 1L) arrival else 0
      vals <- list(time = at_time, patient = p)
      for (nm in names_used) {
        if (is.null(env) || !exists(nm, envir = as.environment(env), inherits = FALSE)) {
          return(FALSE)
        }
        vals[[nm]] <- get(nm, envir = as.environment(env), inherits = FALSE)
      }
      out <- tryCatch(eval(expr, list2env(vals, parent = sandbox)), error = function(e) {
        stop(fn, "(): the breakpoint's formula cannot be computed for patient ", p, ": ",
             conditionMessage(e), call. = FALSE)
      })
      if (!(length(out) == 1L && (is.logical(out) || is.numeric(out)))) {
        stop(fn, "(): the breakpoint's formula must give one TRUE or FALSE for a patient.",
             call. = FALSE)
      }
      isTRUE(as.logical(out))
    }
  }
  function() {
    last <- run$state$last
    if (is.null(last)) return(FALSE)
    (is.null(at) || last$event %in% at) && (is.null(test) || test())
  }
}

# Calls `f(engine, state)` with the run's random numbers, as run_sim() would
# have them, and puts the session's back after; warnings are kept in the run.
# An error stops the run for good: its state is that of an event half done.
.pex_step_engine <- function(run, f, fn) {
  if (!is.null(run$error)) {
    stop(fn, "(): the run stopped with an error, so it cannot go on: start it again. The ",
         "error was", run$error, call. = FALSE)
  }
  out <- .pex_step_rng(run, function(w) {
    warnings <- character()
    res <- tryCatch(withCallingHandlers(
      f(w, run$state),
      warning = function(cnd) {
        warnings <<- c(warnings, conditionMessage(cnd))
        invokeRestart("muffleWarning")
      },
      message = function(cnd) invokeRestart("muffleMessage")),
      error = identity)
    run$warnings <- unique(c(run$warnings, warnings))
    res
  })
  if (inherits(out, "error")) {
    run$error <- .pex_step_where(run$state$.warden_ctx$last, conditionMessage(out))
    stop("The simulation stopped", run$error, call. = FALSE)
  }
  out
}

# Calls `f(engine)` with the run's random numbers (L'Ecuyer-CMRG, at the
# state the run left them), keeps the state they end at, and puts the
# session's own generator and numbers back.
.pex_step_rng <- function(run, f) {
  w <- .pex_warden()
  kind <- RNGkind()
  had_seed <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old_seed <- if (had_seed) get(".Random.seed", envir = globalenv(), inherits = FALSE)
  on.exit({
    do.call(RNGkind, as.list(kind))
    if (had_seed) {
      assign(".Random.seed", old_seed, envir = globalenv())
    } else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) {
      rm(".Random.seed", envir = globalenv())
    }
  }, add = TRUE)
  RNGkind("L'Ecuyer-CMRG")
  if (!is.null(run$seed)) assign(".Random.seed", run$seed, envir = globalenv())
  out <- f(w)
  run$seed <- get0(".Random.seed", envir = globalenv(), inherits = FALSE)
  out
}

# Where an error happened, from the engine's last context, before its message.
.pex_step_where <- function(ctx, message) {
  known <- function(v) !is.null(v) && length(v) == 1L && !is.na(v)
  where <- c(if (known(ctx$arm)) paste0("strategy ", .pex_q(ctx$arm)),
             if (known(ctx$patient_id)) paste0("patient ", ctx$patient_id),
             if (known(ctx$event)) paste0("event ", .pex_q(ctx$event)),
             if (known(ctx$time)) paste0("time ", format(ctx$time, digits = 6)))
  paste0(if (length(where) > 0L) paste0(" (", paste(where, collapse = ", "), ")"), ": ",
         message)
}

#' @rdname pex_simulation_start
#' @export
pex_simulation_state <- function(run, patient = NULL, n = 10) {
  fn <- "pex_simulation_state"
  .pex_step_check(run, fn)
  if (!.pex_step_whole(n, 1)) {
    stop(fn, "(): 'n' must be a whole number of at least 1.", call. = FALSE)
  }
  s <- run$state
  prep <- run$prep
  w <- .pex_warden()
  running <- !is.null(s$event_queue)
  strategy <- if (s$a >= 1L) prep$strategies[s$a] else NA_character_
  status <- list(clock = if (run$shared) "shared" else "one patient at a time",
                 strategy = strategy, strategy_number = s$a,
                 strategies = length(prep$strategies),
                 time = if (running) s$last$time %||% 0 else NA_real_, events = run$events,
                 patient = if (run$shared) s$last$patient %||% NA_integer_ else s$i,
                 patients = prep$patients, finished = isTRUE(s$finished),
                 error = run$error %||% NA_character_)
  next_events <- data.frame(patient = integer(0), event = character(0), time = numeric(0),
                            stringsAsFactors = FALSE)
  if (running) {
    ev <- w$next_event(min(n, 10000L), s$event_queue)
    keep <- is.finite(ev$time)
    next_events <- data.frame(patient = ev$patient_id[keep],
                              event = sub("^[.]pex_change$", "values change",
                                          ev$event_name[keep]),
                              time = ev$time[keep], stringsAsFactors = FALSE)
  }
  env <- NULL
  if (run$shared) {
    p <- patient %||% s$last$patient %||% 1L
    if (!.pex_step_whole(p, 1) || p > prep$patients) {
      stop(fn, "(): 'patient' must be a whole number from 1 to ", prep$patients, ".",
           call. = FALSE)
    }
    if (running) env <- s$patient_arm_environments[[p]]
  } else {
    if (!is.null(patient) && !identical(as.integer(patient), as.integer(s$i))) {
      stop(fn, "(): with one patient at a time, only the patient being run (", s$i,
           ") has values to show.", call. = FALSE)
    }
    p <- s$i
    env <- if (running) s$input_list_arm else s$input_list_pt
  }
  values <- data.frame(name = character(0), value = character(0), stringsAsFactors = FALSE)
  if (!is.null(env)) {
    nms <- unique(c("curtime", run$model$items$name, prep$outcomes$variable))
    nms <- nms[vapply(nms, exists, logical(1), envir = env, inherits = FALSE)]
    values <- data.frame(name = sub("^curtime$", "time", nms),
                         value = vapply(nms, \(nm) .pex_step_show(get(nm, envir = env)), ""),
                         stringsAsFactors = FALSE, row.names = NULL)
  }
  resources <- NULL
  if (run$shared && running && length(prep$resource_names) > 0L) {
    resources <- do.call(rbind, lapply(seq_along(prep$resource_names), function(k) {
      obj <- s$input_list_arm_base[[prep$resource_names[k]]]
      if (inherits(obj, "resource_discrete")) {
        data.frame(name = prep$resource_names[k], units = obj$size(),
                   in_use = obj$size() - obj$n_free(), waiting = obj$queue_size(),
                   value = NA_character_, stringsAsFactors = FALSE)
      } else {
        data.frame(name = prep$resource_names[k], units = NA_integer_, in_use = NA_integer_,
                   waiting = NA_integer_, value = .pex_step_show(obj$value()),
                   stringsAsFactors = FALSE)
      }
    }))
  }
  structure(list(status = status, next_events = next_events,
                 patient = if (is.null(env)) NULL else structure(values, patient = p),
                 resources = resources, changes = run$changes),
            class = "pex_simulation_state")
}

# A value as a short text.
.pex_step_show <- function(v) {
  if (is.environment(v) && .pex_step_is_stream(v)) {
    return(paste0("random numbers (", length(v$stream), " left)"))
  }
  if ((is.numeric(v) || is.logical(v) || is.character(v)) && length(v) == 1L) {
    return(if (is.numeric(v)) format(v, digits = 6) else as.character(v))
  }
  if (is.atomic(v) && length(v) <= 6L) {
    return(paste(if (is.numeric(v)) format(v, digits = 4) else as.character(v), collapse = ", "))
  }
  paste0("<", paste(class(v), collapse = "/"), " of length ", length(v), ">")
}

.pex_step_is_stream <- function(v) {
  is.environment(v) && is.null(attr(v, "class")) &&
    all(vapply(c("stream", "random_n", "stream_size", "strict", "draw_n"), exists, logical(1),
               envir = v, inherits = FALSE))
}

#' @export
print.pex_simulation_state <- function(x, ...) {
  s <- x$status
  cat("Simulation run step by step (", s$clock, ")\n", sep = "")
  where <- if (s$finished) {
    "finished"
  } else if (is.na(s$strategy) || is.na(s$time)) {
    "between strategies"
  } else {
    paste0("strategy ", .pex_q(s$strategy), " (", s$strategy_number, " of ",
           s$strategies, "), time ", format(s$time, digits = 6))
  }
  cat("  ", where, "; ", s$events, " events run", sep = "")
  if (!is.na(s$patient)) cat("; patient ", s$patient, " of ", s$patients, sep = "")
  cat("\n")
  if (!is.na(s$error)) cat("  Stopped by an error", s$error, "\n", sep = "")
  if (nrow(x$next_events) > 0L) {
    cat("\nNext events:\n")
    print(x$next_events, row.names = FALSE)
  }
  if (!is.null(x$patient) && nrow(x$patient) > 0L) {
    cat("\nPatient ", attr(x$patient, "patient"), ":\n", sep = "")
    print(as.data.frame(x$patient), row.names = FALSE)
  }
  if (!is.null(x$resources)) {
    cat("\nResources:\n")
    print(x$resources, row.names = FALSE)
  }
  if (nrow(x$changes) > 0L) {
    cat("\nValues changed as it ran:\n")
    print(x$changes, row.names = FALSE)
  }
  invisible(x)
}

#' @export
print.pex_simulation_run <- function(x, ...) {
  print(pex_simulation_state(x, n = 5))
  invisible(x)
}

#' @rdname pex_simulation_start
#' @export
pex_simulation_change <- function(run, input, value) {
  fn <- "pex_simulation_change"
  .pex_step_check(run, fn)
  if (!is.null(run$error)) stop(fn, "(): the run stopped with an error.", call. = FALSE)
  if (isTRUE(run$state$finished)) stop(fn, "(): the run has finished.", call. = FALSE)
  if (!(is.character(input) && length(input) == 1L && !is.na(input) && nzchar(input))) {
    stop(fn, "(): 'input' must be the name of a parameter or an item.", call. = FALSE)
  }
  text <- if (is.numeric(value) && length(value) == 1L && is.finite(value)) {
    format(value, digits = 17)
  } else if (is.character(value) && length(value) == 1L && !is.na(value) && nzchar(value)) {
    trimws(value)
  } else {
    stop(fn, "(): 'value' must be a formula, as text, or a finite number.", call. = FALSE)
  }
  model <- run$model
  s <- run$state
  running <- !is.null(s$event_queue)
  time <- if (running) s$last$time %||% 0 else 0
  probe <- model
  probe$timed_changes <- data.frame(time = time, input = input, value = text,
                                    stringsAsFactors = FALSE)
  log <- .pex_new_log()
  .pex_check_timed_changes(log, probe)
  problems <- .pex_log_df(log)
  if (nrow(problems) > 0L) {
    stop(fn, "(): ", sub("^Changes at set times, row 1: ", "", problems$message[1L]),
         call. = FALSE)
  }
  e <- .pex_des_change_expr(model, text, paste0(fn, "()"))
  expr <- .pex_des_translate(e, isTRUE(run$prep$arrival))
  .pex_step_try_change(run, input, expr, fn)
  # The change in the run's list, after those due by now, which every patient
  # reads.
  il <- s$input_list
  ch <- get(".pex_changes", envir = il, inherits = TRUE)
  at <- sum(ch$time <= time)
  ch$time <- append(ch$time, time, at)
  ch$input <- append(ch$input, input, at)
  ch$kind <- append(ch$kind, if (input %in% model$parameters$name) "parameter" else "item", at)
  ch$expr <- append(ch$expr, list(expr), at)
  ch$text <- append(ch$text, text, at)
  assign(".pex_changes", ch, envir = il)
  run$changes <- rbind(run$changes, data.frame(time = time, input = input, value = text,
                                               stringsAsFactors = FALSE))
  # The patients of the strategy being run take it by their change event,
  # now; those of later strategies at the start or by their change events.
  if (running) {
    w <- .pex_warden()
    q <- s$event_queue
    envs <- if (run$shared) s$patient_arm_environments else list(s$input_list_arm)
    ids <- if (run$shared) seq_along(envs) else s$i
    for (k in seq_along(envs)) {
      env <- envs[[k]]
      if (is.null(env) || !is.finite(env$curtime)) next
      ev <- w$next_event_pt(2L, q, ids[k])
      if (!any(is.finite(ev$time) & ev$event_name != ".pex_change")) next
      pending <- w$has_event_cpp(q, ids[k], ".pex_change", TRUE) &&
        w$get_event_cpp(q, ids[k], ".pex_change") <= time
      if (!pending) w$modify_event_cpp(q, ids[k], c(.pex_change = time), TRUE)
    }
  }
  before <- if (run$shared) {
    s$a > 1L || (!running && s$a >= 1L)
  } else {
    s$i > 1L || s$a > 1L || (!running && s$a >= 1L)
  }
  if (before) {
    warning(fn, "(): part of the run ran before this change (",
            if (run$shared) "earlier strategies" else "earlier patients or strategies",
            ") and is not run again; to see the change in every strategy, put the run's ",
            "changes in the model's timed_changes and run it again.", call. = FALSE)
  }
  invisible(run)
}

# The formula of a change tried once, for a patient of the strategy being run
# who is still in it, so that a formula that fails stops here rather than at
# the change event, which would stop the run. It is computed in a copy of the
# patient's values, with the run's random numbers put back after.
.pex_step_try_change <- function(run, input, expr, fn) {
  s <- run$state
  if (is.null(s$event_queue)) return(invisible(NULL))
  envs <- if (run$shared) s$patient_arm_environments else list(s$input_list_arm)
  alive <- Filter(\(env) !is.null(env) && is.finite(env$curtime), envs)
  if (length(alive) == 0L) return(invisible(NULL))
  seed <- run$seed
  on.exit(run$seed <- seed, add = TRUE)
  v <- .pex_step_rng(run, function(w) {
    tryCatch(eval(expr, new.env(parent = alive[[1L]])), error = function(e) {
      stop(fn, "(): the formula fails for a patient: ", conditionMessage(e), call. = FALSE)
    })
  })
  parameter <- input %in% run$model$parameters$name
  if (parameter && !(is.numeric(v) && length(v) == 1L && is.finite(v))) {
    stop(fn, "(): a parameter takes one finite number, not ",
         deparse(v, nlines = 1L, control = NULL), ".", call. = FALSE)
  }
  if (!parameter && input %in% run$prep$timed_changes$numbers &&
      !(length(v) == 1L && (is.numeric(v) || is.logical(v)) && is.finite(v))) {
    stop(fn, "(): ", input, " is an outcome or kept for each patient, so it takes one ",
         "number, not ", deparse(v, nlines = 1L, control = NULL), ".", call. = FALSE)
  }
  invisible(NULL)
}

#' @rdname pex_simulation_start
#' @export
pex_simulation_finish <- function(run) {
  fn <- "pex_simulation_finish"
  .pex_step_check(run, fn)
  if (!is.null(run$results)) return(run$results)
  if (!isTRUE(run$state$finished)) pex_simulation_step(run, events = Inf)
  final <- .pex_step_engine(run, function(w, state) {
    if (run$shared) w$engine_run_output(state) else w$engine_pt_output(state)
  }, fn)
  # As run_sim() keeps a run's results.
  if (isTRUE(run$state$input_list$ipd > 0)) {
    final$merged_df$simulation <- run$simulation
    final$merged_df$sensitivity <- run$sens
  }
  final <- c(list(sensitivity_name = run$sens_name), final)
  called <- list(result = structure(list(list(final)), class = c("warden_results", "list")),
                 warnings = run$warnings)
  out <- .pex_des_collect(run$prep, called, 1L, 1L, "sens", "base case", TRUE, run$res_log)
  log <- .pex_new_log()
  .pex_des_diagnostics(log, run$model, out)
  checks <- .pex_join_checks(run$checks, .pex_log_df(log))
  .pex_stop_on_errors(checks)
  run$results <- .pex_make_results(run$model, out, checks)
  run$results
}

# Saving and loading ----------------------------------------------------------------

.pex_step_format <- "PExEasy simulation run 1"

#' @rdname pex_simulation_start
#' @export
pex_simulation_save <- function(run, file) {
  fn <- "pex_simulation_save"
  .pex_step_check(run, fn)
  if (!is.null(run$error)) {
    stop(fn, "(): the run stopped with an error, so it cannot be saved.", call. = FALSE)
  }
  if (!(is.character(file) && length(file) == 1L && !is.na(file) && nzchar(file))) {
    stop(fn, "(): 'file' must be a path.", call. = FALSE)
  }
  saved <- list(format = .pex_step_format, version = .pex_version(),
                model = pex_to_json(run$model, pretty = FALSE),
                changes = .pex_plain_encode(run$changes), events = run$events,
                warnings = as.list(run$warnings), seed = .pex_plain_encode(run$seed),
                engine = .pex_step_engine_state(run))
  json <- jsonlite::toJSON(saved, auto_unbox = TRUE, null = "null", na = "null", digits = NA)
  writeLines(enc2utf8(as.character(json)), file, useBytes = TRUE)
  invisible(file)
}

# The engine's state as plain values: what a run loaded from a file sets
# again after the model is translated and the strategy being run is set up
# afresh, as it was.
.pex_step_engine_state <- function(run) {
  s <- run$state
  running <- !is.null(s$event_queue)
  w <- .pex_warden()
  enc <- .pex_plain_encode
  common <- list(a = s$a, running = running, finished = isTRUE(s$finished),
                 last = enc(s$last), patdata = enc(s$patdata))
  queue <- if (running) {
    ev <- w$next_event(w$queue_size(s$event_queue), s$event_queue)
    list(patient = as.list(ev$patient_id), event = as.list(ev$event_name), time = enc(ev$time))
  }
  if (run$shared) {
    base <- s$input_list_arm_base
    log <- run$res_log
    c(common, list(
      plan_k = s$plan_k, queue = queue,
      streams = if (running) lapply(s$patient_streams, enc),
      patients = if (running) {
        lapply(s$patient_arm_environments, .pex_step_env_save, base = base)
      },
      resources = if (running) {
        lapply(stats::setNames(nm = run$prep$resource_names), function(nm) {
          obj <- base[[nm]]
          if (inherits(obj, "resource_discrete")) {
            list(kind = "units", state = enc(w$discrete_resource_export_state_cpp(obj$.ptr)),
                 pex_state = enc(if (!is.null(obj$.pex_state)) as.list(obj$.pex_state)),
                 pending = enc(obj$.pex_pending))
          } else {
            list(kind = "shared", value = enc(obj$value()))
          }
        })
      },
      res_log = if (!is.null(log)) {
        lapply(stats::setNames(nm = ls(log, all.names = TRUE)), \(k) enc(as.list(log[[k]])))
      }))
  } else {
    c(common, list(
      i = s$i, n_evt = s$n_evt %||% 0, queue = queue,
      pt_stream = enc(s$pt_stream), pt_stream_before = enc(s$pt_stream_before),
      arm_stream = enc(s$arm_stream), arm_stream_before = enc(s$arm_stream_before),
      evt_states = if (running) enc(s$evt_states),
      this_patient = enc(s$this_patient),
      patient = if (!is.null(s$input_list_pt)) {
        .pex_step_env_save(s$input_list_pt, s$input_list)
      },
      patient_arm = if (running) .pex_step_env_save(s$input_list_arm, s$input_list_pt)))
  }
}

# The values of a patient's environment that differ from `base`, the
# environment it was copied from, as plain values: the event queue is set
# again on loading, and resources and shared values are the strategy's own.
.pex_step_env_save <- function(env, base) {
  out <- list()
  for (nm in setdiff(ls(env, all.names = TRUE, sorted = TRUE), "cur_evtlist")) {
    v <- get(nm, envir = env, inherits = FALSE)
    in_base <- exists(nm, envir = base, inherits = FALSE)
    b <- if (in_base) get(nm, envir = base, inherits = FALSE)
    if (in_base && identical(v, b)) next
    if (in_base && inherits(v, "shared_input_env") && inherits(b, "shared_input_env") &&
        identical(v$`.__state__`, b$`.__state__`)) {
      next
    }
    out[[nm]] <- v
  }
  .pex_plain_encode(out, "a patient's values")
}

#' @rdname pex_simulation_start
#' @export
pex_simulation_load <- function(file) {
  fn <- "pex_simulation_load"
  if (!(is.character(file) && length(file) == 1L && !is.na(file) && file.exists(file))) {
    stop(fn, "(): 'file' must be the path of a saved run.", call. = FALSE)
  }
  text <- paste(readLines(file, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  saved <- tryCatch(jsonlite::parse_json(text, simplifyVector = FALSE),
                    error = function(e) NULL)
  if (!is.list(saved) || !identical(saved$format, .pex_step_format)) {
    stop(fn, "(): the file is not a saved simulation run of PExEasy.", call. = FALSE)
  }
  if (!identical(saved$version, .pex_version())) {
    stop(fn, "(): the run was saved by PExEasy ", saved$version %||% "of another version",
         "; load it with that version (this is ", .pex_version(), ").", call. = FALSE)
  }
  dec <- function(x) .pex_plain_decode(x, fn)
  model <- pex_from_json(saved$model)
  run <- .pex_step_new(model, fn)
  # The changes made as the run ran, in the run's list before any strategy is
  # set up again.
  changes <- dec(saved$changes)
  for (k in seq_len(NROW(changes))) {
    .pex_step_add_change(run, changes$time[k], changes$input[k], changes$value[k], fn)
  }
  run$changes <- changes
  run$events <- .pex_step_count(saved$events, fn)
  run$warnings <- as.character(unlist(saved$warnings))
  .pex_step_rng(run, function(w) .pex_step_restore(run, saved$engine, dec, w, fn))
  run$seed <- dec(saved$seed)
  if (!is.null(run$seed) && !is.integer(run$seed)) {
    stop(fn, "(): the file's random numbers are damaged.", call. = FALSE)
  }
  run
}

.pex_step_count <- function(x, fn) {
  if (!(is.numeric(x) && length(x) == 1L && is.finite(x) && x >= 0)) {
    stop(fn, "(): the file is damaged.", call. = FALSE)
  }
  x
}

# A change made as a run ran, put in a run that is set up again.
.pex_step_add_change <- function(run, time, input, text, fn) {
  e <- .pex_des_change_expr(run$model, text, paste0(fn, "()"))
  expr <- .pex_des_translate(e, isTRUE(run$prep$arrival))
  il <- run$state$input_list
  ch <- get(".pex_changes", envir = il, inherits = TRUE)
  at <- sum(ch$time <= time)
  ch$time <- append(ch$time, time, at)
  ch$input <- append(ch$input, input, at)
  ch$kind <- append(ch$kind, if (input %in% run$model$parameters$name) "parameter" else "item",
                    at)
  ch$expr <- append(ch$expr, list(expr), at)
  ch$text <- append(ch$text, text, at)
  assign(".pex_changes", ch, envir = il)
  invisible(NULL)
}

# Sets a run set up afresh to the engine state of a file (`e`): the strategy
# being run (or the patient, one at a time) is set up again with the same
# random numbers, and the values, events, random numbers and resources the
# file keeps replace those of the fresh start.
.pex_step_restore <- function(run, e, dec, w, fn) {
  s <- run$state
  damaged <- function() stop(fn, "(): the file is damaged.", call. = FALSE)
  a <- .pex_step_count(e$a, fn)
  if (a > length(run$prep$strategies)) damaged()
  running <- isTRUE(e$running)
  s$patdata <- dec(e$patdata) %||% vector("list", run$prep$patients)
  if (length(s$patdata) != run$prep$patients) damaged()
  if (run$shared) {
    if (running) {
      w$engine_arm_setup(s, as.integer(a))
      npats <- run$prep$patients
      patients <- e$patients
      streams <- e$streams
      if (length(patients) != npats || length(streams) != npats) damaged()
      kept <- vector("list", npats)
      for (i in seq_len(npats)) {
        .pex_step_env_load(s$patient_arm_environments[[i]], dec(patients[[i]]),
                           s$input_list_arm_base, w)
        kept[[i]] <- dec(streams[[i]])
        # With each event's own stream, the first events' state and the events'.
        if (!(is.integer(kept[[i]]) ||
              (is.list(kept[[i]]) && is.integer(kept[[i]]$start) &&
               all(vapply(kept[[i]]$evt, is.integer, NA))))) {
          damaged()
        }
      }
      s$patient_streams <- kept
      s$event_queue <- .pex_step_queue(e$queue, run$prep, dec, w, damaged)
      for (i in seq_len(npats)) {
        assign("cur_evtlist", s$event_queue, envir = s$patient_arm_environments[[i]])
      }
      s$plan_k <- as.integer(.pex_step_count(e$plan_k, fn))
      base <- s$input_list_arm_base
      for (nm in names(e$resources)) {
        r <- e$resources[[nm]]
        obj <- base[[nm]]
        if (is.null(obj)) damaged()
        if (identical(r$kind, "units") && inherits(obj, "resource_discrete")) {
          w$discrete_resource_import_state_cpp(obj$.ptr, dec(r$state))
          ps <- dec(r$pex_state)
          if (!is.null(ps)) assign(".pex_state", list2env(ps, parent = emptyenv()), envir = obj)
          pending <- dec(r$pending)
          if (!is.null(pending)) assign(".pex_pending", pending, envir = obj)
        } else if (identical(r$kind, "shared") && inherits(obj, "shared_input_env")) {
          obj$`.__state__`$val <- dec(r$value)
        } else {
          damaged()
        }
      }
    } else {
      s$a <- as.integer(a)
      s$event_queue <- NULL
    }
    if (!is.null(run$res_log)) {
      for (k in names(e$res_log)) {
        assign(k, list2env(dec(e$res_log[[k]]), parent = emptyenv()), envir = run$res_log)
      }
    }
  } else {
    i <- .pex_step_count(e$i, fn)
    if (i > run$prep$patients) damaged()
    if (i >= 1L) {
      # The patient and its strategy are set up again first, as setting them
      # up draws from the patient's streams of random numbers, which the
      # file's values then set to where they were.
      s$i <- as.integer(i) - 1L
      s$pt_stream <- dec(e$pt_stream_before)
      w$engine_pt_patient(s)
      if (running) {
        s$a <- as.integer(a) - 1L
        s$arm_stream <- dec(e$arm_stream_before)
        w$engine_pt_arm(s)
      }
      .pex_step_env_load(s$input_list_pt, dec(e$patient), s$input_list, w)
      if (running) {
        .pex_step_env_load(s$input_list_arm, dec(e$patient_arm), s$input_list_pt, w)
        s$event_queue <- .pex_step_queue(e$queue, run$prep, dec, w, damaged)
        assign("cur_evtlist", s$event_queue, envir = s$input_list_arm)
        s$n_evt <- .pex_step_count(e$n_evt, fn)
        if (!is.null(e$evt_states)) s$evt_states <- dec(e$evt_states)
      } else {
        s$a <- as.integer(a)
        s$event_queue <- NULL
      }
      s$arm_stream <- dec(e$arm_stream)
      s$arm_stream_before <- dec(e$arm_stream_before)
      s$pt_stream <- dec(e$pt_stream)
      s$this_patient <- dec(e$this_patient)
    }
  }
  s$last <- dec(e$last)
  s$finished <- isTRUE(e$finished)
  invisible(NULL)
}

# An event queue of the file's events, pushed in their order, which keeps the
# order of events at the same time.
.pex_step_queue <- function(q, prep, dec, w, damaged) {
  order <- prep$init[[1L]]$evts
  queue <- w$queue_create(order)
  patient <- as.integer(unlist(q$patient))
  event <- as.character(unlist(q$event))
  time <- dec(q$time) %||% numeric(0)
  if (length(patient) != length(event) || length(time) != length(event) ||
      !all(event %in% order) || anyNA(patient)) {
    damaged()
  }
  for (k in seq_along(event)) w$new_event_cpp(queue, patient[k], stats::setNames(time[k], event[k]))
  queue
}

# A patient's environment set back to its saved values: the values that were
# those of `base` are taken from it again, the others from the file. A stream
# of random numbers is set in place, as the patient's other environments
# share it.
.pex_step_env_load <- function(env, saved, base, w) {
  if (is.null(env)) return(invisible(NULL))
  saved <- saved %||% list()
  for (nm in setdiff(ls(env, all.names = TRUE), c("cur_evtlist", names(saved)))) {
    if (exists(nm, envir = base, inherits = FALSE)) {
      assign(nm, get(nm, envir = base, inherits = FALSE), envir = env)
    }
  }
  for (nm in names(saved)) {
    v <- saved[[nm]]
    if (inherits(v, ".pex_stream_value")) {
      stream <- get0(nm, envir = env, inherits = FALSE)
      if (!.pex_step_is_stream(stream)) {
        stream <- w$random_stream(1L)
        assign(nm, stream, envir = env)
      }
      stream$stream <- v$stream
      stream$random_n <- v$random_n
      stream$stream_size <- v$stream_size
      stream$strict <- v$strict
    } else {
      assign(nm, v, envir = env)
    }
  }
  invisible(NULL)
}

# Plain values as JSON-ready lists, and back -----------------------------------------
# A value becomes a node: `t` its type ("n" NULL, "l" logical, "i" integer,
# "d" double, "c" text, "L" list, "s" a stream of random numbers), `v` its
# values (doubles as their 8 bytes in base64, exactly) and `a` its attributes,
# of the kinds plain data have. Reading a file builds only such values, with
# the classes below, and runs nothing from it.
.pex_plain_classes <- c("data.frame", "factor", "matrix", "array", "table", "Date")
.pex_plain_attrs <- c("names", "dim", "dimnames", "class", "levels", "row.names")

.pex_plain_encode <- function(x, what = "a value") {
  refuse <- function() {
    stop("The run cannot be saved: ", what, " holds a value that is not plain data (",
         paste(class(x), collapse = "/"), ").", call. = FALSE)
  }
  if (is.null(x)) return(list(t = "n"))
  if (is.environment(x)) {
    if (!.pex_step_is_stream(x)) refuse()
    return(list(t = "s", stream = .pex_plain_encode(x$stream),
                random_n = .pex_plain_encode(x$random_n),
                stream_size = .pex_plain_encode(x$stream_size),
                strict = .pex_plain_encode(x$strict)))
  }
  attrs <- attributes(x)
  if (!is.null(attrs) && (!all(names(attrs) %in% .pex_plain_attrs) ||
                          !all(attrs$class %in% .pex_plain_classes))) {
    refuse()
  }
  node <- switch(typeof(x),
    logical = list(t = "l", v = as.list(x)),
    integer = list(t = "i", v = as.list(unclass(x))),
    double = list(t = "d", v = jsonlite::base64_enc(writeBin(as.vector(unclass(x)), raw(),
                                                             size = 8L, endian = "little"))),
    character = list(t = "c", v = as.list(x)),
    list = list(t = "L", v = lapply(unclass(x), .pex_plain_encode, what = what)),
    refuse())
  if (!is.null(attrs)) node$a <- lapply(attrs, .pex_plain_encode, what = what)
  node
}

.pex_plain_decode <- function(node, fn, depth = 0L) {
  damaged <- function() stop(fn, "(): the file is damaged.", call. = FALSE)
  if (depth > 64L || !is.list(node) || !is.character(node$t) || length(node$t) != 1L) damaged()
  atoms <- function(v, type) {
    v <- if (is.list(v)) v else list(v)
    if (!all(vapply(v, \(e) is.null(e) || (is.atomic(e) && length(e) == 1L), logical(1)))) {
      damaged()
    }
    out <- vapply(v, \(e) if (is.null(e)) NA else e, type)
    names(out) <- NULL
    out
  }
  x <- switch(node$t,
    n = return(NULL),
    l = atoms(node$v %||% list(), logical(1)),
    i = {
      v <- atoms(node$v %||% list(), numeric(1))
      if (any(!is.na(v) & (v != round(v) | abs(v) > .Machine$integer.max))) damaged()
      as.integer(v)
    },
    d = {
      bytes <- tryCatch(jsonlite::base64_dec(node$v %||% ""), error = function(e) damaged())
      if (length(bytes) %% 8L != 0L) damaged()
      readBin(bytes, "double", n = length(bytes) %/% 8L, size = 8L, endian = "little")
    },
    c = atoms(node$v %||% list(), character(1)),
    L = {
      v <- node$v %||% list()
      if (!is.list(v)) damaged()
      lapply(v, .pex_plain_decode, fn = fn, depth = depth + 1L)
    },
    s = {
      parts <- lapply(node[c("stream", "random_n", "stream_size", "strict")], .pex_plain_decode,
                      fn = fn, depth = depth + 1L)
      if (!is.numeric(parts$stream) || !is.numeric(parts$random_n) ||
          !is.numeric(parts$stream_size) || !is.logical(parts$strict)) {
        damaged()
      }
      return(structure(parts, class = ".pex_stream_value"))
    },
    damaged())
  if (!is.null(node$a)) {
    a <- node$a
    if (!is.list(a) || is.null(names(a)) || !all(names(a) %in% .pex_plain_attrs)) damaged()
    a <- lapply(a, .pex_plain_decode, fn = fn, depth = depth + 1L)
    if (!is.null(a$class) && !all(a$class %in% .pex_plain_classes)) damaged()
    attributes(x) <- tryCatch(a, error = function(e) damaged())
  }
  x
}
