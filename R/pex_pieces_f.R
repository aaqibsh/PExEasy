# Ready-made pieces of a cohort model (item 114, D345) ----------------------------

#' Add a ready-made piece to a model
#'
#' Common pieces of Markov and partitioned survival models, added with their
#' parameters and formulas in one step.
#'
#' * `pex_add_adverse_event()`: an adverse event that some of each strategy's
#'   patients have at the start, with its cost and the quality of life it
#'   takes for some weeks. It adds the parameters `p_<event>_<strategy>`
#'   (the share of each strategy's patients who have it), `c_<event>` (the
#'   cost of one), `drop_<event>` (the drop in utility) and `weeks_<event>`,
#'   and values counted once at the start (`start_values`, undiscounted) in
#'   the states where patients start: the cost in the cost category
#'   `adverse_events`, and the QALYs lost, drop x weeks for each patient
#'   who has it (`weeks_<event>` has the unit weeks, which formulas read in
#'   years). A second event adds its terms to the same values.
#' * `pex_add_waning()`: a hazard ratio whose effect wanes. It adds the
#'   parameters `<hr>_wane_start` and `<hr>_wane_years` and the calculation
#'   `<hr>_waned`, [waning_hr()] of the ratio at the years since the start:
#'   the ratio until `start` years, 1 from `start + years`. With
#'   `use = TRUE`, in a Markov model, `<hr>_waned` takes the ratio's place in
#'   every formula that uses it. A partitioned survival model's curve takes
#'   a ratio that changes over time only cycle by cycle, with
#'   `surv_from_tp()` (see [pex_survival]), so there `use` must be `FALSE`.
#' * `pex_add_background_mortality()`: a country's life table, added by
#'   [pex_add_life_table()], as the least risk of death at each age
#'   (settings `mortality_table` and `start_age`).
#'
#' The parameters added are fixed: give them distributions for the PSA. A
#' piece that would leave the model with errors it did not have is refused,
#' and the message names them.
#'
#' @param model A `pex_model` of type `"markov"` or `"psm"`.
#' @param event The adverse event's name, such as `"nausea"`; its letters and
#'   digits make the parameters' names.
#' @param probability The share of patients who have the event: one number
#'   for every strategy, or one per strategy, named by strategy.
#' @param cost The cost of one event.
#' @param utility_drop The drop in utility while it lasts.
#' @param weeks How many weeks it lasts.
#' @param hr The name of the parameter or calculation that holds the hazard
#'   ratio.
#' @param start The years after the start at which the effect begins to wane.
#' @param years The years over which it wanes to none (not used by
#'   `"instant"`).
#' @param type How it wanes: `"linear"`, `"exponential"` or `"instant"`.
#' @param use Whether `<hr>_waned` takes the ratio's place in the formulas.
#' @param country,sex,male_share As in [pex_life_table()].
#' @param start_age The patients' age at the start.
#' @param name The life table's name in the model.
#'
#' @return The model with the piece added.
#' @export
#' @examples
#' m <- pex_example("hiv")
#' shares <- c(Monotherapy = 0.05, Combination = 0.08)
#' m <- pex_add_adverse_event(m, "anaemia", shares, cost = 400,
#'                            utility_drop = 0.1, weeks = 4)
#' m <- pex_add_waning(m, "rr", start = 2, years = 3)
#' m <- pex_add_background_mortality(m, "GBR", start_age = 40)
#' pex_run(m)
pex_add_adverse_event <- function(model, event, probability, cost = 0, utility_drop = 0,
                                  weeks = 0) {
  fn <- "pex_add_adverse_event(): "
  model <- .pex_read_model(model, "pex_add_adverse_event")
  .pex_piece_cohort(model, fn)
  if (!is.character(event) || length(event) != 1L || is.na(event) || !nzchar(trimws(event))) {
    stop(fn, "'event' must be the adverse event's name.", call. = FALSE)
  }
  strategies <- model$strategies$name
  p <- .pex_piece_by_strategy(probability, strategies, fn)
  if (any(p < 0 | p > 1)) stop(fn, "'probability' must be from 0 to 1.", call. = FALSE)
  for (a in c("cost", "utility_drop", "weeks")) {
    v <- get(a)
    if (!is.numeric(v) || length(v) != 1L || !is.finite(v) || v < 0) {
      stop(fn, "'", a, "' must be a number of at least 0.", call. = FALSE)
    }
  }
  key <- .pex_wizard_key(trimws(event), "event")
  skey <- stats::setNames(.pex_wizard_key(strategies, "strategy"), strategies)
  pnames <- paste0("p_", key, "_", skey)
  others <- paste0(c("c_", "drop_", "weeks_"), key)
  .pex_piece_free(model, c(pnames, others), fn)
  label <- trimws(event)
  x <- unclass(model)
  x$parameters <- .pex_piece_parameters(
    x$parameters, c(pnames, others), c(unname(p), cost, utility_drop, weeks),
    c(paste0("Share of patients with ", label, ": ", strategies),
      paste("Cost of one", label), paste("Drop in utility with", label),
      paste("Weeks that", label, "lasts")),
    c(rep("", length(pnames)), "", "", "weeks"))
  cat_name <- "adverse_events"
  if (!cat_name %in% x$cost_categories$name) {
    x$cost_categories <- .pex_bind_rows(x$cost_categories, list(
      name = cat_name, description = "Adverse events, counted once at the start",
      unit = "cycle", perspective = "payer"))
  }
  for (k in seq_along(strategies)) {
    for (st in .pex_piece_start_states(model, strategies[k])) {
      x$start_values <- .pex_piece_add_term(x$start_values, strategies[k], st, cat_name,
                                            paste0(pnames[k], " * c_", key))
      x$start_values <- .pex_piece_add_term(
        x$start_values, strategies[k], st, "qaly",
        paste0("-", pnames[k], " * drop_", key, " * weeks_", key))
    }
  }
  .pex_piece_checked(model, .pex_as_model(x), fn)
}

