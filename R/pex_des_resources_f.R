# Statistics of the resources the patients share (item 107, D339) -----------------
#
# A simulation's reactions seize and release a resource of units through
# .pex_res_seize() and .pex_res_release(), which call the engine's seize()
# and release() where the reaction runs, so that the engine finds the
# patient and the time there as before. Every run with such resources gets
# both functions among its inputs (.pex_res_inputs()), so that it uses these
# whatever copy of the engine runs it: the web version's engine is a package
# of its own. A base case also gets an environment, .pex_res_log, in which
# each strategy's resource keeps a log of the times it changes, with the
# units in use, the queue and the units it has after each change, and the
# waits of the patients who queued; any other run gets NULL, and no log.
# .pex_res_summary() turns the logs into each resource's use over the run.

# The inputs that put the two functions and the log (NULL: none) in a run.
.pex_res_inputs <- function(log = NULL) {
  list(call("<-", as.name(".pex_res_seize"), .pex_res_seize),
       call("<-", as.name(".pex_res_release"), .pex_res_release),
       call("<-", as.name(".pex_res_leave"), .pex_res_leave),
       call("<-", as.name(".pex_res_log"), log))
}

# The log of the resource `name` of the strategy whose patient changes it,
# begun at its first change: the constrained engine gives each strategy a
# copy of the resource of its own.
.pex_res_entry <- function(log, resource, name, env) {
  strategy <- as.character(get("arm", envir = env, inherits = TRUE))
  key <- paste(strategy, name, sep = "\r")
  entry <- log[[key]]
  if (is.null(entry)) {
    entry <- new.env(parent = emptyenv())
    entry$strategy <- strategy
    entry$name <- name
    entry$units <- resource$size()
    entry$n <- 0L
    entry$changes <- matrix(NA_real_, 64L, 5L)
    entry$waits <- numeric(0)
    entry$queued <- 0L
    # When each wait ended, each patient joined the queue and each unit was
    # taken, for the warm-up and the costs (item 136).
    entry$wait_at <- numeric(0)
    entry$queue_at <- numeric(0)
    entry$use_at <- numeric(0)
    # When patients stopped waiting (item 189).
    entry$left_at <- numeric(0)
    # When patients lost a unit to a higher priority (item 246).
    entry$preempt_at <- numeric(0)
    assign(key, entry, envir = log)
  }
  entry
}

# One row of a log: the time, and after the change the units in use, the
# patients in the queue, the units the resource has, and 1 for a change of
# units at a set time (D347), 0 for a patient's.
.pex_res_record <- function(entry, resource, time, plan = FALSE) {
  k <- entry$n + 1L
  if (k > nrow(entry$changes)) {
    entry$changes <- rbind(entry$changes, matrix(NA_real_, nrow(entry$changes), 5L))
  }
  entry$changes[k, ] <- c(time, resource$n_using(), resource$queue_size(), resource$size(),
                          as.numeric(plan))
  entry$n <- k
}

