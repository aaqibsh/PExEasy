# Linked patients (item 252, its parts outside transmission models): the
# patients of a group, such as a household or a patient and their carer, read
# each other's values and send each other events, on the shared clock of the
# engine of resources. Formulas name group_count(), group_sum(),
# group_mean(), group_min() and group_max(); a reaction's action "signal"
# gives the other patients of the group an event.

# A group function's call as the runtime helper that reads the other patients'
# values: group_mean(x) becomes .pex_group_value(environment(), "mean", "x").
# A formula without them is returned as it is; arguments are replaced in
# place, so that empty ones, as in m[, 1], stay as they are.
.pex_des_group_calls <- function(e) {
  if (!is.call(e) || !any(all.names(e) %in% .pex_des_group_funs)) return(e)
  f <- if (is.symbol(e[[1L]])) as.character(e[[1L]]) else ""
  if (f %in% .pex_des_group_funs) {
    item <- if (f == "group_count") "" else as.character(e[[2L]])
    return(call(".pex_group_value", quote(environment()), sub("^group_", "", f), item))
  }
  for (k in seq_along(e)[-1L]) {
    if (is.call(e[[k]])) e[[k]] <- .pex_des_group_calls(e[[k]])
  }
  e
}

# The other patients of the group of the patient of `env` who are still in the
# simulation, from the patients the engine of one clock holds (its run); the
# groups are found once per strategy.
.pex_group_members <- function(env) {
  run <- get0(".pex_engine_run", envir = env, inherits = TRUE)
  if (is.null(run)) {
    stop("the patients of a group read each other's values only on one clock: set ",
         "constrained on.", call. = FALSE)
  }
  item <- get(".pex_group_item", envir = env, inherits = TRUE)
  envs <- run$patient_envs
  if (is.null(envs)) {
    stop("the patients of a group read each other's values only in reactions to events.",
         call. = FALSE)
  }
  if (!identical(run$.group_strategy, run$a)) {
    ids <- vapply(envs, \(p) as.character(get(item, envir = p)[1L]), "")
    run$.groups <- split(seq_along(envs), ids)
    run$.group_strategy <- run$a
  }
  me <- get("i", envir = env, inherits = TRUE)
  mine <- run$.groups[[as.character(get(item, envir = env)[1L])]]
  others <- mine[mine != me]
  # Still in the simulation, and, where patients arrive over time, arrived.
  now <- get("curtime", envir = env)
  arrives <- isTRUE(get0(".pex_group_arrives", envir = env, inherits = TRUE))
  others[vapply(others, function(j) {
    is.finite(get("curtime", envir = envs[[j]])) &&
      (!arrives || get("arrival", envir = envs[[j]])[1L] <= now)
  }, logical(1))]
}

# group_count(), group_sum(), group_mean(), group_min() and group_max(): of the
# item `item` of the other patients of the group still in the simulation; a
# mean, minimum or maximum of none is NA, a sum 0.
.pex_group_value <- function(env, fun, item) {
  members <- .pex_group_members(env)
  if (fun == "count") return(length(members))
  run <- get(".pex_engine_run", envir = env, inherits = TRUE)
  v <- vapply(members, function(j) {
    x <- get(item, envir = run$patient_envs[[j]])
    if (!(is.numeric(x) || is.logical(x)) || length(x) != 1L) {
      stop("group_", fun, "(): ", item, " must be one number for each patient.", call. = FALSE)
    }
    as.numeric(x)
  }, numeric(1))
  if (length(v) == 0L) return(if (fun == "sum") 0 else NA_real_)
  switch(fun, sum = sum(v), mean = mean(v), min = min(v), max = max(v))
}

