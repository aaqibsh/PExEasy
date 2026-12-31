# Checks of scenarios, subgroups and budgets; pex_validate(), the checklist, printing ---

# Reads every scenario row once: what it changes (`kind`: "parameter",
# "calculation" or "setting"), its value as a number and as text, the cycles
# of a time horizon, why the row cannot be used (`problem`) and a note on a
# rounded time horizon (`note`); both are NA when there is nothing to say.
.pex_scenario_changes <- function(model) {
  sc <- model$scenarios
  par <- model$parameters$name
  calc <- model$calculations$name
  des <- model$type == "des"
  tree <- model$type == "decision_tree"
  # A simulation's calculations are evaluated once per run, and it has no
  # cycles; a decision tree has no time, and none of the settings a scenario
  # can change applies to it (D119).
  symbols <- c(par, calc, if (!des && !tree) .pex_time_vars)
  settings <- if (des) {
    c("discount_costs", "discount_effects")
  } else if (tree) {
    character(0)
  } else {
    .pex_scenario_settings
  }
  tables <- unique(model$tables$name)
  cycle_length <- model$settings$cycle_length
  if (!(is.finite(cycle_length) && cycle_length > 0)) cycle_length <- NA_real_
  kind <- ifelse(sc$input %in% par, "parameter",
                 ifelse(sc$input %in% calc, "calculation",
                        ifelse(sc$input %in% settings, "setting", "")))
  number <- .pex_number(sc$value)
  # With cycles that change length (item 137), the cycles of the schedule
  # that reach the years.
  cycles <- if (.pex_varying_cycles(model$settings) && is.finite(cycle_length)) {
    .pex_cycles_for_years(model$settings, number)
  } else {
    number / cycle_length
  }
  n_cycles <- round(cycles)
  pair <- paste(sc$scenario, sc$input, sep = "\r")
  problem_of <- function(k) {
    name <- sc$scenario[k]
    input <- sc$input[k]
    value <- sc$value[k]
    if (!nzchar(name)) return(paste0("Scenarios row ", k, ": give the scenario a name."))
    lab <- paste0("Scenario ", .pex_q(name), ": ")
    if (tolower(name) == tolower(.pex_base_label)) {
      return(paste0(lab, .pex_q(.pex_base_label), " names the results without ",
                    "changes; choose another name."))
    }
    if (nchar(name) > .pex_max_name_chars) {
      return(paste0(lab, "the name is longer than ", .pex_max_name_chars, " characters."))
    }
    if (!nzchar(input)) return(paste0(lab, "choose what the scenario changes."))
    # A parameter that holds a discount rate is that setting (item 109).
    same <- input %in% .pex_discount_names && input %in% par && !tree &&
      model$type != "des"
    if (input %in% settings && input %in% c(par, calc) && !same) {
      return(paste0(lab, .pex_q(input), " is both a setting and a parameter or ",
                    "calculation; rename the parameter or calculation."))
    }
    if (!nzchar(kind[k]) && tree) {
      return(paste0(lab, .pex_q(input), " is not a parameter or calculation (a scenario ",
                    "cannot change the settings of a decision tree)."))
    }
    if (!nzchar(kind[k])) {
      return(paste0(lab, .pex_q(input), " is not a parameter or calculation, nor a ",
                    "setting a scenario can change (", paste(settings, collapse = ", "),
                    ")."))
    }
    if (pair[k] %in% pair[seq_len(k - 1L)]) {
      return(paste0(lab, "it changes ", .pex_q(input), " more than once."))
    }
    if (kind[k] != "setting") {
      return(.pex_input_value_problem(lab, paste0("Scenario ", .pex_q(name), ", formula of ",
                                                  .pex_q(input)),
                                      input, kind[k], value, number[k], symbols, tables,
                                      .pex_function_defs(model)))
    }
    if (!nzchar(value)) return(paste0(lab, "give the value of ", .pex_q(input), "."))
    if (input %in% .pex_scenario_words) {
      choices <- .pex_choices[[input]]
      if (value %in% choices) return(NA_character_)
      return(paste0(lab, input, " must be one of ", paste(.pex_q(choices), collapse = ", "),
                    " (not ", .pex_q(value), ")."))
    }
    if (!is.finite(number[k])) {
      return(paste0(lab, "the value of ", .pex_q(input), " (", .pex_q(value),
                    ") is not a number."))
    }
    if (input %in% c("discount_costs", "discount_effects") &&
        (number[k] < 0 || number[k] >= 1)) {
      return(paste0(lab, input, " is an annual rate of at least 0 and below 1, for ",
                    "example 0.015 for 1.5% (not ", value, ")."))
    }
    if (input == "time_horizon") return(.pex_horizon_problem(lab, value, cycles[k]))
    NA_character_
  }
  problem <- vapply(seq_len(nrow(sc)), problem_of, character(1))
  note <- .pex_horizon_note(sc$value, cycles, cycle_length,
                            sc$input == "time_horizon" & is.na(problem))
  data.frame(scenario = sc$scenario, input = sc$input, kind = kind, number = number,
             text = sc$value, n_cycles = n_cycles, problem = problem, note = note,
             stringsAsFactors = FALSE)
}

# Scenario rows that cannot be used do not affect the base case, so they are
# warnings here; pex_run_scenarios() refuses to run them.
.pex_check_scenarios <- function(log, model) {
  ch <- .pex_scenario_changes(model)
  for (k in which(!is.na(ch$problem))) {
    log$add("warning", "Scenarios", ch$scenario[k], ch$problem[k])
  }
}

# Why a time horizon of `value` years, `cycles` cycles, that a scenario or a
# subgroup gives cannot be used, or NA; `lab` starts the message.
.pex_horizon_problem <- function(lab, value, cycles) {
  n <- round(cycles)
  if (!is.finite(n)) {
    return(paste0(lab, "the time horizon cannot be set until the cycle length ",
                  "is a positive number of years."))
  }
  if (n < 1 || n > .pex_max_cycles) {
    return(paste0(lab, "the time horizon must be between one cycle and ",
                  .pex_max_cycles, " cycles (", value, " years is ",
                  signif(cycles, 4), " cycles)."))
  }
  NA_character_
}

# The notes that time horizons of `value` years, `cycles` cycles, are
# rounded to whole cycles, for the rows `used`; NA elsewhere.
.pex_horizon_note <- function(value, cycles, cycle_length, used) {
  n <- round(cycles)
  rounded <- which(used & abs(cycles - n) > 1e-6)
  note <- rep(NA_character_, length(value))
  note[rounded] <- paste0("A time horizon of ", value[rounded], " years is ",
                          signif(cycles[rounded], 4), " cycles, rounded to ", n[rounded],
                          " cycles (", signif(n[rounded] * cycle_length, 4), " years).")
  note
}

# Why the value of a row that changes the parameter or calculation `input`
# (`kind`) cannot be used, or NA: a parameter takes a number (`number` is
# the value read as one), a calculation a formula that may use `symbols`
# and `tables`. `lab` starts the messages and `where` names the formula in
# the errors of its checks.
.pex_input_value_problem <- function(lab, where, input, kind, value, number, symbols,
                                     tables, defs = list()) {
  if (!nzchar(value)) return(paste0(lab, "give the value of ", .pex_q(input), "."))
  if (kind == "calculation") {
    return(tryCatch({
      .pex_check_ast(.pex_expand_functions(.pex_parse(value, where), defs, where), symbols,
                     tables, where)
      NA_character_
    }, error = conditionMessage))
  }
  if (!is.finite(number)) {
    return(paste0(lab, "the value of ", .pex_q(input), " (", .pex_q(value),
                  ") is not a number."))
  }
  NA_character_
}

