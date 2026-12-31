# The checks of a model's sections, formulas and structure ---------------------

# Validation ----------------------------------------------------------------------

.pex_checks_df <- function(severity = character(), section = character(),
                           item = character(), message = character()) {
  structure(data.frame(severity = severity, section = section, item = item,
                       message = message, stringsAsFactors = FALSE),
            class = c("pex_checks", "data.frame"))
}

.pex_new_log <- function() {
  log <- new.env(parent = emptyenv())
  log$rows <- list()
  log$add <- function(severity, section, item, ...) {
    log$rows[[length(log$rows) + 1L]] <- c(severity, section, item,
                                           paste0(...))
  }
  log
}

.pex_log_df <- function(log) {
  if (length(log$rows) == 0L) return(.pex_checks_df())
  m <- do.call(rbind, log$rows)
  .pex_checks_df(m[, 1], m[, 2], m[, 3], m[, 4])
}

.pex_q <- function(x) paste0("'", x, "'")

.pex_check_names <- function(log, section, label, names, max_chars = .pex_max_name_chars) {
  if (any(!nzchar(names))) {
    log$add("error", section, "", label, " names cannot be empty.")
  }
  dup <- unique(names[duplicated(names) & nzchar(names)])
  for (d in dup) log$add("error", section, d, label, " names must be unique: ",
                         .pex_q(d), " is used more than once.")
  long <- names[nchar(names) > max_chars]
  for (l in long) log$add("error", section, l, label, " name ", .pex_q(l),
                          " is longer than ", max_chars, " characters.")
}

# `suffixes` are endings a name cannot have (WARDEN's, in simulations).
.pex_check_identifiers <- function(log, section, label, names,
                                   reserved = .pex_reserved_names(), suffixes = character()) {
  for (nm in names[nzchar(names)]) {
    ending <- suffixes[endsWith(nm, suffixes)]
    if (!grepl("^[A-Za-z][A-Za-z0-9_.]*$", nm)) {
      log$add("error", section, nm, label, " ", .pex_q(nm), " is not a valid ",
              "name: start with a letter and use only letters, numbers, '_' ",
              "and '.'.")
    } else if (nm %in% reserved) {
      log$add("error", section, nm, label, " ", .pex_q(nm), " is a reserved ",
              "name; choose another.")
    } else if (length(ending) > 0L) {
      log$add("error", section, nm, label, " ", .pex_q(nm), " is a reserved name: ",
              "the simulation engine gives names ending in ", .pex_q(ending[1L]),
              " to its own values; choose another.")
    }
  }
}

.pex_check_settings <- function(log, model) {
  s <- model$settings
  ok_num <- function(x) is.numeric(x) && length(x) == 1L && is.finite(x)
  # A simulation (see .pex_check_des_settings()) and a decision tree have no
  # cycles.
  cohort <- !model$type %in% c("des", "decision_tree")
  # A simulation's clock in another unit (item 221).
  unit <- s$time_unit %||% "years"
  if (!identical(unit, "years")) {
    if (!identical(model$type, "des")) {
      log$add("error", "Settings", "time_unit", "The unit of time is for simulations; a ",
              "cohort model's cycles take their length in years (cycle_unit shows it).")
    } else if (any(model$resources$kind == "units")) {
      log$add("error", "Settings", "time_unit", "A clock in ", unit, " is not for models ",
              "with resources of units, whose statistics are kept in years: use years.")
    }
  }
  if (cohort && (!ok_num(s$cycle_length) || s$cycle_length <= 0)) {
    log$add("error", "Settings", "cycle_length",
            "Cycle length must be a positive number of years.")
  }
  if (cohort && (!ok_num(s$n_cycles) || s$n_cycles != round(s$n_cycles) ||
                 s$n_cycles < 1 || s$n_cycles > .pex_max_cycles)) {
    log$add("error", "Settings", "n_cycles", "The number of cycles must be a ",
            "whole number between 1 and ", .pex_max_cycles, ".")
  }
  for (k in c("discount_costs", "discount_effects")) {
    lab <- if (k == "discount_costs") "costs" else "effects"
    v <- s[[k]]
    if (!ok_num(v) || v < 0 || v >= 1) {
      log$add("error", "Settings", k, "The discount rate for ", lab,
              " must be at least 0% and less than 100% per year.")
    } else if (v > 0.15) {
      log$add("warning", "Settings", k, "The discount rate for ", lab, " is ",
              signif(100 * v, 4), "% per year, which is unusually high (guidelines ",
              "use about 1.5% to 5%).")
    }
    # A parameter of the setting's name holds the rate (item 109), per year.
    row <- match(k, model$parameters$name)
    if (is.na(row)) next
    unit <- model$parameters$unit[row] %||% ""
    if (model$type %in% c("markov", "psm") && !(unit %in% c("", "years", "per year"))) {
      log$add("error", "Parameters", k, "The parameter ", .pex_q(k), " holds the discount ",
              "rate for ", lab, " per year: leave its unit blank.")
    } else if (model$type == "des") {
      log$add("warning", "Parameters", k, "A simulation takes its discount rate for ", lab,
              " from the settings: the parameter ", .pex_q(k), " does not change it.")
    }
  }
  .pex_check_cycle_changes(log, model)
  # The exact time in each state needs rates (item 207).
  if (identical(s$correction, "exact") &&
      !(model$type == "markov" && identical(s$transitions, "rates"))) {
    log$add("error", "Settings", "correction", "The exact time in each state integrates the ",
            "yearly rates of a Markov model: choose transitions = \"rates\", or another ",
            "within-cycle correction.")
  }
  # The PSA's copula and random number generator (items 227, 232); files
  # written before have neither.
  if (!is.null(s$psa_copula) && !isTRUE(s$psa_copula %in% .pex_choices$psa_copula)) {
    log$add("error", "Settings", "psa_copula", "The PSA's copula must be \"gaussian\" or ",
            "\"t\".")
  }
  if (!is.null(s$psa_copula_df) && (!ok_num(s$psa_copula_df) || s$psa_copula_df <= 0)) {
    log$add("error", "Settings", "psa_copula_df", "The t copula's degrees of freedom must be ",
            "a number above 0.")
  }
  if (!is.null(s$psa_rng) && !isTRUE(s$psa_rng %in% .pex_choices$psa_rng)) {
    log$add("error", "Settings", "psa_rng", "The PSA's random number generator must be one of ",
            paste(.pex_choices$psa_rng, collapse = ", "), ".")
  }
  # Rates that change after some years (D249), in one or more steps (D261),
  # for cohort models.
  after <- s$discount_after %||% NA_real_
  if (!all(is.na(after))) {
    if (anyNA(after) || any(!is.finite(after)) || any(after <= 0) || is.unsorted(after, TRUE)) {
      log$add("error", "Settings", "discount_after", "The years after which the discount ",
              "rates change must be numbers above 0, each above the one before, or empty ",
              "for one rate.")
    } else if (model$type == "des") {
      log$add("error", "Settings", "discount_after", "A simulation discounts at one rate: ",
              "rates that change after some years are for Markov and partitioned survival ",
              "models.")
    } else if (cohort && ok_num(s$n_cycles) && ok_num(s$cycle_length) &&
               after[1L] >= .pex_horizon_years(s)) {
      log$add("warning", "Settings", "discount_after", "The discount rates change after ",
              .pex_num_label(after[1L], 6), " years, at or after the time horizon, so the ",
              "later rates are not used.")
    }
    for (k in c("discount_costs_after", "discount_effects_after")) {
      v <- s[[k]] %||% NA_real_
      what <- if (k == "discount_costs_after") "costs" else "effects"
      if (!length(v) %in% c(1L, length(after))) {
        log$add("error", "Settings", k, "Give one later discount rate for ", what, ", or one ",
                "for each of the ", length(after), " changes.")
      } else if (any(!is.na(v) & !(is.finite(v) & v >= 0 & v < 1))) {
        log$add("error", "Settings", k, "The discount rate for ", what, " after the change ",
                "must be at least 0% and less than 100% per year.")
      }
    }
  }
  if (!ok_num(s$wtp) || s$wtp < 0) {
    log$add("error", "Settings", "wtp",
            "The willingness-to-pay threshold must be a number of at least 0.")
  }
  if (!is.na(s$comparator) && !s$comparator %in% model$strategies$name) {
    log$add("error", "Settings", "comparator", "Comparator strategy ",
            .pex_q(s$comparator), " does not exist.")
  }
  # The general population's risk of death as the lowest (D225) and its
  # utilities by age (D226); the formula of the age at the start is checked
  # with the others (.pex_compile()).
  mt <- s$mortality_table
  un <- s$utility_norms
  has_mt <- length(mt) == 1L && !is.na(mt)
  has_un <- length(un) == 1L && !is.na(un)
  if (!has_mt && !has_un) return(invisible())
  if (!model$type %in% c("markov", "psm")) {
    tree <- model$type != "des"
    if (has_mt) {
      log$add("error", "Settings", "mortality_table", "The general population's risk of ",
              "death as the lowest is for Markov and partitioned survival models; ",
              if (tree) {
                "a decision tree has no time."
              } else {
                "a simulation draws death from other causes in its formulas."
              })
    }
    if (has_un) {
      log$add("error", "Settings", "utility_norms", "Utilities that fall with age as the ",
              "general population's are for Markov and partitioned survival models; ",
              if (tree) {
                "a decision tree has no time."
              } else {
                "a simulation gives utilities by age in its formulas."
              })
    }
    return(invisible())
  }
  # A table with a second key (such as sex) takes the cohort's share in each
  # of its values at the start, which then follow those still alive (D393).
  keys_of <- function(tn) {
    by <- suppressWarnings(as.numeric(model$tables$by[model$tables$name == tn]))
    if (length(by) == 0L || all(is.na(by))) NULL else sort(unique(by[!is.na(by)]))
  }
  mt_keys <- if (has_mt) keys_of(mt)
  un_keys <- if (has_un) keys_of(un)
  if (has_mt) {
    y <- model$tables$y[model$tables$name == mt]
    if (length(y) == 0L) {
      log$add("error", "Settings", "mortality_table", "There is no lookup table ",
              .pex_q(mt), " for the general population's risk of death: add a country's ",
              "life table (5. Parameters, Lookup tables) or choose another table.")
    } else if (any(!is.finite(y) | y < 0 | y > 1)) {
      log$add("error", "Settings", "mortality_table", "The table ", .pex_q(mt),
              " must hold yearly probabilities of death, from 0 to 1.")
    }
    if (!any(model$states$dead)) {
      log$add("error", "Settings", "mortality_table", "The general population's risk of ",
              "death needs a state marked as dead (3. Health states).")
    }
  }
  if (has_un) {
    y <- model$tables$y[model$tables$name == un]
    if (length(y) == 0L) {
      log$add("error", "Settings", "utility_norms", "There is no lookup table ",
              .pex_q(un), " for the general population's utilities: add utility norms ",
              "(5. Parameters, Lookup tables) or choose another table.")
    } else if (any(!is.finite(y) | y <= 0 | y > 1)) {
      log$add("error", "Settings", "utility_norms", "The table ", .pex_q(un),
              " must hold the general population's utilities, above 0 and at most 1.")
    } else if (!is.null(un_keys) && !identical(un_keys, mt_keys)) {
      log$add("error", "Settings", "utility_norms", "The table ", .pex_q(un), " has a second ",
              "key: the general population's utilities by a key follow each group's share ",
              "of those still alive, so the risk of death must come from a table with the ",
              "same keys (", paste(format(un_keys), collapse = ", "), ").")
    }
  }
  keys <- mt_keys %||% un_keys
  has_shares <- length(s$population_shares) == 1L && !is.na(s$population_shares)
  if (!is.null(keys) && !has_shares) {
    log$add("error", "Settings", "population_shares", "The general population's table ",
            .pex_q(if (is.null(mt_keys)) un else mt), " has a second key: give the cohort's ",
            "share in each of its values at the start, such as 1: share_men; 2: 1 - ",
            "share_men (the keys are ", paste(format(keys), collapse = ", "), ").")
  } else if (!is.null(keys)) {
    given <- tryCatch(.pex_parse_shares(s$population_shares, model$parameters$name,
                                        unique(model$tables$name),
                                        .pex_function_defs(model))$keys,
                      error = function(err) NULL)
    if (!is.null(given) && !setequal(given, keys)) {
      log$add("error", "Settings", "population_shares", "The cohort's shares at the start ",
              "must give each key of the general population's table once: the keys are ",
              paste(format(keys), collapse = ", "), ", and the shares give ",
              paste(format(sort(given)), collapse = ", "), ".")
    }
  } else if (has_shares) {
    log$add("warning", "Settings", "population_shares", "The cohort's shares at the start ",
            "are not used: no general population's table has a second key.")
  }
  if (length(s$start_age) != 1L || is.na(s$start_age)) {
    log$add("error", "Settings", "start_age", "Give the cohort's age at the start, a ",
            "number or a parameter, for the general population's ",
            if (has_mt && has_un) {
              "risk of death and utilities."
            } else if (has_mt) {
              "risk of death."
            } else {
              "utilities."
            })
  }
}

