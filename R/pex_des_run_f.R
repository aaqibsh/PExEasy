# Simulations: prepared, run and collected; replications and R scripts ---------

# What runs the same in every run of a simulation: the translated items, the
# start of each strategy and the reactions, in WARDEN's formats, with what is
# needed to evaluate the calculations and resources of each run.
.pex_des_prepare <- function(model, change_event = FALSE) {
  comp <- .pex_des_compile(model)
  calc_names <- model$calculations$name
  calc_order <- .pex_calc_order(calc_names, lapply(comp$calc_expr, all.vars))$order
  if (comp$failed || length(calc_order) != length(calc_names)) {
    stop("The model has errors; run pex_validate() for details.", call. = FALSE)
  }
  it <- model$items
  rx <- model$reactions
  oc <- model$outcomes
  events <- model$events$name
  strategies <- model$strategies$name
  arrives <- !is.null(comp$arrival_expr)
  block <- function(statements) as.call(c(list(as.name("{")), statements))
  assign_to <- function(name, value) call("<-", as.name(name), value)
  translate <- function(e, always = FALSE) .pex_des_translate(e, arrives, always)
  # A time a formula gives the engine is the time since the patient arrived,
  # moved to the engine's clock (D330).
  to_clock <- function(time) if (arrives) call("+", as.name("arrival"), call("(", time)) else time
  cycle_start <- function(name) endsWith(name, .pex_cycle_endings[["start"]])
  item_block <- function(level) {
    rows <- which(it$level == level)
    if (length(rows) == 0L) return(NULL)
    block(lapply(rows, \(k) {
      value <- translate(comp$item_expr[[k]], always = level == "run")
      assign_to(it$name[k], if (cycle_start(it$name[k])) to_clock(value) else value)
    }))
  }
  # A row of the reactions as code: its action, under its condition and, in
  # a reaction to an event, its strategy (the start has a block per strategy).
  statement <- function(k, with_strategy) {
    e <- if (is.null(comp$react_expr[[k]])) NULL else translate(comp$react_expr[[k]])
    target <- rx$target[k]
    at_start <- !nzchar(rx$event[k])
    event_time <- function(new) {
      time <- to_clock(.pex_des_time_checked(e, target, new = new))
      as.call(c(list(as.name("c")), stats::setNames(list(time), target)))
    }
    s <- switch(rx$action[k],
      set = assign_to(target, if (cycle_start(target)) to_clock(e) else e),
      schedule = if (at_start) assign_to(target, e) else call("new_event", event_time(FALSE)),
      change_time = call("modify_event", event_time(TRUE), create_if_missing = FALSE),
      remove = call("remove_event", target),
      end = quote(curtime <- Inf),
      set_random_n = {
        number <- if (.pex_des_written(e)) e else .pex_des_value_checked(e, "random_n", target)
        call("<-", call("$", as.name(target), as.name("random_n")), number)
      },
      release = if (nzchar(rx$expression[k])) {
        call(".pex_res_release", as.name(target), target, resume_event = rx$expression[k])
      } else {
        call(".pex_res_release", as.name(target), target)
      },
      signal = call(".pex_signal", quote(environment()), target, if (is.null(e)) 0 else e),
      join = call(".pex_batch_join", as.name(target), target, rx$expression[k]))
    # A time scheduled at the start is checked after its row, in a block that
    # the start's block takes apart where the row has no condition.
    if (at_start && rx$action[k] == "schedule") {
      time_check <- .pex_des_time_checked(e, target, at_start = TRUE)
      if (!is.null(time_check)) s <- block(list(s, time_check))
    }
    cond <- if (is.null(comp$cond_expr[[k]])) NULL else translate(comp$cond_expr[[k]])
    strategy <- if (with_strategy && nzchar(rx$strategy[k])) {
      call("==", as.name("arm"), rx$strategy[k])
    }
    test <- if (is.null(strategy)) cond else if (is.null(cond)) strategy else {
      call("&&", strategy, call("(", cond))
    }
    if (is.null(test)) s else call("if", test, s)
  }
  # Outcomes must be one number each: WARDEN's totals would leave out a
  # missing value, and its compiled discounting stops on text with an unclear
  # message (D125). TRUE counts as 1. A list, such as the times "poisgamma"
  # draws, is not one number: is.finite() would stop on it in R's words.
  values <- oc$variable
  outcome_check <- reads <- list()
  if (length(values) > 0L) {
    vars <- lapply(values, as.name)
    tests <- lapply(vars, function(v) {
      list(bquote(length(.(v)) == 1L), bquote(is.atomic(.(v))), bquote(is.finite(.(v))))
    })
    ok <- Reduce(\(x, y) call("&&", x, y), unlist(tests, recursive = FALSE))
    parts <- unlist(lapply(seq_along(values), function(j) {
      list(paste0(if (j == 1L) "an outcome is missing or not one number: " else ", ",
                  values[j], " = "), call("deparse", vars[[j]], nlines = 1L, control = NULL))
    }), recursive = FALSE)
    outcome_check <- list(call("if", .pex_des_not(ok),
                               as.call(c(list(as.name("stop")), parts, call. = FALSE))))
    reads <- list(values)
  }
  # The cycles of an outcome counted per cycle, from items whose formula is
  # not a number (numbers are checked before the run).
  cycle_tests <- list(
    length = quote(is.finite(x) && x > 0), start = quote(is.finite(x) && x >= 0),
    most = quote(!is.na(x) && x >= 1 && (is.infinite(x) || x == round(x))))
  for (k in which(oc$accrual == "cycle")) {
    for (part in names(.pex_cycle_endings)) {
      nm <- paste0(oc$variable[k], .pex_cycle_endings[[part]])
      j <- match(nm, it$name)
      if (is.na(j) || !is.null(.pex_plain_number(it$expression[j]))) next
      ok <- call("&&", bquote(is.numeric(.(as.name(nm))) && length(.(as.name(nm))) == 1L),
                 do.call(substitute, list(cycle_tests[[part]], list(x = as.name(nm)))))
      outcome_check <- c(outcome_check, list(call("if", .pex_des_not(ok), call(
        "stop", sub("^Outcome ", "outcome ", .pex_cycle_rule(oc$variable[k], part))))))
      reads <- c(reads, list(nm))
    }
  }
  # An item kept for each patient must be one value, as WARDEN's table of the
  # patients' values otherwise stops at the end of the run in data.table's
  # words. TRUE counts as 1, and NA stays a missing value.
  for (nm in it$name[it$output]) {
    v <- as.name(nm)
    ok <- bquote(length(.(v)) == 1L && (is.numeric(.(v)) || is.logical(.(v))))
    outcome_check <- c(outcome_check, list(call("if", .pex_des_not(ok), as.call(c(
      list(as.name("stop"), paste0("item ", .pex_q(nm), " is kept for each patient, so it ",
                                   "must be one number, not "),
           call("deparse", v, nlines = 1L, control = NULL), "."), call. = FALSE)))))
    reads <- c(reads, list(nm))
  }
  # The start has every check; an event, those of the values its rows set.
  # Formulas cannot assign, and WARDEN only sets instant outcomes to 0 before
  # each event, so the other values are those checked before.
  checks_of <- function(rows) {
    sets <- rx$target[rows[rx$action[rows] == "set"]]
    outcome_check[vapply(reads, \(v) any(v %in% sets), logical(1))]
  }
  # A patient without an event would be left out of WARDEN's averages.
  event_check <- call("if", call("all", call("is.infinite", as.call(c(
    list(as.name("c")), lapply(events, as.name))))),
    call("stop", paste("no event of this patient has a finite time; schedule an event",
                       "that every patient has, such as death")))
  in_block <- function(st) if (identical(st[[1L]], as.name("{"))) as.list(st)[-1L] else list(st)
  # Changes at set times (item 258): those due at a patient's start (its
  # arrival, or 0) are made before its first events, and the others by an
  # event of PExEasy's own, .pex_change, last in the order of events, which no
  # model can name. It is there too in a run that stops between events, where
  # changes can be made as it runs.
  timed <- change_event || NROW(model$timed_changes) > 0L
  start_time <- if (arrives) as.name("arrival") else 0
  init <- lapply(strategies, function(s) {
    rows <- which(!nzchar(rx$event) & rx$strategy %in% c("", s))
    statements <- unlist(lapply(lapply(rows, statement, with_strategy = FALSE), in_block),
                         recursive = FALSE)
    # On the patient's clock, a first event before the patient's arrival (a
    # time below 0) is refused, as the engine refuses it without arrivals,
    # before the times move to the engine's clock (D417).
    moved <- if (arrives) {
      c(lapply(events, function(ev) {
        call("if", call("isTRUE", call("<", as.name(ev), 0)),
             call("stop", paste0("the time of event '", ev, "' at the patient's start is ",
                                 "before the patient's arrival (below 0)")))
      }), lapply(events, \(ev) assign_to(ev, to_clock(as.name(ev)))))
    }
    first <- if (timed) {
      list(call("<-", as.name(".pex_change"),
                call(".pex_change_apply", quote(environment()), "items", start_time)))
    }
    list(expr = block(c(first, statements, moved, list(event_check), outcome_check)),
         evts = c(events, if (timed) ".pex_change"), other_inp = NULL)
  })
  names(init) <- strategies
  # A patient's simulation ends after the other rows of the event, which see
  # the time of the event; an end row with a condition tests it where it is,
  # in a flag no item can be named.
  react <- lapply(events, function(e) {
    rows <- which(rx$event == e)
    last <- rows[rx$action[rows] == "end"]
    conditional <- any(!vapply(comp$cond_expr[last], is.null, logical(1)))
    if (conditional) {
      flagged <- lapply(rows, function(k) {
        s <- statement(k, with_strategy = TRUE)
        if (rx$action[k] != "end") return(s)
        if (!identical(s[[1L]], as.name("if"))) return(quote(.pex_end <- TRUE))
        s[[3L]] <- quote(.pex_end <- TRUE)
        s
      })
      return(list(react = block(c(list(quote(.pex_end <- FALSE)), flagged, checks_of(rows),
                                  list(quote(if (.pex_end) curtime <- Inf))))))
    }
    first <- setdiff(rows, last)
    list(react = block(c(lapply(first, statement, with_strategy = TRUE),
                         checks_of(rows),
                         lapply(last, statement, with_strategy = TRUE))))
  })
  names(react) <- events
  if (timed) {
    # The change event is removed once it is the patient's only event left,
    # as it would make the patient's simulation last until it.
    react <- lapply(react, function(r) {
      list(react = block(c(in_block(r$react), list(.pex_change_guard))))
    })
    react[[".pex_change"]] <- list(react = .pex_change_react)
  }
  constrained <- isTRUE(model$settings$constrained)
  if (constrained) react <- lapply(react, \(r) list(react = .pex_des_own_queue(r$react)))
  lists <- list()
  for (kind in .pex_des_kinds) {
    for (accrual in .pex_des_accruals) {
      v <- oc$variable[oc$kind == kind & oc$accrual == accrual]
      if (length(v) > 0L) {
        lists[[paste0(c(cost = "cost", qaly = "util", other = "other")[[kind]], "_",
                      accrual, "_list")]] <- v
      }
    }
  }
  # WARDEN reads the cycles of an outcome counted per cycle from values with
  # its name and these endings; those the model has no item for take their
  # defaults.
  needed <- .pex_cycle_items(oc)
  absent <- needed[!needed %in% it$name]
  absent_start <- if (arrives) absent[cycle_start(absent)] else character()
  absent <- setdiff(absent, absent_start)
  cycle_items <- lapply(absent, function(nm) {
    part <- names(.pex_cycle_endings)[endsWith(nm, .pex_cycle_endings)][1L]
    assign_to(nm, .pex_cycle_defaults[[part]])
  })
  # The patient data as a list of vectors, each in the order of the patients.
  pd <- model$patient_data
  patient_data <- lapply(split(pd[c("patient", "value")], factor(pd$variable,
                                                                 unique(pd$variable))),
                         \(d) d$value[order(d$patient)])
  tables <- list()
  for (nm in unique(model$tables$name)) {
    rows <- model$tables$name == nm
    tables[[nm]] <- .pex_table(model$tables$x[rows], model$tables$y[rows], nm,
                               by = model$tables$by[rows])
  }
  s <- model$settings
  list(
    type = "des", strategies = strategies, events = events,
    par_names = model$parameters$name, dirichlet = .pex_dirichlet_groups(model),
    # Values typed in days, weeks or months made years (D262).
    par_scale = .pex_par_scale(model),
    calc_names = calc_names,
    calc_expr = comp$calc_expr, calc_order = calc_order,
    calc_where = paste0("Calculation ", .pex_q(calc_names)), tables = tables,
    resource_names = model$resources$name, resource_kinds = model$resources$kind,
    resource_expr = comp$resource_expr, constrained = constrained,
    # Decisions that pex_rl() learns (survey F08).
    decides = any(grepl("decide(", c(model$items$expression, model$reactions$expression),
                        fixed = TRUE)),
    # Each event's own random numbers (D397).
    event_streams = isTRUE(model$settings$event_streams),
    # The times of group sessions (item 222).
    session_times = stats::setNames(
      lapply(seq_len(nrow(model$resources)), function(k) {
        if (identical(model$resources$kind[k], "sessions")) {
          .pex_res_sessions(model$resources$schedule[k])
        }
      }), model$resources$name),
    # The flows of stocks (survey C41).
    stock_flows = stats::setNames(
      lapply(seq_len(nrow(model$resources)), function(k) {
        if (identical(model$resources$kind[k], "stock")) {
          .pex_res_stock(model$resources$schedule[k])
        }
      }), model$resources$name),
    capacity_plan = .pex_res_plan(model),
    preempt = .pex_res_preempt_events(model),
    sandbox = .pex_sandbox(), run_items = item_block("run"), cycle_items = cycle_items,
    common_pt = .pex_des_with_start_changes(if (arrives) {
      # The arrival time first among the patient's values, one number of
      # years, 0 or more, and the default start of an outcome's cycles (D330).
      patient <- item_block("patient")
      block(c(list(assign_to("arrival", translate(comp$arrival_expr)),
                   quote(if (!(is.numeric(arrival) && length(arrival) == 1L &&
                               is.finite(arrival) && arrival >= 0)) {
                     stop("the arrival time of a patient must be one number of years, ",
                          "0 or more, not ", deparse(arrival, nlines = 1L, control = NULL),
                          ".", call. = FALSE)
                   })),
              lapply(absent_start, \(nm) assign_to(nm, quote(arrival))),
              if (!is.null(patient)) as.list(patient)[-1L]))
    } else {
      item_block("patient")
    }, timed, arrives),
    unique_pt = item_block("patient_strategy"), arrival = arrives,
    init = init, react = react, lists = lists, outcomes = oc, patient_data = patient_data,
    cost_outcomes = oc$variable[oc$kind == "cost"],
    # The outcomes counted in their own units (kind "other" with a direction,
    # L34), whose totals every run keeps.
    natural = .pex_natural_list(model)$name,
    # Each cost outcome's weight in the total cost: 0 for society's outcomes
    # under the payer's perspective (L38, D278).
    cost_weights = .pex_cat_weights(model),
    output_items = c(it$name[it$output], if (arrives) "arrival"),
    patients = as.integer(s$patients),
    seed = as.integer(s$simulation_seed), backward = s$accumulate == "backward",
    r_c = s$discount_costs, r_e = s$discount_effects,
    # The clock's units per year and the discount rates per unit of it (item
    # 221): (1 + r)^(1 / k) - 1 discounts as r does per year.
    clock = .pex_unit_per_year[[s$time_unit %||% "years"]],
    r_c_clock = .pex_clock_rate(s$discount_costs, .pex_unit_per_year[[s$time_unit %||% "years"]]),
    r_e_clock = .pex_clock_rate(s$discount_effects,
                                .pex_unit_per_year[[s$time_unit %||% "years"]]),
    # Rates that change after some years (D413), per year and per unit of
    # the clock.
    disc_steps = .pex_des_disc_steps(s),
    patient_rows = s$patient_rows, patient_weight = s$patient_weight,
    state_item = if (is.null(s$state_item)) NA_character_ else s$state_item,
    group_item = if (is.null(s$group_item)) NA_character_ else s$group_item,
    # The warm-up and the costs of the resources (item 136).
    warmup = s$warmup %||% 0,
    # Changes at set times (item 258), in the order of their times, with their
    # formulas as the engine runs them; NULL when the run has no change event.
    timed_changes = if (timed) {
      tc <- model$timed_changes
      ord <- order(tc$time, seq_len(nrow(tc)))
      list(time = tc$time[ord], input = tc$input[ord],
           kind = ifelse(tc$input[ord] %in% model$parameters$name, "parameter", "item"),
           expr = lapply(comp$change_expr[ord], translate), text = tc$value[ord],
           numbers = unique(c(oc$variable, it$name[it$output])))
    },
    resource_costs = model$resources[model$resources$kind == "units", , drop = FALSE]
  )
}