# The engine's seize(), for the patient whose reaction calls it. In a base
# case, a patient who joins the queue is counted, and one who was in the
# queue and gets the resource adds the time waited. A resource whose units
# change at set times (D347) gives its free units to the patients in the
# queue one after another: a patient who gets a unit while units are still
# free and others wait passes the next one in line its event. On a
# pre-emptive resource (item 246), a patient who would queue may take a
# unit from a patient of lower priority (.pex_res_preempt()).
.pex_res_seize <- function(resource, name, priority = 1L) {
  env <- parent.frame()
  # The patient's priority in the queue (item 136), lower numbers first.
  if (!(is.numeric(priority) && length(priority) == 1L && is.finite(priority) &&
        priority == round(priority) && abs(priority) < 1e9)) {
    stop("seize(): the priority in the queue of '", name, "' must be one whole number, not ",
         deparse(priority, nlines = 1L), ".", call. = FALSE)
  }
  priority <- as.integer(priority)
  seize_call <- call("seize", resource, priority = .pex_res_rank(priority))
  i <- get("i", envir = env, inherits = TRUE)
  now <- get("curtime", envir = env, inherits = TRUE)
  log <- get0(".pex_res_log", envir = env, inherits = TRUE)
  entry <- if (is.environment(log)) .pex_res_entry(log, resource, name, env)
  queued <- resource$is_patient_in_queue(i)
  waited <- if (queued && !is.null(entry)) resource$queue_wait_time_current(i, now)
  out <- eval(seize_call, env)
  end_event <- .pex_res_end_event(name, env)
  if (!is.null(end_event)) {
    if (isFALSE(out)) out <- .pex_res_preempt(resource, i, priority, end_event, now, env, entry)
    if (isTRUE(out)) {
      state <- .pex_res_state(resource)
      state$prio[as.character(i)] <- priority
    }
  }
  if (!is.null(entry)) {
    if (queued && isTRUE(out)) {
      entry$waits <- c(entry$waits, waited)
      entry$wait_at <- c(entry$wait_at, now)
    } else if (!queued && resource$is_patient_in_queue(i)) {
      entry$queued <- entry$queued + 1L
      entry$queue_at <- c(entry$queue_at, now)
    }
    if (isTRUE(out)) entry$use_at <- c(entry$use_at, now)
    .pex_res_record(entry, resource, now)
  }
  plan <- get0(".pex_capacity_plan", envir = env, inherits = TRUE)
  if (isTRUE(out) && !is.null(plan) && name %in% names(plan$resume)) {
    .pex_res_give(resource, name, plan$resume[[name]], now,
                  get("cur_evtlist", envir = env, inherits = TRUE), env)
  }
  out
}

# Priorities in the compiled queue (item 136, corrected in item 246): it
# serves larger numbers first, and PExEasy's priorities are lower numbers
# first, so the queue gets minus twice the priority; one more puts a patient
# who lost a unit to a higher priority before the others of its priority.
.pex_res_rank <- function(priority, resumed = FALSE) {
  -2L * as.integer(priority) + as.integer(resumed)
}

# Pre-emptive resources (item 246) ------------------------------------------------
#
# A resource of units whose column `preempt` is ticked: a patient who asks
# for a unit when none is free takes one from the patient using it with the
# lowest priority (the largest number; of those, the one who began last),
# if that priority is lower than the patient's own and the patient is first
# in line. The patient who loses the unit loses its event that ends a use
# (the event whose reactions release the resource), keeps the time it still
# needed, and waits at the front of those of its priority; when a unit is
# passed to it, it resumes at once with that event set that much later, and
# the event a release names goes to the next patient instead. The
# priorities of the patients using a copy, and the times still needed, are
# kept on the copy (.pex_res_state()).

# Each pre-emptive resource's event that ends a use: the event whose
# reactions release it (the checks ask for one), named by resource.
.pex_res_preempt_events <- function(model) {
  rs <- model$resources
  rx <- model$reactions
  if (is.null(rs$preempt) || !any(rs$preempt %in% TRUE)) return(character(0))
  names <- rs$name[rs$preempt %in% TRUE & rs$kind == "units"]
  ends <- vapply(names, function(nm) {
    ev <- unique(rx$event[rx$action == "release" & rx$target == nm])
    if (length(ev) != 1L || !nzchar(ev)) {
      stop("The model has errors; run pex_validate() for details.", call. = FALSE)
    }
    ev
  }, "")
  stats::setNames(ends, names)
}

# The event that ends a use of the pre-emptive resource `name`, or NULL.
.pex_res_end_event <- function(name, env) {
  ends <- get0(".pex_preempt", envir = env, inherits = TRUE)
  if (is.null(ends) || !name %in% names(ends)) return(NULL)
  ends[[name]]
}

# The state a strategy's copy of a pre-emptive resource keeps: the
# priorities of the patients using it (`prio`), and of those waiting after
# losing a unit, with the time each still needs (`wait_prio`, `left`), named
# by patient.
.pex_res_state <- function(resource) {
  state <- get0(".pex_state", envir = resource, inherits = FALSE)
  if (is.null(state)) {
    state <- new.env(parent = emptyenv())
    state$prio <- integer(0)
    state$wait_prio <- integer(0)
    state$left <- numeric(0)
    assign(".pex_state", state, envir = resource)
  }
  state
}