.pex_check_states <- function(log, model) {
  st <- model$states
  if (nrow(st) == 0L) {
    log$add("error", "States", "", "Add at least one health state.")
    return(invisible())
  }
  .pex_check_names(log, "States", "State", st$name)
  if (nrow(st) == 1L) {
    log$add("warning", "States", st$name, "The model has a single state.")
  }
  # A partitioned survival model takes its starting shares from the curves and
  # checks its dead state in .pex_check_psm().
  if (model$type != "psm") {
    if (any(!is.finite(st$initial)) || any(st$initial < 0)) {
      log$add("error", "States", "initial", "Initial proportions must be numbers ",
              "of at least 0.")
    } else if (abs(sum(st$initial) - 1) > 1e-6) {
      log$add("error", "States", "initial", "Initial proportions must sum to 1 ",
              "(they sum to ", format(sum(st$initial), digits = 6), ").")
    }
    if (!any(st$dead)) {
      log$add("warning", "States", "", "No state is marked as dead, so life ",
              "years count every state.")
    }
  }
  lim <- st$max_cycle_in_state
  for (k in which(!is.na(lim) & !(is.finite(lim) & lim >= 1 & lim == round(lim)))) {
    log$add("error", "States", st$name[k], "State ", .pex_q(st$name[k]), ": the ",
            "time in the state can be tracked up to a whole number of cycles of ",
            "at least 1; leave it empty to track it over the whole time horizon.")
  }
}

.pex_check_strategies <- function(log, model) {
  sg <- model$strategies
  if (nrow(sg) == 0L) {
    log$add("error", "Strategies", "", "Add at least one strategy.")
    return(invisible())
  }
  .pex_check_names(log, "Strategies", "Strategy", sg$name)
  if (nrow(sg) == 1L) {
    log$add("warning", "Strategies", sg$name, "Add a second strategy to ",
            "compare costs and effects.")
  }
}

# The names a cost category cannot have: the other values of states share
# their column, and a tree's values are also its probabilities and life years
# (D119).
.pex_reserved_categories <- function(type) {
  c("utility", "qaly", if (identical(type, "decision_tree")) c("probability", "ly"))
}

.pex_check_categories <- function(log, model) {
  cc <- model$cost_categories
  if (nrow(cc) == 0L) {
    log$add("warning", "Costs", "", "There are no cost categories, so all ",
            "costs are zero.")
    return(invisible())
  }
  .pex_check_names(log, "Costs", "Cost category", cc$name)
  for (nm in intersect(cc$name, .pex_reserved_categories(model$type))) {
    log$add("error", "Costs", nm, "Cost category ", .pex_q(nm),
            " is a reserved name; choose another.")
  }
  for (k in which(!cc$unit %in% c("", .pex_cost_unit_names))) {
    log$add("error", "Costs", cc$name[k], "Cost category ", .pex_q(cc$name[k]),
            ": the unit must be \"cycle\" or \"year\" (not ", .pex_q(cc$unit[k]), ").")
  }
}

# Outcomes counted in their own units (D255): names as cost categories have,
# none of a cost category or of another value of the states, and known
# units and directions. A simulation counts its outcomes in its own section.
.pex_check_natural_outcomes <- function(log, model) {
  no <- model$natural_outcomes
  if (is.null(no) || nrow(no) == 0L) return(invisible())
  if (model$type == "des") {
    log$add("warning", "Outcomes", "", "A simulation counts its outcomes in its outcomes of ",
            "kind \"other\", so its outcomes counted in their own units are not used.")
    return(invisible())
  }
  .pex_check_names(log, "Outcomes", "Outcome", no$name)
  taken <- c(.pex_reserved_categories(model$type), model$cost_categories$name)
  for (nm in intersect(no$name, taken)) {
    log$add("error", "Outcomes", nm, "Outcome ", .pex_q(nm), " has the name of ",
            if (nm %in% model$cost_categories$name) "a cost category" else "another value",
            "; choose another.")
  }
  for (k in which(!no$unit %in% .pex_cost_unit_names)) {
    log$add("error", "Outcomes", no$name[k], "Outcome ", .pex_q(no$name[k]),
            ": the unit must be \"cycle\" or \"year\" (not ", .pex_q(no$unit[k]), ").")
  }
  for (k in which(!no$better %in% c("fewer", "more"))) {
    log$add("error", "Outcomes", no$name[k], "Outcome ", .pex_q(no$name[k]),
            ": better must be \"fewer\" or \"more\" (not ", .pex_q(no$better[k]), ").")
  }
}

# Parameters used where a negative value is valid, directly or through the
# formulas that give names their values (calculations, and a simulation's
# items and the reactions that set them): inside exp(), as the value or the
# mean or location of pnorm() or plogis(), or in an argument of
# .pex_signed_args (a spline curve's coefficients, a Gompertz shape, a
# lognormal meanlog, a generalised gamma's mu and Q, waning_hr()'s start and
# time on treatment) or, in simulations, of .pex_des_signed_args, and in
# those of draw_tte() and qtimecov() that take any number for the
# distribution. The warning about normal distributions below 0 does not
# apply to them (D67, D70, D74, D110, D129).
.pex_signed_parameters <- function(model) {
  # Calls are matched against the functions the formulas call: the
  # sandbox's (the web version has no WARDEN waning_hr(), for one), then
  # WARDEN's templates, as the checks of simulations match them, then the
  # functions of stats, MASS and flexsurv, by name: only the desktop runs
  # simulations.
  sandbox <- .pex_sandbox()
  templates <- c(.pex_des_compiled, .pex_des_seeded, .pex_des_timed)
  function_of <- function(fn) {
    f <- get0(fn, envir = sandbox, mode = "function", inherits = FALSE)
    if (is.null(f)) f <- templates[[fn]]
    if (is.null(f)) {
      pkg <- if (fn %in% .pex_des_stats_funs) "stats"
             else if (fn == "mvrnorm") "MASS"
             else "flexsurv"
      f <- getExportedValue(pkg, fn)
    }
    f
  }
  signed_args <- c(.pex_signed_args, .pex_des_signed_args)
  matched <- c(names(signed_args), "draw_tte", "qtimecov")
  # The arguments of `m`, a call of `fn` matched to its arguments, that take
  # any number. qtimecov()'s distribution is "exp" unless given.
  args_of <- function(fn, m) {
    if (!fn %in% c("draw_tte", "qtimecov")) return(signed_args[[fn]])
    dist <- m[["dist"]]
    if (fn == "qtimecov" && is.null(dist)) dist <- "exp"
    if (!is.character(dist) || length(dist) != 1L) return(NULL)
    if (fn == "draw_tte") return(.pex_draw_tte_signed[[dist]])
    pars <- .pex_qtimecov_pars[[dist]]
    names(pars)[vapply(pars, \(p) p[[2L]] == "any", TRUE)]
  }
  signed_vars <- function(e) {
    if (!is.call(e)) return(character())
    fn <- if (is.symbol(e[[1L]])) as.character(e[[1L]]) else ""
    found <- if (fn == "exp") {
      all.vars(e)
    } else if (fn %in% matched) {
      m <- tryCatch(match.call(function_of(fn), e), error = \(err) NULL)
      if (!is.null(m)) unlist(lapply(args_of(fn, m), \(arg) all.vars(m[[arg]])))
    }
    c(found, unlist(lapply(as.list(e)[-1L], signed_vars)))
  }
  parse_all <- function(text) {
    lapply(text, \(x) tryCatch(.pex_parse(x, ""), error = \(err) NULL))
  }
  calc <- model$calculations
  calc_expr <- parse_all(calc$expression)
  value_names <- calc$name
  value_expr <- calc_expr
  if (model$type == "des") {
    rx <- model$reactions
    sets <- rx$action == "set"
    item_expr <- parse_all(model$items$expression)
    react_expr <- parse_all(rx$expression)
    formulas <- c(item_expr, parse_all(model$resources$expression), react_expr,
                  parse_all(rx$condition))
    value_names <- c(value_names, model$items$name, rx$target[sets])
    value_expr <- c(value_expr, item_expr, react_expr[sets])
  } else {
    formulas <- parse_all(if (model$type == "decision_tree") {
      model$node_values$expression
    } else {
      c(model$transitions$expression, model$curves$expression,
        if (model$type == "markov") model$initial_shares$expression,
        model$state_values$expression, model$entry_values$expression,
        model$start_values$expression)
    })
  }
  found <- unique(unlist(lapply(c(formulas, calc_expr), signed_vars)))
  repeat {
    more <- setdiff(unlist(lapply(value_expr[value_names %in% found], all.vars)), found)
    if (length(more) == 0L) break
    found <- c(found, more)
  }
  intersect(found, model$parameters$name)
}

