# Calibration (D101) ------------------------------------------------------------

#' Calibrate parameters to targets
#'
#' Looks for the values of one or more parameters at which the model's shares
#' of the cohort in states at given times best match observed values, the
#' targets: the values that minimize the weighted sum of squared differences
#' between the model's shares and the targets, with every other input at its
#' base-case value.
#'
#' Each target is the share of one strategy's cohort in one state at a time in
#' years, such as survival (1 minus the share in the dead state), the
#' prevalence of a state or the share free of progression. Between two cycle
#' boundaries the share is joined by a straight line, as in the survival
#' curves of [pex_survival_summary()], so a target at a boundary is compared
#' with the model's share there. The sum is
#' \deqn{\sum_i w_i (m_i - y_i)^2}{sum of w * (m - y)^2}
#' with \eqn{m_i} the model's share, \eqn{y_i} the target and \eqn{w_i} its
#' weight: a weight of 1 / SE^2 gives a chi-squared measure of fit,
#' 1 / target^2 compares relative differences, and 0 leaves a target out.
#'
#' The search uses [stats::optim()] with its default settings, as heemod's
#' `calibrate_model()` does: Nelder-Mead (the default with two or more
#' parameters), BFGS, L-BFGS-B (which keeps within the bounds) or, for one
#' parameter, Brent's method (the default then), which searches between the
#' bounds. A step outside the bounds, to a value that the parameter's
#' distribution does not allow (such as a beta value outside 0 to 1) or to
#' values at which the model cannot run (such as a probability above 1) is
#' infeasible: its sum is infinite, and Nelder-Mead moves away from it.
#' Brent's method needs every value between the bounds to be feasible, and
#' warns when it meets one that is not. The model must run at each start.
#' Only the strategies with targets are run. `optim()` takes steps of the
#' same size for every parameter, so parameters of very different sizes may
#' need `control = list(parscale = ...)`.
#'
#' Several starts show whether the targets identify the parameters: when
#' searches from different starts reach different values with about the same
#' sum, they do not, and the decision may depend on which values are used.
#' The calibrated parameters keep their distributions and DSA ranges, so the
#' PSA does not include the uncertainty of the calibration.
#'
#' @param model A Markov or partitioned survival `pex_model`.
#' @param parameters Names of the parameters to calibrate.
#' @param targets A data frame with a row per target: `strategy`, `state`,
#'   `time` (years, within the time horizon), `share` (from 0 to 1) and
#'   optionally `weight` (at least 0; 1 when missing).
#' @param start Where each search starts: by default the base-case values; a
#'   numeric vector named by the parameters or in their order; or a data
#'   frame or matrix with a row per start and a column per parameter. Brent's
#'   method searches the whole range between the bounds, so it takes one
#'   start at most, which only gives the shares at the start.
#' @param lower,upper Bounds of the parameters, named by the parameters or in
#'   their order. By default there are none, and for Brent's method they are
#'   the lower and the higher of the parameter's DSA low and high values.
#' @param method `"Nelder-Mead"`, `"BFGS"`, `"L-BFGS-B"` or `"Brent"`; by
#'   default Brent for one parameter and Nelder-Mead for more. BFGS takes no
#'   bounds.
#' @param control A list of settings for [stats::optim()], such as `maxit`,
#'   `reltol` or `parscale`.
#'
#' @return An object of class `pex_calibration`: a list with
#'   * `model`: the model with the calibrated values as base-case values;
#'   * `method`;
#'   * `parameters`: a data frame with `name`, `lower`, `upper`, `start` and
#'     `calibrated`;
#'   * `targets`: the targets with their `weight` and the model's shares at
#'     the start, `start`, and at the calibrated values, `calibrated`;
#'   * `start_values` and `values`: matrices with a row per search and a
#'     column per parameter, where each search started and the values it
#'     reached;
#'   * `searches`: a data frame with a row per search: `sum_of_squares`,
#'     `convergence` (the code of [stats::optim()], 0 when it converged),
#'     `message`, `evaluations` (the sets of values tried) and `infeasible`
#'     (the infeasible ones);
#'   * `best`: the search with the lowest sum, whose start and values
#'     `parameters`, `targets` and `model` show.
#' @references Vanni T, Karnon J, Madan J, et al. Calibrating models in
#'   economic evaluation: a seven-step approach. Pharmacoeconomics.
#'   2011;29(1):35-49.
#'
#'   Alarid-Escudero F, MacLehose RF, Peralta Y, Kuntz KM, Enns EA.
#'   Nonidentifiability in model calibration and implications for medical
#'   decision making. Med Decis Making. 2018;38(7):810-821.
#' @seealso [pex_threshold()] for the value of one parameter at which the
#'   decision changes.
#' @export
#'
#' @examples
#' # The hip replacement model with 2.5 and 0.8 of every 1,000 people in
#' # revision surgery after 19 years: the log Weibull shape of the revision
#' # hazard and the log relative risk of revision with the new prosthesis
#' targets <- data.frame(strategy = c("Standard", "NP1"), state = "RevisionTHR",
#'                       time = 19, share = c(2.5, 0.8) / 1000)
#' cal <- pex_calibrate(pex_example("thr"), c("lngamma", "lnrrNP1"), targets)
#' cal
pex_calibrate <- function(model, parameters, targets, start = NULL, lower = NULL,
                          upper = NULL, method = NULL, control = list()) {
  model <- .pex_read_model(model, "pex_calibrate")
  .pex_assert_cohort(model, "pex_calibrate",
                     "it runs the model many times, which is slow for a simulation")
  fn <- "pex_calibrate(): "
  p <- model$parameters
  if (!is.character(parameters) || length(parameters) == 0L || anyNA(parameters) ||
      !all(nzchar(parameters))) {
    stop(fn, "'parameters' must name at least one parameter.", call. = FALSE)
  }
  repeated <- parameters[duplicated(parameters)]
  if (length(repeated) > 0L) {
    stop(fn, .pex_q(repeated[1L]), " is named more than once in 'parameters'.", call. = FALSE)
  }
  unknown <- parameters[!parameters %in% p$name]
  if (length(unknown) > 0L) {
    if (unknown[1L] %in% model$calculations$name) {
      stop(fn, .pex_q(unknown[1L]), " is a calculation: calibrate the parameters it uses.",
           call. = FALSE)
    }
    stop(fn, .pex_q(unknown[1L]), " is not a parameter of the model.", call. = FALSE)
  }
  n_par <- length(parameters)
  j <- match(parameters, p$name)

  methods <- c("Nelder-Mead", "BFGS", "L-BFGS-B", "Brent")
  method <- method %||% if (n_par == 1L) "Brent" else "Nelder-Mead"
  if (!is.character(method) || length(method) != 1L || !method %in% methods) {
    stop(fn, "'method' must be one of Nelder-Mead, BFGS, L-BFGS-B and Brent.", call. = FALSE)
  }
  brent <- method == "Brent"
  if (brent && n_par > 1L) {
    stop(fn, "Brent's method is for one parameter; use Nelder-Mead, BFGS or L-BFGS-B.",
         call. = FALSE)
  }
  lower <- .pex_by_parameter(lower, parameters,
                             if (brent) pmin(p$dsa_low[j], p$dsa_high[j]) else -Inf, "lower")
  upper <- .pex_by_parameter(upper, parameters,
                             if (brent) pmax(p$dsa_low[j], p$dsa_high[j]) else Inf, "upper")
  if (brent && !all(is.finite(c(lower, upper)))) {
    stop(fn, "Brent's method needs a lower and an upper bound: give 'lower' and 'upper', ",
         "or the DSA low and high values of ", .pex_q(parameters), ".", call. = FALSE)
  }
  if (method == "BFGS" && any(is.finite(c(lower, upper)))) {
    stop(fn, "BFGS takes no bounds; use L-BFGS-B or Nelder-Mead.", call. = FALSE)
  }
  crossed <- which(!(lower < upper))
  if (length(crossed) > 0L) {
    stop(fn, "the lower bound of ", .pex_q(parameters[crossed[1L]]),
         " must be below its upper bound.", call. = FALSE)
  }
  tg <- .pex_calibration_targets(targets, model)
  starts <- .pex_start_values(start, parameters, .pex_base_values(model)[parameters])
  if (brent && nrow(starts) > 1L) {
    stop(fn, "Brent's method searches between the bounds and takes one start at most.",
         call. = FALSE)
  }
  num <- function(x) .pex_num_label(x, 6)
  for (s in seq_len(nrow(starts))) {
    out <- which(starts[s, ] < lower | starts[s, ] > upper)
    if (length(out) > 0L) {
      k <- out[1L]
      stop(fn, "start ", s, ": ", .pex_q(parameters[k]), " = ", num(starts[s, k]),
           " is outside its bounds (", num(lower[k]), " to ", num(upper[k]), ")",
           if (is.null(start)) ": give a 'start' within them", ".", call. = FALSE)
    }
  }
  .pex_stop_on_errors(.pex_check_and_run(model)$checks)

  # Only the strategies with targets are run; each strategy's trace is
  # computed on its own, so the others would not change them.
  prep <- .pex_prepare(model)
  run <- prep$strategies %in% tg$strategy
  prep$strategies <- prep$strategies[run]
  prep$strat <- prep$strat[run]
  prep$K <- sum(run)
  base <- .pex_base_values(model)
  # Each target's share joins the shares at two cycle boundaries, k0 and k1
  # (counted from 0), with the weight w1 on the later one; a time at a
  # boundary takes the share there.
  pos <- tg$time / prep$h
  k0 <- pmin(floor(pos + 1e-9), prep$N)
  w1 <- pos - k0
  w1[w1 < 1e-9] <- 0
  k1 <- pmin(k0 + 1, prep$N)
  si <- match(tg$strategy, prep$strategies)
  xi <- match(tg$state, prep$states)
  values_text <- function(x) paste0(parameters, " = ", num(x), collapse = ", ")
  fits <- function(x) .pex_value_fits(p[j, ], x)
  shares_at <- function(x) {
    pm <- matrix(base, 1L, length(base), dimnames = list(NULL, names(base)))
    pm[1L, parameters] <- x
    traces <- .pex_engine(prep, pm, run_labels = paste("calibration run with", values_text(x)),
                          keep_trace = TRUE)$traces
    vapply(seq_along(si), function(i) {
      tr <- traces[[si[i]]]
      (1 - w1[i]) * tr[1L, k0[i] + 1L, xi[i]] + w1[i] * tr[1L, k1[i] + 1L, xi[i]]
    }, numeric(1))
  }
  # The shares at feasible values: within the bounds, allowed by the
  # parameters' distributions and with a model that runs; otherwise NULL,
  # with the model's last error kept for the message of a failed search.
  last_error <- NULL
  feasible_shares <- function(x) {
    if (!all(fits(x)) || !all(x >= lower & x <= upper)) return(NULL)
    m <- tryCatch(shares_at(x), error = function(e) {
      last_error <<- conditionMessage(e)
      NULL
    })
    if (is.null(m) || !all(is.finite(m))) NULL else m
  }
  # optimize(), behind Brent's method, turns an infinite sum into the largest
  # number with a warning each time; the sum is given as that number.
  infinite <- if (brent) .Machine$double.xmax else Inf

  search <- function(s) {
    x0 <- starts[s, ]
    bad <- which(!fits(x0))
    if (length(bad) > 0L) {
      k <- bad[1L]
      stop(fn, "start ", s, ": ", .pex_q(parameters[k]), " = ", num(x0[k]),
           " is not a value its ", p$dist[j[k]], " distribution allows.", call. = FALSE)
    }
    at_start <- tryCatch(shares_at(x0), error = function(e) {
      stop(fn, "the model cannot run at start ", s, " (", values_text(x0), "): ",
           conditionMessage(e), call. = FALSE)
    })
    if (!all(is.finite(at_start))) {
      stop(fn, "the model's shares are not numbers at start ", s, " (", values_text(x0), ").",
           call. = FALSE)
    }
    evaluations <- 0L
    infeasible <- 0L
    last_error <<- NULL
    objective <- function(x) {
      evaluations <<- evaluations + 1L
      m <- feasible_shares(x)
      if (is.null(m)) {
        infeasible <<- infeasible + 1L
        return(infinite)
      }
      sum(tg$weight * (m - tg$share)^2)
    }
    res <- tryCatch({
      if (brent || method == "L-BFGS-B") {
        stats::optim(x0, objective, method = method, lower = lower, upper = upper,
                     control = control)
      } else {
        stats::optim(x0, objective, method = method, control = control)
      }
    }, error = \(e) e)
    failed <- inherits(res, "error")
    note <- if (failed) {
      paste0(conditionMessage(res),
             if (!is.null(last_error)) paste0(" (the model: ", last_error, ")"))
    } else if (!isTRUE(res$value < infinite)) {
      failed <- TRUE
      paste0("it ended at infeasible values (", values_text(res$par), ")")
    } else {
      res$message %||% NA_character_
    }
    list(values = if (failed) rep(NA_real_, n_par) else unname(res$par),
         sum = if (failed) NA_real_ else res$value,
         convergence = if (failed) NA_integer_ else as.integer(res$convergence),
         message = note, evaluations = evaluations, infeasible = infeasible,
         at_start = at_start)
  }
  found <- lapply(seq_len(nrow(starts)), search)

  sums <- vapply(found, `[[`, numeric(1), "sum")
  convergence <- vapply(found, `[[`, integer(1), "convergence")
  messages <- vapply(found, `[[`, character(1), "message")
  label <- function(s) if (nrow(starts) > 1L) paste("search", s) else "the search"
  brent_note <- if (brent) {
    paste0("; Brent's method needs every value between the bounds to be feasible (within ",
           "the parameter's distribution, with a model that runs), so narrow the bounds")
  }
  if (!any(is.finite(sums))) {
    stop(fn, "no search could finish: ", paste(unique(messages), collapse = "; "), brent_note,
         ".", call. = FALSE)
  }
  for (s in which(!is.finite(sums))) {
    warning(fn, label(s), " could not finish: ", messages[s], call. = FALSE)
  }
  for (s in which(!is.na(convergence) & convergence != 0L)) {
    warning(fn, label(s), " did not converge: ",
            .pex_convergence_text(convergence[s], messages[s]), ".", call. = FALSE)
  }
  if (brent && found[[1L]]$infeasible > 0L) {
    warning(fn, "Brent's method met infeasible values in ", found[[1L]]$infeasible, " of ",
            found[[1L]]$evaluations, " evaluations and may have missed the best fit",
            brent_note, ".", call. = FALSE)
  }
  best <- which.min(sums)
  values <- do.call(rbind, lapply(found, `[[`, "values"))
  colnames(values) <- parameters
  v <- values[best, ]
  near <- function(b) is.finite(b) & abs(v - b) <= 1e-4 * pmax(1, abs(b))
  for (k in which(near(lower) | near(upper))) {
    side <- if (near(lower)[k]) "lower" else "upper"
    bound <- if (side == "lower") lower[k] else upper[k]
    warning(fn, "the calibrated value of ", .pex_q(parameters[k]), " (", num(v[k]),
            ") is at or near its ", side, " bound (", num(bound),
            "): the best fit may lie beyond it.", call. = FALSE)
  }
  # The same for the edge of the feasible values, such as a beta value close
  # to 0 or a probability close to 1.
  step <- 1e-4 * pmax(1, abs(v))
  for (k in which(!(near(lower) | near(upper)))) {
    below <- above <- v
    below[k] <- v[k] - step[k]
    above[k] <- v[k] + step[k]
    if (is.null(feasible_shares(below)) || is.null(feasible_shares(above))) {
      warning(fn, "the calibrated value of ", .pex_q(parameters[k]), " (", num(v[k]),
              ") is at or near the edge of the feasible values (those allowed by the ",
              "parameter's distribution, with a model that runs): the best fit may lie ",
              "beyond them.", call. = FALSE)
    }
  }

  calibrated <- model
  calibrated$parameters$value[j] <- unname(v)
  structure(list(
    model = calibrated,
    method = method,
    parameters = data.frame(name = parameters, lower = lower, upper = upper,
                            start = unname(starts[best, ]), calibrated = unname(v),
                            stringsAsFactors = FALSE),
    targets = data.frame(tg, start = found[[best]]$at_start, calibrated = shares_at(v),
                         stringsAsFactors = FALSE),
    start_values = starts,
    values = values,
    searches = data.frame(sum_of_squares = sums, convergence = convergence,
                          message = messages,
                          evaluations = vapply(found, `[[`, integer(1), "evaluations"),
                          infeasible = vapply(found, `[[`, integer(1), "infeasible"),
                          stringsAsFactors = FALSE),
    best = best
  ), class = "pex_calibration")
}

