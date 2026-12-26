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
# free and others wait passes the next one in line its event.
.pex_res_seize <- function(resource, name, priority = 1L) {
  env <- parent.frame()
  # The patient's priority in the queue (item 136), lower numbers first.
  if (!(is.numeric(priority) && length(priority) == 1L && is.finite(priority) &&
        priority == round(priority) && abs(priority) < 1e9)) {
    stop("seize(): the priority in the queue of '", name, "' must be one whole number, not ",
         deparse(priority, nlines = 1L), ".", call. = FALSE)
  }
  seize_call <- call("seize", resource, priority = as.integer(priority))
  log <- get0(".pex_res_log", envir = env, inherits = TRUE)
  if (is.environment(log)) {
    entry <- .pex_res_entry(log, resource, name, env)
    i <- get("i", envir = env, inherits = TRUE)
    now <- get("curtime", envir = env, inherits = TRUE)
    queued <- resource$is_patient_in_queue(i)
    waited <- if (queued) resource$queue_wait_time_current(i, now)
    out <- eval(seize_call, env)
    if (queued && isTRUE(out)) {
      entry$waits <- c(entry$waits, waited)
      entry$wait_at <- c(entry$wait_at, now)
    } else if (!queued && resource$is_patient_in_queue(i)) {
      entry$queued <- entry$queued + 1L
      entry$queue_at <- c(entry$queue_at, now)
    }
    if (isTRUE(out)) entry$use_at <- c(entry$use_at, now)
    .pex_res_record(entry, resource, now)
  } else {
    out <- eval(seize_call, env)
  }
  plan <- get0(".pex_capacity_plan", envir = env, inherits = TRUE)
  if (isTRUE(out) && !is.null(plan) && name %in% names(plan$resume)) {
    .pex_res_pass_on(resource, plan$resume[[name]], get("curtime", envir = env, inherits = TRUE),
                     get("cur_evtlist", envir = env, inherits = TRUE), env)
  }
  out
}

# The engine's release(), with the event that the next patient in the
# queue gets (NULL: none). A resource whose units change at set times (D347)
# first gives up the units it still has to lose, and passes on a unit only
# if one is free.
.pex_res_release <- function(resource, name, resume_event = NULL) {
  env <- parent.frame()
  plan <- get0(".pex_capacity_plan", envir = env, inherits = TRUE)
  if (!is.null(plan) && name %in% names(plan$resume)) {
    i <- get("i", envir = env, inherits = TRUE)
    now <- get("curtime", envir = env, inherits = TRUE)
    out <- resource$is_patient_using(i)
    resource$attempt_free(patient_id = i)
    .pex_res_lose(resource, now)
    if (out && !is.null(resume_event)) {
      .pex_res_pass_on(resource, resume_event, now,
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
    .pex_res_pass_on(resource, plan$resume[[name]], time, queue, env)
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
.pex_res_pass_on <- function(resource, resume, time, queue, env) {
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