#' @rdname pex_add_adverse_event
#' @export
pex_add_waning <- function(model, hr, start, years, type = c("linear", "exponential", "instant"),
                           use = TRUE) {
  fn <- "pex_add_waning(): "
  model <- .pex_read_model(model, "pex_add_waning")
  .pex_piece_cohort(model, fn)
  type <- match.arg(type)
  known <- c(model$parameters$name, model$calculations$name)
  if (!is.character(hr) || length(hr) != 1L || !hr %in% known) {
    stop(fn, "'hr' must be the name of a parameter or calculation of the model.",
         call. = FALSE)
  }
  if (!is.numeric(start) || length(start) != 1L || !is.finite(start) || start < 0) {
    stop(fn, "'start' must be a number of years of at least 0.", call. = FALSE)
  }
  if (type == "instant") {
    years <- 0
  } else if (!is.numeric(years) || length(years) != 1L || !is.finite(years) || years <= 0) {
    stop(fn, "'years' must be a number of years above 0.", call. = FALSE)
  }
  if (!is.logical(use) || length(use) != 1L || is.na(use)) {
    stop(fn, "'use' must be TRUE or FALSE.", call. = FALSE)
  }
  if (use && model$type == "psm") {
    stop(fn, "a partitioned survival model's curve takes a ratio that changes over time ",
         "only cycle by cycle, with surv_from_tp(); add the waning with use = FALSE and ",
         "use ", hr, "_waned in such a curve.", call. = FALSE)
  }
  waned <- paste0(hr, "_waned")
  pnames <- paste0(hr, c("_wane_start", "_wane_years"))
  .pex_piece_free(model, c(pnames, waned), fn)
  out <- if (use) pex_replace_in_formulas(model, hr, waned, whole_name = TRUE) else model
  x <- unclass(out)
  attr(x, "replacements") <- NULL
  x$parameters <- .pex_piece_parameters(
    x$parameters, pnames, c(start, years),
    c(paste("Years before the effect of", hr, "begins to wane"),
      paste("Years over which the effect of", hr, "wanes to none")), c("years", "years"))
  x$calculations <- .pex_bind_rows(x$calculations, list(
    name = waned, description = paste0("The hazard ratio ", hr, " as its effect wanes (",
                                       type, ")"),
    expression = paste0("waning_hr(", hr, ", time, ", pnames[1L], ", ",
                        if (type == "instant") "0" else pnames[2L], ", \"", type, "\")")))
  .pex_piece_checked(model, .pex_as_model(x), fn)
}