.pex_check_parameters <- function(log, model) {
  p <- model$parameters
  signed <- NULL
  for (k in seq_len(nrow(p))) {
    nm <- p$name[k]
    lab <- paste0("Parameter ", .pex_q(nm), ": ")
    v <- p$value[k]
    se <- p$se[k]
    lo <- p$min[k]
    hi <- p$max[k]
    if (!is.finite(v)) {
      log$add("error", "Parameters", nm, lab, "the value is missing or not a number.")
      next
    }
    u <- p$unit[k] %||% ""
    if (nzchar(u) && !u %in% c(names(.pex_param_units), .pex_dimension_units)) {
      log$add("error", "Parameters", nm, lab, "unknown unit ", .pex_q(u), ". Use one of: ",
              paste(c(names(.pex_param_units), .pex_dimension_units), collapse = ", "),
              ", or none.")
    } else if (u %in% names(.pex_param_units) && identical(p$dist[k], "dirichlet")) {
      log$add("error", "Parameters", nm, lab, "a share of a Dirichlet group has no time or ",
              "rate unit.")
    }
    d <- p$dist[k]
    if (!d %in% .pex_choices$dist) {
      log$add("error", "Parameters", nm, lab, "unknown distribution ",
              .pex_q(d), ". Use one of: ",
              paste(.pex_choices$dist, collapse = ", "), ".")
      next
    }
    need_se <- function(dname) {
      if (!is.finite(se) || se <= 0) {
        log$add("error", "Parameters", nm, lab, "a ", dname, " distribution ",
                "needs a standard error greater than 0.")
        return(FALSE)
      }
      TRUE
    }
    switch(d,
      normal = {
        below <- if (need_se("normal") && v > 0) stats::pnorm(0, v, se) else 0
        if (below > 0.001 && is.null(signed)) signed <- .pex_signed_parameters(model)
        if (below > 0.001 && !nm %in% signed) {
          log$add("warning", "Parameters", nm, lab, "its normal distribution gives values ",
                  "below 0 in ", signif(100 * below, 2), "% of PSA samples. If it cannot be ",
                  "negative, as a cost or a probability cannot, a gamma, lognormal or ",
                  "(between 0 and 1) beta distribution keeps it in range.")
        }
      },
      beta = {
        if (v <= 0 || v >= 1) {
          log$add("error", "Parameters", nm, lab, "a beta distribution needs ",
                  "a value strictly between 0 and 1.")
        } else if (need_se("beta") && se^2 >= v * (1 - v)) {
          log$add("error", "Parameters", nm, lab, "the standard error is too ",
                  "large for a beta distribution with mean ", v, " (it must be ",
                  "below ", signif(sqrt(v * (1 - v)), 4), ").")
        }
      },
      gamma = {
        if (v <= 0) {
          log$add("error", "Parameters", nm, lab, "a gamma distribution ",
                  "needs a value greater than 0.")
        } else {
          need_se("gamma")
        }
      },
      lognormal = {
        if (v <= 0) {
          log$add("error", "Parameters", nm, lab, "a lognormal distribution ",
                  "needs a value greater than 0.")
        } else {
          need_se("lognormal")
        }
      },
      uniform = {
        if (!is.finite(lo) || !is.finite(hi) || lo >= hi) {
          log$add("error", "Parameters", nm, lab, "a uniform distribution ",
                  "needs min below max.")
        } else if (v < lo || v > hi) {
          log$add("warning", "Parameters", nm, lab, "the value is outside ",
                  "the uniform range [", lo, ", ", hi, "].")
        }
      },
      triangular = {
        if (!is.finite(lo) || !is.finite(hi) || lo >= hi) {
          log$add("error", "Parameters", nm, lab, "a triangular ",
                  "distribution needs min below max.")
        } else if (v < lo || v > hi) {
          log$add("error", "Parameters", nm, lab, "the value (the mode of the ",
                  "triangular distribution) must be between min and max.")
        }
      },
      pert = {
        if (!is.finite(lo) || !is.finite(hi) || lo >= hi) {
          log$add("error", "Parameters", nm, lab, "a PERT distribution needs min below max.")
        } else if (v < lo || v > hi) {
          log$add("error", "Parameters", nm, lab, "the value (the mode of the PERT ",
                  "distribution) must be between min and max.")
        }
      },
      truncnormal = ,
      truncgamma = ,
      trunclognormal = {
        # A normal, gamma or lognormal distribution cut at min and max (D209,
        # D329): its value is the mean (the lognormal's median) before the cut.
        kind <- c(truncnormal = "normal", truncgamma = "gamma", trunclognormal = "lognormal")[[d]]
        if (kind != "normal" && v <= 0) {
          log$add("error", "Parameters", nm, lab, "a truncated ", kind, " distribution ",
                  "needs a value greater than 0.")
        } else if (!need_se(paste("truncated", kind))) {
          NULL
        } else if (is.finite(lo) && is.finite(hi) && lo >= hi) {
          log$add("error", "Parameters", nm, lab, "a truncated ", kind, " distribution needs ",
                  "min below max.")
        } else if (kind != "normal" && is.finite(hi) && hi <= 0) {
          log$add("error", "Parameters", nm, lab, "a truncated ", kind, " distribution needs ",
                  "a max above 0.")
        } else if ((is.finite(lo) && v < lo) || (is.finite(hi) && v > hi)) {
          log$add("error", "Parameters", nm, lab, "the value (the ",
                  if (kind == "lognormal") "median" else "mean", " of the ", kind,
                  " distribution before it is cut) must be between min and max.")
        } else if (!is.finite(lo) && !is.finite(hi)) {
          log$add("warning", "Parameters", nm, lab, "a truncated ", kind, " distribution ",
                  "without a min or a max is a ", kind, " distribution: give the bounds that ",
                  "cut it.")
        }
      },
      shiftedgamma = ,
      shiftedlognormal = {
        # A gamma or lognormal distribution that starts at min (item 230).
        kind <- sub("^shifted", "", d)
        if (!is.finite(lo)) {
          log$add("error", "Parameters", nm, lab, "a shifted ", kind, " distribution needs ",
                  "min, where it starts.")
        } else if (!(v > lo)) {
          log$add("error", "Parameters", nm, lab, "the value (the ",
                  if (kind == "lognormal") "median" else "mean", " of the shifted ", kind,
                  " distribution) must be above min, where it starts.")
        } else {
          need_se(paste("shifted", kind))
        }
      },
      dirichlet = {
        if (v <= 0 || v >= 1) {
          log$add("error", "Parameters", nm, lab, "a Dirichlet distribution needs a value ",
                  "strictly between 0 and 1 (where an analysis, scenario or subgroup sets ",
                  "other probabilities of its group, it takes what they leave of 1).")
        }
      },
      fixed = ,
      samples = NULL
    )
    has_lo <- is.finite(p$dsa_low[k])
    has_hi <- is.finite(p$dsa_high[k])
    if (xor(has_lo, has_hi)) {
      log$add("warning", "Parameters", nm, lab, "DSA needs both a low and a ",
              "high value; this parameter will not be varied.")
    } else if (has_lo && has_hi && (v < min(p$dsa_low[k], p$dsa_high[k]) ||
                                    v > max(p$dsa_low[k], p$dsa_high[k]))) {
      log$add("warning", "Parameters", nm, lab, "the base value is outside ",
              "the DSA range.")
    }
  }
  .pex_check_samples(log, model)
  .pex_check_dirichlet(log, model)
}

# The groups of probabilities drawn together from a Dirichlet distribution
# (D183). Each parameter whose distribution is "dirichlet" is in one row of
# the table, with a count above 0; a group has two or more such parameters,
# whose values add up to 1. Rows of parameters with another distribution
# are not used. While a row has a problem, the checks of the groups wait. A
# value far from its count's share of the group's total is reported: the
# draws keep the values as their means.
.pex_check_dirichlet <- function(log, model) {
  p <- model$parameters
  dr <- model$dirichlet
  members <- p$name[p$dist == "dirichlet"]
  for (nm in setdiff(members, dr$parameter)) {
    log$add("error", "Parameters", nm, "Parameter ", .pex_q(nm), ": a Dirichlet distribution ",
            "needs the parameter in a group of the Dirichlet table, with its count.")
  }
  if (nrow(dr) == 0L) return(invisible(NULL))
  usable <- TRUE
  repeated <- duplicated(dr$parameter)
  for (k in seq_len(nrow(dr))) {
    nm <- dr$parameter[k]
    problem <- if (!nzchar(dr$group[k])) {
      "give the name of its group."
    } else if (!nzchar(nm)) {
      "choose a parameter."
    } else if (!nm %in% p$name) {
      paste0(.pex_q(nm), " is not a parameter of the model.")
    } else if (repeated[k]) {
      paste0(.pex_q(nm), " is in more than one row: a parameter can be in one group only.")
    } else if (!is.finite(dr$count[k]) || dr$count[k] <= 0) {
      "the count must be a number greater than 0."
    }
    if (!is.null(problem)) {
      log$add("error", "Dirichlet", nm, "Dirichlet row ", k, ": ", problem)
      usable <- FALSE
    } else if (!nm %in% members) {
      log$add("warning", "Dirichlet", nm, "Dirichlet row ", k, ": ", .pex_q(nm),
              " has the distribution ", p$dist[match(nm, p$name)], ", so the PSA does not ",
              "use this row.")
    }
  }
  if (!usable) return(invisible(NULL))
  for (g in .pex_dirichlet_groups(model)) {
    lab <- paste0("Dirichlet group ", .pex_q(g$group), ": ")
    if (length(g$parameter) < 2L) {
      log$add("error", "Dirichlet", g$parameter, lab, "a group needs two or more parameters ",
              "with the distribution dirichlet, such as the probabilities of all the ways ",
              "out of a state.")
      next
    }
    v <- g$value
    if (any(!is.finite(v) | v <= 0 | v >= 1)) next
    if (abs(sum(v) - 1) > 0.001) {
      log$add("error", "Dirichlet", paste(g$parameter, collapse = ", "), lab, "the values of ",
              .pex_and(.pex_q(g$parameter)), " add up to ", .pex_num_label(sum(v), 6),
              ", not 1: a group holds probabilities that add up to 1, such as those of all ",
              "the ways out of a state.")
      next
    }
    share <- g$count / sum(g$count)
    off <- which(abs(v - share) > 5e-4)
    if (length(off) > 0L) {
      k <- off[1L]
      log$add("warning", "Dirichlet", g$parameter[k], lab, "the value of ",
              .pex_q(g$parameter[k]), " (", .pex_num_label(v[k], 6), ") is not its count's ",
              "share of the group's total (", .pex_num_label(g$count[k], 6), " of ",
              .pex_num_label(sum(g$count), 6), ", ", .pex_num_label(share[k], 6), "). The PSA ",
              "draws the group around the values, with the total of the counts as its weight ",
              "of evidence.")
    }
  }
  invisible(NULL)
}

