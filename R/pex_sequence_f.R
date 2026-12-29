# Treatment sequences (D230): a Markov model of lines of therapy, one after
# another, built from a table of treatments and the orders they are given in.

#' Build a model of treatment sequences
#'
#' Builds a Markov model in which each strategy is a sequence of treatments,
#' given one after another: people start on the first treatment of the
#' sequence (*Line 1*) and move to the next line when they stop it, until no
#' treatment is left (*No further treatment*); they can die on any line or
#' after the last. The transitions are yearly rates, so that stopping and
#' dying compete within each cycle: a treatment is stopped at the rate
#' `log(2) / time_on_treatment`, as if the time on it were exponential with
#' that median, and people die at the rate `-log(1 - death)`. Each line has
#' its treatment's yearly cost and utility. A treatment's one-off cost at its
#' start counts at the start for the first line and, for each later line, as
#' people stop the line before: the rate of stopping it times the cost, a
#' yearly cost of the line before, which counts every start, also of those
#' who go through a line within one cycle.
#'
#' Each number is a parameter that the model's formulas name, with a beta-PERT
#' distribution and a DSA range of 20% either way (within the limits of
#' probabilities and utilities), to be replaced with the evidence's: the
#' median years on each treatment (`tot_`), its yearly cost (`c_`), utility
#' (`u_`) and cost at the start (`sc_`), and the yearly probabilities of death
#' on treatment and after the last line, the yearly cost of care and the
#' utility after the last line. The model can then be changed as any other,
#' for instance to make the time on a treatment depend on its line, or to
#' hold the risk of death at least at the general population's
#' ([pex_settings()]'s `mortality_table` and `start_age`).
#'
#' `pex_all_sequences()` gives every order of `lines` different treatments,
#' to compare all the sequences that can be made of them.
#'
#' @param treatments A data frame with one row per treatment: `treatment`
#'   (its name), `time_on_treatment` (the median years on it, above 0),
#'   `cost` (its yearly cost, from 0 up), `utility` (the utility of the people
#'   on it, at most 1) and, optionally, `start_cost` (a one-off cost when it
#'   starts, such as a loading dose; 0 if missing).
#' @param sequences The sequences to compare, the first one the comparator: a
#'   list of character vectors of treatment names, in the order they are
#'   given (named by the strategies' names, or "A > B > C" if unnamed), or
#'   texts such as `"A > B > C"`.
#' @param death,death_after The yearly probabilities of death on treatment and
#'   after the last line.
#' @param cost_after,utility_after The yearly cost of care and the utility
#'   after the last line; the utility by default the lowest on treatment.
#' @param name The model's name.
#' @param settings The model's settings from [pex_settings()]: cycles of 3
#'   months for 20 years by default. Transitions are always yearly rates, and
#'   the comparator, if not set, is the first sequence.
#' @param lines The number of lines in each sequence.
#' @return A `pex_model`.
#' @seealso [pex_model()], [pex_settings()]
#' @export
#' @examples
#' tx <- data.frame(treatment = c("A", "B", "C"),
#'                  time_on_treatment = c(2, 1.5, 1),
#'                  cost = c(12000, 8000, 5000), utility = c(0.75, 0.72, 0.7))
#' m <- pex_sequence_model(tx, c("A > B > C", "B > A > C"), death = 0.02,
#'                         death_after = 0.1, cost_after = 3000,
#'                         utility_after = 0.6)
#' pex_run(m)
#' pex_all_sequences(c("A", "B", "C"), lines = 2)
pex_sequence_model <- function(treatments, sequences, death = 0.02, death_after = death,
                               cost_after = 0, utility_after = NULL,
                               name = "Treatment sequences",
                               settings = pex_settings(cycle_length = 0.25, n_cycles = 80L,
                                                       cycle_unit = "months")) {
  fn <- "pex_sequence_model"
  fail <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  tx <- .pex_sequence_treatments(treatments, fn)
  orders <- .pex_sequence_orders(sequences, tx$treatment, fn)
  number <- \(x) is.numeric(x) && length(x) == 1L && is.finite(x)
  utility_after <- utility_after %||% min(tx$utility)
  if (!number(death) || death < 0 || death >= 1) {
    fail("'death' must be a yearly probability from 0 up to below 1.")
  }
  if (!number(death_after) || death_after < 0 || death_after >= 1) {
    fail("'death_after' must be a yearly probability from 0 up to below 1.")
  }
  if (!number(cost_after) || cost_after < 0) fail("'cost_after' must be a cost from 0 up.")
  if (!number(utility_after) || utility_after > 1) {
    fail("'utility_after' must be a utility of at most 1.")
  }
  if (!is.list(settings) || is.null(settings$cycle_length)) {
    fail("'settings' must come from pex_settings().")
  }
  strategies <- names(orders)
  settings$transitions <- "rates"
  if (length(settings$comparator) != 1L || is.na(settings$comparator)) {
    settings$comparator <- strategies[1L]
  }
  n_lines <- max(lengths(orders))
  lines <- paste("Line", seq_len(n_lines))
  after <- "No further treatment"
  dead <- "Dead"

  # The parameters: those of every sequence first, then each treatment's,
  # their names made unique in that order.
  started <- tx$start_cost > 0
  key <- .pex_wizard_key(tx$treatment, "treatment")
  pn <- .pex_wizard_unique(
    c("p_death", "p_death_after", "c_after", "u_after", paste0("tot_", key), paste0("c_", key),
      paste0("u_", key), paste0("sc_", key[started], recycle0 = TRUE)),
    .pex_max_name_chars)
  k <- nrow(tx)
  tot <- setNames(pn[4L + seq_len(k)], tx$treatment)
  cost <- setNames(pn[4L + k + seq_len(k)], tx$treatment)
  utility <- setNames(pn[4L + 2L * k + seq_len(k)], tx$treatment)
  start <- setNames(pn[4L + 3L * k + seq_len(sum(started))], tx$treatment[started])
  parameters <- .pex_sequence_parameters(
    name = pn,
    description = c(
      "Yearly probability of death on treatment",
      "Yearly probability of death after the last line",
      "Yearly cost of care after the last line",
      "Utility after the last line",
      paste0("Median years on ", tx$treatment), paste0("Yearly cost of ", tx$treatment),
      paste0("Utility on ", tx$treatment),
      paste0("One-off cost at the start of ", tx$treatment[started], recycle0 = TRUE)),
    value = c(death, death_after, cost_after, utility_after, tx$time_on_treatment, tx$cost,
              tx$utility, tx$start_cost[started]),
    kind = c("prob", "prob", "positive", "utility", rep("positive", 2L * k),
             rep("utility", k), rep("positive", sum(started))))

  # Each strategy's lines: stopping leads to the next line, or after the last.
  # The lines beyond a shorter sequence's, which nobody reaches, keep
  # whoever is there.
  rows <- list()
  values <- list()
  for (s in strategies) {
    seq_s <- orders[[s]]
    for (j in seq_along(seq_s)) {
      t <- seq_s[j]
      to <- if (j < length(seq_s)) lines[j + 1L] else after
      rows <- c(rows, list(c(s, lines[j], to, paste0("log(2) / ", tot[[t]])),
                           c(s, lines[j], dead, paste0("-log(1 - ", pn[1L], ")")),
                           c(s, lines[j], lines[j], "C")))
      values <- c(values, list(c(s, lines[j], "treatment", cost[[t]]),
                               c(s, lines[j], "utility", utility[[t]])))
      if (j < length(seq_s) && seq_s[j + 1L] %in% names(start)) {
        values <- c(values, list(c(s, lines[j], "start",
                                   paste0("log(2) / ", tot[[t]], " * ", start[[seq_s[j + 1L]]]))))
      }
    }
    for (j in seq_len(n_lines)[-seq_along(seq_s)]) {
      rows <- c(rows, list(c(s, lines[j], lines[j], "C")))
    }
  }
  rows <- c(rows, list(c(NA, after, dead, paste0("-log(1 - ", pn[2L], ")")),
                       c(NA, after, after, "C"), c(NA, dead, dead, "C")))
  values <- c(values, list(c(NA, after, "care", pn[3L]), c(NA, after, "utility", pn[4L])))
  frame <- function(rows, cols) {
    out <- as.data.frame(do.call(rbind, rows), stringsAsFactors = FALSE)
    names(out) <- cols
    out
  }
  transitions <- frame(rows, c("strategy", "from", "to", "expression"))
  state_values <- frame(values, c("strategy", "state", "value", "expression"))
  # The first line's cost at the start counts at the start.
  first <- lapply(strategies[vapply(orders, \(x) x[1L] %in% names(start), logical(1))],
                  \(s) c(s, lines[1L], "start", start[[orders[[s]][1L]]]))
  once <- length(start) > 0L

  pex_model(
    name = name,
    description = paste0(
      "Treatment sequences: people start on the first treatment of their sequence (Line 1) ",
      "and move to the next line when they stop it, at a yearly rate of log(2) divided by ",
      "the median years on it, until no treatment is left; they die at a yearly rate from ",
      "the yearly probability of death on treatment or after the last line. Each line has ",
      "its treatment's yearly cost and utility",
      if (once) {
        paste0(", and a treatment's one-off cost at its start counts at the start for the ",
               "first line and, for a later line, as people stop the line before (its rate ",
               "of stopping times the cost, a yearly cost of the line before)")
      }, ". The numbers ",
      "are parameters (5) to be replaced with the evidence's."),
    settings = settings,
    states = data.frame(name = c(lines, after, dead),
                        description = c(paste0("On the treatment of line ", seq_len(n_lines),
                                               " of the sequence"),
                                        "After the last line: care without treatment",
                                        "Death"),
                        initial = as.numeric(c(lines, after, dead) == lines[1L]),
                        dead = c(rep(FALSE, n_lines + 1L), TRUE)),
    strategies = data.frame(name = strategies,
                            description = vapply(orders, paste, "", collapse = ", then ",
                                                 USE.NAMES = FALSE)),
    cost_categories = data.frame(
      name = c("treatment", "care", if (once) "start"),
      description = c("Yearly cost of the treatment of each line",
                      "Yearly cost of care after the last line",
                      if (once) {
                        paste("One-off costs at the start of each treatment: the first line's",
                              "at the start, a later line's as people stop the line before")
                      }),
      unit = c("year", "year", if (once) "year")),
    parameters = parameters,
    transitions = transitions,
    state_values = state_values,
    start_values = if (length(first)) {
      frame(first, c("strategy", "state", "value", "expression"))
    })
}