#' @rdname pex_add_adverse_event
#' @export
pex_add_background_mortality <- function(model, country, start_age,
                                         sex = c("both", "male", "female"),
                                         male_share = 0.5, name = "life_table") {
  fn <- "pex_add_background_mortality(): "
  model <- .pex_read_model(model, "pex_add_background_mortality")
  .pex_piece_cohort(model, fn)
  if (!is.numeric(start_age) || length(start_age) != 1L || !is.finite(start_age) ||
      start_age < 0 || start_age > 100) {
    stop(fn, "'start_age' must be an age from 0 to 100.", call. = FALSE)
  }
  out <- pex_add_life_table(model, country, sex, male_share, start_age = floor(start_age),
                            name = name)
  x <- unclass(out)
  x$settings$mortality_table <- name
  x$settings$start_age <- format(start_age, digits = 15)
  .pex_piece_checked(model, .pex_as_model(x), fn)
}

#' More ready-made pieces: screening, stopping rules and tunnels
#'
#' Three more pieces of cohort models (item 237), added with their parameters
#' and formulas in one step, as [pex_add_adverse_event()]'s are.
#'
#' * `pex_add_screening()`: a screening programme before a Markov model. The
#'   screened strategies' patients start in `detected` (prevalence x
#'   sensitivity), `missed` (prevalence x (1 - sensitivity)) or `healthy`
#'   (1 - prevalence); the other strategies' patients with the disease all
#'   start in `missed`. It adds the parameters `prev_<name>`, `sens_<name>`,
#'   `spec_<name>`, `c_test_<name>` and `c_fp_<name>`, sets every strategy's
#'   starting shares (`initial_shares`, replacing those it had), and counts at
#'   the start, in the cost category `screening`, each screened person's test
#'   and, for the healthy, the cost of a false positive with probability
#'   1 - specificity.
#' * `pex_add_stopping_rule()`: a strategy's treatment stopped at `at` years
#'   for all but a share `continue` (those who respond, say). It adds the
#'   parameters `stop_<strategy>_at` and `stop_<strategy>_continue` and the
#'   calculation `on_<strategy>`, the share still treated in each cycle (read
#'   at the middle of the cycle, so the treatment stops in the cycle that
#'   starts at `at`). The strategy's values in `categories` are multiplied by
#'   it; with `hr`, in a Markov model, the ratio takes its effect only in
#'   those still treated: `<hr>_on_<strategy>` = on x hr + (1 - on) takes
#'   its place in every formula, the cohort's average ratio, which leaves out
#'   that those who stay on treatment may differ from those who stop.
#' * `pex_add_tunnel()`: a Markov model's state left after at most `cycles`
#'   cycles: in the last of them, all who have not left otherwise move to
#'   `to`. It writes the strategies' transitions out of the state with
#'   `cycle_in_state` (the state is then split into tunnel states, one per
#'   cycle in it) and sets its `max_cycle_in_state` to at least `cycles`.
#'   The number of cycles is written in the formulas: change it there.
#'
#' Parameters added are fixed: give them distributions for the PSA. A piece
#' that would leave the model with errors it did not have is refused, and the
#' message names them.
#'
#' @param model A `pex_model`: a Markov model, or for
#'   `pex_add_stopping_rule()` also a partitioned survival model.
#' @param strategy The strategies that screen (`pex_add_screening()`), or the
#'   strategy whose treatment stops (`pex_add_stopping_rule()`).
#' @param healthy,missed,detected The states where the healthy, the patients
#'   whose disease screening misses (or who are not screened) and those whose
#'   disease it finds start; three different states.
#' @param prevalence,sensitivity,specificity The share with the disease, and
#'   the test's sensitivity and specificity.
#' @param cost_test The cost of a test per person screened.
#' @param cost_false_positive The cost of a false positive, such as further
#'   tests.
#' @param name The programme's name; its letters and digits make the
#'   parameters' names.
#' @param at The years after the start at which the treatment stops.
#' @param continue The share who continue the treatment after `at`.
#' @param categories The cost categories of the strategy's values that stop
#'   with the treatment, such as its drug costs.
#' @param hr The name of the parameter or calculation that holds the
#'   treatment's hazard ratio, or `NULL`.
#' @param state The state to leave.
#' @param cycles The most cycles spent in the state.
#' @param to The state that all who are left move to.
#'
#' @return The model with the piece added.
#' @export
#' @examples
#' m <- pex_example("hiv")
#' m <- pex_add_stopping_rule(m, "Combination", at = 2, continue = 0.5,
#'                            categories = "drug")
#' pex_run(m)
#' s <- pex_example("sick_sicker")
#' s <- pex_add_tunnel(s, "Sick", cycles = 3, to = "Sicker")
#' s <- pex_add_screening(s, "AB", healthy = "Healthy", missed = "Sicker",
#'                        detected = "Sick", prevalence = 0.2,
#'                        sensitivity = 0.8, specificity = 0.9,
#'                        cost_test = 50, cost_false_positive = 300)
#' pex_run(s)
pex_add_screening <- function(model, strategy, healthy, missed, detected, prevalence,
                              sensitivity, specificity = 1, cost_test = 0,
                              cost_false_positive = 0, name = "screening") {
  fn <- "pex_add_screening(): "
  model <- .pex_read_model(model, "pex_add_screening")
  .pex_piece_markov(model, fn, "a screening programme sets where patients start")
  strategies <- model$strategies$name
  if (!is.character(strategy) || length(strategy) == 0L || anyNA(strategy) ||
      !all(strategy %in% strategies)) {
    stop(fn, "'strategy' must be one or more of the model's strategies.", call. = FALSE)
  }
  where <- c(healthy = healthy, missed = missed, detected = detected)
  for (k in names(where)) .pex_piece_state(model, where[[k]], k, fn)
  if (anyDuplicated(unname(where))) {
    stop(fn, "'healthy', 'missed' and 'detected' must be three different states.",
         call. = FALSE)
  }
  shares <- c(prevalence = prevalence, sensitivity = sensitivity, specificity = specificity)
  for (a in names(shares)) .pex_piece_number(get(a), a, fn, upper = 1)
  for (a in c("cost_test", "cost_false_positive")) .pex_piece_number(get(a), a, fn)
  key <- .pex_wizard_key(trimws(as.character(name)[1L]), "screening")
  pn <- paste0(c("prev_", "sens_", "spec_", "c_test_", "c_fp_"), key)
  .pex_piece_free(model, pn, fn)
  x <- unclass(model)
  x$parameters <- .pex_piece_parameters(
    x$parameters, pn, c(prevalence, sensitivity, specificity, cost_test, cost_false_positive),
    paste(c("Share with the disease", "Sensitivity of the test", "Specificity of the test",
            "Cost of a test", "Cost of a false positive"), "in", name),
    rep("", 5L))
  prev <- pn[1L]
  sens <- pn[2L]
  screened <- strategies %in% strategy
  rows <- list()
  for (k in seq_along(strategies)) {
    st <- strategies[k]
    if (screened[k]) {
      rows[[length(rows) + 1L]] <- data.frame(
        strategy = st, state = c(detected, missed, healthy),
        expression = c(paste(prev, "*", sens), paste0(prev, " * (1 - ", sens, ")"),
                       paste("1 -", prev)))
    } else {
      rows[[length(rows) + 1L]] <- data.frame(strategy = st, state = c(missed, healthy),
                                              expression = c(prev, paste("1 -", prev)))
    }
  }
  x$initial_shares <- do.call(rbind, rows)
  cat_name <- "screening"
  if (!cat_name %in% x$cost_categories$name) {
    x$cost_categories <- .pex_bind_rows(x$cost_categories, list(
      name = cat_name, description = "Screening, counted once at the start",
      unit = "cycle", perspective = "payer"))
  }
  for (st in strategy) {
    for (state in c(detected, missed)) {
      x$start_values <- .pex_piece_add_term(x$start_values, st, state, cat_name, pn[4L])
    }
    x$start_values <- .pex_piece_add_term(x$start_values, st, healthy, cat_name,
                                          paste0(pn[4L], " + (1 - ", pn[3L], ") * ", pn[5L]))
  }
  .pex_piece_checked(model, .pex_as_model(x), fn)
}

