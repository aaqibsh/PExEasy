# PExEasy multi-state fits (item 138) ------------------------------------------
#
# Every move of multi-state data, in the long form of the mstate package (a
# row per person and move they could make from the state they are in), fitted
# with pex_fit_survival(), and the Markov cohort model the fitted moves make.

#' Fit the moves of multi-state data
#'
#' Fits a survival curve to every move between states of multi-state data,
#' whatever their structure (item 138): illness-death models, models with
#' recovery, several stages of progression. The data take the long form of
#' the mstate package (`msprep()`) and of flexsurv's multi-state models: a row
#' per person and move they could make from the state they are in, with the
#' time they entered the state (`start`), the time they left it or were
#' censored (`stop`), and whether they made this move then (`status` 1) or
#' not (0, they made another move or were censored). Each move is fitted with
#' [pex_fit_survival()], the other ways out of the state counted as censoring
#' (cause-specific hazards), and [pex_multistate_model()] builds the cohort
#' model of the fitted moves.
#'
#' @param data A data frame in the long form above.
#' @param from,to,start,stop,status The names of the columns of the state the
#'   row is in, the state of the move, the times of entering and leaving the
#'   state (in `unit`, from the start of the study) and whether the move was
#'   made (1 or `TRUE`) or not (0 or `FALSE`).
#' @param distributions The distributions to fit to each move, as in
#'   [pex_fit_survival()].
#' @param clock `"reset"` to fit each move on the time since entering its
#'   state (a semi-Markov, or clock-reset, model: the model's formulas use
#'   `time_in_state`), or `"forward"` to fit it on the time since the start,
#'   each person counted from their entry into the state (a Markov, or
#'   clock-forward, model, with delayed entry: the formulas use `time`).
#' @param group Optional name of a column of groups, such as the arms of a
#'   trial, which become the model's strategies.
#' @param states Optional names of the states: a character vector named by
#'   the states as the data give them (such as `c("1" = "Well", "2" = "Ill",
#'   "3" = "Dead")`), or one name per state in the sorted order of the data's
#'   states.
#' @param unit The unit of the times, as in [pex_fit_survival()].
#' @param ... Other arguments of [pex_fit_survival()], such as `weights`,
#'   `covariates` and `at`.
#'
#' @return A list of class `pex_multistate_fits`: `transitions`, a data frame
#'   of the moves (`name`, the curves' name; `from`, `to`, `rows`, `events`),
#'   `fits`, the fits of each move with events (named by `name`), `table`,
#'   each move's distributions with their log-likelihood, AIC and BIC, and
#'   `states`, the states' names.
#' @seealso [pex_multistate_model()], [pex_fit_survival()]
#' @export
#'
#' @examples
#' set.seed(1)
#' n <- 300
#' ill <- rexp(n, 0.3)
#' die <- rexp(n, 0.1)
#' cens <- runif(n, 2, 8)
#' first <- pmin(ill, die, cens)
#' after <- first + rexp(n, 0.4)
#' ms <- rbind(
#'   data.frame(id = 1:n, from = "Well", to = "Ill", start = 0, stop = first,
#'              status = as.numeric(first == ill)),
#'   data.frame(id = 1:n, from = "Well", to = "Dead", start = 0, stop = first,
#'              status = as.numeric(first == die)),
#'   data.frame(id = 1:n, from = "Ill", to = "Dead", start = first,
#'              stop = pmin(after, cens), status = as.numeric(after <= cens))[
#'                first == ill, ])
#' fits <- pex_fit_multistate(ms, "from", "to", "start", "stop", "status",
#'                            distributions = c("exponential", "weibull"))
#' fits
pex_fit_multistate <- function(data, from, to, start, stop, status,
                               distributions = .pex_mle_default, clock = "reset", group = NULL,
                               states = NULL, unit = "years", ...) {
  fn <- "pex_fit_multistate"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!is.data.frame(data)) refuse("'data' must be a data frame.")
  cols <- c(from = from, to = to, start = start, stop = stop, status = status)
  for (k in names(cols)) {
    v <- get(k)
    if (!is.character(v) || length(v) != 1L || is.na(v) || !v %in% names(data)) {
      refuse("'", k, "' must name a column of 'data'.")
    }
  }
  if (!is.character(clock) || length(clock) != 1L || !clock %in% c("reset", "forward")) {
    refuse("'clock' must be \"reset\" (the time since entering the state) or \"forward\" ",
           "(the time since the start).")
  }
  fr <- data[[from]]
  tt <- data[[to]]
  if (anyNA(fr) || anyNA(tt)) refuse("the states in ", .pex_q(from), " and ", .pex_q(to),
                                     " must not be missing.")
  t0 <- data[[start]]
  t1 <- data[[stop]]
  if (!is.numeric(t0) || !is.numeric(t1) || any(!is.finite(t0) | !is.finite(t1)) ||
      any(t0 < 0)) {
    refuse(.pex_q(start), " and ", .pex_q(stop), " must hold times, numbers of at least 0.")
  }
  bad <- which(t1 <= t0)
  if (length(bad) > 0L) {
    refuse("row ", bad[1L], ": the time of leaving the state (", format(t1[bad[1L]]), ") is not ",
           "after the time of entering it (", format(t0[bad[1L]]), ").")
  }
  st <- data[[status]]
  if (is.logical(st)) st <- as.numeric(st)
  if (!is.numeric(st) || anyNA(st) || any(st != 0 & st != 1)) {
    refuse(.pex_q(status), " must hold 1 (the move was made) or 0 (it was not).")
  }
  # The states' names: the data's codes, sorted, named by the user's names.
  codes <- sort(unique(c(as.character(fr), as.character(tt))))
  if (is.null(states)) {
    labels <- stats::setNames(codes, codes)
  } else {
    if (!is.character(states) || anyNA(states) || any(states == "")) {
      refuse("'states' must be the states' names.")
    }
    labels <- if (is.null(names(states))) {
      if (length(states) != length(codes)) {
        refuse("'states' gives ", length(states), " names, but the data have ", length(codes),
               " states (", paste(.pex_q(codes), collapse = ", "), ").")
      }
      stats::setNames(states, codes)
    } else {
      missing_codes <- setdiff(codes, names(states))
      if (length(missing_codes) > 0L) {
        refuse("'states' has no name for the state ", .pex_q(missing_codes[1L]), ".")
      }
      states[codes]
    }
    if (anyDuplicated(labels)) refuse("'states' gives two states the same name.")
  }
  fr <- unname(labels[as.character(fr)])
  tt <- unname(labels[as.character(tt)])
  if (any(fr == tt)) refuse("row ", which(fr == tt)[1L], " moves from a state to itself.")
  pairs <- unique(data.frame(from = fr, to = tt, stringsAsFactors = FALSE))
  rownames(pairs) <- NULL
  names_k <- make.unique(paste0("m_", .pex_ms_symbol(pairs$from), "_", .pex_ms_symbol(pairs$to)),
                         sep = "_")
  fits <- list()
  rows_k <- integer(nrow(pairs))
  events_k <- numeric(nrow(pairs))
  tables <- list()
  for (k in seq_len(nrow(pairs))) {
    rows <- which(fr == pairs$from[k] & tt == pairs$to[k])
    rows_k[k] <- length(rows)
    events_k[k] <- sum(st[rows])
    if (events_k[k] == 0) next
    d <- data[rows, , drop = FALSE]
    d$.pex_time <- if (clock == "reset") t1[rows] - t0[rows] else t1[rows]
    d$.pex_event <- st[rows]
    d$.pex_entry <- t0[rows]
    f <- pex_fit_survival(d, ".pex_time", ".pex_event", names_k[k], group = group,
                          distributions = distributions, unit = unit,
                          clock = if (clock == "reset") "time_in_state" else "time",
                          entry = if (clock == "forward" && any(t0[rows] > 0)) ".pex_entry",
                          ...)
    fits[[names_k[k]]] <- f
    tb <- attr(f, "table")
    tables[[length(tables) + 1L]] <- data.frame(transition = names_k[k], from = pairs$from[k],
                                                to = pairs$to[k], tb, stringsAsFactors = FALSE)
  }
  if (length(fits) == 0L) refuse("no move has an event, so no curve can be fitted.")
  transitions <- data.frame(name = names_k, from = pairs$from, to = pairs$to, rows = rows_k,
                            events = events_k, stringsAsFactors = FALSE)
  structure(list(transitions = transitions, fits = fits, table = do.call(rbind, tables),
                 states = unique(c(pairs$from, pairs$to))),
            class = "pex_multistate_fits", clock = clock, group = group, unit = unit)
}

