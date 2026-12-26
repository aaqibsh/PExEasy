# A simulation built from an event log (item 249) ---------------------------------

#' Build a simulation from an event log
#'
#' Builds a patient-level simulation from records of patient, activity and
#' time (item 249), as process mining does: each activity becomes an event;
#' after an activity, the next one is drawn with the chances seen in the log
#' (or the patient leaves, as those whose records end there did), and the
#' time to it is drawn from a distribution fitted to the times seen between
#' the two. The first activity is drawn with the shares that patients'
#' records begin with, at time 0. Visit records give Markov transitions in
#' [pex_multistate_data()]; this builds the simulation instead.
#'
#' The chances after each activity are a Dirichlet group whose counts are
#' those of the log (`dirichlet`), so the PSA varies them with the log's
#' size, and an exponential mean time has a gamma distribution with the
#' standard error of a mean of exponential times, mean / sqrt(n). Weibull
#' and lognormal times are fitted by maximum likelihood when a pair has at
#' least `min_n` times, all above 0, and are fixed; other pairs take the
#' exponential. Costs per activity are counted when it happens, and an
#' activity's utility holds until the next. Each activity's count is an
#' outcome in its own units (`n_<activity>`), to compare with the log.
#'
#' @param log A data frame with a row per record.
#' @param patient,activity,time The names of the columns of the patient, the
#'   activity and its time: a number of years, or a date, which is counted
#'   in years (365.25 days).
#' @param distribution The distribution of the times between activities:
#'   `"exponential"`, `"weibull"` or `"lognormal"`.
#' @param costs The cost of each activity, a named numeric vector, or `NULL`.
#' @param utilities The utility after each activity, a named numeric vector,
#'   or `NULL` for 1 (QALYs are then the years in the records' process).
#' @param min_n The fewest times of a pair for a Weibull or lognormal fit.
#' @param patients The simulation's patients in each strategy.
#' @param name The model's name.
#'
#' @return A `pex_model` of type `"des"` with one strategy, `"Observed"`, and
#'   the attribute `transitions`: each pair's `from`, `to` (blank: the
#'   patient leaves), `n`, `probability`, `distribution` and `mean_time`.
#' @export
#' @examples
#' set.seed(2)
#' n <- 60
#' log <- data.frame(patient = rep(seq_len(n), each = 3),
#'                   activity = rep(c("referral", "clinic", "surgery"), n),
#'                   time = c(t(cbind(0, rexp(n, 8), 0))))
#' log$time <- ave(log$time, log$patient, FUN = cumsum)
#' late <- log$activity == "surgery"
#' log$time[late] <- log$time[late] + rexp(n, 4)
#' m <- pex_simulation_from_log(log, costs = c(clinic = 150, surgery = 4000))
#' attr(m, "transitions")
pex_simulation_from_log <- function(log, patient = "patient", activity = "activity",
                                    time = "time",
                                    distribution = c("exponential", "weibull", "lognormal"),
                                    costs = NULL, utilities = NULL, min_n = 5L,
                                    patients = 1000L, name = "A simulation from an event log") {
  fn <- "pex_simulation_from_log(): "
  distribution <- match.arg(distribution)
  if (!is.data.frame(log) || nrow(log) < 2L) {
    stop(fn, "'log' must be a data frame with records.", call. = FALSE)
  }
  for (col in c(patient, activity, time)) {
    if (!is.character(col) || length(col) != 1L || !col %in% names(log)) {
      stop(fn, "the log has no column ", .pex_q(col), ".", call. = FALSE)
    }
  }
  when <- log[[time]]
  if (inherits(when, "Date") || inherits(when, "POSIXt")) {
    when <- as.numeric(as.Date(when)) / 365.25
  }
  if (!is.numeric(when) || anyNA(when) || !all(is.finite(when))) {
    stop(fn, "the times must be numbers of years or dates, with none missing.", call. = FALSE)
  }
  act <- trimws(as.character(log[[activity]]))
  if (anyNA(act) || !all(nzchar(act))) {
    stop(fn, "every record must have an activity.", call. = FALSE)
  }
  who <- as.character(log[[patient]])
  if (anyNA(who)) stop(fn, "every record must have a patient.", call. = FALSE)
  for (a in c("costs", "utilities")) {
    v <- get(a)
    if (!is.null(v) && (!is.numeric(v) || is.null(names(v)) || anyNA(v) ||
                        !all(names(v) %in% act))) {
      stop(fn, "'", a, "' must be numbers named by activities of the log.", call. = FALSE)
    }
  }
  if (!is.numeric(min_n) || length(min_n) != 1L || min_n < 2) {
    stop(fn, "'min_n' must be a number of at least 2.", call. = FALSE)
  }
  o <- order(who, when, seq_along(when))
  who <- who[o]
  act <- act[o]
  when <- when[o]
  acts <- unique(act)
  key <- stats::setNames(.pex_wizard_key(acts, "activity"), acts)
  first <- !duplicated(who)
  last <- !duplicated(who, fromLast = TRUE)
  nxt <- which(!last)
  pairs <- data.frame(from = act[nxt], to = act[nxt + 1L], gap = when[nxt + 1L] - when[nxt],
                      stringsAsFactors = FALSE)
  ends <- table(factor(act[last], levels = acts))
  starts <- table(factor(act[first], levels = acts))
  trans <- list()
  pars <- list()
  diri <- list()
  draw <- list()
  for (a in acts) {
    sub <- pairs[pairs$from == a, , drop = FALSE]
    tos <- unique(sub$to)
    total <- nrow(sub) + ends[[a]]
    for (b in tos) {
      gaps <- sub$gap[sub$to == b]
      pn <- paste0("p_", key[[a]], "_", key[[b]])
      fit <- .pex_log_fit(gaps, distribution, min_n)
      tag <- paste0(key[[a]], "_", key[[b]])
      trans[[length(trans) + 1L]] <- data.frame(
        from = a, to = b, n = length(gaps), probability = length(gaps) / total,
        distribution = fit$distribution, mean_time = mean(gaps), stringsAsFactors = FALSE)
      pars[[length(pars) + 1L]] <- data.frame(name = pn, value = length(gaps) / total,
                                              dist = "fixed", se = NA_real_, unit = "",
                                              description = paste("Chance of", b, "after", a))
      diri[[length(diri) + 1L]] <- data.frame(group = paste0("after_", key[[a]]), parameter = pn,
                                              count = length(gaps))
      fp <- .pex_log_fit_parameters(fit, tag, a, b, length(gaps))
      pars[[length(pars) + 1L]] <- fp$parameters
      draw[[tag]] <- fp$draw
    }
    if (ends[[a]] > 0) {
      trans[[length(trans) + 1L]] <- data.frame(
        from = a, to = "", n = as.integer(ends[[a]]), probability = ends[[a]] / total,
        distribution = "", mean_time = NA_real_, stringsAsFactors = FALSE)
      if (length(tos) > 0L) {
        pn <- paste0("p_", key[[a]], "_leave")
        pars[[length(pars) + 1L]] <- data.frame(name = pn, value = ends[[a]] / total,
                                                dist = "fixed", se = NA_real_, unit = "",
                                                description = paste("Chance of leaving after", a))
        diri[[length(diri) + 1L]] <- data.frame(group = paste0("after_", key[[a]]),
                                                parameter = pn, count = as.integer(ends[[a]]))
      }
    }
  }
  begun <- acts[starts > 0]
  for (a in begun) {
    pars[[length(pars) + 1L]] <- data.frame(
      name = paste0("p_start_", key[[a]]), value = starts[[a]] / sum(starts), dist = "fixed",
      se = NA_real_, unit = "", description = paste("Share whose records begin with", a))
    if (length(begun) > 1L) {
      diri[[length(diri) + 1L]] <- data.frame(group = "start", parameter = paste0("p_start_",
                                                                                 key[[a]]),
                                              count = as.integer(starts[[a]]))
    }
  }
  parameters <- do.call(rbind, pars)
  dirichlet <- do.call(rbind, diri)
  # A Dirichlet group needs two or more parameters.
  if (!is.null(dirichlet)) {
    many <- table(dirichlet$group)
    dirichlet <- dirichlet[dirichlet$group %in% names(many)[many > 1L], , drop = FALSE]
  }
  transitions <- do.call(rbind, trans)
  rows <- list()
  add <- function(event, action, target, expression, condition = "") {
    rows[[length(rows) + 1L]] <<- data.frame(event = event, action = action, target = target,
                                             expression = expression, condition = condition)
  }
  num <- \(v) format(v, digits = 15, scientific = FALSE, trim = TRUE)
  # The cumulative chances as formulas of the parameters, for one uniform u.
  choose <- function(event, u, names, targets, expressions, leave = NULL) {
    cum <- "0"
    for (k in seq_along(names)) {
      upto <- if (cum == "0") names[k] else paste(cum, "+", names[k])
      add(event, "schedule", targets[k], expressions[k],
          paste0(u, " >= ", if (cum == "0") "0" else paste0("(", cum, ")"), " & ", u, " < ",
                 if (k == length(names) && is.null(leave)) "2" else paste0("(", upto, ")")))
      cum <- upto
    }
    if (!is.null(leave)) add(event, "end", "", "", paste0(u, " >= (", cum, ")"))
  }
  choose("", "u_start", paste0("p_start_", key[begun]), key[begun], rep("0", length(begun)))
  for (a in acts) {
    tos <- transitions$to[transitions$from == a & nzchar(transitions$to)]
    leaves <- any(transitions$from == a & !nzchar(transitions$to))
    if (!is.null(costs) && a %in% names(costs)) add(key[[a]], "set", "c_event", num(costs[[a]]))
    if (!is.null(utilities) && a %in% names(utilities)) {
      add(key[[a]], "set", "u_now", num(utilities[[a]]))
    }
    add(key[[a]], "set", paste0("n_", key[[a]]), "1")
    if (length(tos) == 0L) {
      add(key[[a]], "end", "", "")
      next
    }
    add(key[[a]], "set", "u", "runif(1)")
    choose(key[[a]], "u", paste0("p_", key[[a]], "_", key[tos]), key[tos],
           paste0("time + ", vapply(paste0(key[[a]], "_", key[tos]), \(t) draw[[t]], "")),
           leave = if (leaves) TRUE)
  }
  reactions <- do.call(rbind, rows)
  count_items <- paste0("n_", key)
  items <- data.frame(
    name = c("u_start", "u", "c_event", "u_now", count_items),
    description = c("A uniform number for the first activity",
                    "A uniform number for the next activity", "Cost at the activity",
                    "Utility now", paste("Count of", acts)),
    level = c("patient", rep("patient_strategy", 3L + length(acts))),
    expression = c("runif(1)", "0", "0",
                   if (is.null(utilities)) "1" else "0", rep("0", length(acts))),
    output = FALSE)
  outcomes <- data.frame(
    variable = c("c_event", "u_now", count_items),
    kind = c("cost", "qaly", rep("other", length(acts))),
    accrual = c("instant", "ongoing", rep("instant", length(acts))),
    description = c("Costs of the activities", "QALYs", paste("Times", acts, "happened")))
  model <- pex_model(
    type = "des", name = name,
    settings = pex_settings(discount_costs = 0, discount_effects = 0, comparator = "Observed",
                            patients = as.integer(patients)),
    strategies = data.frame(name = "Observed", description = "As the event log"),
    parameters = parameters, dirichlet = dirichlet,
    items = items,
    events = data.frame(name = unname(key), description = acts),
    reactions = reactions, outcomes = outcomes)
  attr(model, "transitions") <- transitions
  model
}