# Reads the subgroups once (D87). `problems` holds why a subgroup, or the
# weights, cannot be used (`item`, `problem`, NA when nothing is wrong);
# `values` has one row per row of subgroup_values with what it changes
# (`kind`, its value as a number and as text, as .pex_scenario_changes()
# gives for .pex_apply_changes(), with a time horizon's number of cycles)
# and its `problem` and `note`; in a model with cycles a subgroup can change
# the time horizon (D220), and no other setting. `unchanged` names the
# subgroups that change nothing; `weights` are the subgroups' shares of the
# population (equal when every weight is blank).
.pex_subgroup_changes <- function(model) {
  sg <- model$subgroups
  sv <- model$subgroup_values
  par <- model$parameters$name
  calc <- model$calculations$name
  # A simulation's calculations are evaluated once per run, and it has no
  # cycles; a decision tree has no time.
  symbols <- c(par, calc, if (!model$type %in% c("des", "decision_tree")) .pex_time_vars)
  tables <- unique(model$tables$name)
  lab <- function(name) paste0("Subgroup ", .pex_q(name), ": ")
  reserved <- c(.pex_base_label, .pex_population_label)
  meaning <- c("the results without changes", "the results of all the subgroups together")
  subgroup_problem <- function(k) {
    name <- sg$name[k]
    if (!nzchar(name)) return(paste0("Subgroups row ", k, ": give the subgroup a name."))
    hit <- match(tolower(name), tolower(reserved))
    if (!is.na(hit)) {
      return(paste0(lab(name), .pex_q(reserved[hit]), " names ", meaning[hit],
                    "; choose another name."))
    }
    if (nchar(name) > .pex_max_name_chars) {
      return(paste0(lab(name), "the name is longer than ", .pex_max_name_chars,
                    " characters."))
    }
    if (dup_name[k]) return(paste0("Subgroup ", .pex_q(name), " is listed more than once."))
    w <- sg$weight[k]
    if (is.nan(w)) return(paste0(lab(name), "the weight must be a number of at least 0."))
    if (!is.na(w) && !(is.finite(w) && w >= 0)) {
      return(paste0(lab(name), "the weight must be a number of at least 0 (not ",
                    format(w), ")."))
    }
    NA_character_
  }
  dup_name <- duplicated(sg$name)
  w <- sg$weight
  blank <- .pex_blank_weight(w)
  weight_problem <- if (any(blank) && !all(blank)) {
    named <- sg$name[blank & nzchar(sg$name)]
    paste0("Subgroups: give every subgroup a weight, or none for equal weights",
           if (length(named) > 0L) paste0(" (", paste(.pex_q(named), collapse = ", "),
                                          if (length(named) == 1L) " has" else " have",
                                          " none)"), ".")
  } else if (!any(blank) && length(w) > 0L && all(is.finite(w) & w >= 0) && !any(w > 0)) {
    "Subgroups: give at least one weight above 0."
  } else {
    NA_character_
  }
  problems <- data.frame(
    item = c(ifelse(nzchar(sg$name), sg$name, paste("Row", seq_len(nrow(sg)))), "Weights"),
    problem = c(vapply(seq_len(nrow(sg)), subgroup_problem, character(1)), weight_problem),
    stringsAsFactors = FALSE)
  horizon <- model$type %in% c("markov", "psm")
  kind <- ifelse(sv$input %in% par, "parameter",
                 ifelse(sv$input %in% calc, "calculation",
                        ifelse(horizon & sv$input == "time_horizon", "setting", "")))
  number <- .pex_number(sv$value)
  cycle_length <- model$settings$cycle_length
  if (!(is.finite(cycle_length) && cycle_length > 0)) cycle_length <- NA_real_
  cycles <- if (.pex_varying_cycles(model$settings) && is.finite(cycle_length)) {
    ifelse(kind == "setting", .pex_cycles_for_years(model$settings, number), NA_real_)
  } else {
    ifelse(kind == "setting", number / cycle_length, NA_real_)
  }
  dup_pair <- duplicated(paste(sv$subgroup, sv$input, sep = "\r"))
  value_problem <- function(k) {
    name <- sv$subgroup[k]
    input <- sv$input[k]
    if (!nzchar(name)) return(paste0("Subgroup values row ", k, ": choose the subgroup."))
    if (!name %in% sg$name) {
      return(paste0("Subgroup values row ", k, ": ", .pex_q(name), " is not one of the ",
                    "subgroups; add it to the subgroups."))
    }
    if (!nzchar(input)) return(paste0(lab(name), "choose what the subgroup changes."))
    if (!nzchar(kind[k])) {
      if (input %in% .pex_scenario_settings) {
        return(paste0(lab(name), .pex_q(input), " is a setting, which every subgroup ",
                      "shares; a subgroup changes parameters and calculations",
                      if (horizon) ", and the time horizon", "."))
      }
      return(paste0(lab(name), .pex_q(input), " is not a parameter or calculation."))
    }
    if (dup_pair[k]) return(paste0(lab(name), "it changes ", .pex_q(input), " more than once."))
    if (kind[k] == "setting") {
      if (!nzchar(sv$value[k])) return(paste0(lab(name), "give the time horizon in years."))
      if (!is.finite(number[k])) {
        return(paste0(lab(name), "the time horizon (", .pex_q(sv$value[k]), ") is not a ",
                      "number of years."))
      }
      return(.pex_horizon_problem(lab(name), sv$value[k], cycles[k]))
    }
    .pex_input_value_problem(lab(name), paste0("Subgroup ", .pex_q(name), ", formula of ",
                                               .pex_q(input)),
                             input, kind[k], sv$value[k], number[k], symbols, tables,
                             .pex_function_defs(model))
  }
  problem <- vapply(seq_len(nrow(sv)), value_problem, character(1))
  values <- data.frame(subgroup = sv$subgroup, input = sv$input, kind = kind,
                       number = number, text = sv$value, n_cycles = round(cycles),
                       problem = problem,
                       note = .pex_horizon_note(sv$value, cycles, cycle_length,
                                                kind == "setting" & is.na(problem)),
                       stringsAsFactors = FALSE)
  named <- unique(sg$name[nzchar(sg$name)])
  weights <- if (all(blank)) rep(1 / length(w), length(w)) else w / sum(w)
  list(problems = problems, values = values,
       unchanged = setdiff(named, sv$subgroup), weights = weights)
}

# Subgroup rows that cannot be used do not affect the base case, so they are
# warnings here; pex_run_subgroups() refuses to run them.
.pex_check_subgroups <- function(log, model) {
  ch <- .pex_subgroup_changes(model)
  p <- ch$problems
  for (k in which(!is.na(p$problem))) log$add("warning", "Subgroups", p$item[k], p$problem[k])
  v <- ch$values
  for (k in which(!is.na(v$problem))) {
    log$add("warning", "Subgroups", if (nzchar(v$subgroup[k])) v$subgroup[k] else paste("Row", k),
            v$problem[k])
  }
  for (s in ch$unchanged) {
    log$add("warning", "Subgroups", s, "Subgroup ", .pex_q(s), " changes no input, so its ",
            "results are the base case's.")
  }
}

# The observed survival rows with the curve each is for (`q`, its column
# among the curves of .pex_survival_curves(): an alive state's position in a
# partitioned survival model, the last curve for overall survival) and why a
# row cannot be used (`problem`, NA when it can; D68). A simulation has one
# curve, overall survival (D168).
.pex_observed <- function(model) {
  ob <- model$observed
  psm <- model$type == "psm"
  des <- model$type == "des"
  alive <- model$states$name[!model$states$dead]
  n_curves <- if (des) 1L else if (psm) length(alive) else as.integer(length(alive) > 0L)
  q <- if (psm) match(ob$curve, alive) else rep(NA_integer_, nrow(ob))
  # Overall survival is named as in this table or as in the survival tables
  # (D168).
  q[ob$curve %in% c(.pex_os_curve, "Alive (overall survival)") & n_curves > 0L] <- n_curves
  s <- ob$survival
  problems <- cbind(
    ifelse(!nzchar(ob$strategy), "the strategy is missing",
           ifelse(ob$strategy %in% model$strategies$name, NA_character_,
                  paste0(.pex_q(ob$strategy), " is not a strategy of the model"))),
    ifelse(!is.na(q), NA_character_,
           if (n_curves == 0L) {
             "the model has no alive state, so no survival curve"
           } else if (psm) {
             paste0(.pex_q(ob$curve), " is not a curve of the model: use ",
                    .pex_q(.pex_os_curve), " or an alive state")
           } else if (des) {
             paste0("a simulation has overall survival only: set the curve to ",
                    .pex_q(.pex_os_curve))
           } else {
             paste0("a Markov model has overall survival only: set the curve to ",
                    .pex_q(.pex_os_curve))
           }),
    ifelse(is.na(ob$time), "the time is missing",
           ifelse(ob$time < 0, "the time cannot be negative", NA_character_)),
    ifelse(is.na(s), "the survival is missing",
           ifelse(s >= 0 & s <= 1, NA_character_,
                  paste0("the survival must be between 0 and 1",
                         ifelse(s > 1 & s <= 100, " (0.85 for 85%)", "")))))
  problem <- vapply(seq_len(nrow(ob)), function(k) {
    p <- problems[k, ]
    if (all(is.na(p))) NA_character_ else paste(p[!is.na(p)], collapse = "; ")
  }, "")
  data.frame(ob, q = q, problem = problem, stringsAsFactors = FALSE)
}