# A state's name as part of a curve's name: lower case, runs of other
# characters as "_", at most 20 characters.
.pex_ms_symbol <- function(x) {
  s <- gsub("^_+|_+$", "", gsub("[^a-z0-9]+", "_", tolower(.pex_utf8(x))))
  s[s == ""] <- "state"
  substr(s, 1L, 20L)
}

# The converged distribution of lowest AIC of each move, by curve name.
.pex_ms_best <- function(fits) {
  tb <- fits$table[fits$table$converged, , drop = FALSE]
  vapply(names(fits$fits), function(nm) {
    rows <- tb[tb$transition == nm, , drop = FALSE]
    if (nrow(rows) == 0L) NA_character_ else rows$distribution[which.min(rows$aic)]
  }, "")
}

#' @export
print.pex_multistate_fits <- function(x, ...) {
  tr <- x$transitions
  best <- .pex_ms_best(x)
  aic <- vapply(tr$name, function(nm) {
    b <- best[nm]
    if (is.na(b)) return(NA_real_)
    x$table$aic[x$table$transition == nm & x$table$distribution == b]
  }, 1)
  shown <- data.frame(Move = paste(tr$from, "to", tr$to), Curve = tr$name, Rows = tr$rows,
                      Events = tr$events,
                      Best = ifelse(tr$events == 0, "(no events)",
                                    ifelse(is.na(best[tr$name]), "(none converged)",
                                           .pex_fit_labels[best[tr$name]])),
                      AIC = ifelse(is.na(aic), "", format(round(aic, 1), nsmall = 1)),
                      check.names = FALSE)
  cat("Moves of a multi-state model, clock ", attr(x, "clock"), " (",
      if (attr(x, "clock") == "reset") "time since entering the state" else
        "time since the start", ")\n", sep = "")
  print(shown, row.names = FALSE, right = FALSE)
  invisible(x)
}