#' @rdname pex_sequence_model
#' @export
pex_all_sequences <- function(treatments, lines = length(treatments)) {
  fn <- "pex_all_sequences"
  if (!is.character(treatments) || length(treatments) == 0L || anyNA(treatments) ||
      anyDuplicated(treatments)) {
    stop(fn, "(): 'treatments' must be the names of different treatments.", call. = FALSE)
  }
  n <- length(treatments)
  if (!is.numeric(lines) || length(lines) != 1L || !is.finite(lines) || lines < 1 ||
      lines > n || lines != round(lines)) {
    stop(fn, "(): 'lines' must be a whole number from 1 to ", n, ".", call. = FALSE)
  }
  count <- prod(seq.int(n - lines + 1L, n))
  if (count > 1000) {
    stop(fn, "(): ", format(count, big.mark = ","), " sequences are too many to compare; use ",
         "fewer treatments or lines.", call. = FALSE)
  }
  grow <- function(prefix) {
    if (length(prefix) == lines) return(list(prefix))
    unlist(lapply(setdiff(treatments, prefix), \(t) grow(c(prefix, t))), recursive = FALSE)
  }
  out <- grow(character(0))
  names(out) <- vapply(out, paste, "", collapse = " > ")
  out
}

# The treatments checked: names, median years, yearly costs, utilities and
# one-off costs at the start.
.pex_sequence_treatments <- function(treatments, fn) {
  fail <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  cols <- c("treatment", "time_on_treatment", "cost", "utility")
  if (!is.data.frame(treatments) || !all(cols %in% names(treatments))) {
    fail("'treatments' must be a data frame with the columns ", paste(cols, collapse = ", "),
         " and, optionally, start_cost.")
  }
  if (nrow(treatments) == 0L) fail("'treatments' needs one or more treatments.")
  name <- trimws(as.character(treatments$treatment))
  if (anyNA(name) || any(!nzchar(name)) || anyDuplicated(name)) {
    fail("each treatment needs a name of its own.")
  }
  if (any(grepl(">", name, fixed = TRUE))) fail("a treatment's name cannot hold '>'.")
  start_cost <- treatments$start_cost %||% rep(0, nrow(treatments))
  start_cost[is.na(start_cost)] <- 0
  out <- data.frame(treatment = name, time_on_treatment = treatments$time_on_treatment,
                    cost = treatments$cost, utility = treatments$utility, start_cost = start_cost)
  rules <- list(time_on_treatment = \(x) x > 0, cost = \(x) x >= 0, utility = \(x) x <= 1,
                start_cost = \(x) x >= 0)
  says <- c(time_on_treatment = "median years above 0", cost = "costs from 0 up",
            utility = "utilities of at most 1", start_cost = "costs from 0 up")
  for (col in names(rules)) {
    x <- out[[col]]
    if (!is.numeric(x) || any(!is.finite(x)) || !all(rules[[col]](x))) {
      fail("the column '", col, "' must hold ", says[[col]], ".")
    }
  }
  out
}

