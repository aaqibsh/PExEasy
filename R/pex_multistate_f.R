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