# The groups of the Dirichlet table (D183), in the order of their first
# rows: each with its name, its parameters with the distribution
# "dirichlet" in the order of its rows, their columns in the parameters
# table, values and counts, and the parameters of the Dirichlet
# distribution, alpha: the values' shares of their sum times the total of
# the counts, so that the draws have the values as their means and the
# counts' total as their concentration. Rows whose parameter has another
# distribution, or is repeated, are left out.
.pex_dirichlet_groups <- function(model) {
  dr <- model$dirichlet
  if (is.null(dr) || nrow(dr) == 0L) return(list())
  p <- model$parameters
  col <- match(dr$parameter, p$name)
  keep <- !is.na(col) & !duplicated(dr$parameter) & nzchar(dr$group)
  keep[keep] <- p$dist[col[keep]] == "dirichlet"
  dr <- dr[keep, , drop = FALSE]
  col <- col[keep]
  rows <- split(seq_len(nrow(dr)), factor(dr$group, unique(dr$group)))
  unname(lapply(rows, function(r) {
    value <- p$value[col[r]]
    list(group = dr$group[r[1L]], parameter = dr$parameter[r], col = col[r], value = value,
         count = dr$count[r], alpha = value / sum(value) * sum(dr$count[r]))
  }))
}

# The sets of samples for the PSA (D127) and the parameters drawn from them.
# The problems of rows come first, one message per kind (and per unknown
# parameter) at its first row; while there are any, the checks of the sets
# wait. Each parameter of a set then has one value for each sample from 1 to
# the set's last, is in one set only and, if drawn from it, has its value
# within the range of its samples.
.pex_check_samples <- function(log, model) {
  p <- model$parameters
  sm <- model$samples
  # A set can have a million rows: the checks look at the names of the sets
  # and parameters first, and at each row only to find a problem.
  set_names <- unique(sm$set)
  par_names <- unique(sm$parameter)
  drawn <- p$name[p$dist == "samples"]
  for (nm in setdiff(drawn, par_names)) {
    log$add("error", "Parameters", nm, "Parameter ", .pex_q(nm), ": a samples distribution ",
            "needs its samples in the samples table.")
  }
  if (nrow(sm) == 0L) return(invisible(NULL))
  sec <- "Samples"
  num <- \(x) format(x, scientific = FALSE, trim = TRUE)
  # A (set, parameter) pair is one key, numbered by its first row.
  set_id <- match(sm$set, set_names)
  par_id <- match(sm$parameter, par_names)
  key <- (set_id - 1) * length(par_names) + par_id
  first <- which(!duplicated(key))
  # Samples that the PSA does not use, of the parameters with another
  # distribution.
  k <- match(sm$parameter[first], p$name)
  unused <- first[!is.na(k) & nzchar(sm$set[first]) & p$dist[k] != "samples"]
  for (r in unused) {
    log$add("warning", sec, sm$parameter[r], "Samples: set ", .pex_q(sm$set[r]),
            " has samples of ", .pex_q(sm$parameter[r]), ", whose distribution is ",
            p$dist[match(sm$parameter[r], p$name)], ", so the PSA does not use them.")
  }
  row_error <- function(rows, ...) {
    more <- length(rows) - 1L
    log$add("error", sec, "", "Samples row ", rows[1L],
            if (more > 0L) {
              paste0(" (and ", formatC(more, format = "d", big.mark = ","), " more ",
                     if (more == 1L) "row" else "rows", ")")
            }, ": ", ...)
  }
  s <- sm$sample
  r <- range(s)
  whole <- all(is.finite(r)) && r[1L] >= 1 && all(s == round(s))
  bad <- list(
    if (all(nzchar(set_names))) integer(0) else which(!nzchar(sm$set)),
    if (whole) integer(0) else which(!is.finite(s) | s < 1 | s != round(s)),
    if (all(nzchar(par_names))) integer(0) else which(!nzchar(sm$parameter)))
  rules <- c("give the name of its set.", "the sample must be a whole number of 1 or more.",
             "choose a parameter.")
  for (j in seq_along(bad)) if (length(bad[[j]]) > 0L) row_error(bad[[j]], rules[j])
  unknown <- par_names[nzchar(par_names) & !par_names %in% p$name]
  for (nm in unknown) {
    row_error(which(sm$parameter == nm), .pex_q(nm), " is not a parameter of the model.")
  }
  values <- if (all(is.finite(range(sm$value)))) integer(0) else which(!is.finite(sm$value))
  if (length(values) > 0L) row_error(values, "the value must be a finite number.")
  if (any(lengths(bad) > 0L) || length(unknown) > 0L || length(values) > 0L) {
    return(invisible(NULL))
  }
  sets <- split(sm$set[first], sm$parameter[first])
  several <- names(sets)[lengths(sets) > 1L]
  for (nm in several) {
    log$add("error", sec, nm, "Samples: ", .pex_q(nm), " is in more than one set (",
            .pex_and(.pex_q(sets[[nm]])), "): a parameter can be in one set only.")
  }
  # Each set's last sample, and each key's rows in the order of the keys.
  last <- vapply(split(sm$sample, set_id), max, 0)
  for (g in split(seq_len(nrow(sm)), match(key, key[first]))) {
    s <- sm$sample[g]
    set <- sm$set[g[1L]]
    nm <- sm$parameter[g[1L]]
    d <- anyDuplicated(s)
    if (d > 0L) {
      log$add("error", sec, nm, "Samples: set ", .pex_q(set), " gives sample ", num(s[d]),
              " of ", .pex_q(nm), " more than once (rows ", .pex_and(g[s == s[d]]), ").")
    } else if (length(s) < last[[set_id[g[1L]]]]) {
      u <- sort(s)
      missing <- match(FALSE, u == seq_along(u))
      if (is.na(missing)) missing <- length(u) + 1L
      log$add("error", sec, nm, "Samples: set ", .pex_q(set), " has no value of ", .pex_q(nm),
              " for sample ", num(missing), ".")
    }
  }
  by_parameter <- split(sm$value, par_id)
  lo <- stats::setNames(vapply(by_parameter, min, 0), par_names)
  hi <- stats::setNames(vapply(by_parameter, max, 0), par_names)
  for (k in which(p$dist == "samples" & p$name %in% sm$parameter & !p$name %in% several)) {
    nm <- p$name[k]
    v <- p$value[k]
    if (is.finite(v) && (v < lo[[nm]] || v > hi[[nm]])) {
      log$add("warning", "Parameters", nm, "Parameter ", .pex_q(nm), ": the value (",
              .pex_num_label(v, 6), ") is outside the range of its samples (",
              .pex_num_label(lo[[nm]], 6), " to ", .pex_num_label(hi[[nm]], 6), ").")
    }
  }
  invisible(NULL)
}

# Correlations between parameters for the PSA (D53). The rows are checked
# first; the correlations of each group of parameters linked by them must
# then be consistent, which a Cholesky factorisation of their matrix tests.
.pex_check_correlations <- function(log, model) {
  cr <- model$correlations
  if (nrow(cr) == 0L) return(invisible(NULL))
  par <- model$parameters
  uncertain <- par$name[par$dist != "fixed"]
  drawn <- par$name[par$dist == "samples"]
  grouped <- par$name[par$dist == "dirichlet"]
  a <- cr$parameter_1
  b <- cr$parameter_2
  repeated <- duplicated(paste(pmin(a, b), pmax(a, b), sep = "\r"))
  usable <- TRUE
  for (k in seq_len(nrow(cr))) {
    lab <- paste0("Correlation of ", .pex_q(a[k]), " and ", .pex_q(b[k]), ": ")
    problem <- if (!nzchar(a[k]) || !nzchar(b[k])) {
      paste0("Correlations row ", k, ": choose two parameters.")
    } else if (!all(c(a[k], b[k]) %in% par$name)) {
      paste0(lab, .pex_q(setdiff(c(a[k], b[k]), par$name)[1L]),
             " is not a parameter of the model.")
    } else if (a[k] == b[k]) {
      paste0(lab, "choose two different parameters.")
    } else if (!all(c(a[k], b[k]) %in% uncertain)) {
      paste0(lab, .pex_q(setdiff(c(a[k], b[k]), uncertain)[1L]), " has no PSA ",
             "distribution (it is fixed), so it cannot be correlated.")
    } else if (any(c(a[k], b[k]) %in% drawn)) {
      paste0(lab, .pex_q(intersect(c(a[k], b[k]), drawn)[1L]), " is drawn from its samples, ",
             "which give its correlations, so it cannot be correlated here.")
    } else if (any(c(a[k], b[k]) %in% grouped)) {
      paste0(lab, .pex_q(intersect(c(a[k], b[k]), grouped)[1L]), " is drawn with its ",
             "Dirichlet group, which gives its correlations, so it cannot be correlated here.")
    } else if (!is.finite(cr$correlation[k]) || abs(cr$correlation[k]) >= 1) {
      paste0(lab, "the correlation must be a number between -1 and 1, not -1 or 1 ",
             "themselves.")
    } else if (!cr$kind[k] %in% c("normal", "rank", .pex_archimedean)) {
      paste0(lab, "the kind must be \"normal\" (a correlation between normal scores), ",
             "\"rank\" (a rank correlation) or an Archimedean copula, \"clayton\", ",
             "\"gumbel\" or \"frank\" (the value Kendall's tau), not ", .pex_q(cr$kind[k]),
             ".")
    } else if (cr$kind[k] %in% c("clayton", "gumbel") && !(cr$correlation[k] > 0)) {
      paste0(lab, "a ", cr$kind[k], " copula has Kendall's tau above 0: use a \"frank\" ",
             "copula, or a correlation, for a negative one.")
    } else if (repeated[k]) {
      paste0(lab, "this pair is given more than once.")
    }
    if (!is.null(problem)) {
      log$add("error", "Parameters", paste(a[k], b[k], sep = ", "), problem)
      usable <- FALSE
    }
  }
  if (!usable) return(invisible(NULL))
  # The Archimedean copulas' groups (item 227).
  for (problem in .pex_archimedean_problems(model)) {
    log$add("error", "Parameters", problem$where, problem$text)
    usable <- FALSE
  }
  if (!usable) return(invisible(NULL))
  r <- .pex_correlation_matrix(model)
  if (is.null(r)) return(invisible(NULL))
  # Parameters linked directly or through others form a group: repeated
  # products of the links reach every parameter of a group.
  link <- r != 0
  repeat {
    reach <- (link %*% link) > 0
    if (identical(reach, link)) break
    link <- reach
  }
  for (g in unique(lapply(seq_len(nrow(link)), function(k) which(link[k, ])))) {
    if (inherits(tryCatch(chol(r[g, g]), error = identity), "error")) {
      nm <- .pex_q(rownames(r)[g])
      log$add("error", "Parameters", paste(rownames(r)[g], collapse = ", "),
              "The correlations between ", paste(nm[-length(nm)], collapse = ", "),
              " and ", nm[length(nm)], " are not consistent with each other: no ",
              "parameters can have all of them at once (their correlation matrix is not ",
              "positive definite). For example, two parameters that are both strongly ",
              "positively correlated with a third cannot be strongly negatively ",
              "correlated with each other.")
    }
  }
  invisible(NULL)
}