# A value per parameter from NULL (the default), a vector in the order of the
# parameters or a vector named by some of them.
.pex_by_parameter <- function(x, parameters, default, what) {
  out <- rep_len(as.numeric(default), length(parameters))
  if (is.null(x)) return(out)
  named <- !is.null(names(x))
  ok <- is.numeric(x) && !anyNA(x) &&
    (if (named) all(names(x) %in% parameters) && !anyDuplicated(names(x))
     else length(x) == length(parameters))
  if (!ok) {
    stop("pex_calibrate(): '", what, "' must have one value per parameter, or be named by ",
         "the parameters.", call. = FALSE)
  }
  if (named) out[match(names(x), parameters)] <- x else out[] <- x
  out
}

# The starts as a matrix with a row per start and a column per parameter.
.pex_start_values <- function(start, parameters, default) {
  fn <- "pex_calibrate(): "
  n <- length(parameters)
  if (is.null(start)) start <- default
  if (is.data.frame(start)) start <- as.matrix(start)
  if (is.matrix(start)) {
    cols <- colnames(start)
    if (is.null(cols) && ncol(start) == n) cols <- parameters
    if (!setequal(cols, parameters) || length(cols) != n) {
      stop(fn, "the columns of 'start' must be the parameters: ",
           paste(parameters, collapse = ", "), ".", call. = FALSE)
    }
    colnames(start) <- cols
    start <- start[, parameters, drop = FALSE]
  } else {
    if (!is.null(names(start))) {
      if (!setequal(names(start), parameters) || length(start) != n) {
        stop(fn, "the names of 'start' must be the parameters: ",
             paste(parameters, collapse = ", "), ".", call. = FALSE)
      }
      start <- start[parameters]
    } else if (length(start) != n) {
      stop(fn, "'start' must have one value per parameter.", call. = FALSE)
    }
    start <- matrix(start, 1L, n)
  }
  if (!is.numeric(start) || nrow(start) == 0L || !all(is.finite(start))) {
    stop(fn, "the start values must be finite numbers.", call. = FALSE)
  }
  dimnames(start) <- list(NULL, parameters)
  start
}