# The statement that draws the run's patients from the patient data with
# WARDEN's replicate_profiles(), last in the run's inputs, which draw from the
# run's own random numbers (rng_states()): one-way and scenario runs draw the
# base case's patients and each PSA sample and repeated run its own, and the
# run's items keep the numbers they draw.
# replicate_profiles() returns the rows drawn from a one-column data frame as
# a vector. NULL when the patients take the rows in order.
.pex_des_draw <- function(prep) {
  if (prep$patient_rows == "in_order" || length(prep$patient_data) == 0L) return(NULL)
  weights <- if (!is.na(prep$patient_weight)) {
    call("[[", as.name("patient_data"), prep$patient_weight)
  }
  n <- length(prep$patient_data[[1L]])
  replace <- prep$patient_rows == "with_replacement"
  rows <- bquote(replicate_profiles(data.frame(row = seq_len(.(n))), .(prep$patients),
                                    probabilities = .(weights), replacement = .(replace)))
  # A live workbook's recording logs the draw that replicate_profiles() makes,
  # sample.int() with the same arguments and random numbers (D384).
  if (!is.null(.pex_sim_state$rec)) {
    rows <- .pex_draws_logged(bquote(sample.int(.(n), .(prep$patients), prob = .(weights),
                                                replace = .(replace))))
  }
  list(bquote(patient_data <- local({
    rows <- .(rows)
    lapply(patient_data, \(v) v[rows])
  })))
}

# WARDEN's run_sim() arguments for runs with the parameter values of `pm`
# (runs x parameters). The values that differ between runs are chosen by
# `index`: WARDEN's `sens` (one-way and scenario runs, which simulate the
# same patients) or `simulation` (PSA samples and repeated runs, each with
# its own patients). `psa_bool` is TRUE in a PSA's runs only. `res_log` is
# the environment that keeps a base case's use of resources of units (D339).
.pex_des_args <- function(prep, pm, run_labels = NULL, index = "sens", ipd = 0L,
                          psa_bool = index == "simulation", res_log = NULL) {
  R <- nrow(pm)
  label <- .pex_label_fun(run_labels)
  env <- new.env(parent = prep$sandbox)
  for (p in prep$par_names) assign(p, unname(pm[, p]), envir = env)
  for (p in names(prep$par_scale)) assign(p, unname(pm[, p]) * prep$par_scale[[p]], envir = env)
  for (tn in names(prep$tables)) assign(tn, prep$tables[[tn]], envir = env)
  for (k in prep$calc_order) {
    assign(prep$calc_names[k],
           .pex_eval(prep$calc_expr[[k]], env, R, prep$calc_where[k], label), envir = env)
  }
  names_c <- c(prep$par_names, prep$calc_names[prep$calc_order])
  constants <- lapply(names_c, function(nm) {
    v <- get(nm, envir = env, inherits = FALSE)
    value <- if (length(unique(v)) == 1L) v[1L] else call("[", v, as.name(index))
    call("<-", as.name(nm), value)
  })
  rates <- list(call("<-", as.name("drc"), prep$r_c_clock %||% prep$r_c),
                call("<-", as.name("drq"), prep$r_e_clock %||% prep$r_e))
  # Rates that change after some years (D413), which the engine's
  # discounting reads.
  if (!is.null(prep$disc_steps)) {
    rates <- c(rates, list(call("<-", as.name("dr_steps_c"), prep$disc_steps$clock$costs),
                           call("<-", as.name("dr_steps_q"), prep$disc_steps$clock$effects)))
  }
  # The resources, made after the parameters, calculations and discount
  # rates, and before the run items, which can read them; WARDEN copies them
  # for each strategy.
  resources <- lapply(seq_along(prep$resource_names), function(k) {
    nm <- prep$resource_names[k]
    where <- paste0("Resource ", .pex_q(nm))
    v <- .pex_eval(prep$resource_expr[[k]], env, R, where, label)
    kind <- prep$resource_kinds[k]
    units <- kind == "units"
    if (units) {
      bad <- which(v < 0 | v != round(v) | v > .Machine$integer.max)
      if (length(bad) > 0L) {
        stop(where, ": the number of units must be a whole number of at least 0, but it is ",
             format(v[bad[1L]]), " for ", label(bad[1L]), ".", call. = FALSE)
      }
    }
    if (kind == "batches") {
      bad <- which(v < 1 | v != round(v) | v > .Machine$integer.max)
      if (length(bad) > 0L) {
        stop(where, ": the patients in each batch must be a whole number of at least 1, but ",
             "it is ", format(v[bad[1L]]), " for ", label(bad[1L]), ".", call. = FALSE)
      }
    }
    if (kind == "sessions") {
      bad <- which(v < 1 | v != round(v) | v > .Machine$integer.max)
      if (length(bad) > 0L) {
        stop(where, ": the places in each session must be a whole number of at least 1, but ",
             "it is ", format(v[bad[1L]]), " for ", label(bad[1L]), ".", call. = FALSE)
      }
    }
    value <- if (length(unique(v)) == 1L) v[1L] else call("[", v, as.name(index))
    made <- if (units) {
      call("resource_discrete", value)
    } else if (kind == "batches") {
      call("shared_input", call("list", size = value, waiting = integer(0), joined = numeric(0),
                                started = 0L, served = 0L, waited = 0),
           constrained = prep$constrained)
    } else if (kind == "stock") {
      flow <- prep$stock_flows[[nm]]
      call("shared_input", call("list", level = call(".pex_stock_start", value, nm), at = 0,
                                inflow = flow$inflow, outflow = flow$outflow),
           constrained = prep$constrained)
    } else if (kind == "sessions") {
      times <- prep$session_times[[nm]]
      call("shared_input", call("list", seats = value, interval = times$interval,
                                first = times$first, counts = integer(0)),
           constrained = prep$constrained)
    } else {
      call("shared_input", value, constrained = prep$constrained)
    }
    call("<-", as.name(nm), made)
  })
  patient_data <- if (length(prep$patient_data) > 0L) {
    list(call("<-", as.name("patient_data"), prep$patient_data))
  }
  run_items <- if (is.null(prep$run_items)) list() else as.list(prep$run_items)[-1L]
  logged <- if (any(prep$resource_kinds == "units")) .pex_res_inputs(res_log)
  if (!is.null(prep$capacity_plan)) {
    plan <- prep$capacity_plan
    plan$apply <- .pex_res_plan_apply
    logged <- c(logged, list(call("<-", as.name(".pex_capacity_plan"), plan)))
  }
  # Changes at set times (item 258), with what computes the calculations
  # again after a parameter's change.
  if (!is.null(prep$timed_changes)) {
    changes <- c(prep$timed_changes,
                 list(par_names = prep$par_names, calc_names = prep$calc_names,
                      calc_expr = prep$calc_expr, calc_order = prep$calc_order,
                      calc_where = prep$calc_where, tables = prep$tables,
                      sandbox = prep$sandbox))
    logged <- c(logged, list(call("<-", as.name(".pex_changes"), changes),
                             call("<-", as.name(".pex_change_apply"), .pex_change_apply),
                             call("<-", as.name(".pex_change_alone"), .pex_change_alone),
                             call("<-", as.name(".pex_change_real"), .pex_change_real)))
  }
  # Linked patients (item 252): the item of the groups and the helpers.
  if (isTRUE(!is.na(prep$group_item))) {
    logged <- c(logged, list(call("<-", as.name(".pex_group_item"), prep$group_item),
                             call("<-", as.name(".pex_group_arrives"), isTRUE(prep$arrival)),
                             call("<-", as.name(".pex_group_members"), .pex_group_members),
                             call("<-", as.name(".pex_group_value"), .pex_group_value),
                             call("<-", as.name(".pex_signal"), .pex_signal)))
  }
  # Pre-emptive resources (item 246): each one's event that ends a use.
  if (length(prep$preempt) > 0L) {
    logged <- c(logged, list(call("<-", as.name(".pex_preempt"), as.list(prep$preempt))))
  }
  # Helpers of simulation formulas (items 208, 224), and the booking of group
  # sessions (item 222).
  logged <- c(logged, list(call("<-", as.name("mat_pow"), .pex_mat_pow),
                           call("<-", as.name("pick_value"), pick_value)))
  if (any(prep$resource_kinds == "sessions")) {
    logged <- c(logged, list(call("<-", as.name(".pex_book_session"), .pex_book_session)))
  }
  # A decision's option (survey F08): its default, or under pex_rl() the
  # choice of the agent that learns.
  if (isTRUE(prep$decides)) {
    logged <- c(logged, list(call("<-", as.name(".pex_decide"), prep$agent %||% .pex_decide)))
  }
  # The model's tables, which patients' formulas read (survey C38).
  if (length(prep$tables) > 0L) {
    logged <- c(logged, list(call("<-", as.name(".pex_lookup"), .pex_lookup),
                             call("<-", as.name(".pex_lookup_linear"), .pex_lookup_linear)),
                lapply(names(prep$tables), \(tn) call("<-", as.name(tn), prep$tables[[tn]])))
  }
  # Stocks with a flow (survey C41).
  if (any(prep$resource_kinds == "stock")) {
    logged <- c(logged, lapply(c(".pex_stock_start", ".pex_stock_path", ".pex_stock_level",
                                 ".pex_stock_add", ".pex_stock_flow", ".pex_stock_time",
                                 ".pex_stock_time_to"),
                               \(f) call("<-", as.name(f), get(f))))
  }
  # Batches that start when full (survey C31).
  if (any(prep$resource_kinds == "batches")) {
    logged <- c(logged, list(call("<-", as.name(".pex_batch_join"), .pex_batch_join)))
  }
  common_all <- as.call(c(list(as.name("{")), constants, rates, resources, logged,
                          patient_data, prep$cycle_items, run_items, .pex_des_draw(prep)))
  c(list(arm_list = prep$strategies, common_all_inputs = common_all,
         common_pt_inputs = prep$common_pt, unique_pt_inputs = prep$unique_pt,
         init_event_list = prep$init, evt_react_list = prep$react),
    prep$lists,
    list(npats = prep$patients,
         n_sim = if (index == "simulation") R else 1L,
         n_sensitivity = if (index == "sens") R else 1L,
         psa_bool = psa_bool, ipd = ipd,
         # The health state is kept only where the patients' data are (D176).
         input_out = if (ipd == 1L && !is.na(prep$state_item)) {
           union(prep$output_items, prep$state_item)
         } else {
           prep$output_items
         },
         accum_backwards = prep$backward, seed = prep$seed, constrained = prep$constrained,
         event_streams = if (isTRUE(prep$event_streams)) prep$events))
}