# The rows of each problem, as "row 3" or "rows 1-2, 5" (`item`), with the
# problem and its number of rows: `problem` has one entry per row, NA for a
# usable row.
.pex_row_groups <- function(problem) {
  bad <- which(!is.na(problem))
  lapply(unique(problem[bad]), function(p) {
    rows <- bad[problem[bad] == p]
    runs <- split(rows, cumsum(c(1L, diff(rows) != 1L)))
    ranges <- vapply(runs, function(r) {
      if (length(r) == 1L) format(r) else paste0(r[1L], "-", r[length(r)])
    }, "")
    list(item = paste(if (length(rows) == 1L) "row" else "rows", paste(ranges, collapse = ", ")),
         problem = p, n = length(rows))
  })
}

# One warning per problem, naming its rows, ending with `ending` for one row
# or for several. The rows of observed survival and parameter groups change
# no result, so a row that cannot be used is left out rather than stopping
# the model (D68, D69).
.pex_warn_rows <- function(log, section, problem,
                           ending = c("the row is left out.", "these rows are left out.")) {
  for (g in .pex_row_groups(problem)) {
    log$add("warning", section, g$item, section, " ", g$item, ": ", g$problem, "; ",
            ending[if (g$n == 1L) 1L else 2L])
  }
}

.pex_check_observed <- function(log, model) {
  .pex_warn_rows(log, "Observed survival", .pex_observed(model)$problem)
}

# The groups of parameters for the EVPPI (D69): `groups`, the usable groups by
# name in the order of their first row; `rows`, the problem of each row (NA if
# none); and `problems`, the groups left out and the parameters left out of a
# group, with why. A usable group has two to 100 parameters with a PSA
# distribution, pex_evppi()'s limit (a group of five or more is estimated by
# Gaussian process regression); a parameter repeated in a group counts once.
.pex_parameter_groups <- function(model) {
  pg <- model$parameter_groups
  par <- model$parameters
  uncertain <- par$name[par$dist != "fixed"]
  problems <- cbind(
    ifelse(nzchar(pg$group), NA_character_, "the group has no name"),
    ifelse(!nzchar(pg$parameter), "the parameter is missing",
           ifelse(pg$parameter %in% par$name, NA_character_,
                  paste0(.pex_q(pg$parameter), " is not a parameter of the model"))))
  rows <- vapply(seq_len(nrow(pg)), function(k) {
    p <- problems[k, ]
    if (all(is.na(p))) NA_character_ else paste(p[!is.na(p)], collapse = "; ")
  }, "")
  ok <- is.na(rows)
  groups <- stats::setNames(list(), character(0))
  item <- message <- character(0)
  for (g in unique(pg$group[ok])) {
    lab <- paste0("Parameter group ", .pex_q(g))
    members <- unique(pg$parameter[ok & pg$group == g])
    if (g %in% par$name) {
      item <- c(item, g)
      message <- c(message, paste0(lab, " has the name of a parameter: rename it so the ",
                                   "results are not confused; the group is left out."))
      next
    }
    fixed <- setdiff(members, uncertain)
    if (length(fixed) > 0L) {
      one <- length(fixed) == 1L
      q <- .pex_q(fixed)
      if (!one) q <- paste(paste(q[-length(q)], collapse = ", "), "and", q[length(q)])
      item <- c(item, g)
      message <- c(message, paste0(lab, ": ", q, if (one) " has" else " have",
                                   " no PSA distribution (", if (one) "it is" else "they are",
                                   " fixed), so ", if (one) "it is" else "they are",
                                   " left out of the group."))
    }
    members <- intersect(members, uncertain)
    size <- if (length(members) < 2L) {
      paste(" has fewer than two parameters with a PSA distribution: a single",
            "parameter's EVPPI is shown on its own, so the group is left out.")
    } else if (length(members) > 100L) {
      paste0(" has ", length(members), " parameters with a PSA distribution: the EVPPI ",
             "of a group is estimated for up to 100, so the group is left out.")
    }
    if (is.null(size)) {
      groups[[g]] <- members
    } else {
      item <- c(item, g)
      message <- c(message, paste0(lab, size))
    }
  }
  list(groups = groups, rows = rows,
       problems = data.frame(item = item, message = message, stringsAsFactors = FALSE))
}

.pex_check_parameter_groups <- function(log, model) {
  pg <- .pex_parameter_groups(model)
  .pex_warn_rows(log, "Parameter groups", pg$rows)
  for (k in seq_len(nrow(pg$problems))) {
    log$add("warning", "Parameter groups", pg$problems$item[k], pg$problems$message[k])
  }
}

# The rows of the budget table with why each cannot be used (`problem`, NA
# when it can; D72).
.pex_budget <- function(model) {
  b <- model$budget
  problems <- .pex_budget_row_problems(b, model$strategies$name, rep("", nrow(b)))
  data.frame(b, problem = .pex_join_problems(problems), stringsAsFactors = FALSE)
}

# The problems of rows of people starting each strategy in each year (a
# matrix with a column for each check): those of the budget table, and those
# of its scenarios, whose rows are repeated only within a scenario (`group`).
.pex_budget_row_problems <- function(b, strategies, group) {
  year_ok <- is.finite(b$year) & b$year >= 1 & b$year == round(b$year)
  key <- ifelse(year_ok & nzchar(b$strategy), paste(group, b$year, b$strategy, sep = "\r"),
                NA)
  repeated <- !is.na(key) & (duplicated(key) | duplicated(key, fromLast = TRUE))
  cbind(
    ifelse(is.na(b$year), "the year is missing",
           ifelse(year_ok, NA_character_, "the year must be a whole number of at least 1")),
    ifelse(!nzchar(b$strategy), "the strategy is missing",
           ifelse(b$strategy %in% strategies, NA_character_,
                  paste0(.pex_q(b$strategy), " is not a strategy of the model"))),
    .pex_budget_people_problem(b$current, "current", "no one starts the strategy"),
    .pex_budget_people_problem(b$new, "new", "no one starts the strategy"),
    ifelse(repeated, "there is another row for the same year and strategy", NA_character_))
}

# Why each number of people with one mix (`mix`, "current" or "new") cannot be
# used, NA where it can; `none` says when 0 is the number to enter.
.pex_budget_people_problem <- function(v, mix, none) {
  what <- paste0("the number of people with the ", mix, " mix ")
  ifelse(is.na(v), paste0(what, "is missing (enter 0 if ", none, ")"),
         ifelse(v < 0, paste0(what, "cannot be negative"),
                ifelse(is.finite(v), NA_character_, paste0(what, "is not a finite number"))))
}

# The rows of the scenarios of the budget table with why each cannot be used
# (D214): a scenario changes the people of the years of the budget table, so
# its years go no further than the table's last usable year.
.pex_budget_scenario_rows <- function(model) {
  bs <- model$budget_scenarios
  b <- .pex_budget(model)
  last <- max(0, b$year[is.na(b$problem)])
  problems <- cbind(
    ifelse(!nzchar(bs$scenario), "the scenario has no name",
           ifelse(bs$scenario == "Base case",
                  "the name \"Base case\" is kept for the budget table itself", NA_character_)),
    .pex_budget_row_problems(bs, model$strategies$name, bs$scenario),
    ifelse(is.finite(bs$year) & bs$year > last,
           if (last == 0) "the budget table has no rows for the scenario to change" else
             paste0("the year is after the last year of the budget table (", last, ")"),
           NA_character_))
  data.frame(bs, problem = .pex_join_problems(problems), stringsAsFactors = FALSE)
}

# The rows of the people already in a state at the start of the budget with
# why each cannot be used (D222): only a Markov model can start its cohort in
# any state, and no one is already in a state of death.
.pex_budget_prevalent_rows <- function(model) {
  bp <- model$budget_prevalent
  st <- model$states
  key <- ifelse(nzchar(bp$strategy) & nzchar(bp$state),
                paste(bp$strategy, bp$state, sep = "\r"), NA)
  repeated <- !is.na(key) & (duplicated(key) | duplicated(key, fromLast = TRUE))
  type <- if (model$type != "markov") {
    paste0("people already in a state are counted only in Markov models",
           if (model$type == "psm") {
             ", as the curves of a partitioned survival model start at the start of treatment"
           })
  } else NA_character_
  problems <- cbind(
    rep(type, nrow(bp)),
    ifelse(!nzchar(bp$strategy), "the strategy is missing",
           ifelse(bp$strategy %in% model$strategies$name, NA_character_,
                  paste0(.pex_q(bp$strategy), " is not a strategy of the model"))),
    ifelse(!nzchar(bp$state), "the state is missing",
           ifelse(!bp$state %in% st$name,
                  paste0(.pex_q(bp$state), " is not a health state of the model"),
                  ifelse(bp$state %in% st$name[st$dead],
                         paste0("no one is already in ", .pex_q(bp$state),
                                ", a state of death"), NA_character_))),
    .pex_budget_people_problem(bp$current, "current", "no one is in the state"),
    .pex_budget_people_problem(bp$new, "new", "no one is in the state"),
    ifelse(repeated, "there is another row for the same strategy and state", NA_character_))
  data.frame(bp, problem = .pex_join_problems(problems), stringsAsFactors = FALSE)
}

