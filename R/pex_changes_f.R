# The changes between two versions of a PExEasy model (D80).

# The columns that identify a row of each section, in the order the changes
# list the sections. A correlation is matched by its pair of parameters in
# either order.
.pex_change_keys <- list(
  states = "name", strategies = "name", cost_categories = "name", natural_outcomes = "name",
  parameters = "name",
  correlations = c("parameter_1", "parameter_2"), constraints = c("lower", "upper"),
  expected = c("strategy", "outcome"), samples = c("set", "sample", "parameter"),
  dirichlet = "parameter", calculations = "name",
  tables = c("name", "x"), transitions = c("strategy", "from", "to"),
  curves = c("strategy", "state"), initial_shares = c("strategy", "state"),
  state_values = c("strategy", "state", "value"),
  entry_values = c("strategy", "state", "value"),
  start_values = c("strategy", "state", "value"), scenarios = c("scenario", "input"),
  subgroups = "name", subgroup_values = c("subgroup", "input"),
  observed = c("strategy", "curve", "time"), parameter_groups = c("group", "parameter"),
  budget = c("year", "strategy"), price_changes = c("strategy", "category", "year"),
  budget_scenarios = c("scenario", "year", "strategy"),
  budget_prevalent = c("strategy", "state"),
  calibration_targets = c("strategy", "state", "time"),
  calibration_parameters = "parameter", items = "name", events = "name", resources = "name",
  reactions = c("event", "strategy", "action", "target"), outcomes = "variable",
  timed_changes = c("time", "input"),
  patient_data = c("patient", "variable"), nodes = "name",
  node_values = c("strategy", "node", "value"), review_notes = c("section", "row", "note"),
  present = c("kind", "name", "label"), dossier = c("part", "name"),
  cell_links = c("parameter", "field"), front = c("strategy", "node"),
  sealed = c("section", "name"),
  functions = "name")

.pex_change_sections <- c(
  states = "Health states", strategies = "Strategies", cost_categories = "Cost categories",
  natural_outcomes = "Outcomes in their own units",
  parameters = "Parameters", correlations = "Correlations", constraints = "Constraints",
  expected = "Expected results", samples = "Samples",
  dirichlet = "Dirichlet groups", calculations = "Calculations", functions = "Functions",
  tables = "Tables", transitions = "Transitions", curves = "Survival curves",
  initial_shares = "Starting shares", state_values = "Values in each state",
  entry_values = "One-off values on entry", start_values = "Values at the start",
  scenarios = "Scenarios", subgroups = "Subgroups", subgroup_values = "Subgroup values",
  observed = "Observed survival",
  parameter_groups = "Parameter groups", budget = "Budget", price_changes = "Price changes",
  budget_scenarios = "Budget scenarios",
  budget_prevalent = "People already in a state",
  calibration_targets = "Calibration targets",
  calibration_parameters = "Parameters to calibrate", items = "Items",
  events = "Events", resources = "Resources", reactions = "Reactions",
  timed_changes = "Changes at set times", outcomes = "Outcomes",
  patient_data = "Patient data", nodes = "Tree", node_values = "Tree values",
  review_notes = "Review notes", present = "Present page", dossier = "Dossier",
  cell_links = "Cells of a workbook", front = "Tree in front",
  sealed = "Sealed parts")

# The app's names of the columns that are not keys (the value of a scenario
# or subgroup is named apart, see pex_changes()), and of the settings.
.pex_change_fields <- c(
  description = "Description", initial = "Share at start", dead = "Dead",
  max_cycle_in_state = "Track time in state up to (cycles)", value = "Value",
  dist = "Distribution (PSA)", se = "SE", min = "Min", max = "Max", dsa_low = "DSA low",
  dsa_high = "DSA high", expression = "Formula", y = "Value (y)",
  correlation = "Correlation", survival = "Survival (0 to 1)",
  current = "People, current mix", new = "People, new mix", level = "Level",
  output = "Kept for each patient", condition = "Condition", kind = "Kind",
  accrual = "Counted", weight = "Weight (share of the population)", parent = "Parent",
  unit = "Unit", group = "Group", count = "Count", multiplier = "Multiplier",
  reply = "Reply", status = "Status", author = "Author", source = "Source",
  confidential = "Confidential", perspective = "Perspective", discount = "Discounted",
  better = "Better when", arguments = "Arguments", schedule = "Units over time",
  text = "Text", cell = "Cell", probability = "Probability", state = "State",
  excluded = "Left out of the analyses", tolerance = "Largest difference", note = "Note",
  by = "Second key", cost_per_use = "Cost per use", cost_in_use = "Cost per unit in use per year",
  cost_per_unit = "Cost per unit per year", preempt = "Pre-emptive",
  link = "Takes the branches of", step = "Step", choices = "Choices",
  content = "Sealed content")