# A distribution of times between two activities: Weibull or lognormal by
# maximum likelihood when there are enough times, all above 0, else the
# exponential (the mean).
.pex_log_fit <- function(gaps, distribution, min_n) {
  if (distribution != "exponential" && length(gaps) >= min_n && all(gaps > 0) &&
      stats::sd(gaps) > 0) {
    if (distribution == "lognormal") {
      lg <- log(gaps)
      n <- length(lg)
      return(list(distribution = "lognormal", meanlog = mean(lg),
                  sdlog = sqrt(sum((lg - mean(lg))^2) / n)))
    }
    nll <- function(p) {
      ll <- suppressWarnings(sum(stats::dweibull(gaps, exp(p[1L]), exp(p[2L]), log = TRUE)))
      if (is.finite(ll)) -ll else 1e100
    }
    o <- stats::optim(c(0, log(mean(gaps))), nll, method = "BFGS")
    if (o$convergence == 0L && all(is.finite(o$par))) {
      return(list(distribution = "weibull", shape = exp(o$par[1L]), scale = exp(o$par[2L])))
    }
  }
  list(distribution = "exponential", mean = mean(gaps))
}

# The parameters of a fitted distribution of times, and its draw as a
# formula of them.
.pex_log_fit_parameters <- function(fit, tag, a, b, n) {
  label <- paste("from", a, "to", b)
  row <- function(name, value, desc, dist = "fixed", se = NA_real_, unit = "") {
    data.frame(name = name, value = value, dist = dist, se = se, unit = unit,
               description = desc)
  }
  switch(fit$distribution,
    exponential = {
      nm <- paste0("mean_", tag)
      if (fit$mean > 0) {
        list(parameters = row(nm, fit$mean, paste("Mean years", label), "gamma",
                              fit$mean / sqrt(n), "years"),
             draw = paste0("rexp(1, 1 / ", nm, ")"))
      } else {
        # Every time seen was 0: the next activity at once.
        list(parameters = row(nm, 0, paste("Mean years", label), unit = "years"), draw = nm)
      }
    },
    weibull = list(
      parameters = rbind(row(paste0("shape_", tag), fit$shape, paste("Weibull shape", label)),
                         row(paste0("scale_", tag), fit$scale, paste("Weibull scale", label),
                             unit = "years")),
      draw = paste0("rweibull(1, shape_", tag, ", scale_", tag, ")")),
    lognormal = list(
      parameters = rbind(row(paste0("meanlog_", tag), fit$meanlog,
                             paste("Lognormal mean of log years", label)),
                         row(paste0("sdlog_", tag), fit$sdlog,
                             paste("Lognormal SD of log years", label))),
      draw = paste0("rlnorm(1, meanlog_", tag, ", sdlog_", tag, ")")))
}