# The rows of the price changes with why each cannot be used (D214).
.pex_price_change_rows <- function(model) {
  pc <- model$price_changes
  categories <- .pex_cost_names(model)
  what <- if (model$type == "des") "a cost outcome of the simulation" else
    "a cost category of the model"
  year_ok <- is.finite(pc$year) & pc$year >= 1 & pc$year == round(pc$year)
  key <- ifelse(year_ok & nzchar(pc$strategy) & nzchar(pc$category),
                paste(pc$strategy, pc$category, pc$year, sep = "\r"), NA)
  repeated <- !is.na(key) & (duplicated(key) | duplicated(key, fromLast = TRUE))
  problems <- cbind(
    ifelse(!nzchar(pc$strategy), "the strategy is missing",
           ifelse(pc$strategy %in% model$strategies$name, NA_character_,
                  paste0(.pex_q(pc$strategy), " is not a strategy of the model"))),
    ifelse(!nzchar(pc$category), "the cost category is missing",
           ifelse(pc$category %in% categories, NA_character_,
                  paste0(.pex_q(pc$category), " is not ", what))),
    ifelse(is.na(pc$year), "the year is missing",
           ifelse(year_ok, NA_character_, "the year must be a whole number of at least 1")),
    ifelse(is.na(pc$multiplier), "the multiplier is missing",
           ifelse(!is.finite(pc$multiplier), "the multiplier is not a finite number",
                  ifelse(pc$multiplier < 0, "the multiplier cannot be negative",
                         NA_character_))),
    ifelse(repeated, "there is another row for the same strategy, category and year",
           NA_character_))
  data.frame(pc, problem = .pex_join_problems(problems), stringsAsFactors = FALSE)
}

# "runs for 12 years, longer than the time horizon of 10 years" when the
# rows with a usable year go beyond the time horizon, NULL otherwise (also
# when the horizon is missing, which the checks of the settings report). A
# decision tree counts its costs in the year people start, and a simulation's
# costs are 0 after its last event, so no budget is too long for them (D119,
# D168).
.pex_budget_too_long <- function(model, budget) {
  if (model$type %in% c("decision_tree", "des")) return(NULL)
  year <- budget$year[is.finite(budget$year) & budget$year >= 1 &
                        budget$year == round(budget$year)]
  s <- model$settings
  horizon <- .pex_horizon_years(s)
  if (length(year) == 0L || !is.finite(horizon) || max(year) - horizon <= 1e-9) return(NULL)
  paste0("runs for ", max(year), " years, longer than the time horizon of ",
         .pex_num_label(horizon, 3), " years")
}

.pex_check_budget <- function(log, model) {
  b <- .pex_budget(model)
  .pex_warn_rows(log, "Budget table", b$problem,
                 ending = c("the budget impact cannot be computed until the row is fixed.",
                            "the budget impact cannot be computed until these rows are fixed."))
  too_long <- .pex_budget_too_long(model, b)
  if (!is.null(too_long)) {
    log$add("warning", "Budget table", "Time horizon", "The budget ", too_long,
            ": lengthen the time horizon to compute the budget impact.")
  }
  .pex_warn_rows(log, "People already in a state", .pex_budget_prevalent_rows(model)$problem,
                 ending = c("the budget impact cannot be computed until the row is fixed.",
                            "the budget impact cannot be computed until these rows are fixed."))
  .pex_warn_rows(log, "Price changes", .pex_price_change_rows(model)$problem,
                 ending = c("the budget impact cannot be computed until the row is fixed.",
                            "the budget impact cannot be computed until these rows are fixed."))
  .pex_warn_rows(log, "Budget scenarios", .pex_budget_scenario_rows(model)$problem,
                 ending = c("its scenario is not computed until the row is fixed.",
                            "their scenarios are not computed until these rows are fixed."))
}

.pex_run_diagnostics <- function(log, model, out) {
  st <- model$states
  for (s in names(out$diag)) {
    d <- out$diag[[s]]
    for (j in which(d$util_max > 1 + 1e-12)) {
      log$add("warning", "Costs & utilities", st$name[j], "State ", .pex_q(st$name[j]),
              " has a utility above 1 (", signif(d$util_max[j], 4),
              ") in strategy ", .pex_q(s), ".")
    }
    for (j in which(d$cost_min < 0)) {
      log$add("warning", "Costs & utilities", st$name[j], "State ", .pex_q(st$name[j]),
              " has a negative cost (", signif(d$cost_min[j], 4),
              ") in strategy ", .pex_q(s), ".")
    }
    for (j in which(d$dead_out > 1e-12)) {
      log$add("warning", "Transitions", st$name[j], "State ", .pex_q(st$name[j]),
              " is marked as dead but people leave it in strategy ", .pex_q(s), ".")
    }
    # Curves of a partitioned survival model lowered to the curve of a later
    # state: by how much at most, and from which time.
    for (q in seq_len(NROW(d$limited))) {
      lim <- d$limited[q, ]
      log$add("warning", "Survival curves", st$name[lim$state], "In strategy ", .pex_q(s),
              ", the curve of ", .pex_q(st$name[lim$state]), " is above the curve of ",
              .pex_q(st$name[lim$by]), " (by up to ", signif(lim$excess, 3),
              ", first at year ", signif(lim$time, 4), "): it is lowered to that curve, ",
              "so that no share of the cohort is negative.")
    }
    alive_end <- sum(out$trace[[s]][nrow(out$trace[[s]]), !st$dead])
    if (any(st$dead) && alive_end > 0.01) {
      log$add("warning", "Settings", "n_cycles", format(100 * alive_end, digits = 3),
              "% of the cohort is still alive at the end of the time horizon in ",
              "strategy ", .pex_q(s), ". Use a longer horizon for a lifetime analysis.")
    }
  }

  # Mistakes that leave the model valid (D67), named once for all the
  # strategies they occur in.
  strategies <- names(out$diag)
  in_strategies <- function(x) {
    if (length(x) > 1L && length(x) == length(strategies)) return("in every strategy")
    paste0("in ", if (length(x) == 1L) "strategy " else "strategies ",
           paste(.pex_q(x), collapse = ", "))
  }
  # Without cost categories the cost range stays infinite.
  nonzero <- function(lo, hi) is.finite(lo) && is.finite(hi) && (lo != 0 || hi != 0)
  for (j in seq_len(nrow(st))) {
    q <- .pex_q(st$name[j])
    dead_utility <- dead_cost <- no_qaly <- character()
    ever <- FALSE
    for (s in strategies) {
      d <- out$diag[[s]]
      share <- out$trace[[s]][, j]
      ever <- ever || any(share > 0)
      if (st$dead[j] && any(share > 0)) {
        if (nonzero(d$util_min[j], d$util_max[j])) dead_utility <- c(dead_utility, s)
        if (nonzero(d$cost_min[j], d$cost_max[j])) dead_cost <- c(dead_cost, s)
      }
      # People in the state at the end of a cycle: a starting state that
      # everyone leaves in the first cycle gives them no time there to value.
      if (!st$dead[j] && any(share[-1L] > 0) && !nonzero(d$util_min[j], d$util_max[j])) {
        no_qaly <- c(no_qaly, s)
      }
    }
    if (length(dead_utility) > 0L) {
      log$add("warning", "Costs & utilities", st$name[j], "State ", q, " is marked as dead ",
              "but has a utility per cycle ", in_strategies(dead_utility), ", which everyone ",
              "who has died keeps until the end of the time horizon.")
    }
    if (length(dead_cost) > 0L) {
      log$add("warning", "Costs & utilities", st$name[j], "State ", q, " is marked as dead ",
              "but has a cost per cycle ", in_strategies(dead_cost), ", which everyone who ",
              "has died keeps until the end of the time horizon. Use the one-off values for ",
              "a cost of dying, counted once.")
    }
    if (length(no_qaly) > 0L) {
      log$add("warning", "Costs & utilities", st$name[j], "State ", q, " counts towards ",
              "life years but has a utility of 0 ", in_strategies(no_qaly), ": people in it ",
              "gain no QALYs. If it is a dead state, mark it as dead.")
    }
    if (!ever) {
      log$add("warning", "States", st$name[j], "No one is ever in state ", q,
              if (length(strategies) > 1L) ", in any strategy", ": check ",
              if (model$type == "psm") "the survival curves." else "the transitions into it.")
    }
  }

  .pex_warn_same_strategies(log, strategies, out)
}