#' @rdname pex_add_screening
#' @export
pex_add_stopping_rule <- function(model, strategy, at, continue = 0,
                                  categories = character(0), hr = NULL) {
  fn <- "pex_add_stopping_rule(): "
  model <- .pex_read_model(model, "pex_add_stopping_rule")
  .pex_piece_cohort(model, fn)
  if (!is.character(strategy) || length(strategy) != 1L || !strategy %in% model$strategies$name) {
    stop(fn, "'strategy' must be one of the model's strategies.", call. = FALSE)
  }
  .pex_piece_number(at, "at", fn)
  .pex_piece_number(continue, "continue", fn, upper = 1)
  if (!is.character(categories) || anyNA(categories) ||
      !all(categories %in% model$cost_categories$name)) {
    stop(fn, "'categories' must be cost categories of the model.", call. = FALSE)
  }
  if (!is.null(hr)) {
    known <- c(model$parameters$name, model$calculations$name)
    if (!is.character(hr) || length(hr) != 1L || !hr %in% known) {
      stop(fn, "'hr' must be NULL or the name of a parameter or calculation of the model.",
           call. = FALSE)
    }
    if (model$type == "psm") {
      stop(fn, "a partitioned survival model's curve takes a ratio that changes over time ",
           "only cycle by cycle, with surv_from_tp(); stop its costs here and write the ",
           "ratio's change in such a curve.", call. = FALSE)
    }
  }
  if (length(categories) == 0L && is.null(hr)) {
    stop(fn, "give the cost categories that stop, a hazard ratio, or both.", call. = FALSE)
  }
  key <- .pex_wizard_key(strategy, "strategy")
  pn <- paste0("stop_", key, c("_at", "_continue"))
  on <- paste0("on_", key)
  hr_on <- if (!is.null(hr)) paste0(hr, "_on_", key)
  .pex_piece_free(model, c(pn, on, hr_on), fn)
  out <- if (is.null(hr)) model else pex_replace_in_formulas(model, hr, hr_on, whole_name = TRUE)
  x <- unclass(out)
  attr(x, "replacements") <- NULL
  x$parameters <- .pex_piece_parameters(
    x$parameters, pn, c(at, continue),
    c(paste("Years after the start at which", strategy, "stops"),
      paste("Share who continue", strategy, "after it stops for the others")),
    c("years", ""))
  x$calculations <- .pex_bind_rows(x$calculations, list(
    name = on, description = paste("Share still treated with", strategy),
    expression = paste0("ifelse(time + cycle_length / 2 < ", pn[1L], ", 1, ", pn[2L], ")")))
  if (!is.null(hr)) {
    x$calculations <- .pex_bind_rows(x$calculations, list(
      name = hr_on, description = paste0("The hazard ratio ", hr, " in those still treated"),
      expression = paste0(on, " * ", hr, " + (1 - ", on, ")")))
  }
  if (length(categories) > 0L) {
    sv <- x$state_values
    hit <- which(sv$strategy == strategy & sv$value %in% categories &
                   nzchar(trimws(sv$expression)))
    if (length(hit) == 0L) {
      stop(fn, strategy, " has no values in ", paste(.pex_q(categories), collapse = ", "),
           ".", call. = FALSE)
    }
    sv$expression[hit] <- paste0("(", sv$expression[hit], ") * ", on)
    x$state_values <- sv
  }
  .pex_piece_checked(model, .pex_as_model(x), fn)
}