.pex_change_settings <- c(
  cycle_length = "Cycle length (years)", cycle_unit = "Cycle unit",
  time_unit = "Unit of time of the simulation", start_date = "Start date",
  n_cycles = "Number of cycles", correction = "Within-cycle correction",
  transitions = "Transitions given as",
  discount_costs = "Discount rate for costs",
  discount_effects = "Discount rate for QALYs and life years",
  discount_timing = "Discounting of each cycle",
  discount_steps = "Discounting by cycle or by whole years",
  discount_after = "Years after which the discount rates change",
  discount_costs_after = "Discount rate for costs after the change",
  discount_effects_after = "Discount rate for QALYs and life years after the change",
  cycle_after = "Years at which the cycle length changes",
  warmup = "Warm-up before the resources' statistics (years)",
  cycle_length_after = "Cycle length after each change",
  wtp = "Willingness to pay per QALY",
  currency = "Currency", comparator = "Comparator", patients = "Number of patients",
  simulation_seed = "Simulation seed", accumulate = "Values accumulate",
  patient_rows = "Patients from the patient data",
  patient_weight = "Weight of each patient in the draw",
  constrained = "Patients share the resources (constrained)",
  state_item = "Item that holds each patient's health state",
  arrival = "Arrival time of each patient",
  mortality_table = "Lowest risk of death: the general population's, from the table",
  start_age = "Age at the start",
  utility_norms = "Utilities by age: the general population's, from the table")
.pex_change_analysis <- c(
  psa_samples = "PSA: number of samples", psa_seed = "PSA: random seed",
  wtp_max = "PSA: highest threshold for the curves",
  threshold_parameter = "Threshold: parameter", threshold_strategy = "Threshold: strategy",
  threshold_low = "Threshold: lowest value", threshold_high = "Threshold: highest value",
  twoway_x = "Two-way: first parameter",
  twoway_x_low = "Two-way: lowest value of the first parameter",
  twoway_x_high = "Two-way: highest value of the first parameter",
  twoway_y = "Two-way: second parameter",
  twoway_y_low = "Two-way: lowest value of the second parameter",
  twoway_y_high = "Two-way: highest value of the second parameter",
  twoway_grid = "Two-way: grid size",
  population_people = "Value of information: people treated a year",
  population_years = "Value of information: years it applies",
  population_discount = "Value of information: discount rate",
  budget_categories = "Budget impact: cost categories",
  replicate_runs = "Repeated runs: number of runs",
  replicate_patients = "Repeated runs: numbers of patients", psa_scenario = "PSA: scenario",
  psa_sampling = "PSA: sampling",
  general_qalys = "Severity: expected QALYs of the general population",
  psa_target_se = "PSA: target standard error of the INMB")

# Values as text: numbers with `digits` significant digits and never in
# scientific notation, TRUE and FALSE as "yes" and "no", missing values blank.
.pex_change_text <- function(x, digits = 15L) {
  out <- if (is.logical(x)) {
    ifelse(x, "yes", "no")
  } else if (is.numeric(x)) {
    # "fg" pads with blanks where it drops trailing zeros.
    trimws(formatC(as.double(x), digits = digits, format = "fg"))
  } else {
    as.character(x)
  }
  out[is.na(x)] <- ""
  out
}

