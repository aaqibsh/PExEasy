# A cohort model that hands its survivors to a simulation (item 247) ------------

#' Run a cohort model, then a simulation of those still alive
#'
#' A hybrid of a cohort and a patient-level simulation (item 247): the
#' Markov or partitioned survival model `cohort` runs until `at` years, and
#' each strategy's survivors then go on in the simulation `simulation`, each
#' simulated patient starting in a state drawn from the cohort's shares in
#' the living states at `at`. The simulation reads its patient's starting
#' state from the item `start_item`, which this function sets for each
#' strategy to a draw of the codes in `states` with the cohort's shares, so
#' the simulation must use that item to start its patients where they are
#' (in its reactions at the start, say).
#'
#' Each strategy's results add the cohort's until `at` and the simulation's
#' mean per patient times the share alive at `at`, discounted by
#' (1 + r)^-at for the years before the simulation starts (the simulation
#' discounts from its own start, continuously, so the shift is exact).
#' Undiscounted results add without the factor. Both models must have the
#' same strategies and discount rates, and `at` must end a cycle of the
#' cohort. The simulation runs once: each patient's starting state is drawn
#' from one uniform number (the new item `u_handover`), the same in every
#' strategy, so the strategies' patients differ only by their shares.
#'
#' @param cohort A `pex_model` of type `"markov"` or `"psm"`.
#' @param simulation A `pex_model` of type `"des"` with the same strategies.
#' @param at The years of the cohort before the simulation, a whole number of
#'   the cohort's cycles.
#' @param start_item The name of the simulation's item that holds the
#'   patient's starting state, as a number.
#' @param states The codes of the cohort's living states in the simulation:
#'   a named numeric vector, such as `c(Sick = 1, Sicker = 2)`. A living
#'   state with patients at `at` must have a code.
#'
#' @return A `pex_hybrid` object: `summary` (each strategy's `cost`, `qaly`,
#'   `ly` and their undiscounted values, with the cohort's and the
#'   simulation's parts and `alive`, the share alive at `at`), `shares` (each
#'   strategy's shares among the living states at `at`), `at`, and the runs:
#'   `cohort` and `simulation`.
#' @export
#' @examples
#' \donttest{
#' s <- pex_example("sick_sicker")
#' d <- pex_hybrid_example_sim()
#' h <- pex_hybrid(s, d, at = 10, start_item = "start",
#'                 states = c(Healthy = 0, Sick = 1, Sicker = 2))
#' h
#' }
pex_hybrid <- function(cohort, simulation, at, start_item, states) {
  fn <- "pex_hybrid(): "
  cohort <- .pex_read_model(cohort, "pex_hybrid")
  simulation <- .pex_read_model(simulation, "pex_hybrid")
  if (!cohort$type %in% c("markov", "psm")) {
    stop(fn, "'cohort' must be a Markov or partitioned survival model.", call. = FALSE)
  }
  if (!identical(simulation$type, "des")) {
    stop(fn, "'simulation' must be a patient-level simulation (type \"des\").", call. = FALSE)
  }
  strategies <- cohort$strategies$name
  if (!setequal(strategies, simulation$strategies$name)) {
    stop(fn, "the two models must have the same strategies.", call. = FALSE)
  }
  for (k in c("discount_costs", "discount_effects")) {
    a <- cohort$settings[[k]]
    b <- simulation$settings[[k]]
    if (!isTRUE(all.equal(a, b))) {
      stop(fn, "the two models must have the same discount rates (", k, ": ", a, " and ", b,
           ").", call. = FALSE)
    }
  }
  if (.pex_varying_cycles(cohort$settings)) {
    stop(fn, "the cohort's cycles must all have one length.", call. = FALSE)
  }
  h <- cohort$settings$cycle_length
  n <- cohort$settings$n_cycles
  if (!is.numeric(at) || length(at) != 1L || !is.finite(at) || at <= 0) {
    stop(fn, "'at' must be a number of years above 0.", call. = FALSE)
  }
  cycles <- at / h
  if (abs(cycles - round(cycles)) > 1e-8 || round(cycles) > n) {
    stop(fn, "'at' must be a whole number of the cohort's cycles (", format(h), " years), ",
         "within its time horizon.", call. = FALSE)
  }
  items <- simulation$items
  if (!is.character(start_item) || length(start_item) != 1L || !start_item %in% items$name) {
    stop(fn, "'start_item' must be an item of the simulation.", call. = FALSE)
  }
  alive <- cohort$states$name[!cohort$states$dead]
  if (!is.numeric(states) || is.null(names(states)) || anyNA(states) ||
      !all(is.finite(states)) || !all(names(states) %in% alive) || anyDuplicated(names(states))) {
    stop(fn, "'states' must give living states of the cohort a number each, such as ",
         "c(", alive[1L], " = 1).", call. = FALSE)
  }
  short <- cohort
  short$settings$n_cycles <- as.integer(round(cycles))
  first <- pex_run(short)
  rc <- cohort$settings$discount_costs
  re <- cohort$settings$discount_effects
  shift <- c(cost = (1 + rc)^(-at), qaly = (1 + re)^(-at), ly = (1 + re)^(-at))
  shares <- list()
  alive_at <- stats::setNames(numeric(length(strategies)), strategies)
  for (s in strategies) {
    tr <- first$trace[[s]]
    end <- tr[nrow(tr), ]
    alive_at[[s]] <- sum(end[alive])
    living <- end[alive]
    unmapped <- setdiff(names(living)[living > 1e-9], names(states))
    if (length(unmapped) > 0L) {
      stop(fn, "the cohort's state ", .pex_q(unmapped[1L]), " has patients at ", format(at),
           " years in ", .pex_q(s), " but no code in 'states'.", call. = FALSE)
    }
    p <- if (alive_at[[s]] > 0) living[names(states)] / alive_at[[s]] else
      rep(1 / length(states), length(states))
    shares[[s]] <- data.frame(strategy = s, state = names(states), share = unname(p))
  }
  sh <- do.call(rbind, shares)
  rownames(sh) <- NULL
  sim <- .pex_hybrid_run(simulation, start_item, states, sh)
  rows <- lapply(strategies, function(s) {
    part <- first$summary[first$summary$strategy == s, , drop = FALSE]
    sm <- sim$summary[sim$summary$strategy == s, , drop = FALSE]
    get <- function(d, col) if (is.null(d[[col]]) || nrow(d) == 0L) 0 else d[[col]][1L]
    row <- data.frame(strategy = s, alive = alive_at[[s]], stringsAsFactors = FALSE)
    for (v in c("cost", "qaly", "ly")) {
      undisc <- paste0(v, "_undisc")
      row[[paste0(v, "_cohort")]] <- get(part, v)
      row[[paste0(v, "_sim")]] <- alive_at[[s]] * shift[[v]] * get(sm, v)
      row[[v]] <- row[[paste0(v, "_cohort")]] + row[[paste0(v, "_sim")]]
      row[[undisc]] <- get(part, undisc) + alive_at[[s]] * get(sm, undisc)
    }
    row
  })
  summary <- do.call(rbind, rows)
  rownames(summary) <- NULL
  first_cols <- c("strategy", "cost", "qaly", "ly", "cost_undisc", "qaly_undisc", "ly_undisc")
  summary <- summary[, c(first_cols, setdiff(names(summary), first_cols))]
  structure(list(summary = summary, shares = sh, at = at, cohort = first, simulation = sim,
                 comparator = cohort$settings$comparator %||% strategies[1L]),
            class = "pex_hybrid")
}