#' @rdname pex_add_screening
#' @export
pex_add_tunnel <- function(model, state, cycles, to) {
  fn <- "pex_add_tunnel(): "
  model <- .pex_read_model(model, "pex_add_tunnel")
  .pex_piece_markov(model, fn, "a tunnel is a Markov model's state")
  if (identical(model$settings$transitions, "rates")) {
    stop(fn, "a model of rates moves people continuously; a tunnel needs probabilities.",
         call. = FALSE)
  }
  .pex_piece_state(model, state, "state", fn)
  .pex_piece_state(model, to, "to", fn)
  if (identical(state, to)) stop(fn, "'to' must be another state.", call. = FALSE)
  if (!is.numeric(cycles) || length(cycles) != 1L || !is.finite(cycles) || cycles < 1 ||
      cycles != round(cycles)) {
    stop(fn, "'cycles' must be a whole number of at least 1.", call. = FALSE)
  }
  tr <- model$transitions
  if (!any(tr$from == state & nzchar(trimws(tr$expression)))) {
    stop(fn, .pex_q(state), " has no transitions out of it to change.", call. = FALSE)
  }
  done <- paste0("cycle_in_state >= ", format(cycles, scientific = FALSE))
  wrap <- \(e) paste0("(", e, ")")
  for (st in model$strategies$name) {
    own <- which(tr$strategy == st & tr$from == state & nzchar(trimws(tr$expression)))
    stay <- own[tr$to[own] == state]
    if (length(stay) == 0L) next
    move <- own[tr$to[own] == to]
    if (length(move) == 0L) {
      tr <- .pex_bind_rows(tr, list(strategy = st, from = state, to = to, expression = "0"))
      move <- nrow(tr)
    }
    complement <- \(k) trimws(tr$expression[k]) %in% c("C", "#")
    if (complement(stay)) {
      others <- setdiff(own, c(stay, move))
      left <- if (length(others) == 0L) "1" else
        paste0("1 - ", paste(wrap(tr$expression[others]), collapse = " - "))
      tr$expression[move] <- paste0("ifelse(", done, ", ", left, ", ",
                                    wrap(tr$expression[move]), ")")
    } else {
      if (!complement(move)) {
        tr$expression[move] <- paste0("ifelse(", done, ", ", wrap(tr$expression[move]), " + ",
                                      wrap(tr$expression[stay]), ", ",
                                      wrap(tr$expression[move]), ")")
      }
      tr$expression[stay] <- paste0("ifelse(", done, ", 0, ", wrap(tr$expression[stay]), ")")
    }
  }
  x <- unclass(model)
  x$transitions <- tr
  k <- match(state, x$states$name)
  old <- x$states$max_cycle_in_state[k]
  x$states$max_cycle_in_state[k] <- max(cycles, if (is.finite(old)) old else 0)
  .pex_piece_checked(model, .pex_as_model(x), fn)
}