# The targets with a weight for each, or an error that names the rows that
# cannot be used.
.pex_calibration_targets <- function(targets, model) {
  fn <- "pex_calibrate(): "
  cols <- c("strategy", "state", "time", "share")
  if (!is.data.frame(targets) || !all(cols %in% names(targets)) || nrow(targets) == 0L) {
    stop(fn, "'targets' must be a data frame with the columns strategy, state, time and ",
         "share (and weight), and a row per target.", call. = FALSE)
  }
  number <- function(x, name) {
    if (is.numeric(x) || all(is.na(x))) return(as.numeric(x))
    stop(fn, "the column ", name, " of 'targets' must hold numbers.", call. = FALSE)
  }
  strategy <- as.character(targets$strategy)
  state <- as.character(targets$state)
  time <- number(targets$time, "time")
  share <- number(targets$share, "share")
  weight <- if (is.null(targets$weight)) rep(1, nrow(targets)) else number(targets$weight, "weight")
  s <- model$settings
  horizon <- s$n_cycles * s$cycle_length
  missing_text <- function(x) is.na(x) | !nzchar(x)
  problems <- cbind(
    ifelse(missing_text(strategy), "the strategy is missing",
           ifelse(strategy %in% model$strategies$name, NA_character_,
                  paste0(.pex_q(strategy), " is not a strategy of the model"))),
    ifelse(missing_text(state), "the state is missing",
           ifelse(state %in% model$states$name, NA_character_,
                  paste0(.pex_q(state), " is not a state of the model"))),
    ifelse(is.na(time), "the time is missing",
           ifelse(time < 0, "the time cannot be negative",
                  ifelse(time > horizon * (1 + 1e-12),
                         paste0("the time is after the time horizon (",
                                format(signif(horizon, 6)), " years)"),
                         NA_character_))),
    ifelse(is.na(share), "the share is missing",
           ifelse(share >= 0 & share <= 1, NA_character_,
                  paste0("the share must be between 0 and 1",
                         ifelse(share > 1 & share <= 100, " (0.85 for 85%)", "")))),
    ifelse(is.finite(weight) & weight >= 0, NA_character_,
           "the weight must be a number of at least 0"))
  problem <- apply(problems, 1L, function(x) {
    if (all(is.na(x))) NA_character_ else paste(x[!is.na(x)], collapse = "; ")
  })
  groups <- .pex_row_groups(problem)
  .pex_stop_on_problems(vapply(groups, \(g) paste0(g$item, ": ", g$problem), ""),
                        paste0(fn, "the targets cannot be used"))
  if (!any(weight > 0)) {
    stop(fn, "at least one target must have a weight above 0.", call. = FALSE)
  }
  data.frame(strategy = strategy, state = state, time = time, share = share,
             weight = weight, stringsAsFactors = FALSE)
}