# The simulation of the survivors: each patient's starting state drawn with
# its strategy's shares from one uniform number, the same in every strategy
# (common random numbers), held in the new item u_handover.
.pex_hybrid_run <- function(simulation, start_item, states, shares) {
  x <- unclass(simulation)
  if ("u_handover" %in% c(x$items$name, x$parameters$name, x$calculations$name)) {
    stop("pex_hybrid(): the simulation already has the name 'u_handover', which the ",
         "handover needs.", call. = FALSE)
  }
  num <- \(v) format(v, digits = 17, scientific = FALSE, trim = TRUE)
  strategies <- x$strategies$name
  codes <- unname(states)
  # The cumulative shares at which each code ends, by strategy.
  cuts <- vapply(seq_len(max(length(codes) - 1L, 0L)), function(j) {
    by <- vapply(strategies, function(s) {
      p <- shares$share[shares$strategy == s][seq_len(j)]
      num(sum(p))
    }, "")
    out <- by[length(by)]
    for (k in rev(seq_len(length(by) - 1L))) {
      out <- paste0("ifelse(strategy == ", .pex_r_str(strategies[k]), ", ", by[k], ", ", out,
                    ")")
    }
    out
  }, "")
  position <- if (length(cuts) == 0L) "1" else
    paste0("1 + ", paste0("(u_handover >= ", cuts, ")", collapse = " + "))
  k <- match(start_item, x$items$name)
  x$items$expression[k] <- paste0("pick_value(", position, ", ",
                                  paste(num(codes), collapse = ", "), ")")
  x$items$level[k] <- "patient_strategy"
  u <- x$items[k, , drop = FALSE]
  u$name <- "u_handover"
  u$description <- "A uniform number that draws the starting state (pex_hybrid())"
  u$level <- "patient"
  u$expression <- "runif(1)"
  if (!is.null(u$output)) u$output <- FALSE
  x$items <- rbind(u, x$items)
  rownames(x$items) <- NULL
  pex_run(.pex_as_model(x))
}