#' @export
plot.pex_multistate_fits <- function(x, transition = 1L, ...) {
  nm <- names(x$fits)
  pick <- if (is.numeric(transition)) nm[transition] else transition
  if (length(pick) != 1L || is.na(pick) || !pick %in% nm) {
    stop("plot(): 'transition' must be one of the fitted moves: ",
         paste(.pex_q(nm), collapse = ", "), ".", call. = FALSE)
  }
  graphics::plot(x$fits[[pick]], ...)
}

#' A cohort model from fitted multi-state moves
#'
#' Builds the Markov cohort model of the moves that [pex_fit_multistate()]
#' fitted (item 138): its states are the data's, each move's probability in a
#' cycle comes from its curve, the ways out of a state compete within each
#' cycle ([competing_prob()]), and the curves' parameters, correlations and
#' distributions come with them ([pex_add_survival_fit()]), so that the
#' model's DSA and PSA vary them. Every alive state has a utility of 1, so
#' that QALYs are life years; add costs and utilities to make it a model of
#' cost-effectiveness. A semi-Markov model (clock `"reset"`) tracks the time
#' in each state with tunnel states.
#'
#' @param fits The result of [pex_fit_multistate()].
#' @param distributions The distribution of each move: `NULL` for each move's
#'   converged distribution of lowest AIC, one distribution for every move, or
#'   a character vector named by the moves' curve names (`fits$transitions$name`),
#'   the others taking the lowest AIC.
#' @param initial The state everyone starts in (the first state of the data
#'   by default), or the shares that start in each state, a numeric vector
#'   named by the states.
#' @param dead The states that are death, whose time counts towards no life
#'   years: by default every state with no way out.
#' @param cycle_length,n_cycles The model's cycle length in years and number
#'   of cycles.
#' @param name The model's name.
#'
#' @return A Markov model, with the attribute `fits`, the curve of each move.
#' @seealso [pex_fit_multistate()]
#' @export
#'
#' @examples
#' set.seed(1)
#' n <- 300
#' ill <- rexp(n, 0.3)
#' die <- rexp(n, 0.1)
#' cens <- runif(n, 2, 8)
#' first <- pmin(ill, die, cens)
#' after <- first + rexp(n, 0.4)
#' ms <- rbind(
#'   data.frame(from = "Well", to = "Ill", start = 0, stop = first,
#'              status = as.numeric(first == ill)),
#'   data.frame(from = "Well", to = "Dead", start = 0, stop = first,
#'              status = as.numeric(first == die)),
#'   data.frame(from = "Ill", to = "Dead", start = first,
#'              stop = pmin(after, cens), status = as.numeric(after <= cens))[
#'                first == ill, ])
#' fits <- pex_fit_multistate(ms, "from", "to", "start", "stop", "status",
#'                            distributions = c("exponential", "weibull"))
#' model <- pex_multistate_model(fits, n_cycles = 120)
#' pex_run(model)$summary
pex_multistate_model <- function(fits, distributions = NULL, initial = NULL, dead = NULL,
                                 cycle_length = 1 / 12, n_cycles = 240L,
                                 name = "Multi-state model") {
  fn <- "pex_multistate_model"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!inherits(fits, "pex_multistate_fits")) refuse("'fits' must come from pex_fit_multistate().")
  tr <- fits$transitions[fits$transitions$events > 0, , drop = FALSE]
  best <- .pex_ms_best(fits)
  chosen <- best[tr$name]
  if (!is.null(distributions)) {
    if (!is.character(distributions) || anyNA(distributions)) {
      refuse("'distributions' must name distributions.")
    }
    if (is.null(names(distributions))) {
      if (length(distributions) != 1L) {
        refuse("give one distribution for every move, or name each by its move's curve name.")
      }
      chosen[] <- distributions
    } else {
      unknown <- setdiff(names(distributions), tr$name)
      if (length(unknown) > 0L) {
        refuse(.pex_q(unknown[1L]), " is not a fitted move: they are ",
               paste(.pex_q(tr$name), collapse = ", "), ".")
      }
      chosen[names(distributions)] <- distributions
    }
  }
  curves <- lapply(seq_len(nrow(tr)), function(k) {
    curve <- if (is.na(chosen[k])) NULL else fits$fits[[tr$name[k]]][[chosen[k]]]
    if (is.null(curve)) {
      refuse("the move from ", .pex_q(tr$from[k]), " to ", .pex_q(tr$to[k]), " has no ",
             if (is.na(chosen[k])) "converged curve" else
               paste0("converged ", .pex_q(chosen[k]), " curve"), ".")
    }
    curve
  })
  names(curves) <- tr$name
  group <- attr(fits, "group")
  groups <- if (is.null(group)) "All" else {
    unique(unlist(lapply(curves, \(cv) as.character(cv$formulas[[group]]))))
  }
  prob <- function(k, g) {
    f <- curves[[k]]$formulas
    if (is.null(group)) return(f$probability[1L])
    p <- f$probability[as.character(f[[group]]) == g]
    if (length(p) == 0L) {
      refuse("the move from ", .pex_q(tr$from[k]), " to ", .pex_q(tr$to[k]), " has no data in ",
             "the group ", .pex_q(g), ".")
    }
    p
  }
  states <- fits$states
  exits <- lapply(states, \(s) which(tr$from == s))
  if (is.null(dead)) {
    dead <- states[lengths(exits) == 0L]
  } else if (!is.character(dead) || !all(dead %in% states)) {
    refuse("'dead' must name states of the model: ", paste(.pex_q(states), collapse = ", "), ".")
  }
  share <- stats::setNames(numeric(length(states)), states)
  if (is.null(initial)) {
    share[1L] <- 1
  } else if (is.character(initial) && length(initial) == 1L && initial %in% states) {
    share[initial] <- 1
  } else if (is.numeric(initial) && !is.null(names(initial)) && all(names(initial) %in% states) &&
             all(is.finite(initial)) && all(initial >= 0) && abs(sum(initial) - 1) < 1e-9) {
    share[names(initial)] <- initial
  } else {
    refuse("'initial' must be a state's name or shares of the states that add up to 1.")
  }
  rows <- list()
  for (g in groups) {
    for (s in seq_along(states)) {
      out <- exits[[s]]
      if (length(out) == 0L) {
        rows[[length(rows) + 1L]] <- data.frame(strategy = g, from = states[s], to = states[s],
                                                expression = "1")
        next
      }
      p <- vapply(out, \(k) prob(k, g), "")
      expr <- if (length(out) == 1L) p else {
        vapply(seq_along(out), \(i) paste0("competing_prob(", paste(c(p[i], p[-i]),
                                                                     collapse = ", "), ")"), "")
      }
      rows[[length(rows) + 1L]] <- data.frame(strategy = g, from = states[s],
                                              to = c(tr$to[out], states[s]),
                                              expression = c(expr, "C"))
    }
  }
  alive <- setdiff(states, dead)
  m <- pex_model(
    name = name,
    strategies = data.frame(name = groups),
    states = data.frame(name = states, initial = unname(share), dead = states %in% dead),
    transitions = do.call(rbind, rows),
    state_values = if (length(alive) > 0L) {
      data.frame(strategy = "", state = alive, value = "utility", expression = "1")
    },
    settings = pex_settings(cycle_length = cycle_length, n_cycles = n_cycles,
                            discount_costs = 0, discount_effects = 0))
  for (cv in curves) m <- pex_add_survival_fit(m, cv)
  structure(m, fits = curves)
}

