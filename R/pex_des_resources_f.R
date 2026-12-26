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
    entry$changes <- matrix(NA_real_, 64L, 4L)
    entry$waits <- numeric(0)
    entry$queued <- 0L
    assign(key, entry, envir = log)
  }
  entry
}

# One row of a log: the time, and after the change the units in use, the
# patients in the queue and the units the resource has.
.pex_res_record <- function(entry, resource, time) {
  k <- entry$n + 1L
  if (k > nrow(entry$changes)) {
    entry$changes <- rbind(entry$changes, matrix(NA_real_, nrow(entry$changes), 4L))
  }
  entry$changes[k, ] <- c(time, resource$n_using(), resource$queue_size(), resource$size())
  entry$n <- k
}

# The engine's seize(), for the patient whose reaction calls it. In a base
# case, a patient who joins the queue is counted, and one who was in the
# queue and gets the resource adds the time waited.
.pex_res_seize <- function(resource, name) {
  env <- parent.frame()
  log <- get0(".pex_res_log", envir = env, inherits = TRUE)
  if (!is.environment(log)) return(eval(call("seize", resource), env))
  entry <- .pex_res_entry(log, resource, name, env)
  i <- get("i", envir = env, inherits = TRUE)
  now <- get("curtime", envir = env, inherits = TRUE)
  queued <- resource$is_patient_in_queue(i)
  waited <- if (queued) resource$queue_wait_time_current(i, now)
  out <- eval(call("seize", resource), env)
  if (queued && isTRUE(out)) {
    entry$waits <- c(entry$waits, waited)
  } else if (!queued && resource$is_patient_in_queue(i)) {
    entry$queued <- entry$queued + 1L
  }
  .pex_res_record(entry, resource, now)
  out
}

# The engine's release(), with the event that the next patient in the
# queue gets (NULL: none).
.pex_res_release <- function(resource, name, resume_event = NULL) {
  env <- parent.frame()
  released <- as.call(c(list(as.name("release"), resource),
                        if (!is.null(resume_event)) list(resume_event = resume_event)))
  out <- eval(released, env)
  log <- get0(".pex_res_log", envir = env, inherits = TRUE)
  if (is.environment(log)) {
    .pex_res_record(.pex_res_entry(log, resource, name, env), resource,
                    get("curtime", envir = env, inherits = TRUE))
  }
  invisible(out)
}

# Each logged resource's use from time 0 to its last change (`end`), in the
# order of `strategies`: its units at the start, the mean (over time) and
# largest units in use, the share of its units in use (over time), the mean
# (over time) and largest queue, the times a patient joined the queue, and
# the mean and longest wait of the patients who got the resource after
# waiting (those still waiting at the end are left out). NULL without logs.
.pex_res_summary <- function(log, strategies) {
  keys <- ls(log, all.names = TRUE)
  if (length(keys) == 0L) return(NULL)
  rows <- lapply(keys, function(key) {
    e <- log[[key]]
    m <- e$changes[seq_len(e$n), , drop = FALSE]
    times <- c(0, m[, 1L])
    span <- diff(times)
    end <- times[length(times)]
    over <- function(v) if (end > 0) sum(v[-length(v)] * span) / end else NA_real_
    using <- c(0, m[, 2L])
    in_use <- over(using)
    units <- over(c(e$units, m[, 4L]))
    queue <- c(0, m[, 3L])
    data.frame(strategy = e$strategy, resource = e$name, units = e$units,
               mean_in_use = in_use, max_in_use = max(using),
               utilization = if (isTRUE(units > 0)) in_use / units else NA_real_,
               mean_queue = over(queue), max_queue = max(queue), queued = e$queued,
               mean_wait = if (length(e$waits)) mean(e$waits) else NA_real_,
               max_wait = if (length(e$waits)) max(e$waits) else NA_real_,
               end = end, stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows)
  out <- out[order(match(out$strategy, strategies), out$resource), , drop = FALSE]
  rownames(out) <- NULL
  out
}

# A base case's use of resources as a table to read, in the app and the
# report. Times are in years.
.pex_res_table <- function(r) {
  data.frame(Strategy = r$strategy, Resource = r$resource, Units = .pex_fmt(r$units, 0),
             `Mean in use` = .pex_fmt(r$mean_in_use, 1), `Most in use` = .pex_fmt(r$max_in_use, 0),
             `Share in use` = .pex_pct(r$utilization, certain = TRUE),
             `Mean queue` = .pex_fmt(r$mean_queue, 2), `Longest queue` = .pex_fmt(r$max_queue, 0),
             `Joined the queue` = .pex_fmt(r$queued, 0),
             `Mean wait (years)` = .pex_fmt(r$mean_wait, 3),
             `Longest wait (years)` = .pex_fmt(r$max_wait, 3), check.names = FALSE)
}

# What the table of resources shows, under it.
.pex_res_note <- paste(
  "Each strategy's patients share their own units. Use and queues are averaged over time,",
  "from the start to the resource's last change; the waits are those of the patients who",
  "got a unit after queuing, not of those still waiting at the end.")