# The sequences as a named list of treatment names, each checked.
.pex_sequence_orders <- function(sequences, treatments, fn) {
  fail <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (is.character(sequences)) {
    sequences <- setNames(lapply(strsplit(sequences, ">", fixed = TRUE), trimws), names(sequences))
  }
  if (!is.list(sequences) || length(sequences) == 0L ||
      !all(vapply(sequences, is.character, logical(1)))) {
    fail("'sequences' must be a list of the treatments of each sequence, in order, or texts ",
         "such as \"A > B > C\".")
  }
  for (k in seq_along(sequences)) {
    s <- sequences[[k]]
    if (length(s) == 0L) fail("sequence ", k, " needs one or more treatments.")
    if (anyNA(s) || any(!nzchar(s))) fail("sequence ", k, " has a blank treatment.")
    unknown <- setdiff(s, treatments)
    if (length(unknown)) {
      fail("sequence ", k, " gives ", .pex_q(unknown[1L]), ", which is not one of the treatments.")
    }
  }
  given <- names(sequences) %||% character(length(sequences))
  given[is.na(given)] <- ""
  name <- ifelse(nzchar(trimws(given)), trimws(given),
                 vapply(sequences, paste, "", collapse = " > ", USE.NAMES = FALSE))
  if (anyDuplicated(name)) {
    fail("two sequences are both called ", .pex_q(name[anyDuplicated(name)]), ".")
  }
  setNames(sequences, name)
}