#' The data's state occupancy, and checks of a multi-state model against it
#'
#' `pex_aalen_johansen()` gives the Aalen-Johansen estimate of the share of
#' people in each state over time from multi-state data in the long form
#' (item 169), the nonparametric curve that a fitted multi-state model's
#' occupancy should follow, one per group with `group`.
#' `pex_check_multistate()` sets the occupancy of a model from
#' [pex_multistate_model()] beside it, state by state, and `plot()` draws
#' both. `pex_cumulative_incidence()` gives, from the fitted moves out of a
#' state, the chance of having left it by each way by each time since
#' entering it (the cumulative incidence of competing risks), with the chance
#' of still being in it.
#'
#' The Aalen-Johansen estimate starts from the shares of people entering each
#' state at time 0; at each time u at which moves happen, each move's share
#' is the number of people making it at u over the number in its state just
#' before u (entered before u and not left before), and the shares in the
#' states are multiplied by the identity plus the matrix of those shares. The
#' times are those of the data, since the start: it suits clock-forward fits,
#' and checks clock-reset ones roughly. Each person in a state is counted
#' once, from the rows of one of the moves out of it.
#'
#' The cumulative incidence of a way out k is the integral of S(u) dH_k(u),
#' with S the chance of having left by no way (the product of the fitted
#' survival of every way out, cause-specific hazards) and H_k = -log S_k the
#' way's cumulative hazard, on a grid of 2,000 steps (the midpoint rule).
#'
#' @param data,from,to,start,stop,status Multi-state data in the long form,
#'   as in [pex_fit_multistate()].
#' @param group Optional name of a column of groups.
#' @param model A model from [pex_multistate_model()] of the same states.
#' @param aj The result of `pex_aalen_johansen()`.
#' @param unit The unit of the data's times, as in [pex_fit_multistate()].
#' @param fits Fits from [pex_fit_multistate()].
#' @param state The state left, one of the fits' states.
#' @param times Times since entering the state, in the unit of the data.
#' @param row The row of each curve's formulas to use, such as the group.
#' @param x A result of `pex_check_multistate()`.
#' @param ... Not used.
#'
#' @return `pex_aalen_johansen()`: a data frame of class
#'   `pex_aalen_johansen` with the group (if any), `time` and a column per
#'   state. `pex_check_multistate()`: a data frame of class
#'   `pex_multistate_check` with `group`, `state`, `time` (years), `observed`,
#'   `model` and `difference`. `pex_cumulative_incidence()`: a data frame with
#'   `time`, `to` (each way out, and the state itself for staying) and
#'   `probability`.
#' @seealso [pex_fit_multistate()], [pex_multistate_model()]
#' @export
#'
#' @examples
#' set.seed(1)
#' n <- 300
#' ill <- rexp(n, 0.3)
#' die <- rexp(n, 0.1)
#' cens <- runif(n, 2, 8)
#' first <- pmin(ill, die, cens)
#' after <- first + rexp(n, 0.4)
#' ms <- rbind(
#'   data.frame(from = "Well", to = "Ill", start = 0, stop = first,
#'              status = as.numeric(first == ill)),
#'   data.frame(from = "Well", to = "Dead", start = 0, stop = first,
#'              status = as.numeric(first == die)),
#'   data.frame(from = "Ill", to = "Dead", start = first,
#'              stop = pmin(after, cens), status = as.numeric(after <= cens))[
#'                first == ill, ])
#' aj <- pex_aalen_johansen(ms, "from", "to", "start", "stop", "status")
#' tail(aj, 3)
#' fits <- pex_fit_multistate(ms, "from", "to", "start", "stop", "status",
#'                            distributions = "exponential", clock = "forward")
#' check <- pex_check_multistate(pex_multistate_model(fits), aj)
#' plot(check)
#' pex_cumulative_incidence(fits, "Well", times = c(1, 5))
pex_aalen_johansen <- function(data, from, to, start, stop, status, group = NULL) {
  fn <- "pex_aalen_johansen"
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!is.data.frame(data)) refuse("'data' must be a data frame.")
  for (nm in c(from, to, start, stop, status, group)) {
    if (!is.character(nm) || length(nm) != 1L || !nm %in% names(data)) {
      refuse("'data' has no column ", .pex_q(as.character(nm)[1L]), ".")
    }
  }
  fr <- as.character(data[[from]])
  tt <- as.character(data[[to]])
  t0 <- data[[start]]
  t1 <- data[[stop]]
  st <- as.numeric(data[[status]])
  if (anyNA(fr) || anyNA(tt) || !is.numeric(t0) || !is.numeric(t1) || anyNA(t0) || anyNA(t1) ||
      any(t1 < t0) || anyNA(st) || any(!st %in% 0:1)) {
    refuse("the data need states, times (leaving after entering) and statuses of 1 or 0 in ",
           "every row.")
  }
  states <- unique(c(fr, tt))
  groups <- if (is.null(group)) rep("", nrow(data)) else as.character(data[[group]])
  out <- lapply(unique(groups), function(g) {
    rows <- groups == g
    est <- .pex_aj(fr[rows], tt[rows], t0[rows], t1[rows], st[rows], states, fn)
    if (!is.null(group)) est <- cbind(stats::setNames(data.frame(g), group), est)
    est
  })
  structure(do.call(rbind, out), class = c("pex_aalen_johansen", "data.frame"),
            states = states, group = group)
}