# Orders that every PSA sample keeps (item 123): two different parameters of
# the model, neither drawn from a set of samples, whose base values keep the
# order; a pair of fixed parameters changes nothing.
# The expected results (item 128): a known strategy and outcome, a number and
# a tolerance of at least 0, each pair once; warnings, as they change no
# result.
# The Present page's design (items 218, 238, 239): known kinds, inputs of
# parameters with sensible ranges, buttons of a PSA or a scenario. As the
# page changes no result, its problems are warnings: an element that cannot
# work is left out of the page.
.pex_check_present <- function(log, model) {
  pr <- model$present
  if (is.null(pr) || nrow(pr) == 0L) return(invisible(NULL))
  kinds <- c("text", "input", "button", "question")
  for (k in seq_len(nrow(pr))) {
    where <- paste0("Present page, row ", k)
    if (!pr$kind[k] %in% kinds) {
      log$add("warning", "Present page", paste("row", k), where, ": the kind must be text, ",
              "input, button or question, not ", .pex_q(pr$kind[k]), ".")
      next
    }
    if (pr$kind[k] == "input") {
      if (!pr$name[k] %in% model$parameters$name) {
        log$add("warning", "Present page", paste("row", k), where, ": ", .pex_q(pr$name[k]),
                " is not a parameter of the model.")
      }
      lo <- pr$min[k]
      hi <- pr$max[k]
      if (is.finite(lo) && is.finite(hi) && lo >= hi) {
        log$add("warning", "Present page", paste("row", k), where, ": the lowest value must be ",
                "below the highest.")
      }
      if (is.finite(pr$step[k]) && pr$step[k] <= 0) {
        log$add("warning", "Present page", paste("row", k), where, ": the step must be above 0.")
      }
    }
    if (pr$kind[k] == "button" && !identical(pr$name[k], "psa") &&
        !pr$name[k] %in% (model$scenarios$scenario %||% character(0))) {
      log$add("warning", "Present page", paste("row", k), where, ": a button runs the PSA ",
              "(name psa) or applies a scenario of the model; ", .pex_q(pr$name[k]),
              " is neither.")
    }
    if (pr$kind[k] %in% c("text", "question") && !nzchar(trimws(pr$label[k]))) {
      log$add("warning", "Present page", paste("row", k), where, ": the ", pr$kind[k],
              " has no words (column label).")
    }
  }
  invisible(NULL)
}

.pex_check_expected <- function(log, model) {
  ex <- model$expected
  if (is.null(ex) || nrow(ex) == 0L) return(invisible(NULL))
  outcomes <- .pex_expected_outcomes(model)
  repeated <- duplicated(paste(ex$strategy, ex$outcome, sep = "\r"))
  for (k in seq_len(nrow(ex))) {
    item <- paste(ex$strategy[k], ex$outcome[k], sep = ", ")
    problem <- if (!ex$strategy[k] %in% model$strategies$name) {
      "is not for a strategy of the model."
    } else if (!ex$outcome[k] %in% outcomes) {
      paste0("has an outcome that the model does not give; choose one of ",
             paste(.pex_q(outcomes), collapse = ", "), ".")
    } else if (!is.finite(ex$value[k])) {
      "needs the expected value, a number."
    } else if (!is.na(ex$tolerance[k]) && !(ex$tolerance[k] >= 0)) {
      "has a tolerance below 0; leave it blank or give the largest difference allowed."
    } else if (repeated[k]) {
      "is given more than once."
    }
    if (!is.null(problem)) {
      log$add("warning", "Expected results", item, "Expected results row ", k, " ", problem)
    }
  }
}

.pex_check_constraints <- function(log, model) {
  cs <- model$constraints
  if (is.null(cs) || nrow(cs) == 0L) return(invisible(NULL))
  par <- model$parameters
  value <- stats::setNames(par$value, par$name)
  repeated <- duplicated(paste(cs$lower, cs$upper, sep = "\r"))
  for (k in seq_len(nrow(cs))) {
    a <- cs$lower[k]
    b <- cs$upper[k]
    lab <- paste0("Constraint ", .pex_q(a), " at most ", .pex_q(b), ": ")
    problem <- if (!nzchar(a) || !nzchar(b)) {
      paste0("Constraints row ", k, ": choose two parameters.")
    } else if (!all(c(a, b) %in% par$name)) {
      paste0(lab, .pex_q(setdiff(c(a, b), par$name)[1L]), " is not a parameter of the model.")
    } else if (a == b) {
      paste0(lab, "choose two different parameters.")
    } else if (any(par$dist[match(c(a, b), par$name)] == "samples")) {
      paste0(lab, .pex_q(intersect(c(a, b), par$name[par$dist == "samples"])[1L]),
             " is drawn from its set of samples, which keeps its own values.")
    } else if (is.finite(value[[a]]) && is.finite(value[[b]]) && value[[a]] > value[[b]]) {
      paste0(lab, "the base case breaks it (", format(value[[a]]), " is above ",
             format(value[[b]]), ").")
    } else if (repeated[k]) {
      paste0(lab, "this pair is given more than once.")
    }
    if (!is.null(problem)) {
      log$add("error", "Parameters", paste(a, b, sep = ", "), problem)
    } else if (all(par$dist[match(c(a, b), par$name)] == "fixed")) {
      log$add("warning", "Parameters", paste(a, b, sep = ", "),
              lab, "both parameters are fixed, so it changes nothing.")
    }
  }
  invisible(NULL)
}

# The correlation matrix of the parameters in `correlations`, in the order of
# the parameters table, or NULL without correlations. Only for correlations
# that pass the row checks of .pex_check_correlations().
.pex_correlation_matrix <- function(model) {
  cr <- model$correlations
  # Pairs of an Archimedean copula are drawn by their groups (item 227).
  if (!is.null(cr$kind)) cr <- cr[!cr$kind %in% .pex_archimedean, , drop = FALSE]
  if (nrow(cr) == 0L) return(NULL)
  par <- model$parameters$name
  used <- par[par %in% c(cr$parameter_1, cr$parameter_2)]
  r <- diag(length(used))
  dimnames(r) <- list(used, used)
  ij <- cbind(match(cr$parameter_1, used), match(cr$parameter_2, used))
  # A rank correlation becomes the correlation of normal scores that gives it
  # under the Gaussian copula, whatever the distributions (D208).
  rho <- cr$correlation
  rank <- cr$kind == "rank"
  rho[rank] <- 2 * sin(pi * rho[rank] / 6)
  r[ij] <- rho
  r[ij[, 2:1, drop = FALSE]] <- rho
  r
}

.pex_formula_where <- function(section, ...) paste0(section, " ", ...)

