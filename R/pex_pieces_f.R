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