# The Aalen-Johansen estimate of the shares in `states` at time 0 and at each
# time a move happens.
.pex_aj <- function(fr, tt, t0, t1, st, states, fn) {
  K <- length(states)
  fi <- match(fr, states)
  ti <- match(tt, states)
  # A person in a state once: the rows of the first move out of it.
  first_to <- tapply(tt, fr, function(x) sort(unique(x))[1L])
  one <- tt == first_to[fr]
  init <- tabulate(fi[one & t0 == 0], K)
  if (sum(init) == 0) stop(fn, "(): no one enters a state at time 0.", call. = FALSE)
  p <- init / sum(init)
  ev <- which(st == 1)
  times <- sort(unique(t1[ev]))
  res <- matrix(NA_real_, length(times) + 1L, K)
  res[1L, ] <- p
  for (k in seq_along(times)) {
    u <- times[k]
    at_risk <- tabulate(fi[one & t0 < u & t1 >= u], K)
    moves <- ev[t1[ev] == u]
    dA <- matrix(0, K, K)
    for (m in moves) dA[fi[m], ti[m]] <- dA[fi[m], ti[m]] + 1
    dA <- dA / pmax(at_risk, 1)
    diag(dA) <- -rowSums(dA)
    p <- p + drop(p %*% dA)
    res[k + 1L, ] <- p
  }
  colnames(res) <- states
  data.frame(time = c(0, times), res, check.names = FALSE)
}