# Parses and checks every formula; returns parsed expressions (or NULL) keyed
# by position, so validation and preparation share one code path. A Markov
# model ignores its curves and a partitioned survival model its transitions:
# their expressions are NULL.
.pex_compile <- function(model, log = NULL) {
  psm <- model$type == "psm"
  par <- model$parameters$name
  calc <- model$calculations$name
  tbl <- unique(model$tables$name)
  symbols <- c(par, calc, .pex_time_vars)
  defs <- .pex_function_defs(model)
  try_formula <- function(text, where, section, item, curve = FALSE) {
    tryCatch({
      e <- .pex_expand_functions(.pex_parse(text, where), defs, where)
      .pex_check_ast(e, symbols, tbl, where, curve = curve)
      e
    }, error = function(err) {
      if (!is.null(log)) log$add("error", section, item, conditionMessage(err))
      NULL
    })
  }
  calc_expr <- lapply(seq_along(calc), function(k) {
    try_formula(model$calculations$expression[k],
                paste0("Calculation ", .pex_q(calc[k])), "Calculations", calc[k])
  })
  tr <- model$transitions
  tr_comp <- tr$expression %in% c("C", "#")
  tr_where <- paste0("Transition ", .pex_q(tr$from), " -> ", .pex_q(tr$to),
                     " (strategy ", .pex_q(tr$strategy), ")")
  tr_expr <- lapply(seq_len(nrow(tr)), function(k) {
    if (tr_comp[k] || psm) return(NULL)
    try_formula(tr$expression[k], tr_where[k], "Transitions", tr_where[k])
  })
  cv <- model$curves
  cv_where <- paste0("Curve of ", .pex_q(cv$state), " (strategy ", .pex_q(cv$strategy), ")")
  cv_expr <- lapply(seq_len(nrow(cv)), function(k) {
    if (!psm) return(NULL)
    try_formula(cv$expression[k], cv_where[k], "Survival curves", cv_where[k], curve = TRUE)
  })
  # The starting shares of strategies (D97), used by Markov models only.
  ini <- model$initial_shares
  is_comp <- ini$expression %in% c("C", "#")
  is_where <- paste0("Starting share of ", .pex_q(ini$state), " (strategy ",
                     .pex_q(ini$strategy), ")")
  is_expr <- lapply(seq_len(nrow(ini)), function(k) {
    if (is_comp[k] || model$type != "markov") return(NULL)
    try_formula(ini$expression[k], is_where[k], "Starting shares", is_where[k])
  })
  value_where <- function(df, kind) {
    label <- ifelse(df$value %in% c("utility", "qaly"),
                    ifelse(df$value == "utility", "Utility", "QALYs on entry"),
                    paste0(if (kind == "entry") "Entry cost " else "Cost ",
                           .pex_q(df$value)))
    paste0(label, " of ", .pex_q(df$state), " (strategy ", .pex_q(df$strategy), ")")
  }
  sv_where <- value_where(model$state_values, "state")
  ev_where <- value_where(model$entry_values, "entry")
  sv_expr <- lapply(seq_len(nrow(model$state_values)), function(k) {
    try_formula(model$state_values$expression[k], sv_where[k],
                "Costs & utilities", sv_where[k])
  })
  ev_expr <- lapply(seq_len(nrow(model$entry_values)), function(k) {
    try_formula(model$entry_values$expression[k], ev_where[k],
                "Costs & utilities", ev_where[k])
  })
  # Values counted once at the start (D98).
  bv <- model$start_values
  start_where <- paste0(ifelse(bv$value == "qaly", "QALYs", paste("Cost", .pex_q(bv$value))),
                        " at the start in ", .pex_q(bv$state), " (strategy ",
                        .pex_q(bv$strategy), ")")
  start_expr <- lapply(seq_len(nrow(bv)), function(k) {
    try_formula(bv$expression[k], start_where[k], "Values at the start", start_where[k])
  })
  # The cohort's age at the start (D225), a formula of the parameters.
  age <- model$settings$start_age
  age_expr <- if (model$type %in% c("markov", "psm") && length(age) == 1L && !is.na(age)) {
    tryCatch({
      e <- .pex_expand_functions(.pex_parse(age, .pex_age_where),
                                 .pex_function_defs(model), .pex_age_where)
      .pex_check_ast(e, par, tbl, .pex_age_where)
      e
    }, error = function(err) {
      if (!is.null(log)) log$add("error", "Settings", "start_age", conditionMessage(err))
      NULL
    })
  }
  # The cohort's shares in the values of the second key of the general
  # population's tables at the start (D393), each a formula of the parameters.
  shares <- model$settings$population_shares
  share_expr <- if (model$type %in% c("markov", "psm") && length(shares) == 1L &&
                    !is.na(shares)) {
    tryCatch(.pex_parse_shares(shares, par, tbl, defs), error = function(err) {
      if (!is.null(log)) log$add("error", "Settings", "population_shares", conditionMessage(err))
      NULL
    })
  }
  list(calc_expr = calc_expr, tr_expr = tr_expr, tr_comp = tr_comp,
       tr_where = tr_where, cv_expr = cv_expr, cv_where = cv_where,
       is_expr = is_expr, is_comp = is_comp, is_where = is_where,
       sv_expr = sv_expr, sv_where = sv_where, ev_expr = ev_expr, ev_where = ev_where,
       start_expr = start_expr, start_where = start_where, age_expr = age_expr,
       share_expr = share_expr)
}

.pex_age_where <- "The age at the start (settings)"
.pex_shares_where <- "The cohort's shares at the start (settings)"

# The cohort's shares at the start (D393) from their text, "key: share" pairs
# separated by ";", each share a formula of the parameters `par` (with the
# tables `tbl` and the model's functions `defs`): the keys, numbers, and the
# parsed formulas.
.pex_parse_shares <- function(text, par, tbl, defs) {
  where <- .pex_shares_where
  pairs <- trimws(strsplit(text, ";", fixed = TRUE)[[1L]])
  pairs <- pairs[nzchar(pairs)]
  if (length(pairs) == 0L) {
    stop(where, ": give each key's share, such as 1: share_men; 2: 1 - share_men.",
         call. = FALSE)
  }
  keys <- numeric(length(pairs))
  expr <- vector("list", length(pairs))
  for (k in seq_along(pairs)) {
    at <- regexpr(":", pairs[k], fixed = TRUE)
    key <- if (at > 1L) suppressWarnings(as.numeric(trimws(substr(pairs[k], 1L, at - 1L))))
    if (length(key) != 1L || !is.finite(key)) {
      stop(where, ": each pair is a key (a number), a colon and a share, such as ",
           "1: share_men, not ", .pex_q(pairs[k]), ".", call. = FALSE)
    }
    key_where <- paste0(where, ", key ", format(key))
    e <- .pex_expand_functions(.pex_parse(trimws(substring(pairs[k], at + 1L)), key_where),
                               defs, key_where)
    .pex_check_ast(e, par, tbl, key_where)
    keys[k] <- key
    expr[[k]] <- e
  }
  if (anyDuplicated(keys) > 0L) {
    stop(where, ": the key ", format(keys[duplicated(keys)][1L]), " is given more than once.",
         call. = FALSE)
  }
  list(keys = keys, expr = expr)
}

# Which calculations depend on any of `vars`, directly or through other
# calculations; `order` is a topological order of the calculations.
.pex_calc_depends <- function(calc_names, calc_vars, order, vars) {
  dep <- logical(length(calc_names))
  for (k in order) {
    v <- calc_vars[[k]]
    dep[k] <- any(v %in% vars) || any(dep[match(intersect(v, calc_names), calc_names)])
  }
  dep
}

# Which states track the time spent in them (a transition from the state or
# one of its state values uses cycle_in_state or time_in_state, in any
# strategy, directly or through calculations) and which entry values use it.
.pex_state_time_use <- function(model, comp) {
  calc_names <- model$calculations$name
  calc_vars <- lapply(comp$calc_expr, all.vars)
  order <- .pex_calc_order(calc_names, calc_vars)$order
  calc_sd <- .pex_calc_depends(calc_names, calc_vars, order, .pex_state_vars)
  uses <- function(exprs) {
    vapply(exprs, function(e) {
      v <- all.vars(e)
      any(v %in% .pex_state_vars) || any(calc_sd[match(intersect(v, calc_names), calc_names)])
    }, logical(1))
  }
  sv <- uses(comp$sv_expr)
  list(states = model$states$name %in%
         c(model$transitions$from[uses(comp$tr_expr)], model$state_values$state[sv]),
       state_values = sv, entry_values = uses(comp$ev_expr), curves = uses(comp$cv_expr))
}

# Tunnel length of each state, named by state: the number of cycles in the
# state that the engine tells apart (D54). It is 1 for a state that does not
# track the time in it, otherwise the number of cycles or the state's
# max_cycle_in_state, whichever is smaller. A partitioned survival model does
# not track it.
.pex_tracked_states <- function(model, comp = .pex_compile(model)) {
  st <- model$states
  if (model$type == "psm") return(stats::setNames(rep(1L, nrow(st)), st$name))
  tracked <- .pex_state_time_use(model, comp)$states
  len <- ifelse(tracked, pmin(st$max_cycle_in_state, model$settings$n_cycles, na.rm = TRUE), 1)
  stats::setNames(as.integer(len), st$name)
}

# A partitioned survival model: one dead state, values on entry only for it,
# and no formula that uses the time in a state.
.pex_check_psm <- function(log, model, comp) {
  st <- model$states
  if (sum(st$dead) != 1L) {
    log$add("error", "States", "", "A partitioned survival model needs exactly one dead ",
            "state (this one has ", sum(st$dead), "): its share is 1 minus the curve of ",
            "the last alive state.")
  }
  if (!any(!st$dead)) {
    log$add("error", "States", "", "A partitioned survival model needs at least one ",
            "alive state, with a curve.")
  }
  ev <- model$entry_values
  for (k in which(ev$state %in% st$name[!st$dead])) {
    log$add("error", "One-off values", ev$state[k], comp$ev_where[k], ": in a ",
            "partitioned survival model, one-off values are possible only for the dead ",
            "state, because the curves do not say who enters the other states.")
  }
  use <- .pex_state_time_use(model, comp)
  flagged <- c(comp$cv_where[use$curves], comp$sv_where[use$state_values],
               comp$ev_where[use$entry_values])
  for (w in flagged) {
    log$add("error", if (startsWith(w, "Curve")) "Survival curves" else "Costs & utilities",
            w, w, ": a partitioned survival model does not track the time in a state, so ",
            "its formulas cannot use cycle_in_state or time_in_state; use time, the years ",
            "since the start.")
  }
  for (k in which(!is.na(st$max_cycle_in_state))) {
    log$add("warning", "States", st$name[k], "State ", .pex_q(st$name[k]), ": the limit ",
            "on the time in the state has no effect in a partitioned survival model.")
  }
}

.pex_check_state_time <- function(log, model, comp) {
  use <- .pex_state_time_use(model, comp)
  for (k in which(use$entry_values)) {
    log$add("error", "Costs & utilities", comp$ev_where[k], comp$ev_where[k],
            ": a value counted on entering a state cannot use cycle_in_state or ",
            "time_in_state, because it is counted on arrival.")
  }
  st <- model$states
  # A person who may move more than once in a cycle has no time in a state.
  for (s in if (.pex_rates_model(model)) st$name[use$states]) {
    log$add("error", "States", s, "State ", .pex_q(s), ": formulas use the time in the ",
            "state, which transitions given as yearly rates cannot follow, as a person may ",
            "move more than once in a cycle. Give the transitions as probabilities per cycle.")
  }
  # Cycles that change length (item 137) count the time in a state in cycles
  # of one length.
  for (s in if (.pex_varying_cycles(model$settings)) st$name[use$states]) {
    log$add("error", "States", s, "State ", .pex_q(s), ": formulas use the time in the ",
            "state, which cycles that change length cannot count: give the cycles one ",
            "length, or use time, the years since the start.")
  }
  for (k in which(!is.na(st$max_cycle_in_state) & !use$states)) {
    log$add("warning", "States", st$name[k], "State ", .pex_q(st$name[k]), ": the ",
            "limit on the time in the state has no effect, because no transition ",
            "from the state and none of its values use cycle_in_state or ",
            "time_in_state.")
  }
}

# Topological order of calculations (Kahn); returns list(order, cyclic names).
.pex_calc_order <- function(names, deps) {
  n <- length(names)
  dep_idx <- lapply(deps, function(d) unique(match(intersect(d, names), names)))
  indeg <- vapply(dep_idx, length, integer(1))
  order <- integer(0)
  ready <- which(indeg == 0L)
  remaining <- indeg
  while (length(ready) > 0L) {
    k <- ready[1L]
    ready <- ready[-1L]
    order <- c(order, k)
    for (j in seq_len(n)) {
      if (k %in% dep_idx[[j]]) {
        remaining[j] <- remaining[j] - 1L
        if (remaining[j] == 0L) ready <- c(ready, j)
      }
    }
  }
  list(order = order, cyclic = names[setdiff(seq_len(n), order)])
}