# The time, from `from` on, to an event whose yearly rate changes at given
# times (D237; D149 (1)): rates[k] from times[k] until times[k + 1], the last
# rate after the last time, each times the hazard ratio `hr`; the quantile u
# of its distribution, by the cumulative hazard -log(1 - u), or the cumulative
# hazard `hazard` itself (D390), which keeps its precision where u would round
# to 1. With a life table's ages as `times` and -log(1 - q) as `rates`, the
# time to death of a person aged `from`. A rate of Inf is certain death at the
# start of its interval; the time is Inf where the rates are 0 from some time
# on, or where hr is 0. Vectorized over u (or hazard), from and hr; simulation
# formulas call it, from PExEasy's namespace, where the simulation engine runs.
qpiecewise <- function(u, times, rates, from = times[1L], hr = 1, hazard = NULL) {
  refuse <- function(...) stop("qpiecewise(): ", ..., call. = FALSE)
  .pex_piecewise_check("qpiecewise", times, rates, from, hr)
  if (is.null(hazard)) {
    if (missing(u) || !is.numeric(u) || length(u) == 0L || anyNA(u) || any(u < 0 | u > 1)) {
      refuse("'u' must be a number from 0 to 1.")
    }
    need <- -log1p(-u)
  } else {
    if (!missing(u)) refuse("give 'u' or 'hazard', not both.")
    if (!is.numeric(hazard) || length(hazard) == 0L || anyNA(hazard) || any(hazard < 0)) {
      refuse("'hazard' must be a cumulative hazard of 0 or more.")
    }
    need <- hazard
  }
  n <- max(length(need), length(from), length(hr))
  need <- rep_len(need, n)
  from <- rep_len(from, n)
  hr <- rep_len(hr, n)
  out <- ifelse(need == 0, 0, Inf)
  open <- need > 0 & hr > 0
  ends <- c(times[-1L], Inf)
  k <- findInterval(from, times)
  at <- from
  for (step in seq_along(times)) {
    i <- which(open)
    if (length(i) == 0L) break
    rate <- rates[k[i]] * hr[i]
    used <- ifelse(rate == 0, 0, rate * (ends[k[i]] - at[i]))
    hit <- used >= need[i]
    j <- i[hit]
    add <- need[j] / rate[hit]
    add[is.infinite(rate[hit])] <- 0
    out[j] <- at[j] - from[j] + add
    open[j] <- FALSE
    rest <- i[!hit]
    need[rest] <- need[rest] - used[!hit]
    at[rest] <- ends[k[rest]]
    k[rest] <- k[rest] + 1L
    open[rest[k[rest] > length(times)]] <- FALSE
  }
  out
}

# The cumulative hazard from `from` to `to` of the rates that qpiecewise()
# takes, times the hazard ratio `hr` (D390): with a life table's ages and
# rates, that of death between two ages. qpiecewise(times = , rates = , from =
# , hr = , hazard = h) gives back the time that uses up h, which the builder's
# simulations use to draw a time again when a hazard ratio changes, each
# person keeping their luck. A span that enters an interval of rate Inf gives
# Inf; hr = 0 gives 0. Vectorized over from, to and hr.
hpiecewise <- function(from, to, times, rates, hr = 1) {
  refuse <- function(...) stop("hpiecewise(): ", ..., call. = FALSE)
  .pex_piecewise_check("hpiecewise", times, rates, from, hr)
  if (!is.numeric(to) || length(to) == 0L || anyNA(to)) refuse("'to' must be a number.")
  n <- max(length(from), length(to), length(hr))
  from <- rep_len(from, n)
  to <- rep_len(to, n)
  hr <- rep_len(hr, n)
  if (any(to < from)) refuse("'to' must be at or after 'from'.")
  ends <- c(times[-1L], Inf)
  out <- numeric(n)
  for (k in seq_along(times)) {
    span <- pmin(to, ends[k]) - pmax(from, times[k])
    inside <- span > 0 & rates[k] > 0
    out[inside] <- out[inside] + rates[k] * span[inside]
  }
  ifelse(hr == 0, 0, hr * out)
}

# The checks that qpiecewise() and hpiecewise() (function `fn`) share.
.pex_piecewise_check <- function(fn, times, rates, from, hr) {
  refuse <- function(...) stop(fn, "(): ", ..., call. = FALSE)
  if (!is.numeric(times) || !is.numeric(rates) || length(times) == 0L ||
      length(times) != length(rates) || anyNA(times) || anyNA(rates) ||
      any(!is.finite(times))) {
    refuse("'times' and 'rates' must be numbers, as many of each, the times finite.")
  }
  if (any(diff(times) <= 0)) refuse("'times' must increase.")
  if (any(rates < 0)) refuse("'rates' must be 0 or more (Inf for certain death).")
  if (!is.numeric(from) || length(from) == 0L || anyNA(from) || any(!is.finite(from)) ||
      any(from < times[1L])) {
    refuse("'from' must be a finite number at or after the first time (", format(times[1L]),
           ").")
  }
  if (!is.numeric(hr) || length(hr) == 0L || anyNA(hr) || any(!is.finite(hr) | hr < 0)) {
    refuse("'hr' must be a finite number of 0 or more.")
  }
  invisible(NULL)
}

# Why the web version runs no simulation before its simulation engine is
# installed, which Run simulation does (D181).
.pex_des_web_refusal <- paste(
  "In the web version, a simulation runs once the simulation engine is installed:",
  "press Run simulation in the app, or run the model in R with the PExEasy package.")

# Where the simulation engine's functions are: PExEasy's namespace. The web
# version has it once it has installed its engine (D181, R/pex_app_engine_f.R),
# and names no package here, since the web build bundles each package that the
# code names.
.pex_warden <- function() {
  if (isTRUE(getOption("pexeasy.web")) && !isTRUE(getOption("pexeasy.web_engine"))) {
    stop(.pex_des_web_refusal, call. = FALSE)
  }
  asNamespace("PExEasy")
}

# Calls run_sim() quietly, or run_sim_parallel() on more than one core or on
# the session's own future plan (`cores = "plan"`, item 241). It
# is called from an empty environment, as it refuses to run when its caller
# holds one of its reserved names; its messages and progress bar are kept
# from the console, its warnings are returned, and an error names the run,
# strategy, patient and event where it happened. The random numbers, options
# and future plan of the session are left as they were.
.pex_des_call <- function(args, run_labels = NULL, index = "sens", cores = 1L) {
  use_plan <- identical(cores, "plan")
  if (use_plan) {
    # The plan the session has set, such as a cluster, cut into as many
    # chunks as it has workers; it is neither changed nor restored.
    args$ncores <- max(1L, as.integer(getExportedValue("future", "nbrOfWorkers")()))
    args$use_plan <- TRUE
    cores <- args$ncores
  }
  run_sim <- if (use_plan || cores > 1L) .pex_warden()$run_sim_parallel else .pex_warden()$run_sim
  if (!use_plan && cores > 1L) {
    args$ncores <- cores
    plan <- getExportedValue("future", "plan")  # by name: see .pex_cores_available()
    old_plan <- plan("list")
    on.exit(plan(old_plan), add = TRUE)
    # SIGPIPE is ignored until the plan's restore has stopped the workers, so
    # that a failed write to one cannot crash R on a Mac (src/pex_signals.cpp).
    on.exit(pex_ignore_sigpipe_cpp(FALSE), add = TRUE)
    pex_ignore_sigpipe_cpp(TRUE)
  }
  old_options <- options()
  old_namespaces <- loadedNamespaces()
  on.exit(.pex_restore_options(old_options, old_namespaces), add = TRUE)
  had_seed <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old_seed <- if (had_seed) get(".Random.seed", envir = globalenv(), inherits = FALSE)
  on.exit({
    if (had_seed) {
      assign(".Random.seed", old_seed, envir = globalenv())
    } else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) {
      rm(".Random.seed", envir = globalenv())
    }
  }, add = TRUE)
  messages <- character()
  warnings <- character()
  result <- NULL
  err <- tryCatch({
    utils::capture.output(
      result <- withCallingHandlers(
        do.call(run_sim, args, quote = TRUE, envir = new.env(parent = baseenv())),
        message = function(m) {
          messages <<- c(messages, conditionMessage(m))
          invokeRestart("muffleMessage")
        },
        warning = function(w) {
          warnings <<- c(warnings, conditionMessage(w))
          invokeRestart("muffleWarning")
        }),
      type = "message")
    NULL
  }, error = identity)
  if (!is.null(err)) {
    stop(.pex_des_error(conditionMessage(err), messages, run_labels, index, cores),
         call. = FALSE)
  }
  list(result = result, warnings = unique(warnings))
}

# Sets back each option that has changed since `old` (from options()) and
# removes those set since, unless a package was loaded meanwhile (not in
# `namespaces`, from loadedNamespaces()), as its own options would go too.
.pex_restore_options <- function(old, namespaces) {
  now <- options()
  keys <- names(old)
  if (all(loadedNamespaces() %in% namespaces)) keys <- union(keys, names(now))
  changed <- keys[!vapply(keys, \(k) identical(old[[k]], now[[k]]), logical(1))]
  if (length(changed) > 0L) options(stats::setNames(lapply(changed, \(k) old[[k]]), changed))
  invisible(NULL)
}

# The cores available to runs on several cores (desktop only): as many as
# future's multisession plan would use, counted as the plan counts them, by
# parallelly's availableCores() (future's nbrOfWorkers() would start the
# plan's R sessions to count them, one per core). Packages of the desktop
# alone are looked up by name, as the web build bundles each package that
# the code names with ::, and the web version runs no simulation (D86).
.pex_cores_available <- function() {
  available_cores <- getExportedValue("parallelly", "availableCores")
  as.integer(available_cores(constraints = "connections-16"))
}