# A piece for Markov models alone.
.pex_piece_markov <- function(model, fn, why) {
  if (!identical(model$type, "markov")) {
    stop(fn, "this piece is for Markov models: ", why, ".", call. = FALSE)
  }
}

# A state of the model, named by the argument `arg`.
.pex_piece_state <- function(model, x, arg, fn) {
  if (!is.character(x) || length(x) != 1L || !x %in% model$states$name) {
    stop(fn, "'", arg, "' must be one of the model's states.", call. = FALSE)
  }
}

# One number of at least 0 (and at most `upper`).
.pex_piece_number <- function(x, arg, fn, upper = Inf) {
  if (!is.numeric(x) || length(x) != 1L || !is.finite(x) || x < 0 || x > upper) {
    stop(fn, "'", arg, "' must be a number ",
         if (is.finite(upper)) paste("from 0 to", upper) else "of at least 0", ".",
         call. = FALSE)
  }
}

# A piece is for Markov and partitioned survival models.
.pex_piece_cohort <- function(model, fn) {
  if (!model$type %in% c("markov", "psm")) {
    stop(fn, "pieces are for Markov and partitioned survival models.", call. = FALSE)
  }
}

# One number for every strategy, or one per strategy named by strategy, in
# the order of `strategies`.
.pex_piece_by_strategy <- function(x, strategies, fn) {
  if (!is.numeric(x) || anyNA(x) || !all(is.finite(x))) {
    stop(fn, "'probability' must be numbers.", call. = FALSE)
  }
  if (length(x) == 1L && is.null(names(x))) return(stats::setNames(rep(x, length(strategies)),
                                                                    strategies))
  if (is.null(names(x)) || !setequal(names(x), strategies) || anyDuplicated(names(x))) {
    stop(fn, "'probability' must be one number, or one per strategy named by strategy (",
         paste(.pex_q(strategies), collapse = ", "), ").", call. = FALSE)
  }
  x[strategies]
}