# Strategies whose discounted and undiscounted costs, QALYs and life years in
# the base case (`out`, the engine's output) all agree, in groups.
.pex_warn_same_strategies <- function(log, strategies, out) {
  tot <- rbind(out$cost[1L, ], out$qaly[1L, ], out$ly[1L, ], out$cost_undisc[1L, ],
               out$qaly_undisc[1L, ], out$ly_undisc[1L, ])
  grouped <- logical(length(strategies))
  for (a in seq_along(strategies)) {
    if (grouped[a]) next
    same <- vapply(seq_along(strategies), function(b) {
      b > a && !grouped[b] && all(abs(tot[, b] - tot[, a]) <= 1e-12 * pmax(1, abs(tot[, a])))
    }, TRUE)
    if (!any(same)) next
    grouped[same] <- TRUE
    group <- strategies[c(a, which(same))]
    log$add("warning", "Strategies", paste(group, collapse = ", "), "Strategies ",
            paste(.pex_q(group), collapse = ", "), " give the same costs, QALYs and life ",
            "years: check that the inputs where they differ, such as a treatment effect or a ",
            "drug cost, are entered.")
  }
}

# Validates and, if the structure is sound, runs the base case. Returns the
# checks and (when successful) the raw engine output.
.pex_check_and_run <- function(model) {
  checks <- .pex_check_structure(model)
  if (any(checks$severity == "error")) {
    return(list(checks = checks, out = NULL, run_checks = .pex_checks_df()))
  }
  log <- .pex_new_log()
  des <- model$type == "des"
  out <- tryCatch({
    prep <- .pex_prepare(model)
    if (des) {
      .pex_des_engine(prep, rbind(.pex_base_values(model)), "base case", keep_patients = TRUE)
    } else {
      .pex_engine(prep, rbind(.pex_base_values(model)), run_labels = "base case",
                  keep_cycles = TRUE)
    }
  }, error = function(e) {
    log$add("error", "Run", "", conditionMessage(e))
    NULL
  })
  if (!is.null(out)) {
    switch(model$type, des = .pex_des_diagnostics(log, model, out),
           decision_tree = .pex_tree_diagnostics(log, model, out),
           .pex_run_diagnostics(log, model, out))
  }
  extra <- .pex_log_df(log)
  list(checks = .pex_join_checks(checks, extra), out = out, run_checks = extra)
}

# Two sets of checks as one.
.pex_join_checks <- function(a, b) {
  .pex_checks_df(c(a$severity, b$severity), c(a$section, b$section), c(a$item, b$item),
                 c(a$message, b$message))
}

#' Check a PExEasy model
#'
#' Checks the structure of the model (names, links between tables, formulas,
#' distributions) and, if it is sound, runs the base case to check every
#' transition matrix and value numerically.
#'
#' Warnings point to values that are unusual but may be intended, and to
#' mistakes that leave a model valid but change its results: parameters,
#' calculations or tables that no formula of the model uses (a scenario's
#' formula for a calculation counts as a use), a dead state with a utility
#' or a cost per cycle, a state not marked as dead that people stay in with
#' a utility of 0, a state no one is ever in, strategies that give the same
#' costs, QALYs and life years, and a parameter above 0 whose normal
#' distribution gives values below 0 in more than 0.1% of PSA samples (except
#' parameters used where a negative value is valid, directly or through
#' calculations: inside `exp()`, as the value of a density or distribution
#' function or the mean or location of a normal, lognormal, logistic or
#' uniform distribution, in the coefficients of a spline curve, as a
#' Gompertz shape, a lognormal's `meanlog`, a generalised gamma's `mu` or `Q`,
#' or `waning_hr()`'s `start` or `time_on_tx`; in simulations, also through
#' items and the reactions that set them, as the mean or location of a
#' normal, lognormal or logistic distribution, flexsurv's Gompertz shape or
#' generalised gamma `mu` or `Q`, `mvrnorm()`'s `mu`, a coefficient of
#' `draw_tte()` that can be negative for its distribution, or `qtimecov()`'s
#' mean or `meanlog`; not as the shape of the conditional Gompertz
#' functions, which do not handle a shape of 0 or below). Rows of observed
#' survival that cannot be used (an unknown strategy or curve, a missing or
#' negative time, a survival outside 0 to 1) are warnings too, as the data
#' change no result; they are left out.
#'
#' @param model A `pex_model` from [pex_model()].
#'
#' @return A data frame of class `pex_checks` with columns `severity`
#'   (`"error"` or `"warning"`), `section`, `item` and `message`. A model with
#'   no errors can be run with [pex_run()].
#' @export
#'
#' @examples
#' pex_validate(pex_example("hiv"))
pex_validate <- function(model) {
  model <- .pex_read_model(model, "pex_validate")
  .pex_check_and_run(model)$checks
}