# A patient `i` of priority `priority`, just queued, takes a unit from the
# patient using it with the lowest priority, if lower than its own; TRUE if
# it did.
.pex_res_preempt <- function(resource, i, priority, end_event, now, env, entry) {
  if (!identical(as.integer(resource$next_patient_in_line()), as.integer(i))) return(FALSE)
  users <- resource$patients_using()
  if (length(users) == 0L) return(FALSE)
  state <- .pex_res_state(resource)
  prio <- unname(state$prio[as.character(users)])
  prio[is.na(prio)] <- 1L
  if (max(prio) <= priority) return(FALSE)
  starts <- resource$patients_using_times()
  lowest <- which(prio == max(prio))
  k <- lowest[which.max(starts[lowest])]
  v <- users[k]
  queue <- get("cur_evtlist", envir = env, inherits = TRUE)
  ends_at <- eval(call("get_event", end_event, queue, patient_id = v), env)
  # A use whose end is not set ahead cannot be interrupted.
  if (!is.numeric(ends_at) || length(ends_at) != 1L || !is.finite(ends_at) || !(ends_at > now)) {
    return(FALSE)
  }
  eval(call("remove_event", end_event, queue, patient_id = v), env)
  resource$attempt_free(patient_id = v)
  got <- resource$attempt_block(patient_id = i, priority = .pex_res_rank(priority),
                                start_time = now)
  resource$attempt_block(patient_id = v, priority = .pex_res_rank(prio[k], resumed = TRUE),
                         start_time = now)
  key <- as.character(v)
  state$prio <- state$prio[names(state$prio) != key]
  state$wait_prio[key] <- prio[k]
  state$left[key] <- ends_at - now
  if (!is.null(entry)) entry$preempt_at <- c(entry$preempt_at, now)
  isTRUE(got)
}

# Free units for the patients first in line, at `time`: a patient who lost a
# unit resumes at once, its event that ends a use set for the time it still
# needed; any other gets the event `resume` (NULL: none) and takes the unit
# itself.
.pex_res_give <- function(resource, name, resume, time, queue, env) {
  end_event <- .pex_res_end_event(name, env)
  while (resource$n_free() > 0 && resource$queue_size() > 0) {
    nxt <- as.integer(resource$next_patient_in_line())
    key <- as.character(nxt)
    state <- if (!is.null(end_event)) .pex_res_state(resource)
    if (is.null(state) || !key %in% names(state$left)) {
      if (!is.null(resume)) {
        eval(call("new_event", stats::setNames(time, resume), queue, patient_id = nxt), env)
      }
      return(invisible(NULL))
    }
    log <- get0(".pex_res_log", envir = env, inherits = TRUE)
    waited <- resource$queue_wait_time_current(nxt, time)
    prio <- state$wait_prio[[key]]
    resource$attempt_block(patient_id = nxt, priority = .pex_res_rank(prio, resumed = TRUE),
                           start_time = time)
    eval(call("new_event", stats::setNames(time + state$left[[key]], end_event), queue,
              patient_id = nxt), env)
    state$prio[key] <- prio
    state$wait_prio <- state$wait_prio[names(state$wait_prio) != key]
    state$left <- state$left[names(state$left) != key]
    if (is.environment(log)) {
      entry <- .pex_res_entry(log, resource, name, env)
      entry$waits <- c(entry$waits, waited)
      entry$wait_at <- c(entry$wait_at, time)
      entry$use_at <- c(entry$use_at, time)
    }
  }
  invisible(NULL)
}