# Names that a piece adds must be new to the model and not kept for
# formulas.
.pex_piece_free <- function(model, new, fn) {
  taken <- c(model$parameters$name, model$calculations$name, model$tables$name,
             model$functions$name, .pex_reserved_names())
  clash <- intersect(new, taken)
  if (length(clash) > 0L) {
    stop(fn, "the model already has ", .pex_q(clash[1L]), "; it may have this piece ",
         "already, or another name is needed.", call. = FALSE)
  }
}

# Fixed parameters added to the parameters' rows.
.pex_piece_parameters <- function(rows, names, values, descriptions, units) {
  for (k in seq_along(names)) {
    rows <- .pex_bind_rows(rows, list(name = names[k], description = descriptions[k],
                                      value = values[k], dist = "fixed", unit = units[k]))
  }
  rows
}

# The states where a strategy's patients may start: those of its own
# starting shares, else those with a starting share above 0, else the first.
.pex_piece_start_states <- function(model, strategy) {
  own <- model$initial_shares$state[model$initial_shares$strategy == strategy]
  if (length(own) > 0L) return(unique(own))
  ini <- model$states$initial
  states <- model$states$name[!is.na(ini) & ini > 0]
  if (length(states) > 0L) states else model$states$name[1L]
}

# A term added to a strategy's value of `value` at the start in `state`: a
# new row, or `+ term` at the end of the row's formula.
.pex_piece_add_term <- function(rows, strategy, state, value, term) {
  k <- which(rows$strategy == strategy & rows$state == state & rows$value == value)
  if (length(k) == 0L) {
    return(.pex_bind_rows(rows, list(strategy = strategy, state = state, value = value,
                                     expression = term)))
  }
  k <- k[1L]
  rows$expression[k] <- if (startsWith(term, "-")) {
    paste0(rows$expression[k], " - ", substring(term, 2L))
  } else {
    paste0(rows$expression[k], " + ", term)
  }
  rows
}

# A section's rows with one more, its missing columns given their defaults.
.pex_bind_rows <- function(rows, row) {
  new <- rows[NA_integer_, , drop = FALSE]
  for (col in names(rows)) {
    if (!is.null(row[[col]])) {
      new[[col]] <- row[[col]]
    } else if (is.character(rows[[col]])) {
      new[[col]] <- ""
    } else if (is.logical(rows[[col]])) {
      new[[col]] <- FALSE
    }
  }
  out <- rbind(rows, new)
  rownames(out) <- NULL
  out
}

# The model with the piece, refused if it has errors the model did not have.
.pex_piece_checked <- function(before, after, fn) {
  errors <- function(m) {
    v <- pex_validate(m)
    v <- v[v$severity == "error", , drop = FALSE]
    paste0(v$section, ": ", v$item, ": ", v$message)
  }
  new <- setdiff(errors(after), errors(before))
  if (length(new) > 0L) {
    stop(fn, "the piece would give the model these errors: ",
         paste(utils::head(new, 3L), collapse = "; "), call. = FALSE)
  }
  after
}