#' List what a model needs before its results are used
#'
#' Goes through the tasks a sound model needs done: a name, two or more
#' strategies, the source and the uncertainty of each parameter, a utility in
#' each alive state, costs, no errors, the warnings reviewed and, for a model
#' with survival curves, observed survival to compare them with. The app
#' shows the tasks left as *Next steps* and all of them at step 8 *Check*,
#' and [pex_report()] lists them.
#'
#' A task is `"to do"` when what was found changes the results or their use:
#' the model has no name of its own (it is called "Untitled model"), one
#' strategy, parameters without a source (their column `source`), an alive state
#' without a utility in a strategy (a missing utility counts as 0), no costs,
#' or errors. It is `"check"` when what was found may be intended: warnings,
#' parameters fixed in the PSA (a list price is certain), or survival curves
#' with no observed survival that can be used. The two tasks on parameters
#' are left out of a model without parameters, and the task on observed
#' survival out of a model without survival curves: neither a partitioned
#' survival model nor one whose calculations or transitions use a survival
#' helper such as `tp_weibull()`. In a patient-level simulation, the tasks on
#' utilities and costs are to add an outcome of kind `"qaly"` and one of kind
#' `"cost"`, and there is no task on observed survival. In a decision tree,
#' they are to give every strategy QALYs at its nodes and to add a cost at a
#' node, and there is no task on observed survival either.
#'
#' @param model A `pex_model` from [pex_model()].
#' @param checks The checks of the same model, from [pex_validate()] or the
#'   `checks` of the results of [pex_run()]; by default they are computed.
#'
#' @return A data frame of class `pex_checklist` with a row per task and
#'   columns `item` (the task), `status` (`"done"`, `"to do"` or `"check"`),
#'   `message` (what was found) and `step` (where the app does the task).
#' @seealso [pex_validate()] for the errors and warnings.
#' @export
#'
#' @examples
#' pex_checklist(pex_example("cancer_psm"))
pex_checklist <- function(model, checks = NULL) {
  model <- .pex_read_model(model, "pex_checklist")
  if (is.null(checks)) {
    checks <- .pex_check_and_run(model)$checks
  } else if (!inherits(checks, "pex_checks")) {
    stop("pex_checklist(): 'checks' must be the result of pex_validate() for the model.",
         call. = FALSE)
  }
  # 'a', 'b' and 'c'; past five, the first five and "and 2 more".
  listing <- function(x) {
    n <- length(x)
    if (n > 5L) return(paste0(paste(x[1:5], collapse = ", "), " and ", n - 5L, " more"))
    if (n == 1L) x else paste0(paste(x[-n], collapse = ", "), " and ", x[n])
  }
  count <- function(n, one, more) paste(n, if (n == 1L) one else more)
  given <- function(x) !is.na(x) & nzchar(trimws(x))
  task <- function(item, step, done, message, open = "to do") {
    c(item = item, status = if (done) "done" else open, message = message, step = step)
  }

  named <- given(model$name) && model$name != "Untitled model"
  n_strategies <- nrow(model$strategies)
  des <- model$type == "des"
  tree <- model$type == "decision_tree"
  outcome_kinds <- model$outcomes$kind[nzchar(model$outcomes$variable)]

  p <- model$parameters
  no_source <- p$name[!given(p$source)]
  fixed <- p$name[p$dist == "fixed"]

  strategies <- model$strategies$name
  alive <- model$states$name[!model$states$dead]
  sv <- model$state_values
  with_utility <- sv$value == "utility" & given(sv$expression)
  lacking <- lapply(alive, \(s) setdiff(strategies, sv$strategy[with_utility & sv$state == s]))
  no_utility <- vapply(which(lengths(lacking) > 0L), function(i) {
    if (length(lacking[[i]]) == length(strategies)) return(.pex_q(alive[i]))
    paste0(.pex_q(alive[i]), " (in ", listing(.pex_q(lacking[[i]])), ")")
  }, "")

  costs <- rbind(model$state_values, model$entry_values,
                 if (!des) model$start_values)
  costed <- unique(costs$state[costs$value %in% model$cost_categories$name &
                                 given(costs$expression)])
  # A decision tree's QALYs and costs are values of its nodes (D119).
  nv <- model$node_values
  no_qaly <- setdiff(strategies, nv$strategy[nv$value == "qaly" & given(nv$expression)])
  costed_nodes <- unique(nv$node[nv$value %in% model$cost_categories$name &
                                   given(nv$expression)])

  n_err <- sum(checks$severity == "error")
  n_warn <- sum(checks$severity == "warning")

  helpers <- c(.pex_survival_funs, .pex_curve_funs)
  uses_helper <- function(text) {
    e <- tryCatch(.pex_parse(text, "Checklist"), error = function(err) NULL)
    any(all.names(e) %in% helpers)
  }
  has_curves <- !des && !tree && (model$type == "psm" ||
    any(vapply(c(model$calculations$expression, model$transitions$expression), uses_helper,
               logical(1))))
  n_observed <- if (has_curves) sum(is.na(.pex_observed(model)$problem)) else 0L

  rows <- rbind(
    task("Name the model", "Build > 1. Start", named,
         if (named) paste0("The model is called ", .pex_q(model$name), ".") else
           "The model has no name of its own: reports and saved files show the name."),
    task("Compare two or more strategies", "Build > 4. Strategies", n_strategies > 1L,
         if (n_strategies > 1L) paste0("The model compares ", n_strategies, " strategies.") else
           paste("The model has one strategy: add the strategies to compare it with, such as",
                 "current care.")),
    if (nrow(p) > 0L) {
      task("Give the source of each parameter", "Build > 5. Parameters",
           length(no_source) == 0L,
           if (length(no_source) == 0L) "Every parameter has a source." else
             paste0(count(length(no_source), "parameter has", "parameters have"),
                    " no source: ", listing(.pex_q(no_source)),
                    ". Say in the Source column where each value comes from: a study, a ",
                    "database or an assumption."))
    },
    if (nrow(p) > 0L) {
      task("Give uncertain parameters a distribution", "Build > 5. Parameters",
           length(fixed) == 0L, open = "check",
           if (length(fixed) == 0L) "Every parameter has a distribution for the PSA." else
             paste0(count(length(fixed), "parameter is", "parameters are"),
                    " fixed in the PSA: ", listing(.pex_q(fixed)), ". Give ",
                    if (length(fixed) == 1L) "it" else "each",
                    " a distribution unless its value is certain, such as a list price."))
    },
    if (des) {
      task("Add a QALY outcome", "Build > 7. Reactions and outcomes",
           "qaly" %in% outcome_kinds,
           if ("qaly" %in% outcome_kinds) "An outcome of kind 'qaly' counts the QALYs." else
             paste("No outcome is of kind 'qaly', so every strategy gives 0 QALYs: add the",
                   "item that holds the utility as an outcome."))
    } else if (tree) {
      task("Add QALYs", "Build > 7. Costs and effects", length(no_qaly) == 0L,
           if (length(no_qaly) == 0L) "Every strategy has QALYs at its nodes." else
             paste0("Strategies without QALYs at any node, which gives them 0 QALYs: ",
                    listing(.pex_q(no_qaly)), "."))
    } else {
      task("Give each alive state a utility", "Build > 7. Costs and utilities",
           length(no_utility) == 0L,
           if (length(no_utility) == 0L) "Every alive state has a utility in every strategy." else
             paste0("Alive states without a utility, which counts as 0: ", listing(no_utility),
                    "."))
    },
    if (des) {
      n_cost <- sum(outcome_kinds == "cost")
      task("Add a cost outcome", "Build > 7. Reactions and outcomes", n_cost > 0L,
           if (n_cost > 0L) paste(count(n_cost, "outcome counts", "outcomes count"),
                                  "costs.") else
             paste("No outcome is of kind 'cost', so every strategy costs 0: add the items",
                   "that hold the costs as outcomes."))
    } else if (tree) {
      task("Add costs", "Build > 7. Costs and effects", length(costed_nodes) > 0L,
           if (length(costed_nodes) > 0L) paste0(count(length(costed_nodes), "node has",
                                                       "nodes have"), " costs.") else
             paste("No node has a cost: add the costs of the nodes, such as the cost of each",
                   "strategy's drug at the first node."))
    } else {
      task("Add costs", "Build > 7. Costs and utilities", length(costed) > 0L,
           if (length(costed) > 0L) paste0(count(length(costed), "state has", "states have"),
                                           " costs.") else
             paste("No state has a cost: add the costs per cycle in each state, or one-off",
                   "costs on entering one."))
    },
    task("Fix the errors", "Build > 8. Check", n_err == 0L,
         if (n_err == 0L) "The model has no errors." else
           paste(count(n_err, "error stops", "errors stop"), "the model from running.")),
    task("Review the warnings", "Build > 8. Check", n_warn == 0L, open = "check",
         if (n_warn == 0L) "The model has no warnings." else
           paste(count(n_warn, "warning points", "warnings point"),
                 "to values that may be intended or to likely mistakes.")),
    if (has_curves) {
      task("Compare the survival with observed data", "Results > Survival", n_observed > 0L,
           open = "check",
           if (n_observed > 0L) paste(count(n_observed, "point", "points"),
                                      "of observed data to compare the curves with.") else
             paste("No observed data to compare the model's curves with: enter",
                   "Kaplan-Meier estimates from the trial at a few times."))
    })
  structure(data.frame(rows, row.names = NULL, stringsAsFactors = FALSE),
            class = c("pex_checklist", "data.frame"))
}

.pex_assert_model <- function(model) {
  if (!inherits(model, "pex_model")) {
    stop("'model' must be a pex_model created with pex_model().", call. = FALSE)
  }
}

# A model given to an exported function, read as pex_model() reads its
# inputs, so that a model edited in R works like one built with pex_model()
# (D71). A model that is already normalised comes back identical.
.pex_read_model <- function(model, fn, analysis = FALSE) {
  .pex_assert_model(model)
  .pex_warn_unknown(model, fn)
  model <- .pex_as_model(model)
  if (analysis) model <- .pex_without_excluded(model, fn)
  model
}

# The model an analysis runs (item 126): without the strategies left out of
# the analyses, and their rows in every table with a strategy column. The
# comparator cannot be left out, nor every strategy.
.pex_without_excluded <- function(model, fn) {
  st <- model$strategies
  out <- st$name[st$excluded %in% TRUE]
  if (length(out) == 0L) return(model)
  if (length(out) == nrow(st)) {
    stop(fn, "(): every strategy is left out of the analyses: keep at least one.",
         call. = FALSE)
  }
  comp <- model$settings$comparator
  if (!is.null(comp) && !is.na(comp) && comp %in% out) {
    stop(fn, "(): the comparator ", .pex_q(comp), " is left out of the analyses: choose ",
         "another comparator in the settings, or keep it.", call. = FALSE)
  }
  x <- unclass(model)
  x$strategies <- st[!st$name %in% out, , drop = FALSE]
  for (sec in .pex_sections) {
    df <- x[[sec]]
    if (is.data.frame(df) && "strategy" %in% names(df)) {
      x[[sec]] <- df[!df$strategy %in% out, , drop = FALSE]
    }
  }
  .pex_as_model(x)
}