# The number of cores of a simulation's PSA or repeated runs: "plan" for the
# future plan the session has set, such as a cluster (item 241), or a whole
# number from 1 to the cores available (as many as future's multisession plan would
# use, which follows the mc.cores option). More than one starts that many R
# sessions, each of which loads the installed PExEasy, which the web version
# cannot do. A cohort model's PSA does not use them (`simulation = FALSE`).
.pex_check_cores <- function(cores, fn, simulation = TRUE) {
  plan <- identical(cores, "plan")
  if (!plan && (!is.numeric(cores) || length(cores) != 1L || !is.finite(cores) || cores < 1 ||
                cores != round(cores))) {
    stop(fn, "(): 'cores' must be a whole number of at least 1, or \"plan\" for the ",
         "future plan the session has set.", call. = FALSE)
  }
  if (!plan && cores == 1) return(1L)
  if (isTRUE(getOption("pexeasy.web"))) {
    stop(fn, "(): the web version runs on one core, so 'cores' must be 1.", call. = FALSE)
  }
  if (plan && !simulation) {
    stop(fn, "(): the session's future plan runs simulations only; a cohort model's runs ",
         "take a number of cores.", call. = FALSE)
  }
  available <- if (plan) Inf else .pex_cores_available()
  if (cores > available) {
    stop(fn, "(): 'cores' must be a whole number from 1 to ", available,
         ", the cores available on this computer.", call. = FALSE)
  }
  # Each core's R session loads the copy installed first in .libPaths(), so
  # this session must run that copy too (not the source, as with
  # devtools::load_all()).
  if (simulation) {
    installed <- find.package("PExEasy", lib.loc = .libPaths(), quiet = TRUE)
    same_copy <- length(installed) > 0L &&
      normalizePath(installed[1L], "/", mustWork = FALSE) ==
        normalizePath(getNamespaceInfo("PExEasy", "path"), "/", mustWork = FALSE)
    if (!same_copy) {
      stop(fn, "(): more than one core needs PExEasy installed and loaded with ",
           "library(PExEasy), as the R session of each core loads the installed copy.",
           call. = FALSE)
    }
  }
  if (plan) "plan" else as.integer(cores)
}

# WARDEN's error in plain words, with where it happened from WARDEN's last
# message before its note that an error occurred, such as "Error in
# engine:event reaction; Analysis 2; Simulation 1; Arm int; Patient 3; Event
# sicker; Time 2.31; ".
.pex_des_error <- function(message, messages, run_labels, index, cores = 1L) {
  note <- grep("^An error occurred", messages)
  ctx <- if (length(note) > 0L && note[1L] > 1L) messages[note[1L] - 1L] else ""
  parts <- strsplit(ctx, "; ", fixed = TRUE)[[1L]]
  part <- function(key) {
    p <- grep(paste0("^", key, " "), parts, value = TRUE)
    if (length(p) == 0L) NA_character_ else sub(paste0("^", key, " "), "", p[1L])
  }
  run <- suppressWarnings(as.integer(part(if (index == "sens") "Analysis" else "Simulation")))
  where <- c(
    if (!is.na(run) && !is.null(run_labels)) .pex_label_fun(run_labels)(run),
    if (!is.na(part("Arm"))) paste0("strategy ", .pex_q(part("Arm"))),
    if (!is.na(part("Patient"))) paste0("patient ", part("Patient")),
    if (!is.na(part("Event"))) paste0("event ", .pex_q(part("Event"))),
    if (!is.na(part("Time"))) paste0("time ", part("Time")),
    if (grepl("initiate_evt", parts[1L], fixed = TRUE)) "at the start"
  )
  # On several cores, WARDEN's messages on where it stopped are lost with
  # the R session that failed.
  paste0("The simulation stopped", if (length(where)) paste0(" (", paste(where, collapse = ", "),
                                                             ")"), ": ", message,
         if (cores > 1L) paste0(if (!grepl("[.!?]$", message)) ".",
                                " Run it on one core to see where it stopped."))
}

# Runs a simulation for the parameter values of `pm`: one run_sim() whose
# runs are one-way or scenario runs (the same patients in each), PSA
# samples (`psa = TRUE`) or repeated runs of the base case (`replicate =
# TRUE`), each with its own patients. Returns, like the cohort engine,
# runs x strategies matrices of mean discounted and undiscounted costs,
# QALYs and life years per patient, and runs x cost outcomes x strategies
# arrays; with `keep_patients` (a single run) also the patients' totals, the
# events, the outcomes and how many patients have a first event after time 0.
# A PSA's samples and repeated runs run on `cores` cores (checked by
# .pex_check_cores()).
.pex_des_engine <- function(prep, pm, run_labels = NULL, psa = FALSE,
                            keep_patients = FALSE, replicate = FALSE, cores = 1L,
                            simulations = NULL) {
  R <- nrow(pm)
  if (keep_patients && R != 1L) stop("keep_patients needs a single run.", call. = FALSE)
  .pex_des_engine_current(prep)
  index <- if (psa || replicate) "simulation" else "sens"
  # A base case keeps the use of its resources of units (D339).
  # Only patients who share the resources (constrained) use it over one clock.
  res_log <- if (keep_patients && isTRUE(prep$constrained) &&
                 any(prep$resource_kinds == "units")) {
    new.env(parent = emptyenv())
  }
  args <- .pex_des_args(prep, pm, run_labels, index, ipd = if (keep_patients) 1L else 0L,
                        psa_bool = psa, res_log = res_log)
  # Some of a PSA's samples (D331): each keeps its random numbers and row of
  # values, so the rows run are those of the whole run; the others stay 0.
  rows <- seq_len(R)
  if (!is.null(simulations) && index == "simulation") {
    args$simulations <- simulations
    rows <- as.integer(simulations)
  }
  called <- .pex_des_call(args, run_labels, index, if (index == "simulation") cores else 1L)
  .pex_des_collect(prep, called, R, rows, index, run_labels, keep_patients, res_log)
}

# Refuses a copy of the simulation engine older than the model needs, such as
# one a browser kept: units over time need an engine that applies them (D347),
# and runs that stop between events the engine split into steps (item 254).
.pex_des_engine_current <- function(prep, steps = FALSE) {
  w <- .pex_warden()
  old <- steps && is.null(get0("engine_pt_step", envir = w, inherits = FALSE))
  if (!old && !is.null(prep$capacity_plan)) {
    setup <- get0("engine_arm_setup", envir = w, inherits = FALSE) %||% w$run_engine_constrained
    old <- !any(grepl(".pex_capacity_plan", deparse(body(setup)), fixed = TRUE))
  }
  if (old) {
    stop("This copy of the simulation engine is older than the model needs; reload the page ",
         "to get the current engine.", call. = FALSE)
  }
  invisible(NULL)
}

# A run's results as .pex_des_engine() returns them, from run_sim()'s result
# and warnings (`called`); also the results of a run that stopped between
# events and went on to its end (pex_simulation_finish()).
.pex_des_collect <- function(prep, called, R, rows, index, run_labels, keep_patients,
                             res_log) {
  sims <- if (index == "simulation") called$result[[1L]] else lapply(called$result, `[[`, 1L)
  # A clock in months, weeks or days: the results in years (item 221).
  if (!is.null(prep$clock) && prep$clock != 1) {
    sims <- lapply(sims, .pex_des_clock_years, prep = prep)
  }
  strategies <- prep$strategies
  K <- length(strategies)
  n_cat <- length(prep$cost_outcomes)
  n_nat <- length(prep$natural)
  res_mat <- function() matrix(0, R, K, dimnames = list(NULL, strategies))
  out <- list(cost = res_mat(), qaly = res_mat(), ly = res_mat(), cost_undisc = res_mat(),
              qaly_undisc = res_mat(), ly_undisc = res_mat(),
              cat_disc = array(0, c(R, n_cat, K)), cat_undisc = array(0, c(R, n_cat, K)),
              oc_disc = array(0, c(R, n_nat, K)), oc_undisc = array(0, c(R, n_nat, K)),
              warnings = called$warnings)
  label <- .pex_label_fun(run_labels)
  fields <- c(cost = "total_costs", qaly = "total_qalys", ly = "total_lys",
              cost_undisc = "total_costs_undisc", qaly_undisc = "total_qalys_undisc",
              ly_undisc = "total_lys_undisc")
  for (r in rows) {
    sim <- sims[[r]]
    for (nm in names(fields)) {
      v <- unname(sim[[fields[[nm]]]][strategies])
      if (length(v) != K || !all(is.finite(v))) {
        stop("The simulation gave no finite result for the ", nm, " of every strategy (",
             label(r), ").", call. = FALSE)
      }
      out[[nm]][r, ] <- v
    }
    for (j in seq_len(n_cat)) {
      out$cat_disc[r, j, ] <- unname(sim[[prep$cost_outcomes[j]]][strategies])
      out$cat_undisc[r, j, ] <- unname(sim[[paste0(prep$cost_outcomes[j], "_undisc")]][strategies])
    }
    # The outcomes counted in their own units, as the simulation counts them
    # (discounted at the effects' rate; L34).
    for (j in seq_len(n_nat)) {
      out$oc_disc[r, j, ] <- unname(sim[[prep$natural[j]]][strategies])
      out$oc_undisc[r, j, ] <- unname(sim[[paste0(prep$natural[j], "_undisc")]][strategies])
    }
    # The payer's perspective leaves out society's cost outcomes (L38); the
    # engine's totals are kept whenever every outcome counts.
    w <- prep$cost_weights
    if (any(w == 0)) {
      out$cost[r, ] <- colSums(w * matrix(out$cat_disc[r, , ], n_cat, K))
      out$cost_undisc[r, ] <- colSums(w * matrix(out$cat_undisc[r, , ], n_cat, K))
    }
  }
  if (keep_patients) out <- c(out, .pex_des_patients(prep, sims[[1L]]))
  if (!is.null(res_log)) {
    out$resources <- .pex_res_summary(res_log, strategies, prep$warmup %||% 0,
                                      prep$resource_costs)
    # Each resource's changes, for its use in each period (item 188).
    out$resource_log <- .pex_res_changes(res_log, strategies)
  }
  out
}

# A run's results of a simulation whose clock is in months, weeks or days
# (item 221) in years: times, life years and the QALYs accrued over time
# divided by the clock's units per year; QALYs counted at events or per cycle,
# and every cost, as computed. `sim` is one run's results, with its patients'
# rows (merged_df) when kept.
.pex_des_clock_years <- function(sim, prep) {
  if (is.null(sim)) return(sim)
  k <- prep$clock
  ongoing <- prep$lists$util_ongoing_list %||% character(0)
  shrink <- 1 - 1 / k
  for (suffix in c("", "_undisc")) {
    excess <- 0
    for (v in paste0(ongoing, suffix)) {
      if (!is.null(sim[[v]])) {
        excess <- excess + sim[[v]]
        sim[[v]] <- sim[[v]] / k
      }
    }
    q <- paste0("total_qalys", suffix)
    if (!is.null(sim[[q]])) sim[[q]] <- sim[[q]] - excess * shrink
    l <- paste0("total_lys", suffix)
    if (!is.null(sim[[l]])) sim[[l]] <- sim[[l]] / k
  }
  md <- sim$merged_df
  if (!is.null(md)) {
    md <- as.data.frame(md)
    # The cycles of outcomes counted per cycle too: their length and start,
    # which the results by year read with the times (D417).
    cycle_cols <- grep("_cycle_(l|starttime)$", names(md), value = TRUE)
    for (col in intersect(c("evttime", "prevtime", "nexttime", "arrival", cycle_cols),
                          names(md))) {
      md[[col]] <- md[[col]] / k
    }
    key <- paste(md[["arm"]], md[["pat_id"]], sep = "\r")
    for (suffix in c("", "_undisc")) {
      cols <- intersect(paste0(ongoing, suffix), names(md))
      excess <- if (length(cols)) Reduce(`+`, lapply(cols, \(cl) md[[cl]])) else 0
      for (cl in cols) md[[cl]] <- md[[cl]] / k
      for (cl in intersect(paste0("qalys", suffix), names(md))) {
        md[[cl]] <- md[[cl]] - excess * shrink
      }
      for (cl in intersect(paste0("total_qalys", suffix), names(md))) {
        md[[cl]] <- md[[cl]] - stats::ave(excess * shrink + 0 * md[[cl]], key, FUN = sum)
      }
      for (cl in intersect(c(paste0("lys", suffix), paste0("total_lys", suffix)), names(md))) {
        md[[cl]] <- md[[cl]] / k
      }
    }
    sim$merged_df <- md
  }
  sim
}