# The parameters with a beta-PERT distribution and a DSA range of 20% of
# their values either way, within 0 for costs and times, within 1 for
# utilities and at most halfway to 1 for probabilities of death, whose rates
# 1 would make infinite; values of 0 stay fixed.
.pex_sequence_parameters <- function(name, description, value, kind) {
  lo <- value - 0.2 * abs(value)
  hi <- value + 0.2 * abs(value)
  lo[kind != "utility"] <- pmax(lo[kind != "utility"], 0)
  hi[kind == "utility"] <- pmin(hi[kind == "utility"], 1)
  hi[kind == "prob"] <- pmin(hi[kind == "prob"], (value[kind == "prob"] + 1) / 2)
  fixed <- value == 0 | lo >= hi
  lo[fixed] <- NA_real_
  hi[fixed] <- NA_real_
  data.frame(name = name, description = description, value = value,
             dist = ifelse(fixed, "fixed", "pert"), min = lo, max = hi, dsa_low = lo,
             dsa_high = hi)
}

# The app's dialogue: its boxes of treatments and of sequences, read.
.pex_sequence_read_treatments <- function(text) {
  lines <- strsplit(if (length(text) == 1L && !is.na(text)) text else "", "\r\n|\n|\r")[[1L]]
  lines <- lines[nzchar(trimws(lines))]
  sep <- if (any(grepl("\t", lines, fixed = TRUE))) "\t" else
    if (any(grepl(";", lines, fixed = TRUE))) ";" else ","
  cells <- lapply(lines, \(l) trimws(.pex_table_cells(l, sep = sep)))
  if (length(cells) > 0L && length(cells[[1L]]) >= 2L && is.na(.pex_as_number(cells[[1L]][2L]))) {
    cells <- cells[-1L]
  }
  if (length(cells) == 0L || any(!lengths(cells) %in% 4:5)) {
    stop("Give one line per treatment, with four or five cells: its name, the median years on ",
         "it, its yearly cost, the utility on it and, if any, its cost at the start.",
         call. = FALSE)
  }
  cells <- lapply(cells, \(x) c(x, if (length(x) == 4L) "0"))
  m <- do.call(rbind, cells)
  nums <- matrix(.pex_as_number(m[, 2:5]), ncol = 4L)
  if (anyNA(nums)) {
    stop("The years, costs and utilities of each treatment must be numbers.", call. = FALSE)
  }
  data.frame(treatment = m[, 1L], time_on_treatment = nums[, 1L], cost = nums[, 2L],
             utility = nums[, 3L], start_cost = nums[, 4L])
}