# The engine's release(), with the event that the next patient in the
# queue gets (NULL: none). A resource whose units change at set times (D347)
# first gives up the units it still has to lose, and passes on a unit only
# if one is free. A pre-emptive resource (item 246) gives the unit to a
# patient who lost one, if first in line, without the event.
.pex_res_release <- function(resource, name, resume_event = NULL) {
  env <- parent.frame()
  plan <- get0(".pex_capacity_plan", envir = env, inherits = TRUE)
  planned <- !is.null(plan) && name %in% names(plan$resume)
  end_event <- .pex_res_end_event(name, env)
  if (planned || !is.null(end_event)) {
    i <- get("i", envir = env, inherits = TRUE)
    now <- get("curtime", envir = env, inherits = TRUE)
    out <- resource$is_patient_using(i)
    resource$attempt_free(patient_id = i)
    if (!is.null(end_event)) {
      state <- .pex_res_state(resource)
      key <- as.character(i)
      state$prio <- state$prio[names(state$prio) != key]
      # A patient who waits after losing a unit and releases it leaves the
      # queue, as any patient who holds no unit (D90).
      state$wait_prio <- state$wait_prio[names(state$wait_prio) != key]
      state$left <- state$left[names(state$left) != key]
      if (!out) resource$attempt_free(patient_id = i, remove_all = TRUE)
    }
    if (planned) .pex_res_lose(resource, now)
    if (out) {
      .pex_res_give(resource, name, resume_event, now,
                    get("cur_evtlist", envir = env, inherits = TRUE), env)
    }
  } else {
    released <- as.call(c(list(as.name("release"), resource),
                          if (!is.null(resume_event)) list(resume_event = resume_event)))
    out <- eval(released, env)
  }
  log <- get0(".pex_res_log", envir = env, inherits = TRUE)
  if (is.environment(log)) {
    .pex_res_record(.pex_res_entry(log, resource, name, env), resource,
                    get("curtime", envir = env, inherits = TRUE))
  }
  invisible(out)
}

# A reaction's action "join" (survey C31): the patient whose reaction it is
# joins the batch, a shared value of the patients waiting for it; when they
# reach the batch's size, each of them, the joining patient included, has the
# event `start` now, in the order they joined, and the batch is empty again.
# The value also counts the batches started, the patients they took and the
# time those waited. TRUE when the batch started; a patient waiting already
# is not added again, and those who ended while waiting are dropped.
.pex_batch_join <- function(batch, name, start) {
  env <- parent.frame()
  i <- get("i", envir = env, inherits = TRUE)
  now <- get("curtime", envir = env, inherits = TRUE)
  s <- batch$value()
  if (i %in% s$waiting) return(invisible(FALSE))
  # Patients who ended while they waited (their clock at Inf) have left it,
  # and are neither taken nor counted (D417).
  envs <- dynGet("patient_arm_environments", ifnotfound = NULL)
  if (length(s$waiting) && is.list(envs)) {
    ended <- vapply(s$waiting, function(p) {
      e <- if (p <= length(envs)) envs[[p]]
      is.environment(e) && isTRUE(is.infinite(e$curtime))
    }, logical(1))
    s$waiting <- s$waiting[!ended]
    s$joined <- s$joined[!ended]
  }
  s$waiting <- c(s$waiting, as.integer(i))
  s$joined <- c(s$joined, now)
  full <- length(s$waiting) >= s$size
  if (full) {
    queue <- get("cur_evtlist", envir = env, inherits = TRUE)
    for (p in s$waiting) {
      eval(call("new_event", stats::setNames(now, start), queue, patient_id = p), env)
    }
    s$started <- s$started + 1L
    s$served <- s$served + length(s$waiting)
    s$waited <- s$waited + sum(now - s$joined)
    s$waiting <- integer(0)
    s$joined <- numeric(0)
  }
  batch$modify(s)
  invisible(full)
}

# leave_queue(): the patient whose reaction calls it stops waiting for the
# resource (item 189), as a patient who reneges, and TRUE is returned; FALSE
# when the patient is not in its queue, or already has a unit. A reaction to
# an event of the patient's own, set when the patient joins the queue at the
# time its patience runs out, calls it; a base case counts those who left.
.pex_res_leave <- function(resource, name) {
  env <- parent.frame()
  i <- get("i", envir = env, inherits = TRUE)
  if (!isTRUE(resource$is_patient_in_queue(i)) || isTRUE(resource$is_patient_using(i))) {
    return(FALSE)
  }
  resource$attempt_free(patient_id = i, remove_all = TRUE)
  log <- get0(".pex_res_log", envir = env, inherits = TRUE)
  if (is.environment(log)) {
    entry <- .pex_res_entry(log, resource, name, env)
    now <- get("curtime", envir = env, inherits = TRUE)
    entry$left_at <- c(entry$left_at, now)
    .pex_res_record(entry, resource, now)
  }
  TRUE
}