# Warns about the elements, settings and columns of a model (or of a model
# file) that PExEasy does not use: normalising drops them, so a misspelled
# name would otherwise be lost without a word.
.pex_warn_unknown <- function(x, fn) {
  name_list <- function(prefix, names, known, suffix = "") {
    names <- setdiff(names, known)
    if (length(names) == 0L) return(character(0))
    paste0(prefix, .pex_q(names), suffix)
  }
  unknown <- name_list("element ", names(x), c("spec_version", "type", "name", "description",
                                               "settings", "analysis_settings", .pex_sections))
  if (is.list(x[["settings"]])) {
    unknown <- c(unknown, name_list("setting ", names(x[["settings"]]), names(pex_settings())))
  }
  if (is.list(x[["analysis_settings"]])) {
    unknown <- c(unknown, name_list("analysis setting ", names(x[["analysis_settings"]]),
                                    names(pex_analysis_settings())))
  }
  # A section can be a data frame or a list of columns; tables can also be a
  # list of tables, whose names are their own: then the columns other than x
  # and y of each table, when .pex_norm_tables() can read the list (a list it
  # refuses gets its error alone). A matrix is read by its columns, as a data
  # frame is, except text in one column, which holds the names of the
  # sections read by their names (.pex_named_df()).
  for (sec in .pex_sections) {
    v <- x[[sec]]
    if (is.matrix(v)) {
      if (ncol(v) == 0L || (ncol(v) == 1L && is.character(v) &&
                            sec %in% c("states", "strategies", "cost_categories", "events",
                                       "nodes"))) {
        next
      }
      cn <- colnames(v)
      named <- !is.na(cn) & nzchar(cn)
      unknown <- c(unknown,
                   name_list("column ", cn[named], names(.pex_cols[[sec]]),
                             paste0(" of ", .pex_q(sec))),
                   if (is.null(cn) || !all(named)) {
                     paste0("columns without names of ", .pex_q(sec))
                   })
    } else if (is.data.frame(v) ||
               (is.list(v) && (sec != "tables" || .pex_tables_as_columns(v)))) {
      unknown <- c(unknown, name_list("column ", names(v), names(.pex_cols[[sec]]),
                                      paste0(" of ", .pex_q(sec))))
    } else if (is.list(v) && !is.null(tryCatch(.pex_norm_tables(v), error = \(err) NULL))) {
      for (k in seq_along(v)) {
        unknown <- c(unknown, name_list("column ", .pex_table_cols(v[[k]]), c("x", "y"),
                                        paste0(" of table ", .pex_q(names(v)[k]))))
      }
    }
  }
  if (length(unknown) > 0L) {
    msg <- paste0(fn, "(): these names are not part of a PExEasy model and are ignored: ",
                  paste(unknown, collapse = "; "), ". Check their spelling (see ?pex_model).")
    # The class and the names let the app say the same in its own words.
    warning(structure(class = c("pex_unknown_names", "warning", "condition"),
                      list(message = msg, call = NULL, names = unknown)))
  }
}

# Two models give the same results when they differ at most in their observed
# survival, groups of parameters, budget table, price changes, budget
# scenarios and people already in a state at the start, calibration targets
# and parameters to calibrate, analysis settings and the parameters' sources,
# which no result of the model uses.
.pex_same_results <- function(a, b) {
  neutral <- c("observed", "parameter_groups", "budget", "price_changes", "budget_scenarios",
               "budget_prevalent", "calibration_targets", "calibration_parameters",
               "analysis_settings", "review_notes", "expected", "present", "dossier",
               "front", "cell_links", "sealed")
  # A parameter's source changes no result (D234).
  strip <- function(m) {
    m <- m[!names(m) %in% neutral]
    if (is.data.frame(m$parameters)) m$parameters$source <- NULL
    m
  }
  identical(strip(a), strip(b))
}

.pex_stop_on_errors <- function(checks) {
  err <- checks$message[checks$severity == "error"]
  .pex_stop_on_problems(err, paste0("The model has ", length(err), " error",
                                    if (length(err) > 1L) "s"))
}

.pex_stop_on_problems <- function(problems, what) {
  if (length(problems) > 0L) {
    stop(what, ":\n", paste0("  - ", utils::head(problems, 10L), collapse = "\n"),
         if (length(problems) > 10L) "\n  ...", call. = FALSE)
  }
}

# Print methods -------------------------------------------------------------------

#' @export
print.pex_model <- function(x, ...) {
  m <- .pex_read_model(x, "print")
  s <- m$settings
  des <- m$type == "des"
  tree <- m$type == "decision_tree"
  cat("PExEasy", switch(m$type, psm = "partitioned survival model:",
                         des = "patient-level simulation:", decision_tree = "decision tree:",
                         "Markov model:"),
      if (nzchar(m$name)) m$name else "(untitled)", "\n")
  if (nzchar(m$description)) cat(strwrap(m$description, prefix = "  "), sep = "\n")
  if (des) {
    cat("  Events:     ", paste(m$events$name, collapse = ", "), "\n")
  } else if (tree) {
    n_end <- sum(!m$nodes$name %in% m$nodes$parent)
    cat("  Nodes:       ", nrow(m$nodes), " (", n_end, if (n_end == 1L) " end node)" else
          " end nodes)", "\n", sep = "")
  } else {
    cat("  States:     ", paste(m$states$name, collapse = ", "), "\n")
  }
  cat("  Strategies: ", paste(m$strategies$name, collapse = ", "), "\n")
  cat("  Parameters: ", nrow(m$parameters), " (", sum(m$parameters$dist != "fixed"),
      " with a PSA distribution), calculations: ", nrow(m$calculations), "\n", sep = "")
  n_cor <- nrow(m$correlations)
  if (n_cor > 0L) {
    cat("  Correlations: ", n_cor, if (n_cor == 1L) " pair" else " pairs",
        " of parameters (PSA)\n", sep = "")
  }
  if (des) {
    cat("  Items:      ", nrow(m$items), ", reactions: ", nrow(m$reactions), ", outcomes: ",
        nrow(m$outcomes), "\n", sep = "")
    cat("  Patients:   ", format(s$patients, big.mark = ","), " (seed ", s$simulation_seed,
        "); values accumulate ", s$accumulate, "\n", sep = "")
    rs <- m$resources
    if (nrow(rs) > 0L) {
      cat("  Resources:  ", paste0(rs$name, ifelse(rs$kind == "shared", " (shared value)", ""),
                                  collapse = ", "),
          if (s$constrained) "; shared by the patients of each strategy" else
            "; not constrained", "\n", sep = "")
    } else if (s$constrained) {
      cat("  Resources:  none; constrained (the events of all the patients of a strategy in ",
          "time order)\n", sep = "")
    }
    cat("  Discount:   costs ", 100 * s$discount_costs, "%, effects ",
        100 * s$discount_effects, "% (continuous)\n", sep = "")
  } else if (!tree) {
    cat("  Cycles:     ", s$n_cycles, " of ", format(s$cycle_length, digits = 4),
        if (identical(s$cycle_length, 1)) " year" else " years",
        " (horizon ", format(.pex_horizon_years(s), digits = 4), " years)\n",
        sep = "")
    cat("  Discount:   costs ", 100 * s$discount_costs, "%, effects ",
        100 * s$discount_effects, "% (", s$discount_timing,
        if (.pex_discount_by_year(s)) " of each year" else " of cycle", "); correction: ",
        s$correction, "\n", sep = "")
  }
  len <- if (des || tree) integer() else .pex_tracked_states(m)
  tracked <- which(len > 1L)
  if (length(tracked) > 0L) {
    cat("  Time in state: tracked for ",
        paste0(.pex_q(names(len)[tracked]), " (", len[tracked], " cycles)", collapse = ", "),
        "\n", sep = "")
  }
  if (nrow(m$scenarios) > 0L) {
    cat("  Scenarios:  ", paste(unique(m$scenarios$scenario), collapse = ", "), "\n")
  }
  n_sub <- nrow(m$subgroups)
  if (n_sub > 0L) {
    cat("  Subgroups:  ", n_sub,
        if (all(.pex_blank_weight(m$subgroups$weight))) "(equal weights)" else "(weighted)", "\n")
  }
  n_obs <- if (tree) 0L else nrow(m$observed)
  if (n_obs > 0L) {
    cat("  Observed survival: ", n_obs, if (n_obs == 1L) " point" else " points",
        " to compare with the model\n", sep = "")
  }
  n_groups <- length(unique(m$parameter_groups$group))
  if (n_groups > 0L) cat("  Parameter groups: ", n_groups, " for the EVPPI\n", sep = "")
  n_years <- length(unique(m$budget$year[!is.na(m$budget$year)]))
  if (n_years > 0L) {
    cat("  Budget table: ", n_years, if (n_years == 1L) " year" else " years",
        " of people starting the strategies\n", sep = "")
  }
  n_targets <- nrow(m$calibration_targets)
  n_calibrated <- nrow(m$calibration_parameters)
  if (!tree && n_targets + n_calibrated > 0L) {
    cat("  Calibration: ", n_targets, if (n_targets == 1L) " target, " else " targets, ",
        n_calibrated, if (n_calibrated == 1L) " parameter" else " parameters",
        " to calibrate\n", sep = "")
  }
  invisible(x)
}