# Some samples of a simulation's PSA, run in a browser worker of its own
# (D331): `job` holds the run's prepared model (`prep`), its matrix of values
# (`pm`) and the samples to run (`rows`); the result holds those rows of the
# outcomes that a PSA keeps, or the simulation's error. The formulas' sandbox
# is the worker's own: the website's R defines its functions in the global
# environment, which a worker's R does not share.
.pex_des_worker_job <- function(job) {
  rows <- job$rows
  prep <- job$prep
  prep$sandbox <- .pex_sandbox()
  out <- tryCatch(.pex_des_engine(prep, job$pm, \(i) paste("PSA sample", i), psa = TRUE,
                                  simulations = rows),
                  error = identity)
  if (inherits(out, "error")) return(list(rows = rows, error = conditionMessage(out)))
  c(list(rows = rows), lapply(stats::setNames(nm = .pex_psa_outcomes),
                              \(f) out[[f]][rows, , drop = FALSE]),
    list(oc_disc = out$oc_disc[rows, , , drop = FALSE]))
}
.pex_psa_outcomes <- c("cost", "qaly", "ly", "cost_undisc", "qaly_undisc", "ly_undisc")

# The results of the jobs of .pex_des_worker_job() put together as the run of
# all `R` samples would give them, or an error if a sample is missing or run
# twice.
.pex_des_merge_jobs <- function(results, R, strategies) {
  rows <- unlist(lapply(results, `[[`, "rows"))
  if (length(rows) != R || !setequal(rows, seq_len(R))) {
    stop("The browser's workers did not run each sample of the PSA once.", call. = FALSE)
  }
  out <- lapply(stats::setNames(nm = .pex_psa_outcomes), function(f) {
    m <- matrix(0, R, length(strategies), dimnames = list(NULL, strategies))
    for (res in results) m[res$rows, ] <- res[[f]]
    m
  })
  # The outcomes counted in their own units (L34), sample by sample.
  n_nat <- dim(results[[1L]]$oc_disc)[2L]
  out$oc_disc <- array(0, c(R, n_nat, length(strategies)))
  for (res in results) out$oc_disc[res$rows, , ] <- res$oc_disc
  out
}

# The patients' totals, the events per patient and the outcomes of a run
# kept with WARDEN's patient-level data (ipd = 1), whose rows are in the
# order of the strategies, then the patients, then their events.
.pex_des_patients <- function(prep, sim) {
  md <- sim$merged_df
  strategies <- prep$strategies
  arm <- md[["arm"]]
  pid <- md[["pat_id"]]
  key <- paste(arm, pid, sep = "\r")
  first <- which(!duplicated(key))
  last <- which(!duplicated(key, fromLast = TRUE))
  n_found <- tabulate(match(arm[first], strategies), length(strategies))
  if (any(n_found != prep$patients)) {
    stop("The simulation engine returned results for ", min(n_found), " of ", prep$patients,
         " patients in a strategy; every patient needs an event.", call. = FALSE)
  }
  sv <- .pex_des_state_values(prep, md, key)
  ord <- order(match(arm[first], strategies), pid[first])
  first <- first[ord]
  last <- last[order(match(arm[last], strategies), pid[last])]
  patients <- data.frame(strategy = arm[first], patient = as.integer(pid[first]),
                         cost = md[["total_costs"]][first], qaly = md[["total_qalys"]][first],
                         ly = md[["total_lys"]][first],
                         cost_undisc = md[["total_costs_undisc"]][first],
                         qaly_undisc = md[["total_qalys_undisc"]][first],
                         ly_undisc = md[["total_lys_undisc"]][first],
                         stringsAsFactors = FALSE)
  # Under the payer's perspective, each patient's costs leave out society's
  # cost outcomes, the sums of their amounts at the patient's events (L38).
  w <- prep$cost_weights
  for (v in prep$cost_outcomes[w == 0]) {
    for (col in c("cost", "cost_undisc")) {
      amount <- md[[if (col == "cost") v else paste0(v, "_undisc")]]
      sums <- rowsum(amount, key, reorder = FALSE)
      patients[[col]] <- patients[[col]] - sums[match(key[first], rownames(sums)), 1L]
    }
  }
  for (nm in prep$output_items) {
    v <- md[[nm]]
    if (!is.numeric(v)) {
      stop("Item ", .pex_q(nm), " is kept for each patient, so it must be a single number.",
           call. = FALSE)
    }
    patients[[nm]] <- v[last]
  }
  events <- prep$events
  # Each row's patient's arrival time (D330): survival and the share of
  # patients in each state are given by the time since it.
  arrival <- if (isTRUE(prep$arrival)) md[["arrival"]] else numeric(length(arm))
  counts <- table(factor(arm, strategies), factor(md[["evtname"]], events))
  oc <- prep$outcomes
  K <- length(strategies)
  value <- function(suffix) {
    by_strategy <- lapply(strategies, function(s) {
      vapply(oc$variable, \(v) unname(sim[[paste0(v, suffix)]][s]), numeric(1))
    })
    unlist(by_strategy, use.names = FALSE)
  }
  list(
    patients = patients,
    events = data.frame(strategy = rep(strategies, each = length(events)),
                        event = rep(events, K), count = as.vector(t(counts)),
                        per_patient = as.vector(t(counts)) / prep$patients,
                        stringsAsFactors = FALSE),
    outcomes = data.frame(strategy = rep(strategies, each = nrow(oc)),
                          variable = rep(oc$variable, K), kind = rep(oc$kind, K),
                          accrual = rep(oc$accrual, K), value = value(""),
                          value_undisc = value("_undisc"), stringsAsFactors = FALSE),
    late_start = if (!prep$backward) {
      tabulate(match(arm[first][md[["evttime"]][first] > arrival[first]], strategies), K)
    } else {
      integer(K)
    },
    years = .pex_des_by_year(prep, md),
    by_state = .pex_des_by_state(prep, md, sv),
    state_trace = .pex_des_state_trace(prep, md, sv),
    survival = .pex_des_survival(strategies, arm[last],
                                 md[["evttime"]][last] - arrival[last]),
    # The first patients' events, for their histories (D305).
    histories = .pex_des_histories(md, prep)
  )
}

# Each event of the first `n` patients of each strategy (D305), from WARDEN's
# patient-level data `md`: strategy, patient, event, time, the times of the
# patient's next and previous events (`until`, `from`), and the discounted
# life years and outcomes of the row: from the event to the next, or, when
# outcomes accumulate backward, from the previous event to this one, which
# the attribute `backward` says (D343).
.pex_des_histories <- function(md, prep, n = 50L) {
  keep <- as.integer(md[["pat_id"]]) <= n
  out <- data.frame(strategy = as.character(md[["arm"]][keep]),
                    patient = as.integer(md[["pat_id"]][keep]),
                    event = sub("^[.]pex_change$", "values changed",
                                as.character(md[["evtname"]][keep])),
                    time = md[["evttime"]][keep],
                    until = if (is.null(md[["nexttime"]])) NA_real_ else md[["nexttime"]][keep],
                    from = if (is.null(md[["prevtime"]])) NA_real_ else md[["prevtime"]][keep],
                    life_years = if (is.null(md[["lys"]])) NA_real_ else md[["lys"]][keep],
                    stringsAsFactors = FALSE)
  for (v in setdiff(prep$outcomes$variable, names(out))) {
    if (is.numeric(md[[v]])) out[[v]] <- md[[v]][keep]
  }
  attr(out, "backward") <- isTRUE(prep$backward)
  out
}

# Each year's results of a run, from WARDEN's patient-level data `md`. Year
# k is the time from k - 1 up to k. Each time between two events keeps
# WARDEN's value for it, shared between the years it covers: a value counted
# over time by its discounted time in each year (its time, undiscounted),
# and a value counted per cycle by its cycles that start in each year, each
# discounted as WARDEN discounts it. A value counted at an event goes to the
# year of the event, as does a time between two events at the same instant.
# The years therefore add up to the run's totals. Returns the results of
# each year of each strategy, as a cohort model has them for each cycle, and
# the costs of each year by cost outcome.
.pex_des_by_year <- function(prep, md) {
  strategies <- prep$strategies
  S <- length(strategies)
  arm <- match(md[["arm"]], strategies)
  at <- md[["evttime"]]
  from <- if (prep$backward) md[["prevtime"]] else at
  to <- if (prep$backward) at else md[["nexttime"]]
  n_year <- floor(max(to, at, 0)) + 1
  year_of <- function(t) pmin(pmax(floor(t) + 1, 1), n_year)
  # The pieces of the times between events: piece p is the part of row
  # rows[p] that falls in year y[p], from t0 to t1. Year 1 also holds any
  # time before 0.
  first <- year_of(from)
  n_piece <- pmax(first, pmin(ceiling(to), n_year)) - first + 1
  rows <- rep.int(seq_along(from), n_piece)
  y <- first[rows] + sequence(n_piece) - 1
  t0 <- pmax(from[rows], ifelse(y == 1, -Inf, y - 1))
  t1 <- pmin(to[rows], y)
  point <- to[rows] <= from[rows]
  ends <- t1 >= to[rows]
  time_share <- (t1 - t0) / (to - from)[rows]
  time_share[point] <- 1
  discounted_share <- function(rate, steps = NULL) {
    # With rates that change after some years (D413): the discounted time
    # of the piece over that of its row.
    if (!is.null(steps)) {
      share <- (.pex_disc_area(t1, steps) - .pex_disc_area(t0, steps)) /
        (.pex_disc_area(to, steps) - .pex_disc_area(from, steps))[rows]
      share[point] <- 1
      return(share)
    }
    if (rate == 0) return(time_share)
    # The discounted time of the piece over that of its row, both measured
    # from the row's start.
    rho <- log1p(rate)
    share <- exp(-rho * (t0 - from[rows])) * expm1(-rho * (t1 - t0)) /
      expm1(-rho * (to - from)[rows])
    share[point] <- 1
    share
  }
  steps <- prep$disc_steps$years
  share_costs <- discounted_share(prep$r_c, steps$costs)
  share_effects <- if (is.null(steps) && prep$r_e == prep$r_c) share_costs else {
    discounted_share(prep$r_e, steps$effects)
  }
  # WARDEN counts the cycles of a time between events that start from its
  # beginning up to its end, at most the cycles left, and discounts the j-th
  # as at its beginning plus j - 1 cycles. A cycle that starts at a year's
  # end goes to the next year, despite rounding; the piece that ends a time
  # between events holds the rest of its cycles.
  cycle_share <- function(v, rate, steps = NULL) {
    column <- function(ending, default) {
      x <- md[[paste0(v, ending)]]
      rep_len(if (is.null(x)) default else x, length(from))
    }
    # WARDEN's cycle of one unit of the clock, in years (D417).
    len <- column("_cycle_l", 1 / (prep$clock %||% 1))
    start <- column("_cycle_starttime", 0)
    most <- column("_max_cycles", NA_real_)
    before <- pmax(0, ceiling((from - start) / len))
    n <- pmax(0, ceiling((to - start) / len)) - before
    capped <- !is.na(most)
    n[capped] <- pmin(n[capped], pmax(0, most[capped] - before[capped]))
    started <- function(t) {
      pmin(n[rows], pmax(0, pmax(0, ceiling((t - start[rows]) / len[rows] - 1e-9)) - before[rows]))
    }
    m0 <- started(t0)
    m1 <- started(t1)
    m1[ends] <- n[rows][ends]
    none <- n[rows] == 0
    undisc <- (m1 - m0) / n[rows]
    disc <- if (!is.null(steps)) {
      # Rates that change after some years (D413): the piece's cycles'
      # discount factors over the row's.
      from_r <- from[rows]
      .pex_disc_cycle_sum(from_r, len[rows], m0, m1, steps) /
        .pex_disc_cycle_sum(from_r, len[rows], numeric(length(rows)), n[rows], steps)
    } else if (rate == 0) undisc else {
      q <- (1 + rate)^-len[rows]
      (q^m0 - q^m1) / (1 - q^n[rows])
    }
    undisc[none] <- 0
    disc[none] <- 0
    undisc[point] <- 1
    disc[point] <- 1
    list(undisc = undisc, disc = disc)
  }
  N <- n_year * S
  piece_cell <- as.integer((y - 1) * S + arm[rows])
  event_cell <- as.integer((year_of(at) - 1) * S + arm)
  per_patient <- function(x, cell) {
    out <- numeric(N)
    sums <- rowsum(x, cell)
    out[as.integer(rownames(sums))] <- sums[, 1L]
    out / prep$patients
  }
  oc <- prep$outcomes
  # Society's cost outcomes stay out of the totals under the payer's
  # perspective (L38), not out of the costs by outcome.
  counted <- prep$cost_outcomes
  if (!is.null(prep$cost_weights)) counted <- counted[prep$cost_weights > 0]
  totals <- list(cost = numeric(N), qaly = numeric(N), cost_disc = numeric(N),
                 qaly_disc = numeric(N))
  by_outcome <- list()
  for (k in which(oc$kind != "other")) {
    v <- oc$variable[k]
    cost <- oc$kind[k] == "cost"
    disc <- md[[v]]
    undisc <- md[[paste0(v, "_undisc")]]
    if (oc$accrual[k] == "instant") {
      d <- per_patient(disc, event_cell)
      u <- per_patient(undisc, event_cell)
    } else {
      share <- if (oc$accrual[k] == "cycle") {
        cycle_share(v, if (cost) prep$r_c else prep$r_e, if (cost) steps$costs else steps$effects)
      } else {
        list(undisc = time_share, disc = if (cost) share_costs else share_effects)
      }
      d <- per_patient(disc[rows] * share$disc, piece_cell)
      u <- per_patient(undisc[rows] * share$undisc, piece_cell)
    }
    if (cost) {
      if (v %in% counted) {
        totals$cost <- totals$cost + u
        totals$cost_disc <- totals$cost_disc + d
      }
      by_outcome[[v]] <- list(cost = u, cost_disc = d)
    } else {
      totals$qaly <- totals$qaly + u
      totals$qaly_disc <- totals$qaly_disc + d
    }
  }
  totals$ly <- per_patient(md[["lys_undisc"]][rows] * time_share, piece_cell)
  totals$ly_disc <- per_patient(md[["lys"]][rows] * share_effects, piece_cell)
  # Cell (y - 1) * S + s is year y of strategy s.
  of_strategy <- function(x, s) x[seq(s, N, by = S)]
  year <- seq_len(n_year)
  cycles <- lapply(seq_len(S), function(s) {
    data.frame(cycle = year, time = year - 1, cost = of_strategy(totals$cost, s),
               qaly = of_strategy(totals$qaly, s), ly = of_strategy(totals$ly, s),
               cost_disc = of_strategy(totals$cost_disc, s),
               qaly_disc = of_strategy(totals$qaly_disc, s),
               ly_disc = of_strategy(totals$ly_disc, s))
  })
  names(cycles) <- strategies
  cats <- as.character(names(by_outcome))
  column <- function(name) {
    unlist(lapply(seq_len(S), function(s) {
      lapply(cats, \(v) of_strategy(by_outcome[[v]][[name]], s))
    }), use.names = FALSE)
  }
  C <- length(cats)
  list(cycles = cycles,
       by_category = data.frame(strategy = rep(strategies, each = C * n_year),
                                category = rep(rep(cats, each = n_year), S),
                                cycle = rep(year, C * S), time = rep(year - 1, C * S),
                                cost = as.numeric(column("cost")),
                                cost_disc = as.numeric(column("cost_disc")),
                                stringsAsFactors = FALSE))
}