# Units over time (item 117, D347) ----------------------------------------------------
#
# A resource of units can change its units at set times: its column
# `schedule` holds "time: units" pairs, such as "2: 700; 5: 600" (years
# from the start of the analysis). The constrained engine applies each
# change at its time, before the patients' events at that time and outside
# every patient's events (.pex_res_plan_apply()). A rise gives the new units
# to the patients in the queue, the first in line first and each next when
# the one before has taken its unit, as the engine gives a free unit only to
# the first in line. A fall takes only free units: units in use are lost
# as they are released (`.pex_pending` of the strategy's copy of the
# resource), so no patient loses a unit it holds.

# A schedule's changes: a data frame of times (above 0, increasing) and
# units (whole, 0 or more), or the reason it cannot be read.
.pex_res_schedule <- function(text) {
  text <- trimws(text)
  if (!nzchar(text)) return(data.frame(time = numeric(0), units = numeric(0)))
  parts <- trimws(strsplit(text, ";", fixed = TRUE)[[1L]])
  pairs <- strsplit(parts[nzchar(parts)], ":", fixed = TRUE)
  if (length(pairs) == 0L || !all(lengths(pairs) == 2L)) {
    return("write each change as time: units, the changes separated by ';', such as 2: 700; 5: 600")
  }
  time <- .pex_as_number(trimws(vapply(pairs, `[`, "", 1L)))
  units <- .pex_as_number(trimws(vapply(pairs, `[`, "", 2L)))
  if (anyNA(time) || anyNA(units)) return("its times and units must be numbers")
  if (any(time <= 0) || any(diff(time) <= 0)) {
    return("its times must be above 0, in years from the start, and increasing")
  }
  if (any(units < 0 | units != round(units) | units > .Machine$integer.max)) {
    return("its units must be whole numbers of 0 or more")
  }
  data.frame(time = time, units = units)
}

# The plan of a model's changes of units (NULL without any): the times in
# order, the changes at each (`steps`) and the event each scheduled
# resource's releases give the next patient in line (`resume`). It holds no
# function, as a browser worker receives it (D331): .pex_des_args() adds the
# function the engine calls at each time.
.pex_res_plan <- function(model) {
  rs <- model$resources
  rx <- model$reactions
  k <- which(nzchar(trimws(rs$schedule %||% character(nrow(rs)))) & rs$kind == "units")
  if (length(k) == 0L) return(NULL)
  steps <- do.call(rbind, lapply(k, function(j) {
    d <- .pex_res_schedule(rs$schedule[j])
    if (is.character(d)) stop("The model has errors; run pex_validate() for details.",
                              call. = FALSE)
    data.frame(time = d$time, resource = rep(rs$name[j], nrow(d)), units = d$units)
  }))
  resume <- vapply(rs$name[k], function(nm) {
    ev <- unique(rx$expression[rx$action == "release" & rx$target == nm & nzchar(rx$expression)])
    if (length(ev) != 1L) stop("The model has errors; run pex_validate() for details.",
                               call. = FALSE)
    ev
  }, "")
  steps <- steps[order(steps$time, match(steps$resource, rs$name)), , drop = FALSE]
  rownames(steps) <- NULL
  list(times = unique(steps$time), steps = steps, resume = resume)
}

# The changes at the plan's `k`-th time in the strategy whose resources are
# in `env`, with the strategy's event queue `queue`.
.pex_res_plan_apply <- function(k, env, queue) {
  plan <- get(".pex_capacity_plan", envir = env, inherits = TRUE)
  time <- plan$times[k]
  steps <- plan$steps[plan$steps$time == time, , drop = FALSE]
  log <- get0(".pex_res_log", envir = env, inherits = TRUE)
  for (j in seq_len(nrow(steps))) {
    name <- steps$resource[j]
    resource <- get(name, envir = env, inherits = TRUE)
    entry <- if (is.environment(log)) .pex_res_entry(log, resource, name, env)
    pending <- .pex_res_pending(resource)
    have <- resource$size() - pending
    want <- steps$units[j]
    if (want == have) next
    if (want > have) {
      # Units still to be lost are kept first.
      kept <- min(pending, want - have)
      assign(".pex_pending", pending - kept, envir = resource)
      if (want - have - kept > 0) resource$add_resource(want - have - kept)
    } else if (want < have) {
      assign(".pex_pending", pending + have - want, envir = resource)
      .pex_res_lose(resource, time)
    }
    .pex_res_pass_on(resource, plan$resume[[name]], time, queue, env, name)
    if (!is.null(entry)) .pex_res_record(entry, resource, time, plan = TRUE)
  }
}