#' List the changes between two versions of a model
#'
#' Lists what `new` changes from `old`: the name, description and type of the
#' model, each setting and analysis setting ([pex_analysis_settings()]), and
#' each row added, removed or changed in every section, from the health
#' states to the outcomes of a simulation, with the old and the new value of
#' each field.
#' In the app, *Save and export* lists what the current model changes from
#' the model as it was opened, or from a saved file.
#'
#' Both models are read as [pex_model()] reads its arguments, so the same
#' model entered in two ways (a row with a blank strategy for every strategy,
#' numbers as text) has no changes. Rows are matched by what identifies them:
#' the name of a state, strategy, cost category, parameter or calculation;
#' the name and key (x) of a table row; the strategy, from and to of a
#' transition; the strategy and state of a survival curve; the strategy,
#' state and value of a value in a state or on entry; the scenario and input
#' of a scenario row; the name of a subgroup, and the subgroup and input of
#' its values; the pair of parameters of a correlation, in either
#' order; the set, sample and parameter of a sample of a set; the
#' parameter of a row of a Dirichlet group; the strategy,
#' curve and time of an observed point; the group and
#' parameter of a parameter group; the year and strategy of a budget row;
#' the name of an item, an event or a resource; the event, strategy, action
#' and target of a reaction; and the item of an outcome. A renamed row is
#' therefore removed and added. A repeated row (which makes a model invalid)
#' is matched in turn. Numbers are compared exactly,
#' as saved files keep them, and written with 15 significant digits, or 17
#' when 15 would write two different numbers alike.
#'
#' @param old,new Two versions of a `pex_model`, from [pex_model()] or
#'   [pex_read_json()].
#'
#' @return A data frame of class `pex_changes` with a row per change and
#'   columns `section`, `item` (the row, or the setting), `change`
#'   (`"added"`, `"removed"` or `"changed"`), `field` (the column that
#'   changed, as the app names it; blank for a row added or removed, whose
#'   fields are then listed in `old` or `new`), `old` and `new` (the values as
#'   text). The attributes `old_name` and `new_name` keep the models' names.
#' @seealso [pex_write_json()] to save a version, [pex_read_json()] to read
#'   one back.
#' @export
#'
#' @examples
#' old <- pex_example("hiv")
#' new <- old
#' new$parameters$value[new$parameters$name == "rr_comb"] <- 0.45
#' new$settings$n_cycles <- 30
#' pex_changes(old, new)
pex_changes <- function(old, new) {
  old <- .pex_read_model(old, "pex_changes")
  new <- .pex_read_model(new, "pex_changes")
  out <- list()
  add <- function(section, item, change, field, was, now) {
    out[[length(out) + 1L]] <<- data.frame(section = section, item = item, change = change,
                                           field = field, old = was, new = now)
  }
  # Two values alike, missing values included.
  same <- function(x, y) ifelse(is.na(x) | is.na(y), is.na(x) & is.na(y), x == y)
  # Changed values as text, with more digits when two numbers would look alike.
  changed_text <- function(x, y) {
    was <- .pex_change_text(x)
    now <- .pex_change_text(y)
    tie <- was == now
    if (any(tie)) {
      was[tie] <- .pex_change_text(x[tie], 17L)
      now[tie] <- .pex_change_text(y[tie], 17L)
    }
    list(was, now)
  }

  type_text <- c(markov = "Markov", psm = "Partitioned survival",
                 des = "Patient-level simulation", decision_tree = "Decision tree")
  for (f in c("name", "description", "type")) {
    if (!identical(old[[f]], new[[f]])) {
      txt <- if (f == "type") type_text[c(old$type, new$type)] else c(old[[f]], new[[f]])
      add("Model", c(name = "Name", description = "Description", type = "Type")[[f]],
          "changed", "", txt[[1L]], txt[[2L]])
    }
  }
  for (k in union(names(old$settings), names(new$settings))) {
    x <- old$settings[[k]]
    y <- new$settings[[k]]
    if (identical(x, y)) next
    if (is.null(x)) x <- NA
    if (is.null(y)) y <- NA
    # Several numbers (the changes of the discount rates, D261) are one text.
    txt <- if (length(x) == 1L && length(y) == 1L) changed_text(x, y) else
      list(paste(.pex_change_text(x), collapse = ", "), paste(.pex_change_text(y), collapse = ", "))
    label <- if (k %in% names(.pex_change_settings)) .pex_change_settings[[k]] else k
    add("Settings", label, "changed", "", txt[[1L]], txt[[2L]])
  }
  # The budget categories are compared as sets: NULL is all of them.
  categories <- function(v) {
    if (is.null(v)) "all" else if (length(v) == 0L) "none" else paste(v, collapse = ", ")
  }
  # The numbers of patients of repeated runs: NULL is the model's number.
  patients <- function(v, digits = 15L) {
    if (is.null(v)) "the model's number" else paste(.pex_change_text(v, digits), collapse = ", ")
  }
  for (k in names(.pex_change_analysis)) {
    x <- old$analysis_settings[[k]]
    y <- new$analysis_settings[[k]]
    if (k == "budget_categories") {
      if (is.null(x) == is.null(y) && setequal(x, y)) next
      add("Analysis settings", .pex_change_analysis[[k]], "changed", "", categories(x),
          categories(y))
    } else if (k == "replicate_patients") {
      if (identical(x, y)) next
      was <- patients(x)
      now <- patients(y)
      if (was == now) {
        was <- patients(x, 17L)
        now <- patients(y, 17L)
      }
      add("Analysis settings", .pex_change_analysis[[k]], "changed", "", was, now)
    } else if (!identical(x, y)) {
      txt <- changed_text(x, y)
      add("Analysis settings", .pex_change_analysis[[k]], "changed", "", txt[[1L]], txt[[2L]])
    }
  }

  for (sec in names(.pex_change_keys)) {
    a <- old[[sec]]
    b <- new[[sec]]
    keys <- .pex_change_keys[[sec]]
    fields <- setdiff(names(.pex_cols[[sec]]), keys)
    labels <- switch(sec, scenarios = c(value = "Value in the scenario"),
                     subgroup_values = c(value = "Value in the subgroup"),
                     calibration_targets = c(share = "Share (0 to 1)", weight = "Weight",
                                             n = "People observed"),
                     calibration_parameters = c(lower = "Lower bound", upper = "Upper bound",
                                                start = "Starting values"),
                     cost_categories = replace(.pex_change_fields[fields], "unit",
                                               "Costs in the states"),
                     sealed = replace(.pex_change_fields[fields], "by", "Sealed by"),
                     .pex_change_fields[fields])
    # Each row's key, exact for numbers, and its occurrence among rows with
    # the same key.
    row_key <- function(df) {
      parts <- lapply(df[keys], \(col) if (is.numeric(col)) sprintf("%.17g", col) else col)
      if (sec == "correlations") parts <- list(pmin(parts[[1L]], parts[[2L]]),
                                               pmax(parts[[1L]], parts[[2L]]))
      key <- do.call(paste, c(parts, sep = "\u001f"))
      paste(key, stats::ave(seq_along(key), key, FUN = seq_along), sep = "\u001f")
    }
    item <- function(df) {
      num <- function(x) .pex_change_text(x)
      switch(sec,
             tables = paste0(df$name, ", x = ", num(df$x)),
             transitions = paste0(df$from, " -> ", df$to, " (", df$strategy, ")"),
             curves = ,
             initial_shares = ,
             budget_prevalent = paste0(df$state, " (", df$strategy, ")"),
             state_values = ,
             entry_values = ,
             start_values = paste0(df$state, ": ", df$value, " (", df$strategy, ")"),
             scenarios = paste0(df$scenario, ": ", df$input),
             subgroup_values = paste0(df$subgroup, ": ", df$input),
             correlations = paste(df$parameter_1, "and", df$parameter_2),
             constraints = paste(df$lower, "at most", df$upper),
             expected = paste0(df$outcome, " (", df$strategy, ")"),
             samples = paste0("Set ", df$set, ", sample ", num(df$sample), ", ", df$parameter),
             dirichlet = paste0(df$group, ": ", df$parameter),
             observed = paste0(df$strategy, ", ", df$curve, ", ", num(df$time)),
             parameter_groups = paste0(df$group, ": ", df$parameter),
             budget = paste0("Year ", num(df$year), ", ", df$strategy),
             price_changes = paste0(df$strategy, ", ", df$category, ", from year ",
                                    num(df$year)),
             review_notes = paste0(df$section, ", ", df$row, ": ", substr(df$note, 1L, 40L)),
             present = paste0(df$kind, ": ", ifelse(nzchar(df$name), df$name,
                                                    substr(df$label, 1L, 40L))),
             dossier = paste0(df$part, ifelse(nzchar(df$name), paste0(": ", df$name), "")),
             cell_links = paste0(df$parameter, ", ", df$field),
             front = paste0(df$strategy, ": ", df$node),
             sealed = paste0(df$section, ifelse(nzchar(df$name), paste0(": ", df$name), "")),
             budget_scenarios = paste0(df$scenario, ": year ", num(df$year), ", ",
                                       df$strategy),
             calibration_targets = paste0(df$strategy, ", ", df$state, ", ", num(df$time)),
             calibration_parameters = df$parameter,
             reactions = paste0(ifelse(nzchar(df$event), df$event, "start"), ": ", df$action,
                                ifelse(nzchar(df$target), paste0(" ", df$target), ""),
                                ifelse(nzchar(df$strategy), paste0(" (", df$strategy, ")"),
                                       "")),
             outcomes = df$variable,
             patient_data = paste0("Patient ", num(df$patient), ", ", df$variable),
             node_values = paste0(df$node, ": ", df$value, " (", df$strategy, ")"),
             df$name)
    }
    # The fields of whole rows, as "Label: value; ...", blank fields left out,
    # as are yes/no fields at their default.
    describe <- function(df) {
      parts <- vapply(fields, function(f) {
        txt <- .pex_change_text(df[[f]])
        default <- .pex_cols[[sec]][[f]]
        if (is.logical(default)) txt[!is.na(df[[f]]) & df[[f]] == default] <- ""
        ifelse(nzchar(txt), paste0(labels[[f]], ": ", txt), "")
      }, character(nrow(df)))
      parts <- matrix(parts, nrow = nrow(df))
      apply(parts, 1L, \(p) paste(p[nzchar(p)], collapse = "; "))
    }
    ka <- row_key(a)
    kb <- row_key(b)
    to <- match(ka, kb)
    # Changed fields and removed rows, in the old model's order of rows and
    # fields; then added rows, in the new model's order.
    m <- which(!is.na(to))
    found <- list()
    for (j in seq_along(fields)) {
      f <- fields[j]
      diff <- m[!same(a[[f]][m], b[[f]][to[m]])]
      if (length(diff) == 0L) next
      txt <- changed_text(a[[f]][diff], b[[f]][to[diff]])
      found[[length(found) + 1L]] <- data.frame(
        row = diff, order = j, item = item(a[diff, , drop = FALSE]), change = "changed",
        field = labels[[f]], old = txt[[1L]], new = txt[[2L]])
    }
    gone <- which(is.na(to))
    if (length(gone) > 0L) {
      rows <- a[gone, , drop = FALSE]
      found[[length(found) + 1L]] <- data.frame(
        row = gone, order = 0L, item = item(rows), change = "removed", field = "",
        old = describe(rows), new = "")
    }
    if (length(found) > 0L) {
      found <- do.call(rbind, found)
      found <- found[order(found$row, found$order), ]
      add(.pex_change_sections[[sec]], found$item, found$change, found$field, found$old,
          found$new)
    }
    added <- which(!kb %in% ka)
    if (length(added) > 0L) {
      rows <- b[added, , drop = FALSE]
      add(.pex_change_sections[[sec]], item(rows), "added", "", "", describe(rows))
    }
  }
  res <- if (length(out) > 0L) do.call(rbind, out) else
    data.frame(section = character(), item = character(), change = character(),
               field = character(), old = character(), new = character())
  rownames(res) <- NULL
  structure(res, class = c("pex_changes", "data.frame"), old_name = old$name,
            new_name = new$name)
}