# TRUE where a value can be its parameter's base value: the checks of
# .pex_check_parameters() that depend on the value and stop the model (a beta
# value strictly between 0 and 1 with SE^2 below v (1 - v), a gamma or
# lognormal value above 0, a triangular mode from min to max).
.pex_value_fits <- function(p, x) {
  ok <- is.finite(x)
  beta <- p$dist == "beta"
  ok[beta] <- ok[beta] & x[beta] > 0 & x[beta] < 1 & p$se[beta]^2 < x[beta] * (1 - x[beta])
  positive <- p$dist %in% c("gamma", "lognormal")
  ok[positive] <- ok[positive] & x[positive] > 0
  tri <- p$dist == "triangular"
  ok[tri] <- ok[tri] & x[tri] >= p$min[tri] & x[tri] <= p$max[tri]
  ok
}

# Why stats::optim() stopped without converging.
.pex_convergence_text <- function(code, message) {
  detail <- if (is.na(message)) "" else paste0(": ", message)
  switch(as.character(code),
         "1" = "the iteration limit was reached (raise control$maxit)",
         "10" = "the Nelder-Mead simplex degenerated",
         "51" = paste0("L-BFGS-B warned", detail),
         "52" = paste0("L-BFGS-B stopped", detail),
         paste0("stats::optim() returned code ", code, detail))
}