# Each health state's results of a run (D176), from WARDEN's patient-level
# data `md`, which keeps the value of the item that holds the health state
# after each event (`prep$state_item`): a time between two events counts for
# the state the patient is in during it, the state after the event that
# starts it (with values accumulated backward, after the event before it;
# a patient's first time, before the first event, after that event), and a
# value counted at an event for the state after the event. The states add up
# to the run's totals. Returns the life years, QALYs and costs of each state
# of each strategy, as a cohort model has them, NULL without an item, or the
# reason there are none as text.
# The health state of each row of WARDEN's patient-level data `md`: the
# value, after the row's event, of the item that holds it (D176). NULL
# without the item, the reason as text when its values cannot be states,
# else the states (numbers sorted, texts in their order of appearance), each
# row's state, and the rows in the order of the events of each patient of
# each strategy, whose `group` is pasted from both.
.pex_des_state_values <- function(prep, md,
                                  group = paste(md[["arm"]], md[["pat_id"]], sep = "\r")) {
  item <- prep$state_item
  if (is.na(item)) return(NULL)
  value <- md[[item]]
  why <- paste0("The results by health state are not given: the item ", .pex_q(item),
                ", which holds the health states, ")
  if (is.null(value) || length(value) != nrow(md) ||
      !(is.numeric(value) || is.character(value) || is.logical(value)) ||
      anyNA(value)) {
    return(paste0(why, "must be one number, one text or TRUE or FALSE after every event of ",
                  "every patient."))
  }
  states <- if (is.character(value)) unique(value) else sort(unique(value))
  if (length(states) > .pex_des_max_states) {
    return(paste0(why, "takes ", length(states), " values, and the results can show at most ",
                  .pex_des_max_states, " health states."))
  }
  list(states = states, st = match(value, states), group = group,
       o = order(match(group, unique(group)), seq_along(group)))
}

# Each patient's results by health state (D176), from the states `sv` of
# .pex_des_state_values(): NULL or its reason when there are none.
.pex_des_by_state <- function(prep, md, sv = .pex_des_state_values(prep, md)) {
  if (!is.list(sv)) return(sv)
  states <- sv$states
  strategies <- prep$strategies
  S <- length(strategies)
  J <- length(states)
  arm <- match(md[["arm"]], strategies)
  st <- sv$st
  o <- sv$o
  during <- st
  if (prep$backward) {
    first <- !duplicated(sv$group[o])
    during[o] <- ifelse(first, st[o], c(NA_integer_, st[o][-length(o)]))
  }
  # Cell (s - 1) * J + j is state j of strategy s.
  time_cell <- (arm - 1L) * J + during
  event_cell <- (arm - 1L) * J + st
  per_patient <- function(x, cell) {
    out <- numeric(S * J)
    sums <- rowsum(as.numeric(x), cell)
    out[as.integer(rownames(sums))] <- sums[, 1L]
    out / prep$patients
  }
  totals <- list(ly = per_patient(md[["lys"]], time_cell),
                 ly_undisc = per_patient(md[["lys_undisc"]], time_cell),
                 qaly = numeric(S * J), qaly_undisc = numeric(S * J),
                 cost = numeric(S * J), cost_undisc = numeric(S * J))
  oc <- prep$outcomes
  for (k in which(oc$kind %in% c("cost", "qaly"))) {
    v <- oc$variable[k]
    cell <- if (oc$accrual[k] == "instant") event_cell else time_cell
    kind <- oc$kind[k]
    totals[[kind]] <- totals[[kind]] + per_patient(md[[v]], cell)
    undisc <- paste0(kind, "_undisc")
    totals[[undisc]] <- totals[[undisc]] + per_patient(md[[paste0(v, "_undisc")]], cell)
  }
  data.frame(strategy = rep(strategies, each = J), state = rep(as.character(states), S),
             ly = totals$ly, qaly = totals$qaly, cost = totals$cost,
             ly_undisc = totals$ly_undisc, qaly_undisc = totals$qaly_undisc,
             cost_undisc = totals$cost_undisc, stringsAsFactors = FALSE)
}

# The share of the patients of each strategy in each health state over time
# (D177), from the states `sv` of .pex_des_state_values(): at times 0, dt,
# 2 dt and so on before the end of the last patient's simulation, dt a round
# number that gives at most 500 times. A patient is in the state of their
# last event at or before the time, before their first event in its state.
# Once their simulation has ended, a patient is in the state of their last
# event if no patient spends time in it (such as a state set at death), and
# otherwise dead, as the survival curve counts them (D168): in the state
# Dead, added unless the states have one. NULL without states.
.pex_des_state_trace <- function(prep, md, sv) {
  if (!is.list(sv)) return(NULL)
  strategies <- prep$strategies
  o <- sv$o
  t <- md[["evttime"]][o] - if (isTRUE(prep$arrival)) md[["arrival"]][o] else 0
  st <- sv$st[o]
  arm <- match(md[["arm"]][o], strategies)
  first <- !duplicated(sv$group[o])
  last <- c(first[-1L], TRUE)
  # Row r is the patient's state from `start` until the next event, and a
  # patient's last row from the end of their simulation.
  start <- ifelse(first, pmin(t, 0), t)
  stop <- ifelse(last, t, c(t[-1L], 0))
  stays <- stop > start
  names <- as.character(sv$states)
  J <- length(names)
  dead <- match("Dead", names, nomatch = J + 1L)
  ends <- st[last]
  ends[tabulate(st[stays], J)[ends] > 0L] <- dead
  K <- J + 1L
  cell <- c((arm[stays] - 1L) * K + st[stays], (arm[last] - 1L) * K + ends)
  from <- split(c(start[stays], t[last]), factor(cell, seq_len(length(strategies) * K)))
  to <- split(c(stop[stays], rep(Inf, sum(last))),
              factor(cell, seq_len(length(strategies) * K)))
  end <- max(t[last], 0)
  dt <- 1
  if (end > 0) {
    p <- 10^floor(log10(end / 500))
    dt <- p * c(1, 2, 2.5, 5, 10)[match(TRUE, p * c(1, 2, 2.5, 5, 10) >= end / 500 * (1 - 1e-9))]
  }
  time <- round(dt * (seq_len(max(1, ceiling(end / dt - 1e-9))) - 1L), 12)
  # The patients in a cell at a time: those whose stay in it starts at or
  # before the time, less those whose stay ends at or before it.
  n <- vapply(seq_along(from), function(k) {
    findInterval(time, sort(from[[k]])) - findInterval(time, sort(to[[k]]))
  }, integer(length(time)))
  n <- matrix(n, nrow = length(time))
  keep <- c(seq_len(J), if (any(n[, seq_along(from) %% K == 0L] > 0L)) K)
  shares <- lapply(seq_along(strategies), function(s) {
    x <- n[, (s - 1L) * K + keep, drop = FALSE] / prep$patients
    colnames(x) <- c(names, "Dead")[keep]
    x
  })
  list(time = time, shares = stats::setNames(shares, strategies))
}

# The share of patients whose simulation has not ended (life years are
# counted until then), at time 0 and at each time a simulation ends, for
# each strategy, from the time of each patient's last event.
.pex_des_survival <- function(strategies, arm, end) {
  end <- pmax(end, 0)
  out <- do.call(rbind, lapply(strategies, function(s) {
    e <- end[arm == s]
    time <- sort(unique(c(0, e)))
    data.frame(strategy = s, time = time,
               alive = 1 - cumsum(tabulate(match(e, time), length(time))) / length(e),
               stringsAsFactors = FALSE)
  }))
  rownames(out) <- NULL
  out
}

# Warnings from a run of a simulation: the simulation engine's own, and patients whose
# first event is after time 0 when values accumulate forward.
.pex_des_diagnostics <- function(log, model, out) {
  for (w in out$warnings) log$add("warning", "Run", "", "The simulation engine warned: ", w)
  if (is.character(out$by_state)) log$add("warning", "Settings", "state_item", out$by_state)
  strategies <- model$strategies$name
  n <- model$settings$patients
  for (k in which(out$late_start > 0L)) {
    log$add("warning", "Reactions", strategies[k], "Strategy ", .pex_q(strategies[k]),
            ": the first event of ", out$late_start[k], " of ", n, " patients is after ",
            "time 0, and values accumulate forward from each event, so nothing counts ",
            "before a patient's first event (no costs, QALYs or life years). Schedule an ",
            "event at time 0 for every patient, or accumulate backward.")
  }
}

# Results ---------------------------------------------------------------------------

.pex_des_results <- function(model, out, checks) {
  strategies <- model$strategies$name
  K <- length(strategies)
  cats <- .pex_cost_names(model)
  summary <- data.frame(strategy = strategies, cost = unname(out$cost[1L, ]),
                        qaly = unname(out$qaly[1L, ]), ly = unname(out$ly[1L, ]),
                        cost_undisc = unname(out$cost_undisc[1L, ]),
                        qaly_undisc = unname(out$qaly_undisc[1L, ]),
                        ly_undisc = unname(out$ly_undisc[1L, ]), stringsAsFactors = FALSE)
  costs_by_category <- data.frame(
    strategy = rep(strategies, each = length(cats)), category = rep(cats, K),
    cost = as.vector(out$cat_disc[1L, , , drop = FALSE]),
    cost_undisc = as.vector(out$cat_undisc[1L, , , drop = FALSE]), stringsAsFactors = FALSE)
  structure(list(model = model, summary = summary, costs_by_category = costs_by_category,
                 outcomes = out$outcomes, mc_se = .pex_des_mc_se(model, out$patients),
                 events = out$events, patients = out$patients,
                 by_state = if (is.data.frame(out$by_state)) out$by_state,
                 state_trace = out$state_trace, resources = out$resources,
                 resource_log = out$resource_log, trace = NULL,
                 cycles = out$years$cycles,
                 cycles_by_category = out$years$by_category, survival = out$survival,
                 histories = out$histories,
                 checks = checks[checks$severity == "warning", , drop = FALSE]),
            class = "pex_results")
}