#' @rdname pex_aalen_johansen
#' @export
pex_check_multistate <- function(model, aj, unit = "years") {
  fn <- "pex_check_multistate"
  model <- .pex_read_model(model, fn)
  if (!inherits(aj, "pex_aalen_johansen")) {
    stop(fn, "(): 'aj' must be the result of pex_aalen_johansen().", call. = FALSE)
  }
  if (!unit %in% names(.pex_unit_per_year)) {
    stop(fn, "(): 'unit' must be \"years\", \"months\", \"weeks\" or \"days\".", call. = FALSE)
  }
  states <- attr(aj, "states")
  missing <- setdiff(states, model$states$name)
  if (length(missing) > 0L) {
    stop(fn, "(): the model has no state ", .pex_q(missing[1L]), ".", call. = FALSE)
  }
  res <- pex_run(model)
  times <- .pex_cycle_times(model$settings)
  group <- attr(aj, "group")
  groups <- if (is.null(group)) "" else unique(as.character(aj[[group]]))
  out <- lapply(groups, function(g) {
    a <- if (is.null(group)) aj else aj[aj[[group]] == g, , drop = FALSE]
    strategy <- if (g %in% names(res$trace)) g else names(res$trace)[1L]
    tr <- res$trace[[strategy]]
    years <- a$time / .pex_unit_per_year[[unit]]
    keep <- years <= max(times)
    do.call(rbind, lapply(states, function(s) {
      fitted <- stats::approx(times, tr[, s], years[keep], rule = 2)$y
      data.frame(group = if (nzchar(g)) g else strategy, state = s, time = years[keep],
                 observed = a[[s]][keep], model = fitted,
                 difference = fitted - a[[s]][keep])
    }))
  })
  structure(do.call(rbind, out), class = c("pex_multistate_check", "data.frame"))
}