.pex_check_tables <- function(log, model) {
  tb <- model$tables
  for (nm in unique(tb$name)) {
    rows <- tb$name == nm
    tryCatch(.pex_table(tb$x[rows], tb$y[rows], nm, by = tb$by[rows]),
             error = function(e) log$add("error", "Tables", nm, conditionMessage(e)))
  }
}

.pex_check_links <- function(log, model) {
  states <- model$states$name
  strategies <- model$strategies$name
  unknown <- function(df, col, choices, section, what) {
    bad <- which(!df[[col]] %in% choices)
    for (k in bad) {
      log$add("error", section, df[[col]][k], section, " row ", k, ": unknown ",
              what, " ", .pex_q(df[[col]][k]), ".")
    }
    length(bad) > 0L
  }
  if (model$type == "psm") {
    .pex_check_curve_links(log, model, unknown)
  } else {
    .pex_check_transition_links(log, model, unknown)
  }
  cats <- model$cost_categories$name
  for (sec in c("state_values", "entry_values", "start_values")) {
    df <- model[[sec]]
    allowed <- c(if (sec == "state_values") "utility" else "qaly", cats,
                 model$natural_outcomes$name)
    lab <- switch(sec, state_values = "Costs & utilities", entry_values = "One-off values",
                  start_values = "Values at the start")
    unknown(df, "strategy", strategies, lab, "strategy")
    unknown(df, "state", states, lab, "state")
    bad <- which(!df$value %in% allowed)
    for (k in bad) {
      log$add("error", lab, df$value[k], lab, " row ", k, ": ", .pex_q(df$value[k]),
              " is not a valid value here; use ", paste(.pex_q(allowed), collapse = ", "),
              ".")
    }
    vkey <- paste(df$strategy, df$state, df$value, sep = "\r")
    for (k in which(duplicated(vkey))) {
      log$add("error", lab, df$state[k], "There is a duplicate value ",
              .pex_q(df$value[k]), " for state ", .pex_q(df$state[k]),
              " in strategy ", .pex_q(df$strategy[k]), ".")
    }
  }
}

# Transitions of a Markov model: known states and strategies, no duplicates,
# one complement per row, and transitions from every state.
.pex_check_transition_links <- function(log, model, unknown) {
  states <- model$states$name
  strategies <- model$strategies$name
  tr <- model$transitions
  bad_tr <- any(c(unknown(tr, "strategy", strategies, "Transitions", "strategy"),
                  unknown(tr, "from", states, "Transitions", "state"),
                  unknown(tr, "to", states, "Transitions", "state")))
  key <- paste(tr$strategy, tr$from, tr$to, sep = "\r")
  for (k in which(duplicated(key))) {
    log$add("error", "Transitions", tr$from[k], "There is a duplicate transition ",
            .pex_q(tr$from[k]), " -> ", .pex_q(tr$to[k]), " in strategy ",
            .pex_q(tr$strategy[k]), ".")
  }
  comp <- tr$expression %in% c("C", "#")
  row_key <- paste(tr$strategy, tr$from, sep = "\r")
  n_comp <- tapply(comp, row_key, sum)
  for (rk in names(n_comp)[n_comp > 1L]) {
    parts <- strsplit(rk, "\r", fixed = TRUE)[[1L]]
    log$add("error", "Transitions", parts[2L], "State ", .pex_q(parts[2L]),
            " has more than one complement ('C') in strategy ",
            .pex_q(parts[1L]), "; use it once per row.")
  }
  rates <- .pex_rates_model(model)
  if (!bad_tr) {
    for (s in strategies) {
      for (st in states) {
        if (!any(tr$strategy == s & tr$from == st)) {
          log$add("error", "Transitions", st, "State ", .pex_q(st), " has no ",
                  "outgoing transitions in strategy ", .pex_q(s), ". If it is ",
                  "absorbing, set its transition to itself to ", if (rates) "C." else "1.")
        }
      }
    }
  }
  if (rates) .pex_check_rates(log, tr, comp)
  .pex_check_competing_ways(log, tr)
}

# A Markov model whose transitions are yearly rates (D186).
.pex_rates_model <- function(model) {
  model$type == "markov" && identical(model$settings$transitions, "rates")
}

# The general population's risk of death as the lowest (D225), for the
# report's settings (NULL without it) and the methods.
.pex_floor_text <- function(model) {
  mt <- model$settings$mortality_table
  if (!model$type %in% c("markov", "psm") || length(mt) != 1L || is.na(mt)) return(NULL)
  paste0("The general population's, from the table ", mt, " at the age at the start ",
         model$settings$start_age, " plus the time since")
}
.pex_floor_sentence <- function(model) {
  if (is.null(.pex_floor_text(model))) return(NULL)
  s <- model$settings
  paste0(if (model$type == "psm") {
    "Each survival curve fell in each cycle by at least the general population's risk of death"
  } else {
    paste0("In each cycle, the ", if (.pex_rates_model(model)) "rate" else "probability",
           " of death from each alive state was at least the general population's")
  }, " at the cohort's age (", s$start_age, " at the start), from the yearly probabilities ",
  "of death of the table ", s$mortality_table, ", taken as constant hazards within each year ",
  "of age", if (model$type == "markov" && !.pex_rates_model(model)) {
    "; the other moves from the state kept their proportions"
  }, ".", .pex_shares_sentence(model))
}

# How the groups of a general population's table with a second key were
# mixed (D393), for the methods; "" without shares.
.pex_shares_sentence <- function(model) {
  sh <- model$settings$population_shares
  if (length(sh) != 1L || is.na(sh)) return("")
  paste0(" The table has a second key, such as sex: the cohort's shares at the start (", sh,
         ") followed those still alive, each group dying by its own rows, so that the risk of ",
         "death in a cycle was that of the mix of the groups' survivors",
         if (length(model$settings$utility_norms) == 1L && !is.na(model$settings$utility_norms)) {
           paste0(", and the utilities of the general population were the groups' weighted by ",
                  "their shares of its time alive in the cycle")
         }, ".")
}

# Utilities that fall with age as the general population's (D226), for the
# report's settings (NULL without them) and the methods.
.pex_norms_text <- function(model) {
  un <- model$settings$utility_norms
  if (!model$type %in% c("markov", "psm") || length(un) != 1L || is.na(un)) return(NULL)
  paste0("As the general population's, from the table ", un, " at the age at the start ",
         model$settings$start_age, " plus the time since")
}
.pex_norms_sentence <- function(model) {
  if (is.null(.pex_norms_text(model))) return(NULL)
  s <- model$settings
  paste0("Utilities fell with age as the general population's: each cycle's utilities of the ",
         "health states were multiplied by the mean utility of the general population of ",
         "the table ", s$utility_norms, " over the cohort's ages in the cycle, divided by ",
         "its utility at the age at the start (", s$start_age, "); values counted on ",
         "entering a state were not changed.")
}

# Transitions given as yearly rates (D186): the move from a state to itself
# is the complement (`comp`, what the rates of the moves out leave), and no
# other move is. .pex_check_state_time() refuses the time in a state.
.pex_check_rates <- function(log, tr, comp) {
  for (k in which(tr$from == tr$to & !comp)) {
    log$add("error", "Transitions", tr$from[k], "Strategy ", .pex_q(tr$strategy[k]), ", ",
            .pex_q(tr$from[k]), " -> ", .pex_q(tr$to[k]), ": with transitions given as ",
            "yearly rates, the move from a state to itself must be C (what the rates of ",
            "the moves out leave), or absent.")
  }
  for (k in which(tr$from != tr$to & comp)) {
    log$add("error", "Transitions", tr$from[k], "Strategy ", .pex_q(tr$strategy[k]), ", ",
            .pex_q(tr$from[k]), " -> ", .pex_q(tr$to[k]), ": with transitions given as ",
            "yearly rates, C stands only for staying in a state; give the rate of this move.")
  }
}

# The ways out that each competing_prob() call of a formula names: for each
# call, the text of its arguments, sorted and joined. Formulas that cannot be
# read give none (their own checks report them).
.pex_competing_ways <- function(text) {
  e <- tryCatch(.pex_parse(text, ""), error = \(err) NULL)
  out <- character(0)
  walk <- function(x) {
    if (!is.call(x)) return(invisible())
    if (identical(x[[1L]], as.name("competing_prob"))) {
      args <- vapply(as.list(x)[-1L], \(a) paste(deparse(a, width.cutoff = 500L), collapse = " "),
                     character(1))
      out <<- c(out, paste(sort(args), collapse = ", "))
    }
    for (a in as.list(x)[-1L]) walk(a)
  }
  walk(e)
  out
}

# A strategy's moves out of a state whose competing_prob() calls name
# different ways out (D142, D143): the shares of the moves then do not add up
# as the ways compete. Each move with a call must name every set of ways that
# another move of the row names, such as the first year's and the later ways
# of a state whose moves differ in the first year there.
.pex_check_competing_ways <- function(log, tr) {
  if (!any(grepl("competing_prob", tr$expression, fixed = TRUE))) return(invisible())
  sets <- lapply(tr$expression, .pex_competing_ways)
  row_key <- paste(tr$strategy, tr$from, sep = "\r")
  for (rk in unique(row_key[lengths(sets) > 0L])) {
    k <- which(row_key == rk & lengths(sets) > 0L)
    named <- unique(unlist(sets[k]))
    if (all(vapply(k, \(i) all(named %in% sets[[i]]), logical(1)))) next
    log$add("warning", "Transitions", tr$from[k[1L]], "The moves out of ",
            .pex_q(tr$from[k[1L]]), " in strategy ", .pex_q(tr$strategy[k[1L]]),
            " name different ways out in competing_prob(): (", named[1L], ") and (",
            named[2L], "). Each move should name the same ways, its own first.")
  }
}