# What a simulation's run depends on: the model without its name and
# descriptions (its own and its rows'), the sections that change no result
# (D80), what only the analyses use (scenarios, correlations, and the
# parameters' distributions and ranges), and the threshold, currency and
# comparator, from which the results are made again without a new run.
# Equal inputs give the same simulated patients.
.pex_des_run_inputs <- function(model) {
  x <- unclass(model)
  x <- x[!names(x) %in% c("name", "description", "observed", "parameter_groups", "budget",
                          "price_changes", "budget_scenarios", "budget_prevalent",
                          "calibration_targets", "calibration_parameters",
                          "analysis_settings", "scenarios", "correlations")]
  x <- lapply(x, \(s) if (is.data.frame(s)) s[names(s) != "description"] else s)
  x$parameters <- x$parameters[c("name", "value")]
  x$settings[c("wtp", "currency", "comparator")] <- NULL
  x
}

# Monte Carlo standard errors of each strategy's mean discounted cost, QALYs
# and life years per patient, and of its mean difference from the
# comparator, whose patients are the same people.
.pex_des_mc_se <- function(model, patients, comparator = NULL) {
  strategies <- model$strategies$name
  comparator <- .pex_comparator(model, comparator)
  se <- function(x) stats::sd(x) / sqrt(length(x))
  rows <- lapply(strategies, function(s) {
    lapply(c("cost", "qaly", "ly"), function(m) {
      x <- patients[[m]][patients$strategy == s]
      d <- if (s != comparator) x - patients[[m]][patients$strategy == comparator]
      data.frame(strategy = s, measure = m, mean = mean(x), se = se(x),
                 difference = if (is.null(d)) NA_real_ else mean(d),
                 se_difference = if (is.null(d)) NA_real_ else se(d),
                 stringsAsFactors = FALSE)
    })
  })
  do.call(rbind, unlist(rows, recursive = FALSE))
}

# Repeated runs --------------------------------------------------------------------

#' Repeat a simulation's base case with other patients
#'
#' Runs the base case of a patient-level simulation `n` times for each
#' number of patients, each run with other simulated patients, as
#' [run_sim()] does with `psa_bool = FALSE`. The spread of a result between
#' the runs is its Monte Carlo error: the part of it that comes from
#' simulating a finite number of patients, which more patients reduce.
#' Parameters keep their base values and the name `psa` is `FALSE`, so
#' nothing else changes between runs; a probabilistic analysis
#' ([pex_run_psa()]) adds the uncertainty of the parameters.
#'
#' From the model's seed, each simulated patient draws from a random number
#' stream of its own, and each run's patients take the streams after those
#' of the run before: run 1 has the patients of the base case ([pex_run()])
#' and, with the model's number of patients, run k those of the PSA's sample
#' k. A result whose coefficient of variation stays large with the largest
#' number of patients needs more patients; the ICER varies most, as a ratio
#' of two small differences.
#'
#' @param model A patient-level simulation (`type = "des"`).
#' @param n Number of runs for each number of patients, from 2 to 10,000
#'   (default 20).
#' @param patients Numbers of patients of a run, such as
#'   `c(100, 500, 1000)`; the default is the model's number of patients.
#' @param cores Number of the computer's cores to run on, from 1 to the
#'   cores available. With more than one, [run_sim_parallel()] runs
#'   the runs in that many R sessions, which take a few seconds to start; the
#'   results are the same, as each run's random numbers are set before the
#'   runs start. Each of those sessions loads the installed PExEasy, so more
#'   than one core needs PExEasy loaded with `library(PExEasy)` (not
#'   `devtools::load_all()`). Not available in the web version. `"plan"` runs
#'   on the future plan the session has set, such as a cluster (item 241).
#'
#' @return An object of class `pex_replicate`: a list with the `model`, `n`,
#'   the numbers of `patients` (sorted) and `runs`, a data frame with one row
#'   per number of patients, run and strategy and the run's discounted mean
#'   `cost`, `qaly` and `ly` per patient. `summary()` gives, for each number
#'   of patients, the mean, standard deviation (`sd`) and coefficient of
#'   variation (`cv`, 100 x SD / |mean|, missing when the mean is 0) over the
#'   runs of each strategy's cost, QALYs and life years and, against the
#'   comparator, of the incremental cost and QALYs, the ICER and the
#'   incremental net monetary benefit at the threshold (`measure` is
#'   `"cost"`, `"qaly"`, `"ly"`, `"inc_cost"`, `"inc_qaly"`, `"icer"` or
#'   `"inmb"`).
#' @seealso [pex_run()], whose summary gives the Monte Carlo standard errors
#'   of a single run, and [pex_run_psa()].
#' @export
#'
#' @examples
#' rep <- pex_replicate(pex_example("ssd_sim"), n = 5, patients = c(50, 200))
#' rep
#' summary(rep)
pex_replicate <- function(model, n = 20L, patients = NULL, cores = 1L) {
  model <- .pex_read_model(model, "pex_replicate")
  if (model$type != "des") {
    stop("pex_replicate() repeats patient-level simulations: a cohort model gives the same ",
         "results in every run.", call. = FALSE)
  }
  if (!is.numeric(n) || length(n) != 1L || !is.finite(n) || n < 2 || n > 1e4 ||
      n != round(n)) {
    stop("pex_replicate(): 'n' must be a whole number of runs from 2 to 10,000.", call. = FALSE)
  }
  n <- as.integer(n)
  cores <- .pex_check_cores(cores, "pex_replicate")
  patients <- patients %||% model$settings$patients
  limit <- .pex_des_max_patients
  if (!is.numeric(patients) || length(patients) == 0L || anyNA(patients) ||
      any(patients < 1 | patients > limit | patients != round(patients))) {
    stop("pex_replicate(): 'patients' must be whole numbers of patients from 1 to ",
         format(limit, big.mark = ",", scientific = FALSE), ".", call. = FALSE)
  }
  patients <- sort(unique(as.integer(patients)))
  .pex_stop_on_errors(.pex_check_structure(model))
  # In order, each simulated patient reads the values of the patient with its
  # number; drawn without replacement, each patient of the data with a weight
  # above 0 is drawn at most once. The checks above used the settings' number
  # of patients.
  s <- model$settings
  pd <- model$patient_data
  n_data <- length(unique(pd$patient))
  if (n_data > 0L && s$patient_rows != "with_replacement") {
    weighted <- s$patient_rows == "without_replacement" && !is.na(s$patient_weight)
    n_max <- if (weighted) sum(pd$value[pd$variable == s$patient_weight] > 0) else n_data
    if (max(patients) > n_max) {
      stop("pex_replicate(): the patient data has values for ", format(n_data, big.mark = ","),
           " patients", if (weighted) paste0(", ", format(n_max, big.mark = ","),
                                             " of them with a weight above 0"),
           ", so a run can simulate at most ", format(n_max, big.mark = ","), ".",
           call. = FALSE)
    }
  }
  prep <- .pex_prepare(model)
  pm <- rbind(.pex_base_values(model))[rep(1L, n), , drop = FALSE]
  strategies <- prep$strategies
  K <- length(strategies)
  runs <- lapply(patients, function(N) {
    prep$patients <- N
    label <- function(i) paste0("run ", i, " of ", format(N, big.mark = ","), " patients")
    out <- .pex_des_engine(prep, pm, label, replicate = TRUE, cores = cores)
    data.frame(patients = N, run = rep(seq_len(n), each = K), strategy = rep(strategies, n),
               cost = as.vector(t(out$cost)), qaly = as.vector(t(out$qaly)),
               ly = as.vector(t(out$ly)), stringsAsFactors = FALSE)
  })
  runs <- do.call(rbind, runs)
  rownames(runs) <- NULL
  structure(list(model = model, n = n, patients = patients, runs = runs),
            class = "pex_replicate")
}

#' @rdname pex_replicate
#' @param object A `pex_replicate` object.
#' @param comparator Comparator strategy; defaults to the model setting.
#' @param wtp Willingness-to-pay threshold of the incremental net monetary
#'   benefit; defaults to the model setting.
#' @param ... Not used.
#' @export
summary.pex_replicate <- function(object, comparator = NULL, wtp = NULL, ...) {
  model <- object$model
  strategies <- model$strategies$name
  comparator <- .pex_comparator(model, comparator)
  .pex_assert_strategy(comparator, strategies, "summary", "comparator")
  wtp <- wtp %||% model$settings$wtp
  one <- function(N, strategy, measure, x) {
    m <- mean(x)
    s <- stats::sd(x)
    data.frame(patients = N, strategy = strategy, measure = measure, mean = m, sd = s,
               cv = if (is.finite(m) && m != 0) 100 * s / abs(m) else NA_real_,
               stringsAsFactors = FALSE)
  }
  out <- lapply(object$patients, function(N) {
    r <- object$runs[object$runs$patients == N, , drop = FALSE]
    rows <- function(s, measures) {
      do.call(rbind, lapply(measures, function(m) {
        one(N, s, m, .pex_replicate_values(r, m, s, comparator, wtp))
      }))
    }
    own <- lapply(strategies, rows, measures = c("cost", "qaly", "ly"))
    versus <- lapply(setdiff(strategies, comparator), rows,
                     measures = c("inc_cost", "inc_qaly", "icer", "inmb"))
    do.call(rbind, c(own, versus))
  })
  out <- do.call(rbind, out)
  rownames(out) <- NULL
  attr(out, "comparator") <- comparator
  attr(out, "wtp") <- wtp
  out
}

# Each run's `outcome` of `strategy` in `runs` (rows of a pex_replicate's
# runs), in their order: its cost, QALYs or life years, or against the
# comparator its incremental cost or QALYs, its ICER (missing when the QALYs
# are the same) or its incremental net monetary benefit at `wtp`.
.pex_replicate_values <- function(runs, outcome, strategy, comparator, wtp) {
  of <- function(s, m) runs[[m]][runs$strategy == s]
  if (outcome %in% c("cost", "qaly", "ly")) return(of(strategy, outcome))
  dc <- of(strategy, "cost") - of(comparator, "cost")
  dq <- of(strategy, "qaly") - of(comparator, "qaly")
  switch(outcome, inc_cost = dc, inc_qaly = dq, icer = ifelse(dq != 0, dc / dq, NA_real_),
         inmb = wtp * dq - dc)
}

# The measures of repeated runs: their labels and digits.
.pex_replicate_measures <- c(cost = "Cost", qaly = "QALYs", ly = "Life years",
                             inc_cost = "Incremental cost", inc_qaly = "Incremental QALYs",
                             icer = "ICER", inmb = "INMB")
.pex_replicate_digits <- c(cost = 0, qaly = 3, ly = 3, inc_cost = 0, inc_qaly = 3, icer = 0,
                           inmb = 0)

# The summary of repeated runs as a table to show, its numbers formatted.
.pex_replicate_table <- function(s) {
  d <- .pex_replicate_digits[s$measure]
  # Each outcome that is not money is a set of its own (D120).
  set <- ifelse(s$measure %in% c("qaly", "ly", "inc_qaly"), s$measure, NA)
  fmt <- \(x, extra = 0) .pex_fmt_rows(x, d + extra, set)
  data.frame(Patients = format(s$patients, big.mark = ",", trim = TRUE),
             Strategy = s$strategy, Result = unname(.pex_replicate_measures[s$measure]),
             Mean = fmt(s$mean), SD = fmt(s$sd, 1), `CV (%)` = .pex_fmt(s$cv, 1),
             check.names = FALSE)
}

#' @rdname pex_replicate
#' @param x A `pex_replicate` object.
#' @export
print.pex_replicate <- function(x, ...) {
  s <- summary(x)
  st <- x$model$settings
  cat("Repeated runs of the base case, each with other patients: ", x$n, " runs for each ",
      "number of patients (seed ", st$simulation_seed, ")\n", sep = "")
  cat("Mean, standard deviation (SD) and coefficient of variation (CV) over the runs; ",
      "incremental results against ", attr(s, "comparator"), ", INMB at ",
      .pex_money(attr(s, "wtp"), st$currency), " per QALY\n", sep = "")
  tab <- .pex_replicate_table(s)
  for (N in unique(tab$Patients)) {
    cat("\n", N, " patients\n", sep = "")
    print(tab[tab$Patients == N, -1L], row.names = FALSE, right = FALSE)
  }
  invisible(x)
}