#' @rdname pex_aalen_johansen
#' @export
plot.pex_multistate_check <- function(x, ...) {
  states <- unique(x$state)
  groups <- unique(x$group)
  nc <- min(length(states), 3L)
  op <- graphics::par(mfrow = c(ceiling(length(states) / nc), nc), mar = c(4.2, 4.2, 2.5, 1),
                      oma = c(2.2, 0, 0, 0))
  on.exit(graphics::par(op))
  for (s in states) {
    .pex_frame(range(c(0, x$time)), c(0, 1), s, "Years", "Share in the state", ypct = TRUE)
    for (j in seq_along(groups)) {
      d <- x[x$state == s & x$group == groups[j], , drop = FALSE]
      graphics::lines(d$time, d$observed, type = "s", col = .pex_series_col(j), lwd = 1.5)
      graphics::lines(d$time, d$model, col = .pex_series_col(j), lty = 2, lwd = 2)
    }
  }
  graphics::par(fig = c(0, 1, 0, 1), oma = c(0, 0, 0, 0), mar = c(0, 0, 0, 0), new = TRUE)
  graphics::plot.new()
  labels <- c(paste(groups, "(data)"), paste(groups, "(model)"))
  .pex_legend(legend = labels, col = rep(.pex_series_col(seq_along(groups)), 2L),
              lty = rep(c(1, 2), each = length(groups)), lwd = 2,
              ncol = min(length(labels), 4L))
  invisible(x)
}

#' @rdname pex_aalen_johansen
#' @export
pex_cumulative_incidence <- function(fits, state, times, row = 1L) {
  fn <- "pex_cumulative_incidence"
  if (!inherits(fits, "pex_multistate_fits")) {
    stop(fn, "(): 'fits' must come from pex_fit_multistate().", call. = FALSE)
  }
  tr <- fits$transitions[fits$transitions$from == state & fits$transitions$events > 0, ,
                         drop = FALSE]
  if (nrow(tr) == 0L) {
    stop(fn, "(): no fitted move leaves ", .pex_q(as.character(state)[1L]), ".", call. = FALSE)
  }
  if (!is.numeric(times) || length(times) == 0L || any(!is.finite(times) | times < 0)) {
    stop(fn, "(): 'times' must be times of at least 0.", call. = FALSE)
  }
  best <- .pex_ms_best(fits)
  per_year <- .pex_unit_per_year[[attr(fits, "unit")]]
  grid <- seq(0, max(times), length.out = 2001L)
  years <- grid / per_year
  # Each way's cumulative hazard on the grid, from its curve of lowest AIC.
  H <- vapply(seq_len(nrow(tr)), function(k) {
    curve <- fits$fits[[tr$name[k]]][[best[[tr$name[k]]]]]
    s <- .pex_fit_survival_values(curve, min(row, nrow(curve$formulas)), years)
    -log(pmax(s, .Machine$double.xmin))
  }, numeric(length(grid)))
  H <- matrix(H, length(grid))
  stay <- exp(-rowSums(H))
  mid <- (stay[-1L] + stay[-length(stay)]) / 2
  inc <- apply(H, 2L, function(h) c(0, cumsum(mid * diff(h))))
  inc <- matrix(inc, length(grid))
  at <- vapply(times, \(t) which.min(abs(grid - t)), 1L)
  out <- do.call(rbind, c(lapply(seq_len(nrow(tr)), function(k) {
    data.frame(time = times, to = tr$to[k], probability = inc[at, k])
  }), list(data.frame(time = times, to = state, probability = stay[at]))))
  row.names(out) <- NULL
  out
}