#' @export
print.pex_changes <- function(x, ...) {
  if (nrow(x) == 0L) {
    cat("No changes.\n")
    return(invisible(x))
  }
  cat(nrow(x), if (nrow(x) == 1L) " change" else " changes", " from ",
      .pex_q(attr(x, "old_name")), " to ", .pex_q(attr(x, "new_name")), ":\n", sep = "")
  for (sec in unique(x$section)) {
    cat("\n", sec, "\n", sep = "")
    k <- which(x$section == sec)
    line <- ifelse(x$change[k] == "changed",
                   paste0(x$change[k], " ", x$item[k], ": ",
                          ifelse(nzchar(x$field[k]), paste0(x$field[k], " "), ""),
                          x$old[k], " -> ", x$new[k]),
                   paste0(x$change[k], " ", x$item[k], ": ",
                          ifelse(x$change[k] == "added", x$new[k], x$old[k])))
    for (l in line) {
      cat(strwrap(l, width = getOption("width") - 2L, indent = 2L, exdent = 4L), sep = "\n")
    }
  }
  invisible(x)
}

#' Two versions' results side by side
#'
#' Runs two versions of a model, or takes their results, and puts each
#' strategy's discounted costs, QALYs and net monetary benefit side by side
#' with the change (D307), beside [pex_changes()], which lists what changed in
#' the inputs. The app keeps versions under names for this.
#'
#' @param old,new Two models, or their results from [pex_run()].
#' @param labels The versions' names.
#' @param wtp The willingness to pay of the net benefit; by default the new
#'   version's.
#' @return A data frame with a row per strategy of either version: for each
#'   of `cost`, `qaly` and `nmb`, its value in each version (columns named
#'   with `labels`) and the change, with the attribute `wtp`.
#' @seealso [pex_changes()]
#' @export
#' @examples
#' a <- pex_example("hiv")
#' b <- a
#' b$settings$discount_cost <- 0.05
#' pex_compare_versions(a, b, c("3.5%", "5%"))
pex_compare_versions <- function(old, new, labels = c("Before", "After"), wtp = NULL) {
  fn <- "pex_compare_versions"
  if (!is.character(labels) || length(labels) != 2L || anyNA(labels) ||
      labels[1L] == labels[2L]) {
    stop(fn, "(): 'labels' must be two different names.", call. = FALSE)
  }
  result <- function(x, arg) {
    if (inherits(x, "pex_results")) return(x)
    if (inherits(x, "pex_model") || is.list(x)) return(pex_run(x))
    stop(fn, "(): '", arg, "' must be a model or its results.", call. = FALSE)
  }
  ro <- result(old, "old")
  rn <- result(new, "new")
  wtp <- wtp %||% rn$model$settings$wtp
  if (!is.numeric(wtp) || length(wtp) != 1L || !is.finite(wtp)) {
    stop(fn, "(): 'wtp' must be a number.", call. = FALSE)
  }
  strategies <- unique(c(ro$summary$strategy, rn$summary$strategy))
  pick <- function(r, v) r$summary[[v]][match(strategies, r$summary$strategy)]
  out <- data.frame(strategy = strategies, stringsAsFactors = FALSE)
  for (v in c("cost", "qaly", "nmb")) {
    a <- if (v == "nmb") wtp * pick(ro, "qaly") - pick(ro, "cost") else pick(ro, v)
    b <- if (v == "nmb") wtp * pick(rn, "qaly") - pick(rn, "cost") else pick(rn, v)
    out[[paste0(v, "_", labels[1L])]] <- a
    out[[paste0(v, "_", labels[2L])]] <- b
    out[[paste0(v, "_change")]] <- b - a
  }
  structure(out, wtp = wtp, labels = labels)
}