# The units a strategy's copy of a resource still has to lose.
.pex_res_pending <- function(resource) {
  get0(".pex_pending", envir = resource, inherits = FALSE, ifnotfound = 0)
}

# The units still to be lost that are free now, removed at `time`; none in
# use is taken.
.pex_res_lose <- function(resource, time) {
  pending <- .pex_res_pending(resource)
  gone <- min(pending, resource$n_free())
  if (gone > 0) {
    resource$remove_resource(gone, time)
    assign(".pex_pending", pending - gone, envir = resource)
  }
}

# The event `resume` at `time` for the first patient in line, if a unit is
# free and someone waits. The engine's new_event() is called from the run's
# environment `env`, which reaches whichever copy of the engine runs it.
.pex_res_pass_on <- function(resource, resume, time, queue, env, name = NULL) {
  if (!is.null(name)) return(.pex_res_give(resource, name, resume, time, queue, env))
  if (resource$n_free() > 0 && resource$queue_size() > 0) {
    eval(call("new_event", stats::setNames(time, resume), queue,
              patient_id = resource$next_patient_in_line()), env)
  }
}

# Each logged resource's use from time 0 to its last change (`end`), in the
# order of `strategies`: its units at the start, the mean (over time) and
# largest units in use, the share of its units in use (over time), the mean
# (over time) and largest queue, the times a patient joined the queue, and
# the mean and longest wait of the patients who got the resource after
# waiting (those still waiting at the end are left out). NULL without logs.
# With a warm-up (item 136), from `warmup` years on: the averages over the
# time after it, the largest values after it (and at it), the patients who
# joined the queue and the waits that ended after it. With `costs` (the
# resources table), each resource's units taken (`uses`), unit-years in use
# and unit-years it had, and their cost.
.pex_res_summary <- function(log, strategies, warmup = 0, costs = NULL) {
  if (!is.numeric(warmup) || length(warmup) != 1L || !is.finite(warmup) || warmup < 0) {
    warmup <- 0
  }
  keys <- ls(log, all.names = TRUE)
  if (length(keys) == 0L) return(NULL)
  rows <- lapply(keys, function(key) {
    e <- log[[key]]
    m <- e$changes[seq_len(e$n), , drop = FALSE]
    # Up to the last time a patient took or gave back a unit: changes of
    # units after it would only stretch the time the averages cover.
    by_patient <- which(m[, 5L] == 0)
    if (length(by_patient) > 0L) m <- m[seq_len(max(by_patient)), , drop = FALSE]
    times <- c(0, m[, 1L])
    end <- times[length(times)]
    from <- min(warmup, end)
    # Each step's time after the warm-up.
    span <- pmax(0, pmin(times[-1L], end) - pmax(times[-length(times)], from))
    total <- end - from
    over <- function(v) if (total > 0) sum(v[-length(v)] * span) / total else NA_real_
    # The largest value after the warm-up, with the one in effect at it.
    after <- function(v) {
      keep <- times >= from
      at <- max(which(times <= from))
      max(v[unique(c(at, which(keep)))])
    }
    using <- c(0, m[, 2L])
    have <- c(e$units, m[, 4L])
    in_use <- over(using)
    units <- over(have)
    queue <- c(0, m[, 3L])
    late <- (e$wait_at %||% numeric(0)) >= from
    waits <- if (from > 0) e$waits[late] else e$waits
    row <- data.frame(strategy = e$strategy, resource = e$name, units = e$units,
                      mean_in_use = in_use, max_in_use = after(using),
                      utilization = if (isTRUE(units > 0)) in_use / units else NA_real_,
                      mean_queue = over(queue), max_queue = after(queue),
                      queued = if (from > 0) sum((e$queue_at %||% numeric(0)) >= from) else
                        e$queued,
                      mean_wait = if (length(waits)) mean(waits) else NA_real_,
                      max_wait = if (length(waits)) max(waits) else NA_real_,
                      left_queue = sum((e$left_at %||% numeric(0)) >= from),
                      preempted = sum((e$preempt_at %||% numeric(0)) >= from),
                      end = end, warmup = from, stringsAsFactors = FALSE)
    # Costs of the resource (item 136), over the time after the warm-up.
    k <- if (is.data.frame(costs)) match(e$name, costs$name) else NA_integer_
    if (!is.na(k)) {
      cu <- costs$cost_per_use[k] %||% NA_real_
      ci <- costs$cost_in_use[k] %||% NA_real_
      cp <- costs$cost_per_unit[k] %||% NA_real_
      row$uses <- sum((e$use_at %||% numeric(0)) >= from)
      row$unit_years_in_use <- sum(using[-length(using)] * span)
      row$unit_years <- sum(have[-length(have)] * span)
      parts <- c(if (is.finite(cu)) cu * row$uses, if (is.finite(ci)) ci * row$unit_years_in_use,
                 if (is.finite(cp)) cp * row$unit_years)
      row$cost <- if (length(parts)) sum(parts) else NA_real_
    }
    row
  })
  cols <- unique(unlist(lapply(rows, names)))
  rows <- lapply(rows, function(r) {
    for (nm in setdiff(cols, names(r))) r[[nm]] <- NA_real_
    r[cols]
  })
  out <- do.call(rbind, rows)
  out <- out[order(match(out$strategy, strategies), out$resource), , drop = FALSE]
  rownames(out) <- NULL
  out
}