# A reaction's signal (item 252): the event `event` for the other patients of
# the group still in the simulation, at the time `delay` after now, in place
# of any time they had for it. The engine's queue function is called in
# `env`, where the run finds it.
.pex_signal <- function(env, event, delay) {
  if (!(is.numeric(delay) && length(delay) == 1L && is.finite(delay) && delay >= 0)) {
    stop("the delay of a signal must be one number of 0 or more.", call. = FALSE)
  }
  at <- get("curtime", envir = env) + delay
  for (j in .pex_group_members(env)) {
    eval(call("modify_event", stats::setNames(at, event), create_if_missing = TRUE,
              patient_id = j), env)
  }
  invisible(NULL)
}

# An illustrative simulation with made-up inputs of linked patients (item
# 252): people with dementia, each with a carer (the patients of a pair have
# the same `pair`; the second of each pair is the carer). A carer's quality of
# life falls while they care, more once the disease is severe; a programme of
# support for carers lessens that loss and delays care homes. When the person
# with dementia moves into a care home or dies, their carer's caring ends (a
# signal); when the carer dies, the person with dementia moves into a care
# home sooner (a signal, and group_count() in the rates). The chances of the
# times drawn after events are patient items, so the strategies share them
# whichever signals come first.
.pex_example_carers_sim <- function() {
  pv <- c(r_severe = 0.25, r_home_mild = 0.04, r_home_severe = 0.2, rr_alone = 3, rr_support = 0.75,
          m_mild = 0.08, m_severe = 0.18, m_carer = 0.03, u_mild = 0.7, u_severe = 0.5,
          u_home = 0.45, u_carer = 0.85, loss_mild = 0.05, loss_severe = 0.12, support_effect = 0.5,
          c_mild = 6000, c_severe = 15000, c_home = 50000, c_support = 1200, horizon = 10)
  sup <- "strategy == \"support\""
  row <- function(event, action, target, expression = "", condition = "") {
    data.frame(event = event, action = action, target = target, expression = expression,
               condition = condition)
  }
  rate_home <- function(r) paste0(r, " * (if (", sup, ") rr_support else 1) * ",
                                  "(if (group_count() == 0) rr_alone else 1)")
  pex_model(
    type = "des",
    name = "Dementia: people and their carers, linked (illustrative)",
    description = paste(
      "An illustrative simulation with made-up inputs of linked patients: each person with",
      "dementia has a carer, whose quality of life falls while they care. A support",
      "programme for carers halves that loss and delays moves into care homes. When the",
      "person moves into a care home or dies, the carer's caring ends; when the carer dies,",
      "the person moves into a care home sooner. The QALYs of both count."),
    settings = pex_settings(discount_costs = 0.035, discount_effects = 0.035,
                            comparator = "usual_care", patients = 2000L, constrained = TRUE,
                            group_item = "pair"),
    strategies = data.frame(name = c("usual_care", "support"),
                            description = c("Usual care", "Support for carers")),
    parameters = data.frame(
      name = names(pv),
      description = c("Rate of severe dementia, per year",
                      "Rate of moves into a care home while mild, per year",
                      "Rate of moves into a care home while severe, per year",
                      "Rate ratio of moves into a care home without a carer",
                      "Rate ratio of moves into a care home with support",
                      "Rate of death while mild", "Rate of death while severe",
                      "Rate of death of carers", "Utility while mild", "Utility while severe",
                      "Utility in a care home", "Utility of carers who do not care",
                      "Carers' loss of utility while the disease is mild",
                      "Carers' loss of utility while the disease is severe",
                      "Share of the carers' loss that remains with support",
                      "Cost per year while mild", "Cost per year while severe",
                      "Cost per year in a care home", "Cost of support per carer per year",
                      "Time horizon, years"),
      value = unname(pv),
      dist = c("gamma", "gamma", "gamma", "lognormal", "lognormal", "gamma", "gamma", "fixed",
               "beta", "beta", "beta", "beta", "beta", "beta", "beta", "gamma", "gamma",
               "gamma", "fixed", "fixed"),
      se = c(0.03, 0.008, 0.03, 0.4, 0.07, 0.01, 0.02, NA, 0.04, 0.05, 0.05, 0.03, 0.01, 0.02,
             0.08, 600, 1500, 5000, NA, NA)),
    items = data.frame(
      name = c("pair", "carer", "luck_home", "luck_death", "luck_alone", "is_severe",
               "in_care_home", "caring", "q", "c_year"),
      description = c("The pair of a person with dementia and their carer",
                      "A carer (the second of each pair)",
                      "Chance of the move into a care home once severe",
                      "Chance of death once severe",
                      "Chance of the move into a care home without a carer",
                      "Severe dementia (1) or not (0)", "In a care home (1) or not (0)",
                      "Caring", "Utility", "Cost per year"),
      level = c(rep("patient", 5L), rep("patient_strategy", 5L)),
      expression = c(
        "ceiling(patient / 2)", "patient %% 2 == 0", "runif(1)", "runif(1)", "runif(1)", "0",
        "0", "carer",
        paste0("if (carer) u_carer - loss_mild * (if (", sup, ") support_effect else 1) ",
               "else u_mild"),
        paste0("if (carer) (if (", sup, ") c_support else 0) else c_mild")),
      output = c(rep(FALSE, 5L), TRUE, TRUE, FALSE, FALSE, FALSE)),
    events = data.frame(
      name = c("start", "severe", "care_home", "death", "caring_ends", "disease_severe",
               "carer_lost", "horizon_end"),
      description = c("Start", "Dementia becomes severe", "Moves into a care home", "Death",
                      "The carer's caring ends", "The carer's relative becomes severe",
                      "The carer dies", "End of the time horizon")),
    reactions = rbind(
      row("", "schedule", "start", "0"),
      row("", "schedule", "horizon_end", "horizon"),
      row("", "schedule", "death", "if (carer) rexp(1, m_carer) else rexp(1, m_mild)"),
      row("", "schedule", "severe", "if (carer) Inf else rexp(1, r_severe)"),
      row("", "schedule", "care_home",
          paste0("if (carer) Inf else rexp(1, r_home_mild * (if (", sup, ") rr_support else 1))")),
      row("severe", "set", "is_severe", "1"),
      row("severe", "set", "q", "u_severe", "!in_care_home"),
      row("severe", "set", "c_year", "c_severe", "!in_care_home"),
      row("severe", "change_time", "care_home",
          paste0("time + qexp(luck_home, ", rate_home("r_home_severe"), ")"), "!in_care_home"),
      row("severe", "change_time", "death", "time + qexp(luck_death, m_severe)"),
      row("severe", "signal", "disease_severe", "0", "!in_care_home"),
      row("care_home", "set", "in_care_home", "1"),
      row("care_home", "set", "q", "u_home"),
      row("care_home", "set", "c_year", "c_home"),
      row("care_home", "signal", "caring_ends", "0"),
      row("death", "signal", "caring_ends", "0", "!carer & !in_care_home"),
      row("death", "signal", "carer_lost", "0", "carer"),
      row("death", "end", ""),
      row("disease_severe", "set", "q",
          paste0("u_carer - loss_severe * (if (", sup, ") support_effect else 1)"), "caring"),
      row("caring_ends", "set", "caring", "FALSE"),
      row("caring_ends", "set", "q", "u_carer"),
      row("caring_ends", "set", "c_year", "0"),
      row("carer_lost", "change_time", "care_home",
          paste0("time + qexp(luck_alone, ",
                 rate_home("ifelse(is_severe == 1, r_home_severe, r_home_mild)"), ")"),
          "!in_care_home"),
      row("horizon_end", "end", "")),
    outcomes = data.frame(variable = c("q", "c_year"), kind = c("qaly", "cost"),
                          accrual = c("ongoing", "ongoing"),
                          description = c("QALYs of people with dementia and their carers",
                                          "Costs of care and support")),
    scenarios = data.frame(
      scenario = c("Carers' QALYs left out (no loss while caring)", "Support only lessens the loss"),
      input = c("loss_mild", "rr_support"), value = c(0, 1))
  )
}