#' Add a reviewer's note to a row of a model
#'
#' Adds a note on a row of the model to its `review_notes` (D325): a
#' reviewer's question or a point to check, and its answer once given. Notes
#' are kept in the model file; the app shows them on Build > 8. Check, where
#' they can be answered and resolved, and the report lists them. They change
#' no result.
#'
#' @param model A `pex_model`.
#' @param section The part of the model: one of its sections, such as
#'   `"parameters"` or `"transitions"`.
#' @param row The row's name or key, such as a parameter's name.
#' @param note The note.
#' @param author Who wrote it.
#' @param reply An answer, if there is one.
#' @param status `"open"` (the default) or `"resolved"`.
#' @return The model with the note added.
#' @seealso [pex_changes()] and [pex_compare_versions()] for what changed
#'   between versions.
#' @examples
#' m <- pex_add_note(pex_example("hiv"), "parameters", "rr",
#'                   "Which trial gives the relative risk?")
#' m$review_notes
#' @export
pex_add_note <- function(model, section, row, note, author = "", reply = "",
                         status = c("open", "resolved")) {
  fn <- "pex_add_note"
  model <- .pex_read_model(model, fn)
  parts <- setdiff(.pex_sections, "review_notes")
  if (!is.character(section) || length(section) != 1L || !section %in% parts) {
    stop(fn, "(): 'section' must be one of the model's parts, such as \"parameters\".",
         call. = FALSE)
  }
  for (a in c("row", "note", "author", "reply")) {
    v <- get(a)
    if (!is.character(v) || length(v) != 1L || is.na(v)) {
      stop(fn, "(): '", a, "' must be one piece of text.", call. = FALSE)
    }
  }
  if (!nzchar(trimws(note))) stop(fn, "(): 'note' is empty.", call. = FALSE)
  if (identical(status, c("open", "resolved"))) status <- "open"
  if (!is.character(status) || length(status) != 1L || !status %in% c("open", "resolved")) {
    stop(fn, "(): 'status' must be \"open\" or \"resolved\".", call. = FALSE)
  }
  x <- unclass(model)
  x$review_notes <- rbind(model$review_notes,
                          data.frame(section = section, row = row, note = note, reply = reply,
                                     status = status, author = author))
  .pex_as_model(x)
}