# The logs as one data frame (item 188): each change of each strategy's
# resource, with the time, the units in use, the queue and the units after it,
# from the start (a first row at time 0).
.pex_res_changes <- function(log, strategies) {
  keys <- ls(log, all.names = TRUE)
  if (length(keys) == 0L) return(NULL)
  out <- do.call(rbind, lapply(keys, function(key) {
    e <- log[[key]]
    m <- e$changes[seq_len(e$n), , drop = FALSE]
    data.frame(strategy = e$strategy, resource = e$name, time = c(0, m[, 1L]),
               in_use = c(0, m[, 2L]), queue = c(0, m[, 3L]), units = c(e$units, m[, 4L]),
               stringsAsFactors = FALSE)
  }))
  out <- out[order(match(out$strategy, strategies), out$resource), , drop = FALSE]
  rownames(out) <- NULL
  out
}

# A base case's use of resources as a table to read, in the app and the
# report. Times are in years.
.pex_res_table <- function(r) {
  out <- data.frame(Strategy = r$strategy, Resource = r$resource, Units = .pex_fmt(r$units, 0),
             `Mean in use` = .pex_fmt(r$mean_in_use, 1), `Most in use` = .pex_fmt(r$max_in_use, 0),
             `Share in use` = .pex_pct(r$utilization, certain = TRUE),
             `Mean queue` = .pex_fmt(r$mean_queue, 2), `Longest queue` = .pex_fmt(r$max_queue, 0),
             `Joined the queue` = .pex_fmt(r$queued, 0),
             `Mean wait (years)` = .pex_fmt(r$mean_wait, 3),
             `Longest wait (years)` = .pex_fmt(r$max_wait, 3), check.names = FALSE)
  # Units taken by a higher priority (item 246).
  if (!is.null(r$preempted) && any(r$preempted > 0, na.rm = TRUE)) {
    out$`Units taken by a higher priority` <- .pex_fmt(r$preempted, 0)
  }
  # Costs of the resources (item 136).
  if (!is.null(r$cost) && any(is.finite(r$cost))) {
    out$`Units taken` <- .pex_fmt(r$uses, 0)
    out$`Cost of the resource` <- .pex_fmt(r$cost, 0)
  }
  out
}

# What the table of resources shows, under it.
.pex_res_note <- paste(
  "Each strategy's patients share their own units. Use and queues are averaged over time,",
  "from the start to the last time a patient took or gave back a unit; the waits are those",
  "of the patients who got a unit after queuing, not of those still waiting at the end.",
  "Units are those at the",
  "start; with units over time, the share in use is of the units the resource had. With a",
  "warm-up, the statistics and costs count from its end.")