#' @export
print.pex_hybrid <- function(x, ...) {
  cat("A cohort model for ", format(x$at), " years, then a simulation of those alive:\n",
      sep = "")
  s <- x$summary
  out <- data.frame(Strategy = s$strategy, `Alive at the handover` = .pex_pct(s$alive),
                    Cost = .pex_fmt_cost(s$cost), QALYs = .pex_fmt_small(s$qaly),
                    `Life years` = .pex_fmt_small(s$ly), check.names = FALSE)
  print(out, row.names = FALSE)
  ref <- match(x$comparator, s$strategy)
  if (!is.na(ref) && nrow(s) > 1L) {
    cat("\nAgainst ", s$strategy[ref], ":\n", sep = "")
    d <- s[-ref, , drop = FALSE]
    dc <- d$cost - s$cost[ref]
    dq <- d$qaly - s$qaly[ref]
    print(data.frame(Strategy = d$strategy, `Extra cost` = .pex_fmt_cost(dc),
                     `Extra QALYs` = .pex_fmt_small(dq),
                     ICER = ifelse(dq > 0, .pex_fmt_cost(dc / dq), "-"), check.names = FALSE),
          row.names = FALSE)
  }
  invisible(x)
}

#' A small simulation to follow a cohort model
#'
#' The simulation of [pex_hybrid()]'s example: the Sick-Sicker model's
#' patients after their years in the cohort model, starting healthy, sick or
#' sicker (item `start`: 0, 1 or 2), with yearly rates of moving on and of
#' death, costs and utilities by state. Its strategies are those of
#' `pex_example("sick_sicker")`.
#'
#' @return A `pex_model` of type `"des"`.
#' @export
pex_hybrid_example_sim <- function() {
  strategies <- c("SoC", "A", "B", "AB")
  pv <- c(r_hs = 0.18, r_ss = 0.11, hr_b = 0.6, r_d_h = 0.004, r_d_s = 0.012,
          r_d_ss = 0.06, c_h = 2000, c_s = 4000, c_ss = 15000, u_h = 1, u_s = 0.75,
          u_ss = 0.5)
  pex_model(
    type = "des",
    name = "Sick-Sicker after the cohort: a simulation of the survivors",
    settings = pex_settings(discount_costs = 0.03, discount_effects = 0.03,
                            comparator = "SoC", patients = 500L, simulation_seed = 1L),
    strategies = data.frame(name = strategies, description = strategies),
    parameters = data.frame(name = names(pv), value = unname(pv), dist = "fixed",
                            description = names(pv)),
    items = data.frame(
      name = c("start", "hr", "state", "c_now", "u_now"),
      description = c("Starting state (0 healthy, 1 sick, 2 sicker)",
                      "Hazard ratio of becoming sicker (B and AB)", "State now",
                      "Yearly cost now", "Utility now"),
      level = c("patient", rep("patient_strategy", 4L)),
      expression = c("0", "ifelse(strategy == \"B\" | strategy == \"AB\", hr_b, 1)", "start",
                     "pick_value(start + 1, c_h, c_s, c_ss)",
                     "pick_value(start + 1, u_h, u_s, u_ss)"),
      output = c(TRUE, FALSE, FALSE, FALSE, FALSE)),
    events = data.frame(name = c("begin", "sick", "sicker", "death"),
                        description = c("Starts the simulation", "Becomes sick",
                                        "Becomes sicker", "Dies")),
    reactions = data.frame(
      event = c("", "begin", "begin", "begin", "sick", "sick", "sick", "sick", "sick",
                "sicker", "sicker", "sicker", "sicker", "death"),
      action = c("schedule", "schedule", "schedule", "schedule", "set", "set", "set",
                 "schedule", "change_time", "set", "set", "set", "change_time", "end"),
      target = c("begin", "sick", "sicker", "death", "state", "c_now", "u_now", "sicker",
                 "death", "state", "c_now", "u_now", "death", ""),
      expression = c("0", "time + rexp(1, r_hs)", "time + rexp(1, r_ss * hr)",
                     "time + rexp(1, pick_value(start + 1, r_d_h, r_d_s, r_d_ss))",
                     "1", "c_s", "u_s", "time + rexp(1, r_ss * hr)", "time + rexp(1, r_d_s)",
                     "2", "c_ss", "u_ss", "time + rexp(1, r_d_ss)", ""),
      condition = c("", "start == 0", "start == 1", "", "", "", "", "", "", "", "", "",
                    "", "")),
    outcomes = data.frame(variable = c("c_now", "u_now"), kind = c("cost", "qaly"),
                          accrual = "ongoing", description = c("Costs", "QALYs")))
}