.pex_sequence_read_orders <- function(text) {
  lines <- strsplit(if (length(text) == 1L && !is.na(text)) text else "", "\r\n|\n|\r")[[1L]]
  lines <- trimws(lines[nzchar(trimws(lines))])
  if (length(lines) == 0L) {
    stop("Give one sequence per line, its treatments in order, such as A > B > C.",
         call. = FALSE)
  }
  orders <- lapply(strsplit(lines, "[>\t;,]"), \(x) trimws(x)[nzchar(trimws(x))])
  names(orders) <- vapply(orders, paste, "", collapse = " > ")
  orders
}

# The dialogue's illustrative treatments and sequences, also the template's.
.pex_sequence_defaults <- list(
  treatments = paste(
    "Treatment\tMedian years on it\tYearly cost\tUtility\tCost at the start",
    "Drug A\t2\t12000\t0.75\t500", "Drug B\t1.5\t8000\t0.72\t500", "Drug C\t1\t5000\t0.7\t0",
    sep = "\n"),
  sequences = "Drug A > Drug B > Drug C\nDrug B > Drug A > Drug C")

.pex_sequence_example <- function() {
  d <- .pex_sequence_defaults
  pex_sequence_model(.pex_sequence_read_treatments(d$treatments),
                     .pex_sequence_read_orders(d$sequences), death = 0.02,
                     death_after = 0.1, cost_after = 3000, utility_after = 0.6,
                     name = "Treatment sequences (illustrative)")
}