# Stops the analyses that need the cohort's results by cycle, which a
# simulation does not have.
.pex_assert_cohort <- function(model, fn, why = "it uses the results of each cycle of a cohort model") {
  if (identical(model$type, "des")) {
    stop(fn, "() is not available for patient-level simulations yet: ", why, ".",
         call. = FALSE)
  }
}

# What each event changes -----------------------------------------------------------

#' What each event of a simulation changes
#'
#' Lists the reactions of a patient-level simulation by event, in the form of
#' [extract_from_reactions()]: what the start of each patient's simulation and
#' each event change, with the formula and the condition of each change. That
#' function reads the code of the reactions; this one reads the model's rows,
#' so it also has the start, which the code schedules in `add_tte()`, and
#' removals of events.
#'
#' @param model A patient-level simulation (a `pex_model` with
#'   `type = "des"`).
#'
#' @return A data frame with a row per reaction: those at the start first,
#'   then those of each event in the order of the events table, each group
#'   in the order of the reactions (rows of an event that is not in the
#'   table, which the checks report, come last). Columns:
#'   \describe{
#'     \item{event}{The event, or `""` for the start.}
#'     \item{strategy}{The strategy the row is for, or `""` for all.}
#'     \item{action}{The row's action.}
#'     \item{type}{What it changes: `"item"` (`set`, `set_random_n`),
#'       `"event"` (`schedule`, `change_time`, `remove`), `"resource"`
#'       (`release`) or `"end"` (the patient's simulation). Missing for an
#'       action that is none of these.}
#'     \item{name}{The item, event or resource it changes (`""` for an
#'       end).}
#'     \item{definition}{The formula: the new value or time, or for a
#'       release the event the next patient in the queue has.}
#'     \item{condition}{The row's condition, or `""` for always.}
#'   }
#'   [extract_from_reactions()]'s `conditional_flag` is TRUE for the rows
#'   with a condition and,
#'   at events, for the rows of one strategy.
#' @seealso [pex_diagram_svg()] draws the events of a strategy and what each
#'   changes.
#' @export
#'
#' @examples
#' fx <- pex_event_effects(pex_example("ssd_sim"))
#' fx[fx$type == "event", c("event", "action", "name", "definition")]
#' # The events that change an item, and how:
#' fx[fx$name == "q_default", c("event", "definition")]
pex_event_effects <- function(model) {
  model <- .pex_read_model(model, "pex_event_effects")
  if (model$type != "des") {
    stop("pex_event_effects() lists the reactions of a patient-level simulation ",
         "(type = \"des\"); a cohort model has transitions instead.", call. = FALSE)
  }
  rx <- model$reactions
  groups <- c("", model$events$name)
  rx <- rx[order(match(rx$event, groups, nomatch = length(groups) + 1L)), , drop = FALSE]
  type <- c(set = "item", set_random_n = "item", schedule = "event", change_time = "event",
            remove = "event", end = "end", release = "resource")
  data.frame(event = rx$event, strategy = rx$strategy, action = rx$action,
             type = unname(type[rx$action]), name = rx$target, definition = rx$expression,
             condition = rx$condition)
}

# The app's table of what the start and each event change in a strategy:
# the events its rows schedule, move and remove, the items they set, the
# resources they release (a column for models that release one) and
# whether they end the simulation, each change followed by its condition.
.pex_event_summary <- function(model, strategy) {
  fx <- pex_event_effects(model)
  fx <- fx[fx$strategy %in% c("", strategy), , drop = FALSE]
  what <- ifelse(fx$action %in% "set_random_n",
                 paste("the last number drawn from", fx$name), fx$name)
  resumed <- fx$action %in% "release" & nzchar(fx$definition)
  what[resumed] <- paste0(what[resumed], " (the next patient in its queue: ",
                          fx$definition[resumed], ")")
  what <- paste0(what, ifelse(nzchar(fx$condition), paste0(" (if ", fx$condition, ")"), ""))
  groups <- c("", model$events$name)
  cell <- function(actions) {
    vapply(groups, \(e) paste(what[fx$event == e & fx$action %in% actions], collapse = ", "),
           character(1), USE.NAMES = FALSE)
  }
  ends <- vapply(groups, function(e) {
    cond <- fx$condition[fx$event == e & fx$action %in% "end"]
    if (length(cond) == 0L) "" else if (!all(nzchar(cond))) "Yes" else
      paste("If", paste(cond, collapse = " or "))
  }, character(1), USE.NAMES = FALSE)
  out <- data.frame(Event = c("At the start", model$events$name), Schedules = cell("schedule"),
                    `Changes the time of` = cell("change_time"), Removes = cell("remove"),
                    Sets = cell(c("set", "set_random_n")), check.names = FALSE)
  if (any(model$reactions$action == "release")) out$Releases <- cell("release")
  out$`Ends the simulation` <- ends
  out
}

# R script ----------------------------------------------------------------------

# One statement of the script. A number is written so that it reads back
# exactly; other code as R writes it, with 17 digits where 15 would change a
# number.
.pex_des_code <- function(e) {
  if (is.call(e) && identical(e[[1L]], as.name("<-")) && is.numeric(e[[3L]]) &&
      length(e[[3L]]) == 1L) {
    return(paste(as.character(e[[2L]]), "<-", .pex_num_text(e[[3L]])))
  }
  # The patient data, a list of vectors, with numbers that read back exactly:
  # on one line when it is short.
  if (is.call(e) && identical(e[[2L]], as.name("patient_data")) && is.list(e[[3L]])) {
    v <- e[[3L]]
    nm <- ifelse(make.names(names(v)) == names(v), names(v), .pex_r_str(names(v)))
    short <- paste0("patient_data <- list(", paste0(nm, " = ", vapply(v, .pex_r_vector, "", ""),
                                                    collapse = ", "), ")")
    if (nchar(short) <= 70L && !grepl("\n", short, fixed = TRUE)) return(short)
    parts <- paste0("  ", nm, " = ", vapply(v, .pex_r_vector, "", "    "))
    return(strsplit(paste0("patient_data <- list(\n", paste(parts, collapse = ",\n"), "\n)"),
                    "\n", fixed = TRUE)[[1L]])
  }
  text <- deparse(e, width.cutoff = 70L)
  if (!identical(str2lang(paste(text, collapse = "\n")), e)) {
    text <- deparse(e, width.cutoff = 70L,
                    control = c("keepNA", "keepInteger", "niceNames", "showAttributes",
                                "digits17"))
  }
  text
}

.pex_des_block_code <- function(b, indent = "  ") {
  statements <- as.list(b)[-1L]
  if (length(statements) == 0L) return("{}")
  lines <- unlist(lapply(statements, .pex_des_code))
  paste0("{\n", paste0(indent, lines, collapse = "\n"), "\n}")
}

# A WARDEN script with the base case of a simulation, which gives the same
# results as pex_run().
.pex_des_script <- function(model, all = FALSE) {
  .pex_stop_on_errors(.pex_check_structure(model))
  prep <- .pex_des_prepare(model)
  args <- .pex_des_args(prep, rbind(.pex_base_values(model)), ipd = 1L)
  str <- .pex_r_str
  vec <- function(x) if (length(x) == 1L) str(x) else paste0("c(", paste(str(x), collapse = ", "), ")")
  item_code <- function(name, b, comment) {
    if (is.null(b)) return(NULL)
    c(comment, paste0(name, " <- add_item(input = ", .pex_des_block_code(b), ")"), "")
  }
  # Strategies with the same start share one add_tte().
  starts <- vapply(prep$init, \(x) paste(.pex_des_block_code(x$expr), collapse = "\n"), "")
  groups <- split(prep$strategies, factor(starts, unique(starts)))
  tte <- vapply(seq_along(groups), function(g) {
    paste0(if (g > 1L) "  add_tte(" else "init_events <- add_tte(",
           "arm = ", vec(groups[[g]]), ", evts = ", vec(prep$events),
           ", input = ", gsub("\n", "\n  ", names(groups)[g], fixed = TRUE), ")")
  }, "")
  react <- vapply(seq_along(prep$react), function(k) {
    paste0(if (k > 1L) "  add_reactevt(" else "reactions <- add_reactevt(",
           "name_evt = ", str(prep$events[k]), ", input = ",
           gsub("\n", "\n  ", .pex_des_block_code(prep$react[[k]]$react), fixed = TRUE), ")")
  }, "")
  lists <- vapply(names(prep$lists), \(nm) paste0("  ", nm, " = ", vec(prep$lists[[nm]]), ","), "")
  # WARDEN 2.0.6 from CRAN, from which the simulation engine is adapted, stops when
  # seed * (1007 + 349 * patients) passes R's largest integer (its base case has
  # one run).
  cran_seed_max <- floor(.Machine$integer.max / (1007 + 349 * as.double(prep$patients)))
  c(
    paste0("# PExEasy simulation: ", gsub("[\r\n]+", " ", model$name)),
    paste0("# Exported from PExEasy ", .pex_version(), " as an R script of the model's base ",
           "case, run by"),
    "# run_sim() of PExEasy's simulation engine (adapted from WARDEN, by Sanchez",
    if (is.null(prep$capacity_plan)) {
      c("# Alvarez et al.). It also runs with WARDEN when library(WARDEN) replaces",
        "# library(PExEasy) below, but WARDEN installed from CRAN draws other numbers,",
        "# so its results differ from PExEasy's.")
    } else {
      c("# Alvarez et al.). Its resources' units over time need PExEasy's engine, which",
        "# applies them; WARDEN does not.")
    },
    if (prep$seed > cran_seed_max) {
      c(paste0("# WARDEN from CRAN refuses this seed (", prep$seed, ") for ",
               format(prep$patients, big.mark = ","), " patients: it takes"),
        paste0("# seeds up to ", format(cran_seed_max, big.mark = ","),
               ". PExEasy takes any seed up to 2,147,483,647."))
    },
    "",
    "library(PExEasy)",
    "",
    item_code("common_all", args$common_all_inputs,
              paste0("# The inputs of each run: parameters, calculations, discount rates, ",
                     if (length(prep$resource_names)) "resources, ", "run items")),
    item_code("common_pt", args$common_pt_inputs, "# The inputs of each patient"),
    item_code("unique_pt", args$unique_pt_inputs,
              "# The inputs of each patient in each strategy"),
    "# The events of each patient at the start",
    paste(tte, collapse = " |>\n"),
    "",
    "# What happens at each event",
    if (any(grepl(".pex_", react, fixed = TRUE))) {
      "# Names that start with .pex_ are the script's own (flags and checks), not the model's."
    },
    paste(react, collapse = " |>\n"),
    "",
    "results <- run_sim(",
    paste0("  arm_list = ", vec(prep$strategies), ","),
    "  common_all_inputs = common_all,",
    if (!is.null(args$common_pt_inputs)) "  common_pt_inputs = common_pt,",
    if (!is.null(args$unique_pt_inputs)) "  unique_pt_inputs = unique_pt,",
    "  init_event_list = init_events,",
    "  evt_react_list = reactions,",
    lists,
    if (length(prep$output_items)) paste0("  input_out = ", vec(prep$output_items), ","),
    paste0("  npats = ", prep$patients, ","),
    # The base case: formulas that use `psa` read WARDEN's psa_bool.
    "  psa_bool = FALSE,",
    paste0("  accum_backwards = ", prep$backward, ","),
    paste0("  seed = ", prep$seed, ","),
    # The patients of a strategy share the resources.
    if (prep$constrained) "  constrained = TRUE,",
    # Each event's own random numbers (D397).
    if (isTRUE(prep$event_streams)) paste0("  event_streams = ", vec(prep$events), ","),
    "  ipd = 1",
    ")",
    "",
    "# Mean discounted costs, QALYs and life years per patient",
    "print(results[[1]][[1]][c(\"total_costs\", \"total_qalys\", \"total_lys\")])",
    "",
    "# The same model in PExEasy, for its analyses, which run it as the app does",
    "# (uncomment them to run them; pex_run(model) gives the base case above).",
    .pex_model_call(model),
    .pex_script_expected(model, "pex_run(model)"),
    "",
    .pex_script_all(model, .pex_script_analyses(model, results = "pex_run(model)"), all),
    ""
  )
}