#' @export
print.pex_calibration <- function(x, ...) {
  num <- function(v) .pex_num_label(v, 6)
  plural <- function(n, word) paste0(n, " ", word, if (n != 1L) "s")
  cat("Calibration of ", plural(nrow(x$parameters), "parameter"), " to ",
      plural(nrow(x$targets), "target"), " (", x$method, ")\n\n", sep = "")
  p <- x$parameters
  pars <- data.frame(Parameter = p$name, Start = num(p$start), Calibrated = num(p$calibrated))
  if (any(is.finite(c(p$lower, p$upper)))) {
    pars$Lower <- num(p$lower)
    pars$Upper <- num(p$upper)
  }
  print(pars, row.names = FALSE, right = FALSE)
  tg <- x$targets
  years <- ifelse(tg$time == 1, " year", " years")
  targets <- data.frame(Target = paste0(tg$strategy, ", ", tg$state, " at ", num(tg$time), years),
                        Share = num(tg$share), Start = num(tg$start),
                        Calibrated = num(tg$calibrated))
  if (any(tg$weight != 1)) targets$Weight <- num(tg$weight)
  cat("\n")
  print(targets, row.names = FALSE, right = FALSE)
  sr <- x$searches[x$best, ]
  status <- if (is.na(sr$convergence) || sr$convergence != 0L) "did not converge" else "converged"
  cat("\nSum of squared differences: ", format(signif(sr$sum_of_squares, 3)), "; ", status,
      " after ", plural(sr$evaluations, "evaluation"),
      if (sr$infeasible > 0L) paste0(" (", sr$infeasible, " infeasible)"), "\n", sep = "")
  if (nrow(x$searches) > 1L) {
    searches <- data.frame(Search = seq_len(nrow(x$searches)), check.names = FALSE)
    for (k in seq_len(ncol(x$values))) searches[[colnames(x$values)[k]]] <- num(x$values[, k])
    searches[["Sum of squares"]] <- format(signif(x$searches$sum_of_squares, 3))
    searches$Converged <- ifelse(!is.na(x$searches$convergence) & x$searches$convergence == 0L,
                                 "yes", "no")
    searches$Search <- paste0(searches$Search, ifelse(searches$Search == x$best, " (best)", ""))
    cat("\n")
    print(searches, row.names = FALSE, right = FALSE)
  }
  invisible(x)
}