# Curves of a partitioned survival model: known states and strategies, one
# curve for every alive state in every strategy and none for the dead state.
.pex_check_curve_links <- function(log, model, unknown) {
  states <- model$states$name
  dead <- model$states$dead
  strategies <- model$strategies$name
  cv <- model$curves
  bad_cv <- any(c(unknown(cv, "strategy", strategies, "Survival curves", "strategy"),
                  unknown(cv, "state", states, "Survival curves", "state")))
  key <- paste(cv$strategy, cv$state, sep = "\r")
  for (k in which(duplicated(key))) {
    log$add("error", "Survival curves", cv$state[k], "State ", .pex_q(cv$state[k]),
            " has more than one curve in strategy ", .pex_q(cv$strategy[k]), ".")
  }
  if (bad_cv) return(invisible())
  for (st in intersect(states[dead], cv$state)) {
    log$add("error", "Survival curves", st, "The dead state ", .pex_q(st), " has no curve ",
            "in a partitioned survival model: its share is 1 minus the curve of the last ",
            "alive state. Delete this curve.")
  }
  for (s in strategies) {
    for (st in states[!dead]) {
      if (!any(cv$strategy == s & cv$state == st)) {
        log$add("error", "Survival curves", st, "State ", .pex_q(st), " has no curve in ",
                "strategy ", .pex_q(s), ": give the share of the cohort in it or an alive ",
                "state above it in the states table.")
      }
    }
  }
}

# Starting shares of strategies (D97): known strategies and states, one row
# per strategy and state, at most one complement in a strategy, and formulas
# that do not change with the time, as they are evaluated once before the
# first cycle. Only Markov models use them; the run checks the shares.
.pex_check_initial_shares <- function(log, model, comp = NULL) {
  ini <- model$initial_shares
  if (nrow(ini) == 0L) return(invisible())
  if (model$type != "markov") {
    log$add("warning", "Starting shares", "", "The starting shares of strategies are not ",
            "used: ", if (model$type == "psm") {
              "a partitioned survival model starts as its curves say at time 0."
            } else {
              "a simulation has no health states to start in."
            })
    return(invisible())
  }
  known <- list(strategy = model$strategies$name, state = model$states$name)
  for (col in names(known)) {
    for (k in which(!ini[[col]] %in% known[[col]])) {
      log$add("error", "Starting shares", ini[[col]][k], "Starting shares row ", k,
              ": unknown ", col, " ", .pex_q(ini[[col]][k]), ".")
    }
  }
  for (k in which(duplicated(paste(ini$strategy, ini$state, sep = "\r")))) {
    log$add("error", "Starting shares", ini$state[k], "State ", .pex_q(ini$state[k]),
            " has more than one starting share in strategy ", .pex_q(ini$strategy[k]), ".")
  }
  n_comp <- tapply(comp$is_comp, ini$strategy, sum)
  for (s in names(n_comp)[n_comp > 1L]) {
    log$add("error", "Starting shares", s, "Strategy ", .pex_q(s), " has more than one ",
            "complement ('C') among its starting shares; use it once.")
  }
  for (k in which(.pex_uses_time(model, comp, comp$is_expr))) {
    log$add("error", "Starting shares", comp$is_where[k], comp$is_where[k], ": the shares ",
            "at the start cannot use cycle, time, cycle_in_state or time_in_state, ",
            "directly or through a calculation, because they are evaluated once, before ",
            "the first cycle.")
  }
}

# Values counted at the start (D98): formulas that do not change with the
# time, as they are evaluated once, before the first cycle. Their
# strategies, states and values are checked with the other values
# (.pex_check_links()). Simulations do not use them.
.pex_check_start_values <- function(log, model, comp = NULL) {
  if (nrow(model$start_values) == 0L) return(invisible())
  if (model$type == "des") {
    log$add("warning", "Values at the start", "", "The values at the start are not used: a ",
            "simulation counts its costs and QALYs from its items and reactions.")
    return(invisible())
  }
  for (k in which(.pex_uses_time(model, comp, comp$start_expr))) {
    log$add("error", "Values at the start", comp$start_where[k], comp$start_where[k],
            ": the values at the start cannot use cycle, time, cycle_in_state or ",
            "time_in_state, directly or through a calculation, because they are evaluated ",
            "once, before the first cycle.")
  }
}

# Which of the formulas `exprs` (parsed, NULL where they could not be read)
# use cycle, time, cycle_in_state or time_in_state, directly or through a
# calculation: those evaluated once before the first cycle cannot.
.pex_uses_time <- function(model, comp, exprs) {
  calc_names <- model$calculations$name
  calc_vars <- lapply(comp$calc_expr, all.vars)
  timed <- c("cycle", "time", .pex_state_vars)
  calc_timed <- .pex_calc_depends(calc_names, calc_vars,
                                  .pex_calc_order(calc_names, calc_vars)$order, timed)
  vapply(exprs, function(e) {
    v <- all.vars(e)
    any(v %in% timed) || any(calc_timed[match(intersect(v, calc_names), calc_names)])
  }, logical(1))
}

.pex_check_structure <- function(model) {
  if (model$type == "des") return(.pex_check_des_structure(model))
  if (model$type == "decision_tree") return(.pex_check_tree_structure(model))
  log <- .pex_new_log()
  .pex_check_settings(log, model)
  .pex_check_functions(log, model)
  .pex_check_states(log, model)
  .pex_check_strategies(log, model)
  .pex_check_categories(log, model)
  .pex_check_natural_outcomes(log, model)
  ids <- c(model$parameters$name, model$calculations$name, unique(model$tables$name))
  .pex_check_names(log, "Parameters", "Parameter, calculation and table", ids)
  .pex_check_identifiers(log, "Parameters", "Parameter", model$parameters$name)
  .pex_check_identifiers(log, "Calculations", "Calculation", model$calculations$name)
  .pex_check_identifiers(log, "Tables", "Table", unique(model$tables$name))
  .pex_check_parameters(log, model)
  .pex_check_correlations(log, model)
  .pex_check_constraints(log, model)
  .pex_check_expected(log, model)
  .pex_check_present(log, model)
  .pex_check_dossier(log, model)
  .pex_check_front(log, model)
  .pex_check_cell_links(log, model)
  .pex_check_sealed(log, model)
  .pex_check_timed_changes(log, model)
  .pex_check_units(log, model)
  .pex_check_tables(log, model)
  .pex_check_links(log, model)
  comp <- .pex_compile(model, log)
  .pex_check_initial_shares(log, model, comp)
  .pex_check_start_values(log, model, comp)
  deps <- lapply(comp$calc_expr, function(e) if (is.null(e)) character() else all.vars(e))
  ord <- .pex_calc_order(model$calculations$name, deps)
  if (length(ord$cyclic) > 0L) {
    log$add("error", "Calculations", paste(ord$cyclic, collapse = ", "),
            "These calculations depend on each other in a circular way: ",
            paste(.pex_q(ord$cyclic), collapse = ", "), ".")
  } else if (model$type == "psm") {
    .pex_check_psm(log, model, comp)
  } else {
    .pex_check_state_time(log, model, comp)
  }
  if (length(ord$cyclic) == 0L) .pex_check_cycle_values(log, model, comp)
  # A formula with an error would hide what it uses.
  if (!any(vapply(log$rows, `[`, "", 1L) == "error")) {
    .pex_check_unused(log, model, c(if (model$type == "psm") comp$cv_expr else comp$tr_expr,
                                    comp$is_expr, comp$sv_expr, comp$ev_expr,
                                    comp$start_expr, list(comp$age_expr),
                                    comp$share_expr$expr), deps)
  }
  .pex_check_scenarios(log, model)
  .pex_check_subgroups(log, model)
  .pex_check_observed(log, model)
  .pex_check_parameter_groups(log, model)
  .pex_check_budget(log, model)
  .pex_check_calibration(log, model)
  .pex_log_df(log)
}

# Parameters, calculations and tables that none of the model's `formulas`
# uses, directly or through calculations (`deps`, what each uses; D67). A
# scenario's or subgroup's formula for a calculation counts as part of that
# calculation. The general population's tables of the settings (D225, D226)
# are used, as are the formulas of the age and shares at the start.
.pex_check_unused <- function(log, model, formulas, deps) {
  calc <- model$calculations$name
  used <- c(.pex_used_names(model, Filter(Negate(is.null), formulas), deps),
            model$settings$mortality_table, model$settings$utility_norms)
  report <- function(section, label, names) {
    names <- setdiff(names, used)
    if (length(names) == 0L) return(invisible())
    one <- length(names) == 1L
    log$add("warning", section, paste(names, collapse = ", "),
            label, if (!one) "s", " ", paste(.pex_q(names), collapse = ", "),
            if (one) " does" else " do", " not change the results: no formula that the ",
            "model uses refers to ", if (one) "it" else "them", ", directly or through ",
            "calculations.")
  }
  report("Parameters", "Parameter", model$parameters$name)
  report("Calculations", "Calculation", calc)
  report("Tables", "Table", unique(model$tables$name))
}

# The names that the model's `formulas` use, directly or through
# calculations (`deps`, what each uses), with a scenario's or subgroup's
# formula for a calculation as part of it, the members of a Dirichlet group
# one of whose members is used, and the discount rates' parameters.
.pex_used_names <- function(model, formulas, deps) {
  calc <- model$calculations$name
  changes <- rbind(model$scenarios[c("input", "value")],
                   model$subgroup_values[c("input", "value")])
  for (k in which(changes$input %in% calc)) {
    e <- tryCatch(.pex_parse(changes$value[k], "Scenario"), error = function(err) NULL)
    j <- match(changes$input[k], calc)
    if (!is.null(e)) deps[[j]] <- union(deps[[j]], all.vars(e))
  }
  used <- unique(unlist(lapply(formulas, all.vars)))
  repeat {
    more <- setdiff(unlist(deps[calc %in% used]), used)
    if (length(more) == 0L) break
    used <- c(used, more)
  }
  # A probability of a Dirichlet group (D183) changes the others' draws, so
  # each member of a group that a formula uses is used, such as the rest of a
  # row whose transition is the complement C (D242).
  dg <- model$dirichlet
  if (!is.null(dg) && nrow(dg) > 0L) {
    used <- union(used, dg$parameter[dg$group %in% dg$group[dg$parameter %in% used]])
  }
  # The parameters that hold the discount rates are used by the engine (item 109).
  if (model$type %in% c("markov", "psm")) used <- union(used, .pex_discount_names)
  used
}

# The parameters that can change a cohort model's results (item 125): those
# its formulas use, traced as pex_validate() traces them, every parameter for
# other models. Formulas that fail to compile count as using nothing.
.pex_used_parameters <- function(model) {
  if (!model$type %in% c("markov", "psm")) return(model$parameters$name)
  log <- .pex_new_log()
  comp <- .pex_compile(model, log)
  deps <- lapply(comp$calc_expr, function(e) if (is.null(e)) character() else all.vars(e))
  formulas <- c(if (model$type == "psm") comp$cv_expr else comp$tr_expr, comp$is_expr,
                comp$sv_expr, comp$ev_expr, comp$start_expr)
  intersect(model$parameters$name, .pex_used_names(model, formulas, deps))
}