# The line that comes with the warnings wherever they show (D67, D143): only
# the model can tell whether a warning is a mistake.
.pex_warnings_note <- paste("Read each warning in the light of the model: it may point to a",
                            "mistake or to something intended, and may or may not be harmless.")

#' @export
print.pex_checks <- function(x, ...) {
  # Checks with some of their columns, such as ch[, c("section", "message")],
  # print as the data frame they are.
  if (!all(c("severity", "section", "message") %in% names(x))) return(NextMethod())
  if (nrow(x) == 0L) {
    cat("No problems found.\n")
    return(invisible(x))
  }
  n_err <- sum(x$severity == "error")
  n_warn <- sum(x$severity == "warning")
  cat(n_err, " error", if (n_err != 1L) "s", " and ", n_warn, " warning",
      if (n_warn != 1L) "s", ":\n", sep = "")
  for (k in seq_len(nrow(x))) {
    cat(sprintf("  [%s] %s: %s\n", toupper(x$severity[k]), x$section[k],
                x$message[k]))
  }
  if (n_warn > 0L) cat(strwrap(.pex_warnings_note), sep = "\n")
  invisible(x)
}

#' @export
print.pex_checklist <- function(x, ...) {
  heading <- c("to do" = "To do", check = "To check", done = "Done")
  n <- vapply(names(heading), \(s) sum(x$status == s), 1L)
  cat("Checklist: ", n[["to do"]], " to do, ", n[["check"]], " to check, ", n[["done"]],
      " done\n", sep = "")
  for (s in names(heading)) {
    k <- which(x$status == s)
    if (length(k) == 0L) next
    cat("\n", heading[[s]], ":\n", sep = "")
    for (i in k) {
      cat(strwrap(paste0(x$item[i], " (", x$step[i], "): ", x$message[i]),
                  width = getOption("width") - 2L, indent = 2L, exdent = 4L), sep = "\n")
    }
  }
  invisible(x)
}

# Cost-effectiveness thresholds by country (D273): the values HTA bodies and
# governments state or use, checked in December 2026, with their sources.
.pex_thresholds <- data.frame(
  country = c("England", "Scotland", "Netherlands", "Netherlands", "Netherlands", "Ireland",
              "United States", "Japan", "Thailand", "Brazil", "Poland"),
  body = c("NICE", "SMC", "Zorginstituut Nederland", "Zorginstituut Nederland",
           "Zorginstituut Nederland", "HSE and NCPE", "ICER", "C2H", "HITAP and NHSO",
           "CONITEC", "AOTMiT"),
  case = c("Standard", "Standard (NICE's range)", "Burden of disease 0.1 to 0.4",
           "Burden of disease 0.41 to 0.7", "Burden of disease 0.71 to 1", "Medicines",
           "Health-benefit price benchmarks", "Standard", "Standard", "Reference value",
           "Statutory"),
  currency = c("GBP", "GBP", "EUR", "EUR", "EUR", "EUR", "USD", "JPY", "THB", "BRL", "PLN"),
  threshold = c(25000, 25000, 20000, 50000, 80000, 45000, 100000, 5000000, 160000, 40000, 270624),
  upper = c(35000, 35000, NA, NA, NA, NA, 150000, NA, NA, 120000, NA),
  note = c(
    "From 2026; the upper end where other benefits or uncertainty justify it.",
    "SMC has no fixed threshold and refers to NICE's range.",
    "Reference values by proportional shortfall (burden of disease), not hard limits.",
    "Reference values by proportional shortfall (burden of disease), not hard limits.",
    "Reference values by proportional shortfall (burden of disease), not hard limits.",
    paste("Used in agreements with industry before 2021 (with 20,000 for some technologies);",
          "the agreements of 2021 and of 2026 to 2029 name none, and the NCPE still reports",
          "results at 20,000 and 45,000."),
    "A range of prices per QALY, from the lower to the upper benchmark.",
    paste("Prices are adjusted above it, with steps at 7.5 and 10 million; 7.5, 11.25 and 15",
          "million where special consideration applies (see the guideline)."),
    "Unchanged since 2013.",
    paste("One GDP per capita in 2022, updated with it; up to three times for rare or severe",
          "diseases and children."),
    paste("Three times GDP per capita (3 x 90,208), set by Statistics Poland's notice of 29",
          "October 2026 until the next one, each autumn: check the current value.")),
  source = c(
    "NICE health technology evaluations manual (2022, reviewed March 2026).",
    "SMC, Guidance to submitting companies (October 2026), section 6.11.",
    "Zorginstituut Nederland, Cost-effectiveness in practice (2015).",
    "Zorginstituut Nederland, Cost-effectiveness in practice (2015).",
    "Zorginstituut Nederland, Cost-effectiveness in practice (2015).",
    paste("McCullagh et al., PharmacoEconomics Open (2021); Expanding health technology",
          "assessment towards broader value: Ireland as a case study, IJTAHC; Framework",
          "Agreement on the Supply and Pricing of Medicines 2026-2029 (3 March 2026); NCPE",
          "technical summaries (2026)."),
    "ICER, 2023-2026 Value Assessment Framework.",
    paste("C2H, Guideline for cost-effectiveness evaluation (2026 edition); Central Social",
          "Insurance Medical Council, paper of 2 December 2026."),
    "HITAP; Thai National List of Essential Medicines decisions (2013 onwards).",
    "CONITEC, final recommendations on cost-effectiveness thresholds (2022).",
    paste("Refund Act of 12 May 2011, article 12, point 13; notice of the President of",
          "Statistics Poland of 29 October 2026 (Monitor Polski 2026, item 1061).")),
  stringsAsFactors = FALSE)

#' Cost-effectiveness thresholds by country
#'
#' The thresholds per QALY that HTA bodies and governments state or use
#' (D273), checked in December 2026 with their sources: a value, an upper
#' value where they give a range, and notes on how each is used. Thresholds
#' change and are rarely hard limits: check the current document before a
#' submission. Poland's is a rule, three times GDP per capita, whose value is
#' set by Statistics Poland's notice each autumn: the value here is that of
#' its notice of 29 October 2026 (D395).
#'
#' @param country Countries to list; by default all.
#'
#' @return A data frame with `country`, `body`, `case`, `currency`,
#'   `threshold`, `upper` (`NA` without a range), `note` and `source`.
#' @seealso [pex_hta_presets()], [pex_apply_preset()]
#' @export
#'
#' @examples
#' pex_thresholds()[, c("country", "case", "currency", "threshold", "upper")]
pex_thresholds <- function(country = NULL) {
  out <- .pex_thresholds
  if (!is.null(country)) {
    if (!is.character(country) || !all(country %in% out$country)) {
      stop("pex_thresholds(): 'country' must be among ",
           paste(.pex_q(unique(out$country)), collapse = ", "), ".", call. = FALSE)
    }
    out <- out[out$country %in% country, , drop = FALSE]
  }
  rownames(out) <- NULL
  out
}

# The edits of the model drawn with the mouse (D312). A state is added
# through the states grid's own path, so it gets what a state added there
# gets; a transition's formula is set in some strategies, adding its row where
# there is none.
.pex_add_state <- function(model, name, dead = FALSE) {
  st <- model$states
  rows <- data.frame(.id = c(paste0("r", seq_len(nrow(st))), ""), name = c(st$name, name),
                     description = c(st$description, ""), initial = c(st$initial, 0),
                     dead = c(st$dead, isTRUE(dead)),
                     max_cycle_in_state = c(st$max_cycle_in_state, NA),
                     stringsAsFactors = FALSE)
  out <- .pex_grid_set(model, "states", rows)
  if (!is.null(out$error)) stop(out$error, call. = FALSE)
  out$model
}

.pex_set_transition <- function(model, from, to, strategies, expression) {
  x <- unclass(model)
  tr <- x$transitions
  for (s in strategies) {
    k <- which(tr$strategy == s & tr$from == from & tr$to == to)
    if (length(k) > 0L) {
      tr$expression[k] <- expression
    } else {
      tr <- rbind(tr, data.frame(strategy = s, from = from, to = to, expression = expression,
                                 stringsAsFactors = FALSE))
    }
  }
  x$transitions <- tr
  .pex_as_model(x)
}