# The app's dialogue *Build treatment sequences* (D230).
.pex_sequence_dialog <- function() {
  d <- .pex_sequence_defaults
  cycles <- .pex_wizard_cycles
  shiny::modalDialog(
    title = "Build treatment sequences", size = "l",
    shiny::p("Each strategy is a sequence of treatments, given one after another: people",
             "start on the first, move to the next when they stop it and have no further",
             "treatment after the last; they can die at any time. Every number becomes a",
             "parameter that you can change later, with the rest of the model."),
    shiny::textInput("seq_name", "Name", "Treatment sequences", width = "100%"),
    shiny::textAreaInput(
      "seq_treatments",
      paste("Treatments, one per line: name, median years on it, yearly cost, utility on it",
            "and, if any, a one-off cost at its start"),
      d$treatments, rows = 5, width = "100%"),
    shiny::textAreaInput(
      "seq_orders",
      "Sequences, one per line, their treatments in order (the first sequence is the comparator)",
      d$sequences, rows = 3, width = "100%"),
    shiny::checkboxInput("seq_all", "Compare every order of the treatments instead", FALSE),
    shiny::conditionalPanel(
      "input.seq_all",
      shiny::numericInput("seq_lines", "Treatments in each sequence", 2, min = 1, step = 1,
                          width = "14rem")),
    shiny::div(class = "pex-inline",
               shiny::numericInput("seq_death", "Yearly probability of death on treatment",
                                   0.02, min = 0, max = 1, step = 0.01, width = "17rem"),
               shiny::numericInput("seq_death_after", "... after the last line", 0.1, min = 0,
                                   max = 1, step = 0.01, width = "12rem")),
    shiny::div(class = "pex-inline",
               shiny::numericInput("seq_cost_after", "Yearly cost of care after the last line",
                                   3000, min = 0, width = "17rem"),
               shiny::numericInput("seq_utility_after", "Utility after the last line", 0.6,
                                   max = 1, step = 0.05, width = "12rem")),
    shiny::div(class = "pex-inline",
               shiny::selectInput("seq_cycle", "Cycles",
                                  stats::setNames(names(cycles),
                                                  vapply(cycles, `[[`, "", "label")),
                                  selected = "3 months", width = "12rem"),
               shiny::numericInput("seq_horizon", "Time horizon (years)", 20, min = 1,
                                   step = 1, width = "11rem")),
    shiny::uiOutput("seq_error"),
    footer = shiny::tagList(shiny::modalButton("Cancel"),
                            shiny::actionButton("seq_create", "Create", class = "btn-primary")))
}

# The model of the dialogue's answers; errors in plain words.
.pex_sequence_from_dialog <- function(input) {
  number <- \(x) is.numeric(x) && length(x) == 1L && is.finite(x)
  checks <- list(
    list(input$seq_death, \(x) x >= 0 && x < 1,
         "The yearly probability of death on treatment must be from 0 up to below 1."),
    list(input$seq_death_after, \(x) x >= 0 && x < 1,
         "The yearly probability of death after the last line must be from 0 up to below 1."),
    list(input$seq_cost_after, \(x) x >= 0,
         "The yearly cost after the last line must be from 0 up."),
    list(input$seq_utility_after, \(x) x <= 1,
         "The utility after the last line must be at most 1."),
    list(input$seq_horizon, \(x) x > 0 && x <= 150,
         "The time horizon must be above 0 and at most 150 years."))
  for (ch in checks) {
    if (!number(ch[[1L]]) || !ch[[2L]](ch[[1L]])) stop(ch[[3L]], call. = FALSE)
  }
  tx <- .pex_sequence_read_treatments(input$seq_treatments)
  orders <- if (isTRUE(input$seq_all)) {
    lines <- input$seq_lines
    if (!number(lines) || lines < 1 || lines > nrow(tx) || lines != round(lines)) {
      stop("The treatments in each sequence must be a whole number from 1 to ", nrow(tx), ".",
           call. = FALSE)
    }
    pex_all_sequences(trimws(tx$treatment), lines)
  } else {
    .pex_sequence_read_orders(input$seq_orders)
  }
  if (length(orders) > 120L) {
    stop("Compare at most 120 sequences here (", length(orders), " given).", call. = FALSE)
  }
  cycle <- .pex_wizard_cycles[[input$seq_cycle %||% "3 months"]]
  name <- trimws(input$seq_name %||% "")
  pex_sequence_model(tx, orders, death = input$seq_death, death_after = input$seq_death_after,
                     cost_after = input$seq_cost_after, utility_after = input$seq_utility_after,
                     name = if (nzchar(name)) name else "Treatment sequences",
                     settings = pex_settings(cycle_length = cycle$length,
                                             n_cycles = max(1L, round(input$seq_horizon /
                                                                        cycle$length)),
                                             cycle_unit = cycle$unit))
}
