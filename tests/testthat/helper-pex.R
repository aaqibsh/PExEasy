# Shared builders for PExEasy tests

pex_test_two_state <- function(p = "0.1", cost = "100", utility = "0.8",
                               entry = NULL, ...) {
  pex_model(
    name = "Two-state",
    settings = pex_settings(...),
    states = data.frame(name = c("Alive", "Dead"), initial = c(1, 0),
                        dead = c(FALSE, TRUE)),
    strategies = "Base",
    transitions = data.frame(strategy = NA, from = c("Alive", "Alive", "Dead"),
                             to = c("Alive", "Dead", "Dead"),
                             expression = c("C", p, "1")),
    state_values = data.frame(strategy = NA, state = "Alive",
                              value = c("utility", "cost"),
                              expression = c(utility, cost)),
    entry_values = entry
  )
}

pex_test_three_state <- function() {
  pex_model(
    name = "Three-state",
    settings = pex_settings(n_cycles = 15, discount_costs = 0.03,
                            discount_effects = 0.015, comparator = "Old"),
    states = data.frame(name = c("Healthy", "Sick", "Dead"),
                        initial = c(0.9, 0.1, 0), dead = c(FALSE, FALSE, TRUE)),
    strategies = c("Old", "New"),
    parameters = data.frame(
      name = c("base_rate", "hr_new", "p_SD", "c_new", "u_H", "u_S"),
      value = c(0.2, 0.6, 0.1, 500, 0.9, 0.6),
      dist = c("gamma", "lognormal", "beta", "fixed", "beta", "beta"),
      se = c(0.04, 0.1, 0.02, NA, 0.03, 0.05),
      dsa_low = c(0.15, 0.4, 0.05, NA, 0.85, 0.5),
      dsa_high = c(0.25, 0.8, 0.15, NA, 0.95, 0.7)
    ),
    calculations = data.frame(
      name = c("p_HS_new", "p_HS", "p_HD"),
      expression = c("rate_to_prob(base_rate * hr_new)",
                     "rate_to_prob(base_rate)", "0.01 + 0.001 * cycle")
    ),
    transitions = data.frame(
      strategy = c(NA, "Old", "New", NA, NA, NA, NA, NA),
      from = c("Healthy", "Healthy", "Healthy", "Healthy", "Sick", "Sick",
               "Dead", "Sick"),
      to = c("Healthy", "Sick", "Sick", "Dead", "Sick", "Dead", "Dead",
             "Healthy"),
      expression = c("C", "p_HS", "p_HS_new", "p_HD", "C", "p_SD", "1", "0")
    ),
    state_values = data.frame(
      strategy = c(NA, NA, NA, NA, "New", "New"),
      state = c("Healthy", "Sick", "Healthy", "Sick", "Healthy", "Sick"),
      value = c("utility", "utility", "cost", "cost", "cost", "cost"),
      expression = c("u_H", "u_S", "100", "1000", "100 + c_new",
                     "1000 + c_new")
    )
  )
}

# A three-state model whose ways out of Healthy are a Dirichlet group (D183).
pex_test_dirichlet <- function(values = c(0.7, 0.2, 0.1), counts = c(70, 20, 10)) {
  pex_model(
    name = "Dirichlet",
    settings = pex_settings(n_cycles = 10, comparator = "Old"),
    states = data.frame(name = c("Healthy", "Sick", "Dead"), initial = c(1, 0, 0),
                        dead = c(FALSE, FALSE, TRUE)),
    strategies = c("Old", "New"),
    parameters = data.frame(
      name = c("p_HH", "p_HS", "p_HD", "p_SD", "c_new"), value = c(values, 0.3, 500),
      dist = c("dirichlet", "dirichlet", "dirichlet", "beta", "fixed"),
      se = c(NA, NA, NA, 0.05, NA), dsa_low = c(0.6, NA, NA, 0.2, NA),
      dsa_high = c(0.8, NA, NA, 0.4, NA)),
    dirichlet = data.frame(group = "from_healthy", parameter = c("p_HH", "p_HS", "p_HD"),
                           count = counts),
    transitions = data.frame(
      strategy = NA, from = c("Healthy", "Healthy", "Healthy", "Sick", "Sick", "Dead"),
      to = c("Healthy", "Sick", "Dead", "Sick", "Dead", "Dead"),
      expression = c("p_HH", "p_HS", "p_HD", "C", "p_SD", "1")),
    state_values = data.frame(
      strategy = c(NA, NA, NA, "New"), state = c("Healthy", "Sick", "Sick", "Healthy"),
      value = c("utility", "utility", "cost", "cost"),
      expression = c("0.9", "0.6", "1000", "c_new"))
  )
}

pex_add_scenarios <- function(model, scenarios) {
  x <- unclass(model)
  x$scenarios <- scenarios
  .pex_as_model(x)
}

pex_add_correlations <- function(model, correlations) {
  x <- unclass(model)
  x$correlations <- correlations
  .pex_as_model(x)
}

pex_add_observed <- function(model, observed) {
  x <- unclass(model)
  x$observed <- observed
  .pex_as_model(x)
}

pex_add_parameter_groups <- function(model, groups) {
  x <- unclass(model)
  x$parameter_groups <- groups
  .pex_as_model(x)
}

pex_add_initial_shares <- function(model, shares) {
  x <- unclass(model)
  x$initial_shares <- shares
  .pex_as_model(x)
}

pex_add_start_values <- function(model, values) {
  x <- unclass(model)
  x$start_values <- values
  .pex_as_model(x)
}

pex_add_budget <- function(model, budget) {
  x <- unclass(model)
  x$budget <- budget
  .pex_as_model(x)
}

# Two strategies with constant risks and two cost categories, for budget
# impact by hand: alive people cost 100 a year with A (drug 60, care 40) and
# 300 with B (drug 250, care 50), counted at the start of each cycle, and 20%
# of A and 10% of B die each year. With the current mix 1,000 people start A
# in year 1 and 100 in years 2 and 3; with the new mix 100 of them start B in
# year 1 and 50 in years 2 and 3.
pex_test_budget <- function(cycle_length = 1, n_cycles = 10) {
  pex_model(
    name = "Budget test",
    settings = pex_settings(cycle_length = cycle_length, n_cycles = n_cycles,
                            correction = "start"),
    states = data.frame(name = c("Alive", "Dead"), dead = c(FALSE, TRUE)),
    strategies = c("A", "B"),
    cost_categories = c("drug", "care"),
    parameters = data.frame(name = c("p_A", "p_B"), value = c(0.2, 0.1)),
    transitions = data.frame(
      strategy = c("A", "B", NA, NA), from = c("Alive", "Alive", "Alive", "Dead"),
      to = c("Dead", "Dead", "Alive", "Dead"),
      expression = c("rescale_prob(p_A, 1, cycle_length)",
                     "rescale_prob(p_B, 1, cycle_length)", "C", "1")),
    state_values = data.frame(
      strategy = c(NA, "A", "A", "B", "B"), state = "Alive",
      value = c("utility", "drug", "care", "drug", "care"),
      expression = c("0.8", paste(c(60, 40, 250, 50), "* cycle_length"))),
    budget = data.frame(year = rep(1:3, each = 2), strategy = c("A", "B"),
                        current = c(1000, 0, 100, 0, 100, 0),
                        new = c(900, 100, 50, 50, 50, 50)))
}

# pex_test_budget() with uncertain risks and an uncertain drug cost of B, for
# the budget impact of PSA samples by hand: p_A ~ beta(0.2, SE 0.04), p_B ~
# beta(0.1, SE 0.03) and B's drug cost a year c_B ~ gamma(100, SE 60), so that
# B costs less than A (100) in some samples.
pex_test_budget_psa <- function() {
  pex_model(
    name = "Budget test",
    settings = pex_settings(cycle_length = 1, n_cycles = 10, correction = "start"),
    states = data.frame(name = c("Alive", "Dead"), dead = c(FALSE, TRUE)),
    strategies = c("A", "B"),
    cost_categories = c("drug", "care"),
    parameters = data.frame(name = c("p_A", "p_B", "c_B"), value = c(0.2, 0.1, 100),
                            dist = c("beta", "beta", "gamma"), se = c(0.04, 0.03, 60)),
    transitions = data.frame(
      strategy = c("A", "B", NA, NA), from = c("Alive", "Alive", "Alive", "Dead"),
      to = c("Dead", "Dead", "Alive", "Dead"),
      expression = c("rescale_prob(p_A, 1, cycle_length)",
                     "rescale_prob(p_B, 1, cycle_length)", "C", "1")),
    state_values = data.frame(
      strategy = c(NA, "A", "A", "B", "B"), state = "Alive",
      value = c("utility", "drug", "care", "drug", "care"),
      expression = c("0.8", "60 * cycle_length", "40 * cycle_length", "c_B * cycle_length",
                     "50 * cycle_length")),
    budget = data.frame(year = rep(1:3, each = 2), strategy = c("A", "B"),
                        current = c(1000, 0, 100, 0, 100, 0),
                        new = c(900, 100, 50, 50, 50, 50)))
}

# The text a plot writes, from an uncompressed PDF.
pex_drawn_text <- function(draw) {
  f <- tempfile(fileext = ".pdf")
  grDevices::pdf(f, compress = FALSE, useKerning = FALSE)
  draw()
  grDevices::dev.off()
  paste(readLines(f, warn = FALSE, encoding = "latin1"), collapse = "\n")
}

# The covariance matrix of the hip replacement model's revision regression
# (lngamma, cons, ageC, maleC, lnrrNP1), as in hesim's vignette "Time
# inhomogeneous Markov cohort models" (Briggs et al. 2006).
pex_thr_vcov <- function() {
  matrix(c(0.0474501^2, -0.005691, 0.000000028, 0.0000051, 0.000259,
           -0.005691, 0.207892^2, -0.000783, -0.007247, -0.000642,
           0.000000028, -0.000783, 0.0052112^2, 0.000033, -0.000111,
           0.0000051, -0.007247, 0.000033, 0.109066^2, 0.000184,
           0.000259, -0.000642, -0.000111, 0.000184, 0.3825815^2),
         5, 5, byrow = TRUE,
         dimnames = rep(list(c("lngamma", "cons", "ageC", "maleC", "lnrrNP1")), 2))
}

pex_manual_trace <- function(init, P_list) {
  m <- matrix(0, length(P_list) + 1, length(init))
  m[1, ] <- init
  for (t in seq_along(P_list)) m[t + 1, ] <- m[t, ] %*% P_list[[t]]
  m
}

# Hand-built tunnel states, as in the DARTH time-dependent tutorial: state
# `x` becomes L states, one per cycle spent in it, and staying moves on to
# the next one (the last keeps those who stay). `P(t)` is the transition
# matrix of the model's states at cycle t and `x_row(t, k)` the row of the
# k-th cycle in `x`. Returns the trace and the flows of the expanded states
# and the model state of each expanded state.
pex_tunnel_reference <- function(init, x, L, N, P, x_row) {
  S <- length(init)
  of <- c(seq_len(x - 1L), rep(x, L), seq_len(S)[-seq_len(x)])
  first <- match(seq_len(S), of)
  n <- length(of)
  trace <- matrix(0, N + 1, n)
  trace[1, first] <- init
  flows <- vector("list", N)
  for (t in seq_len(N)) {
    E <- matrix(0, n, n)
    for (i in seq_len(n)) {
      dest <- first
      if (of[i] == x) {
        k <- i - first[x] + 1
        dest[x] <- first[x] + min(k, L - 1)
        E[i, dest] <- x_row(t, k)
      } else {
        E[i, dest] <- P(t)[of[i], ]
      }
    }
    flows[[t]] <- trace[t, ] * E
    trace[t + 1, ] <- trace[t, ] %*% E
  }
  list(trace = trace, flows = flows, of = of)
}

# Totals of a hand-built tunnel: `cost` and `utility` per expanded state;
# `entry_cost` and `entry_qaly` per model state, counted on arrival from
# another state. Costs and effects share the discount rate. `*_state` are
# the discounted totals of each model state.
pex_tunnel_totals <- function(ref, cost, utility, entry_cost, entry_qaly, dead,
                              h, rate, correction, timing) {
  tr <- ref$trace
  N <- nrow(tr) - 1
  occ <- switch(correction, start = tr[1:N, , drop = FALSE],
                end = tr[-1, , drop = FALSE],
                trapezoid = (tr[1:N, , drop = FALSE] + tr[-1, , drop = FALSE]) / 2)
  same <- outer(ref$of, ref$of, "==")
  arrivals <- t(vapply(ref$flows, function(f) {
    f[same] <- 0
    vapply(seq_along(dead), function(j) sum(f[, ref$of == j]), 0)
  }, numeric(length(dead))))
  k <- if (timing == "start") 0:(N - 1) else 1:N
  df <- (1 + rate)^(-k * h)
  c_t <- as.vector(occ %*% cost + arrivals %*% entry_cost)
  q_t <- as.vector((occ %*% utility) * h + arrivals %*% entry_qaly)
  l_t <- rowSums(occ[, !dead[ref$of], drop = FALSE]) * h
  per_state <- function(x) vapply(seq_along(dead), function(j) sum(x[, ref$of == j]), 0)
  list(cost = sum(c_t * df), qaly = sum(q_t * df), ly = sum(l_t * df),
       cost_undisc = sum(c_t), qaly_undisc = sum(q_t), ly_undisc = sum(l_t),
       cost_state = per_state(df * occ * rep(cost, each = N)) +
         colSums(df * arrivals * rep(entry_cost, each = N)),
       qaly_state = per_state(df * occ * rep(utility, each = N) * h) +
         colSums(df * arrivals * rep(entry_qaly, each = N)),
       ly_state = per_state(df * occ * h) * !dead,
       trace = vapply(seq_along(dead), function(j) rowSums(tr[, ref$of == j, drop = FALSE]),
                      numeric(N + 1)))
}

# A partitioned survival model with exponential curves: progression-free
# (PFS rate r_pfs, times hr in strategy B), progressed and dead (OS rate
# r_os), with a cost on death.
pex_test_psm <- function(settings = pex_settings(n_cycles = 3, discount_costs = 0,
                                                 discount_effects = 0)) {
  pex_model(
    name = "PSM test", type = "psm", settings = settings,
    states = data.frame(name = c("PF", "PD", "Dead"), dead = c(FALSE, FALSE, TRUE)),
    strategies = c("A", "B"),
    parameters = data.frame(name = c("r_pfs", "r_os", "hr"), value = c(0.3, 0.1, 0.5),
                            dist = c("gamma", "gamma", "lognormal"),
                            se = c(0.03, 0.01, 0.1)),
    curves = data.frame(strategy = c(NA, "A", "B"), state = c("PD", "PF", "PF"),
                        expression = c("surv_exponential(time, r_os)",
                                       "surv_exponential(time, r_pfs)",
                                       "surv_exponential(time, r_pfs * hr)")),
    state_values = data.frame(state = c("PF", "PF", "PD", "PD"),
                              value = c("utility", "cost", "utility", "cost"),
                              expression = c("0.8", "1000", "0.5", "3000")),
    entry_values = data.frame(state = "Dead", value = "cost", expression = "500"))
}

# The same model by hand: the shares at the cycle boundaries from the curves
# and the totals, for one strategy's PFS rate.
pex_psm_hand <- function(r_pfs, r_os, h, n, correction, rate, timing) {
  t <- (0:n) * h
  pf <- exp(-r_pfs * t)
  os <- exp(-r_os * t)
  trace <- cbind(PF = pmin(pf, os), PD = os - pmin(pf, os), Dead = 1 - os)
  occ <- switch(correction, start = trace[1:n, , drop = FALSE],
                end = trace[-1, , drop = FALSE],
                trapezoid = (trace[1:n, , drop = FALSE] + trace[-1, , drop = FALSE]) / 2)
  k <- if (timing == "start") 0:(n - 1) else 1:n
  df <- (1 + rate)^(-k * h)
  c_t <- as.vector(occ %*% c(1000, 3000, 0)) + diff(trace[, "Dead"]) * 500
  q_t <- as.vector(occ %*% c(0.8, 0.5, 0)) * h
  l_t <- rowSums(occ[, 1:2, drop = FALSE]) * h
  list(trace = trace, cost = sum(c_t * df), qaly = sum(q_t * df), ly = sum(l_t * df),
       cost_undisc = sum(c_t), qaly_undisc = sum(q_t), ly_undisc = sum(l_t))
}

# A simulation with fixed event times, one patient (D86): events at 1 (check),
# 3 (check2) and 5 (death). At check every strategy gets a one-off cost; B's
# ongoing cost doubles and its death moves to 4; A's check2 is removed; a
# condition that is false at time 1 leaves the utility alone.
pex_test_des <- function(accumulate = "forward", discount = 0) {
  pex_model(
    type = "des", name = "Fixed-time simulation",
    settings = pex_settings(discount_costs = discount, discount_effects = discount,
                            patients = 1L, accumulate = accumulate),
    strategies = c("A", "B"),
    parameters = data.frame(name = c("cost_on", "cost_check"), value = c(100, 50)),
    items = data.frame(name = c("c_on", "q_on", "c_inst"), level = "patient_strategy",
                       expression = c("cost_on", "1", "0")),
    events = data.frame(name = c("check", "check2", "death")),
    reactions = data.frame(
      event = c("", "", "", "check", "check", "check", "check", "check", "check2",
                "death", "death"),
      strategy = c("", "", "", "", "B", "B", "A", "", "", "", ""),
      action = c("schedule", "schedule", "schedule", "set", "set", "change_time",
                 "remove", "set", "set", "set", "end"),
      target = c("check", "check2", "death", "c_inst", "c_on", "death", "check2",
                 "q_on", "c_inst", "c_inst", ""),
      expression = c("1", "3", "5", "cost_check", "2 * cost_on", "4", "", "0.5", "0",
                     "0", ""),
      condition = c("", "", "", "", "", "", "", "time > 2", "", "", "")),
    outcomes = data.frame(variable = c("c_on", "c_inst", "q_on"),
                          kind = c("cost", "cost", "qaly"),
                          accrual = c("ongoing", "instant", "ongoing")))
}

# WARDEN's example_ssd as its vignette writes it (the base case), run by WARDEN
# itself; `values` changes inputs by name. run_sim() refuses to run when its
# caller holds a variable with one of its reserved names, such as `npats`.
pex_ssd_vignette <- function(n_patients = 200L, values = list()) {
  p <- list(util.sick = 0.8, util.sicker = 0.5, cost.sick = 3000, cost.sicker = 7000,
            cost.int = 1000, coef_noint = log(0.2), coef_death = log(0.05),
            HR_int = 0.7, drc = 0.035, drq = 0.035)
  p[names(values)] <- values
  ca <- do.call(add_item, c(p, list(
    random_seed_sicker_i = quote(sample.int(100000, npats, replace = FALSE)),
    random_seed_death_i = quote(runif(npats)))))
  cp <- add_item(death = qexp(random_seed_death_i[i], exp(coef_death)))
  up <- add_item(fl.sick = 1, q_default = util.sick,
                 c_default = cost.sick + if (arm == "int") {cost.int} else {0})
  init <- add_tte(arm = c("noint", "int"), evts = c("sick", "sicker", "death"), input = {
    sick <- 0
    sicker <- draw_tte(1, dist = "exp", coef1 = coef_noint,
                       beta_tx = ifelse(arm == "int", HR_int, 1),
                       seed = random_seed_sicker_i[i])
  })
  react <- add_reactevt(name_evt = "sick", input = {}) |>
    add_reactevt(name_evt = "sicker", input = {
      q_default <- util.sicker
      c_default <- cost.sicker + if (arm == "int") {cost.int} else {0}
      fl.sick <- 0
      modify_event(c("death" = max(curtime + (get_event("death") - curtime) * 0.8,
                                   curtime)))
    }) |>
    add_reactevt(name_evt = "death", input = {
      q_default <- 0
      c_default <- 0
      curtime <- Inf
    })
  res <- NULL
  utils::capture.output(res <- suppressMessages(run_sim(
    npats = n_patients, n_sim = 1, psa_bool = FALSE, arm_list = c("int", "noint"),
    common_all_inputs = ca, common_pt_inputs = cp, unique_pt_inputs = up,
    init_event_list = init, evt_react_list = react, util_ongoing_list = "q_default",
    cost_ongoing_list = "c_default", ipd = 1)), type = "message")
  res[[1]][[1]]
}

# WARDEN's article "Example for a Markov Model" with each cycle counted
# backward, as PExEasy corrected it (the base case; D45), run by WARDEN.
pex_markov_vignette <- function() {
  ca <- add_item(max_n_cycles = 30, util1 = 0.9, util2 = 0.75, util3 = 0.6, util4 = 0,
                 cost1 = 1000, cost2 = 3000, cost3 = 6000, cost4 = 0, cost_int = 1000)
  up <- add_item(
    trace = c(1, 0, 0, 0),
    transition = if (arm == "noint") {
      matrix(c(0.4, 0.3, 0.2, 0.1, 0.1, 0.4, 0.3, 0.2, 0.1, 0.1, 0.5, 0.3, 0, 0, 0, 1),
             nrow = 4, byrow = TRUE)
    } else {
      matrix(c(0.5, 0.3, 0.1, 0.1, 0.2, 0.4, 0.3, 0.1, 0.1, 0.2, 0.5, 0.2, 0, 0, 0, 1),
             nrow = 4, byrow = TRUE)
    },
    cycle_time = 0,
    q_default = trace %*% c(util1, util2, util3, util4),
    c_default = if (arm == "noint") {
      trace %*% c(cost1 + cost_int, cost2 + cost_int, cost3 + cost_int, cost4)
    } else {
      trace %*% c(cost1, cost2, cost3, cost4)
    })
  init <- add_tte(arm = c("noint", "int"), evts = c("start", "cycle"), input = {
    start <- 0
    cycle <- 1
  })
  react <- add_reactevt(name_evt = "start", input = {
    new_event(list("cycle" = curtime + 1))
  }) |>
    add_reactevt(name_evt = "cycle", input = {
      q_default <- trace %*% c(util1, util2, util3, util4)
      c_default <- if (arm == "noint") {
        trace %*% c(cost1 + cost_int, cost2 + cost_int, cost3 + cost_int, cost4)
      } else {
        trace %*% c(cost1, cost2, cost3, cost4)
      }
      cycle_time <- cycle_time + 1
      trace <- trace %*% transition
      if (max_n_cycles == cycle_time) {
        curtime <- Inf
      } else {
        new_event(list("cycle" = curtime + 1))
      }
    })
  res <- NULL
  utils::capture.output(res <- suppressMessages(run_sim(
    npats = 1, n_sim = 1, psa_bool = FALSE, arm_list = c("int", "noint"),
    common_all_inputs = ca, unique_pt_inputs = up, init_event_list = init,
    evt_react_list = react, util_ongoing_list = "q_default",
    cost_ongoing_list = "c_default", accum_backwards = TRUE)), type = "message")
  res[[1]][[1]]
}

# The model of WARDEN's article "Selecting inputs" (inputs_selector) as its
# code writes it, run by WARDEN: the base case, or with `sensitivity_names`
# WARDEN's own one-way runs (each parameter at DSA_min, then each at
# DSA_max) or scenarios. A list with one run per element.
pex_inputs_vignette <- function(sensitivity_names = NULL) {
  l_inputs <- list(
    parameter_name = list("util.sick", "util.sicker", "cost.sick", "cost.sicker", "cost.int",
                          "coef_noint", "HR_int"),
    base_value = list(0.8, 0.5, 3000, 7000, 1000, log(0.2), 0.8),
    PSA_dist = list("rnorm", "rbeta_mse", "rgamma_mse", "rgamma_mse", "rgamma_mse", "rnorm",
                    "rlnorm"),
    a = list(0.8, 0.5, 3000, 7000, 1000, log(0.2), log(0.8)),
    b = lapply(list(0.8, 0.5, 3000, 7000, 1000, log(0.2), log(0.8)), function(x) abs(x / 5)),
    n = as.list(rep(1, 7)),
    DSA_min = list(0.6, 0.3, 1000, 5000, 800, log(0.1), 0.5),
    DSA_max = list(0.9, 0.7, 5000, 9000, 2000, log(0.4), 0.9),
    scenario_1 = list(0.6, 0.3, 1000, 5000, 800, log(0.1), 0.5),
    scenario_2 = list(0.9, 0.7, 5000, 9000, 2000, log(0.4), 0.9),
    psa_indicators = as.list(c(rep(1, 4), rep(0, 3))))
  # input_block() keeps some arguments as expressions, which run_sim()
  # evaluates where it cannot see this function's variables: the values are
  # written into the call.
  i_simple <- eval(bquote(input_block(
    base = .(l_inputs[["base_value"]]),
    psa = pick_psa(.(l_inputs[["PSA_dist"]]), .(l_inputs[["n"]]), .(l_inputs[["a"]]),
                   .(l_inputs[["b"]])),
    sens = .(l_inputs), names_out = .(l_inputs[["parameter_name"]]),
    psa_indicators = .(l_inputs[["psa_indicators"]]), dsa_names = c("DSA_min", "DSA_max"))))
  i_arm <- add_item(q_default = util.sick,
                    c_default = cost.sick + if (arm == "int") {cost.int} else {0})
  init <- add_tte(arm = c("noint", "int"), evts = c("a1", "b1"), input = {
    a1 <- 0
    b1 <- 2
  })
  react <- add_reactevt(name_evt = "a1", input = {}) |>
    add_reactevt(name_evt = "b1", input = {
      q_default <- 0
      c_default <- 0
      curtime <- Inf
    })
  # Called directly: do.call() would evaluate the input block.
  one_way <- !is.null(sensitivity_names)
  res <- NULL
  utils::capture.output(res <- suppressMessages(run_sim(
    npats = 5, n_sim = 1, psa_bool = FALSE, arm_list = c("int", "noint"),
    common_all_inputs = i_simple, unique_pt_inputs = i_arm, init_event_list = init,
    evt_react_list = react, util_ongoing_list = "q_default",
    cost_ongoing_list = "c_default", ipd = 1, sensitivity_bool = one_way,
    sensitivity_names = sensitivity_names)), type = "message")
  lapply(res, `[[`, 1L)
}

# WARDEN's article "Example for a Sick-Sicker-Dead model with random streams"
# (example_ssd_stream) as its code writes it (the base case), run by WARDEN;
# `values` changes inputs by name, as a one-way run or a scenario does.
pex_stream_vignette <- function(n_patients = 1000L, values = list()) {
  p <- list(util.sick = 0.8, util.sicker = 0.5, cost.sick = 3000, cost.sicker = 7000,
            cost.int = 1000, coef_noint = log(0.2), HR_int = 0.8, drc = 0.035, drq = 0.035)
  p[names(values)] <- values
  ca <- do.call(add_item, p)
  cp <- add_item(input = {
    rnd_stream_a <- random_stream(100)
    rnd_stream_b <- random_stream(100)
    common_luck <- runif(1)
    fl.sick <- 1
    q_default <- util.sick
  })
  up <- add_item(c_default = cost.sick + if (arm == "int") {cost.int} else {0})
  init <- add_tte(arm = c("noint", "int"), evts = c("sick", "sicker", "death"), input = {
    sick <- 0
    sicker <- qexp(rnd_stream_a$draw_n(), exp(coef_noint + ifelse(arm == "int", log(HR_int), 0)))
    death <- max(0.0000001, qnorm(rnd_stream_b$draw_n(), mean = 12, sd = 3))
  })
  react <- add_reactevt(name_evt = "sick", input = {}) |>
    add_reactevt(name_evt = "sicker", input = {
      q_default <- util.sicker
      c_default <- cost.sicker + if (arm == "int") {cost.int} else {0}
      fl.sick <- 0
      if ((common_luck + ifelse(arm == "noint", 0.1, 0)) > 0.7) {
        rnd_stream_b$random_n <- luck_adj(prevsurv = 1 - pnorm(q = curtime, 12, 3),
                                          cursurv = 1 - pnorm(q = curtime, 8, 2),
                                          luck = rnd_stream_b$random_n, condq = FALSE)
        modify_event(c(death = max(curtime, qnorm(rnd_stream_b$random_n, mean = 8, sd = 2))))
      }
    }) |>
    add_reactevt(name_evt = "death", input = {
      q_default <- 0
      c_default <- 0
      curtime <- Inf
    })
  res <- NULL
  utils::capture.output(res <- suppressMessages(run_sim(
    npats = n_patients, n_sim = 1, psa_bool = FALSE, arm_list = c("int", "noint"),
    common_all_inputs = ca, common_pt_inputs = cp, unique_pt_inputs = up,
    init_event_list = init, evt_react_list = react, util_ongoing_list = "q_default",
    cost_ongoing_list = "c_default", ipd = 1)), type = "message")
  res[[1]][[1]]
}

# pex_test_des() with a random stream `s` made for each patient: at check
# the last number drawn is set to 0.25 and the one-off cost is four times it.
pex_test_des_stream <- function() {
  m <- pex_test_des()
  m$items <- rbind(m$items, m$items[1, ])
  m$items[4, c("name", "level", "expression")] <- list("s", "patient", "random_stream(5)")
  m$items <- m$items[c(4, 1:3), ]
  rownames(m$items) <- NULL
  r <- m$reactions
  r <- rbind(r[1:3, ], r[4, ], r[4:nrow(r), ])
  r[4, c("action", "target", "expression")] <- list("set_random_n", "s", "0.25")
  r[5, "expression"] <- "cost_check + 4 * random_n(s)"
  rownames(r) <- NULL
  m$reactions <- r
  m
}

# WARDEN's article "Example in Early Breast Cancer" (example_eBC) as its code
# writes it (the base case), run by WARDEN, with `n_patients` patients.
pex_ebc_vignette <- function(n_patients = 2000L) {
  df_util <- data.frame(name = c("util.idfs.ontx", "util.idfs.offtx", "util.remission",
                                 "util.recurrence", "util.mbc.progression.mbc", "util.mbc.pps"),
                        value = c(0.75, 0.8, 0.9, 0.7, 0.6, 0.5), se = rep(0.02, 6))
  df_cost <- data.frame(name = c("cost.idfs.tx", "cost.recurrence", "cost.mbc.tx",
                                 "cost.tx.beva", "cost.idfs.txnoint", "cost.idfs",
                                 "cost.mbc.progression.mbc", "cost.mbc.pps", "cost.2ndline",
                                 "cost.ae"),
                        value = c(40000, 5000, 3000, 10000, 30000, 10000, 20000, 30000, 20000,
                                  1000))
  df_cost$se <- df_cost$value / 5
  # input_block() keeps its arguments as expressions, which run_sim()
  # evaluates where it cannot see this function's variables.
  common_all_inputs <- eval(bquote(
    input_block(base = .(df_util$value),
                psa = MASS::mvrnorm(1, .(df_util$value), diag(.(df_util$se)^2)),
                sens = NULL, names_out = .(df_util$name),
                sens_indicators = rep(0L, .(nrow(df_util))), indicator_sens_binary = TRUE) |>
      input_block(base = .(df_cost$value), psa = rgamma_mse(1, .(df_cost$value), .(df_cost$se)),
                  sens = NULL, names_out = .(df_cost$name),
                  sens_indicators = rep(0L, .(nrow(df_cost))), indicator_sens_binary = TRUE)))
  common_pt_inputs <- add_item(input = {
    sex_pt <- ifelse(rbinom(1, 1, p = 0.01), "male", "female")
    nat.os.s <- rcond_gompertz(1, shape = if (sex_pt == "male") {0.102} else {0.115},
                               rate = if (sex_pt == "male") {0.000016} else {0.0000041},
                               lower_bound = 50)
    fl.remission <- rbinom(1, 1, 0.8)
  })
  unique_pt_inputs <- add_item(input = {
    fl.idfs.ontx <- 1
    fl.idfs <- 1
    fl.mbcs.ontx <- 1
    fl.mbcs.progression.mbc <- 1
    fl.tx.beva <- 1
    fl.mbcs <- 0
    fl.mbcs_2ndline <- 0
    fl.recurrence <- 0
    q_default <- if (fl.idfs == 1) {
      util.idfs.ontx * fl.idfs.ontx + (1 - fl.idfs.ontx) * (1 - fl.idfs.ontx)
    } else if (fl.idfs == 0 & fl.mbcs == 0) {
      util.remission * fl.remission + fl.recurrence * util.recurrence
    } else if (fl.mbcs == 1) {
      util.mbc.progression.mbc * fl.mbcs.progression.mbc +
        (1 - fl.mbcs.progression.mbc) * util.mbc.pps
    }
    c_default <- if (arm == "noint") {
      cost.idfs.txnoint * fl.idfs.ontx + cost.idfs
    } else {
      (cost.idfs.tx) * fl.idfs.ontx + cost.tx.beva * fl.tx.beva + cost.idfs
    }
    c_ae <- 0
    rnd_stream_ae <- random_stream(100)
    rnd_stream_mbc <- random_stream(100)
  })
  init_event_list <- add_tte(
    arm = "int", evts = c("start", "ttot", "ttot.beva", "progression.mbc", "os", "idfs",
                          "ttot.early", "remission", "recurrence", "start.early.mbc", "ae",
                          "2ndline_mbc"),
    other_inp = c("os.early", "os.mbc"), input = {
      start <- 0
      idfs <- draw_tte(1, 'lnorm', coef1 = 2, coef2 = log(0.2))
      ttot.early <- min(draw_tte(1, 'lnorm', coef1 = 2, coef2 = log(0.2)), idfs)
      ttot.beva <- draw_tte(1, 'lnorm', coef1 = 2, coef2 = log(0.2))
      os.early <- draw_tte(1, 'lnorm', coef1 = 3, coef2 = log(0.2))
      if (fl.remission) {
        recurrence <- idfs + draw_tte(1, 'lnorm', coef1 = 2, coef2 = log(0.2))
        remission <- idfs
        if (min(os.early, nat.os.s) > recurrence) {
          os.mbc <- draw_tte(1, 'lnorm', coef1 = 0.8, coef2 = log(0.2)) + idfs + recurrence
          progression.mbc <- draw_tte(1, 'lnorm', coef1 = 0.5, coef2 = log(0.2)) + idfs +
            recurrence
          ttot <- draw_tte(1, 'lnorm', coef1 = 0.5, coef2 = log(0.2)) + idfs + recurrence
        }
      } else {
        start.early.mbc <- draw_tte(1, 'lnorm', coef1 = 2.3, coef2 = log(0.2))
        idfs <- ifelse(start.early.mbc < idfs, start.early.mbc, idfs)
        ttot.early <- min(ifelse(start.early.mbc < idfs, start.early.mbc, idfs), ttot.early)
        os.mbc <- draw_tte(1, 'lnorm', coef1 = 0.8, coef2 = log(0.2)) + start.early.mbc
        progression.mbc <- draw_tte(1, 'lnorm', coef1 = 0.5, coef2 = log(0.2)) + start.early.mbc
        ttot <- draw_tte(1, 'lnorm', coef1 = 0.5, coef2 = log(0.2)) + start.early.mbc
      }
      os <- min(os.mbc, os.early, nat.os.s)
    }) |>
    add_tte(arm = "noint", evts = c("start", "ttot", "ttot.beva", "progression.mbc", "os",
                                    "idfs", "ttot.early", "remission", "recurrence",
                                    "start.early.mbc"),
            other_inp = c("os.early", "os.mbc"), input = {
      start <- 0
      idfs <- draw_tte(1, 'lnorm', coef1 = 2, coef2 = log(0.2), beta_tx = 1.2)
      ttot.early <- min(draw_tte(1, 'lnorm', coef1 = 2, coef2 = log(0.2), beta_tx = 1.2), idfs)
      os.early <- draw_tte(1, 'lnorm', coef1 = 3, coef2 = log(0.2), beta_tx = 1.2)
      if (fl.remission) {
        recurrence <- idfs + draw_tte(1, 'lnorm', coef1 = 2, coef2 = log(0.2))
        remission <- idfs
        if (min(os.early, nat.os.s) > recurrence) {
          os.mbc <- draw_tte(1, 'lnorm', coef1 = 0.8, coef2 = log(0.2)) + idfs + recurrence
          progression.mbc <- draw_tte(1, 'lnorm', coef1 = 0.5, coef2 = log(0.2)) + idfs +
            recurrence
          ttot <- draw_tte(1, 'lnorm', coef1 = 0.5, coef2 = log(0.2)) + idfs + recurrence
        }
      } else {
        start.early.mbc <- draw_tte(1, 'lnorm', coef1 = 2.3, coef2 = log(0.2))
        idfs <- ifelse(start.early.mbc < idfs, start.early.mbc, idfs)
        ttot.early <- min(ifelse(start.early.mbc < idfs, start.early.mbc, idfs), ttot.early)
        os.mbc <- draw_tte(1, 'lnorm', coef1 = 0.8, coef2 = log(0.2)) + start.early.mbc
        progression.mbc <- draw_tte(1, 'lnorm', coef1 = 0.5, coef2 = log(0.2)) + start.early.mbc
        ttot <- draw_tte(1, 'lnorm', coef1 = 0.5, coef2 = log(0.2)) + start.early.mbc
      }
      os <- min(os.mbc, os.early, nat.os.s)
    })
  q_formula <- quote(if (fl.idfs == 1) {
    util.idfs.ontx * fl.idfs.ontx + (1 - fl.idfs.ontx) * (1 - fl.idfs.ontx)
  } else if (fl.idfs == 0 & fl.mbcs == 0) {
    util.remission * fl.remission + fl.recurrence * util.recurrence
  } else if (fl.mbcs == 1) {
    util.mbc.progression.mbc * fl.mbcs.progression.mbc +
      (1 - fl.mbcs.progression.mbc) * util.mbc.pps
  })
  c_mbc <- quote(cost.mbc.tx * fl.mbcs.ontx + cost.mbc.progression.mbc * fl.mbcs.progression.mbc +
                   cost.mbc.pps * (1 - fl.mbcs.progression.mbc) + cost.2ndline * fl.mbcs_2ndline)
  c_idfs <- quote(if (arm == "noint") {
    cost.idfs.txnoint * fl.idfs.ontx + cost.idfs
  } else {
    (cost.idfs.tx) * fl.idfs.ontx + cost.tx.beva * fl.tx.beva + cost.idfs
  })
  # The reactions as the article writes them, with its repeated formulas
  # written into each reaction.
  evt_react_list <- eval(bquote(
    add_reactevt(name_evt = "start", input = {}) |>
      add_reactevt(name_evt = "ttot", input = {
        q_default <- .(q_formula)
        c_default <- .(c_mbc)
        fl.mbcs.ontx <- 0
      }) |>
      add_reactevt(name_evt = "ttot.beva", input = {
        q_default <- .(q_formula)
        c_default <- .(c_mbc)
        fl.tx.beva <- 0
      }) |>
      add_reactevt(name_evt = "progression.mbc", input = {
        q_default <- .(q_formula)
        c_default <- .(c_mbc)
        fl.mbcs.progression.mbc <- 0
        fl.mbcs_2ndline <- 1
        new_event(c("2ndline_mbc" = curtime + qexp(rnd_stream_mbc$draw_n(), 0.08) / 12))
      }) |>
      add_reactevt(name_evt = "idfs", input = {
        q_default = .(q_formula)
        c_default <- .(c_idfs)
        fl.idfs <- 0
      }) |>
      add_reactevt(name_evt = "ttot.early", input = {
        q_default <- .(q_formula)
        c_default <- .(c_idfs)
        fl.idfs.ontx <- 0
        fl.tx.beva <- 0
        n_ae <- qpois(rnd_stream_ae$draw_n(), lambda = 0.25 * (curtime - prevtime))
        if (n_ae > 0) {
          new_event(c("ae" = curtime + 0.0001))
          n_ae <- n_ae - 1
        }
      }) |>
      add_reactevt(name_evt = "remission", input = {
        q_default <- .(q_formula)
        c_default <- cost.recurrence * fl.recurrence
        fl.remission <- 1
      }) |>
      add_reactevt(name_evt = "recurrence", input = {
        q_default <- .(q_formula)
        c_default <- cost.recurrence * fl.recurrence
        fl.recurrence <- 1
        fl.remission <- 0
        fl.mbcs <- 1
        fl.mbcs.progression.mbc <- 1
      }) |>
      add_reactevt(name_evt = "start.early.mbc", input = {
        q_default <- .(q_formula)
        c_default <- cost.recurrence * fl.recurrence
        fl.mbcs <- 1
        fl.mbcs.progression.mbc <- 1
      }) |>
      add_reactevt(name_evt = "2ndline_mbc", input = {
        q_default <- .(q_formula)
        c_default <- .(c_mbc)
        fl.mbcs_2ndline <- 0
        n_ae <- qpois(rnd_stream_ae$draw_n(), lambda = 0.25 * (curtime - prevtime))
        if (n_ae > 0) {
          new_event(c("ae" = curtime + 0.0001))
          n_ae <- n_ae - 1
        }
      }) |>
      add_reactevt(name_evt = "ae", input = {
        if (n_ae > 0) {
          new_event(c("ae" = curtime))
          n_ae <- n_ae - 1
        }
        q_default = .(q_formula)
        c_default <- .(c_mbc)
        c_ae <- cost.ae
        modify_event(c("os" = max(get_event("os") - 0.125, curtime + 0.0001)))
      }) |>
      add_reactevt(name_evt = "os", input = {
        q_default <- .(q_formula)
        c_default <- .(c_mbc)
        fl.tx.beva <- 0
        fl.mbcs.ontx <- 0
        fl.idfs <- 0
        fl.mbcs <- 0
        curtime <- Inf
      })))
  res <- NULL
  utils::capture.output(res <- suppressMessages(run_sim(
    npats = n_patients, n_sim = 1, psa_bool = FALSE, arm_list = c("int", "noint"),
    common_all_inputs = common_all_inputs, common_pt_inputs = common_pt_inputs,
    unique_pt_inputs = unique_pt_inputs, init_event_list = init_event_list,
    evt_react_list = evt_react_list, util_ongoing_list = "q_default",
    cost_ongoing_list = "c_default", cost_instant_list = "c_ae",
    input_out = c("os.early", "os.mbc", "nat.os.s", "sex_pt"))), type = "message")
  res[[1]][[1]]
}

# WARDEN's article "How to Avoid Using Cycles to Speed Up Model"
# (example_avoiding_cycles) as its code writes it: the model with a yearly
# event (`cycles = TRUE`) or the one without it, run by WARDEN.
pex_cycles_vignette <- function(n_patients = 5000L, cycles = TRUE) {
  common_pt_inputs <- add_item(input = {
    bs_age <- rnorm(1, 40, 5)
    time_cov <- runif(1) / 500
    luck <- runif(1)
  })
  if (cycles) {
    common_all_inputs <- add_item(input = {
      u_bs <- 0.8
      u_age <- 1 - seq(from = 0, to = 0.5, by = 0.005)
      bs_rate <- 0.07
      trt_eff <- 0.02
    })
    unique_pt_inputs <- add_item(input = {
      cost_trt_ins <- ifelse(arm == "int", 1000, 500)
      bs_rate <- bs_rate - ifelse(arm == "int", trt_eff, 0)
      bs_rate_f <- function(.time) {bs_rate + (time_cov * floor(.time))}
    })
    init_event_list <- add_tte(arm = c("int", "noint"), evts = c("start", "cycle", "death"),
                               input = {
      start <- 0
      cycle <- 1
      death <- qcond_exp(luck, rate = bs_rate)
    })
    evt_react_list <- add_reactevt(name_evt = "start", input = {
      new_rate <- bs_rate
      q_default <- u_bs * u_age[min(100, floor(curtime + bs_age))]
      cost_trt <- cost_trt_ins
    }) |>
      add_reactevt(name_evt = "cycle", input = {
        new_event(c(cycle = curtime + 1))
        q_default <- u_bs * u_age[min(100, floor(curtime + bs_age))]
        if (curtime < 5) {
          cost_trt <- cost_trt_ins
        }
        old_rate <- new_rate
        new_rate <- bs_rate_f(curtime)
        prev_surv <- 1 - pexp(curtime - 1, old_rate)
        cur_surv <- 1 - pexp(curtime, old_rate)
        luck <- luck_adj(prevsurv = prev_surv, cursurv = cur_surv, luck = luck, condq = TRUE)
        ttdeath <- qcond_exp(luck, rate = new_rate) + curtime
        modify_event(c(death = max(curtime, ttdeath)))
      }) |>
      add_reactevt(name_evt = "death", input = {
        curtime <- Inf
      })
  } else {
    common_all_inputs <- add_item(input = {
      u_bs <- 0.8
      u_age <- 1 - seq(from = 0, to = 0.5, by = 0.005)
      bs_rate <- 0.07
      trt_eff <- 0.02
      cost_trt_cycle_l <- 1
      cost_trt_cycle_starttime <- 0
      cost_trt_max_cycles <- 5
    })
    unique_pt_inputs <- add_item(input = {
      cost_trt <- ifelse(arm == "int", 1000, 500)
      bs_rate <- bs_rate - ifelse(arm == "int", trt_eff, 0)
      bs_rate_f <- function(.time) {bs_rate + (time_cov * floor(.time))}
    })
    init_event_list <- add_tte(arm = c("int", "noint"), evts = c("start", "death"), input = {
      start <- 0
      death <- qtimecov(luck = luck, a_fun = bs_rate_f, dist = "exp", dt = 1)$tte
    })
    evt_react_list <- add_reactevt(name_evt = "start", input = {
      new_rate <- bs_rate
      adj_factor <- adj_val(curtime, next_event()$time, by = 1,
                            u_age[min(100, floor(.time + bs_age))], discount = drq)
      q_default <- u_bs * adj_factor
    }) |>
      add_reactevt(name_evt = "death", input = {
        curtime <- Inf
      })
  }
  res <- NULL
  utils::capture.output(res <- suppressMessages(run_sim(
    npats = n_patients, n_sim = 1, psa_bool = FALSE, arm_list = c("int", "noint"),
    common_all_inputs = common_all_inputs, common_pt_inputs = common_pt_inputs,
    unique_pt_inputs = unique_pt_inputs, init_event_list = init_event_list,
    evt_react_list = evt_react_list, util_ongoing_list = "q_default",
    cost_instant_list = if (cycles) "cost_trt", cost_cycle_list = if (!cycles) "cost_trt",
    ipd = 2, input_out = c("luck", "time_cov"))), type = "message")
  res[[1]][[1]]
}


# WARDEN's article "Example for a model using individual patient data"
# (example_ipd) as its code writes it, run by WARDEN, with the patients' sex
# and age and the coefficients of the fitted curves given (the article draws
# the former unseeded and fits the latter with flexsurv). IPD[i, "SEX"] and
# IPD[i, "AGE"] are the same values written into the code, as run_sim()
# evaluates its inputs where it cannot see this function's variables.
pex_ipd_vignette <- function(sex, age, coef_os, coef_ttp) {
  common_all_inputs <- eval(bquote(add_item(
    OS.scale = .(coef_os[[2]]), OS.shape = .(coef_os[[1]]), OS.coef.int = .(coef_os[[3]]),
    TTP.scale = .(coef_ttp[[2]]), TTP.shape = .(coef_ttp[[1]]),
    TTP.coef.int = .(coef_ttp[[3]]),
    util.PFS = 0.6, util.PPS = 0.4, disutil.PAE = -0.02,
    cost.drug.int = 85000, cost.drug.ref = 29000, cost.admin.SC = 150, cost.admin.oral = 300,
    cost.dm.PFS = 3000, cost.dm.PPS = 5000, cost.ae.int = 2200, cost.ae.ref = 1400)))
  common_pt_inputs <- eval(bquote(add_item(
    Sex = as.numeric(.(sex)[i]),
    BLAge = as.numeric(.(age)[i]),
    nat.death = rcond_gompertz(1, shape = if (Sex == 1) {0.102} else {0.115},
                               rate = if (Sex == 1) {0.000016} else {0.0000041},
                               lower_bound = BLAge))))
  unique_pt_inputs <- add_item(
    fl.int = 0, fl.prog = 0, fl.ontx = 1, fl.PAE = 0, pfs.time = NA,
    q_default = ifelse(fl.prog == 0, util.PFS, util.PPS),
    q_default_inst = 0,
    c_default = ifelse(fl.prog == 0, cost.dm.PFS, cost.dm.PPS) +
      if (arm == "int") {(cost.drug.int + cost.admin.SC * 12 + cost.ae.int) * fl.ontx} else
      {cost.drug.ref + cost.ae.ref},
    c_default_inst = 0)
  init_event_list <- add_tte(arm = c("int", "ref"),
                             evts = c("Start", "TxDisc", "Progression", "PAE", "Death"),
                             input = {
    Start <- 0
    Progression <- draw_tte(1, 'weibull', coef1 = TTP.shape,
                            coef2 = TTP.scale + ifelse(arm == "int", TTP.coef.int, 0),
                            seed = as.numeric(paste0(1, i, simulation)))
    TxDisc <- Inf
    Death <- min(draw_tte(1, 'weibull', coef1 = OS.shape,
                          coef2 = OS.scale + ifelse(arm == "int", OS.coef.int, 0),
                          seed = as.numeric(paste0(42, i, simulation))), nat.death)
    PAE <- draw_tte(1, 'exp', coef1 = -log(1 - ifelse(arm == "int", 0.05, 0.15)))
  })
  c_formula <- quote(ifelse(fl.prog == 0, cost.dm.PFS, cost.dm.PPS) +
    if (arm == "int") {(cost.drug.int + cost.admin.SC * 12 + cost.ae.int) * fl.ontx} else
    {cost.drug.ref + cost.ae.ref})
  evt_react_list <- eval(bquote(
    add_reactevt(name_evt = "Start", input = {
      fl.int = ifelse(arm == "int", 1, 0)
      q_default = ifelse(fl.prog == 0, util.PFS, util.PPS)
      c_default = .(c_formula)
      c_default_inst = cost.admin.oral
    }) |>
      add_reactevt(name_evt = "TxDisc", input = {
        q_default = ifelse(fl.prog == 0, util.PFS, util.PPS)
        c_default = .(c_formula)
        fl.ontx = 0
      }) |>
      add_reactevt(name_evt = "Progression", input = {
        q_default = ifelse(fl.prog == 0, util.PFS, util.PPS)
        c_default = .(c_formula)
        pfs.time = curtime
        fl.prog = 1
        if (arm == "int") {modify_event(c("TxDisc" = curtime))}
      }) |>
      add_reactevt(name_evt = "Death", input = {
        q_default = ifelse(fl.prog == 0, util.PFS, util.PPS)
        c_default = .(c_formula)
        curtime = Inf
      }) |>
      add_reactevt(name_evt = "PAE", input = {
        fl.PAE = 1
        q_default = ifelse(fl.prog == 0, util.PFS, util.PPS)
        q_default_inst = disutil.PAE
        c_default = .(c_formula)
        if (fl.prog == 0) {
          modify_event(c("Progression" = max(draw_tte(1, 'weibull', coef1 = TTP.shape,
            coef2 = TTP.scale + TTP.coef.int * fl.int, beta_tx = 1.2,
            seed = as.numeric(paste0(1, i, simulation))), curtime)))
        }
      })))
  res <- NULL
  utils::capture.output(res <- suppressMessages(run_sim(
    npats = length(sex), n_sim = 1, psa_bool = FALSE, arm_list = c("int", "ref"),
    common_all_inputs = common_all_inputs, common_pt_inputs = common_pt_inputs,
    unique_pt_inputs = unique_pt_inputs, init_event_list = init_event_list,
    evt_react_list = evt_react_list, util_ongoing_list = "q_default",
    util_instant_list = "q_default_inst", cost_ongoing_list = "c_default",
    cost_instant_list = "c_default_inst",
    input_out = c("BLAge", "Sex", "nat.death", "pfs.time"))), type = "message")
  res[[1]][[1]]
}

# WARDEN's article "Structural and Parametric Uncertainty"
# (example_uncertainty) as its code writes it, run by WARDEN: `n_runs`
# simulations of `n_patients` patients, drawing the inputs of each when
# `draw_inputs` (the article's `psa_bool`). Returns run_sim()'s results.
pex_uncertainty_vignette <- function(n_patients = 1000L, n_runs = 1L, draw_inputs = FALSE) {
  df_util <- data.frame(name = c("util.idfs.ontx", "util.idfs.offtx", "util.remission",
                                 "util.recurrence", "util.mbc.progression.mbc", "util.mbc.pps"),
                        value = c(0.75, 0.8, 0.9, 0.7, 0.6, 0.5), se = rep(0.02, 6))
  df_cost <- data.frame(name = c("cost.idfs.tx", "cost.recurrence", "cost.mbc.tx",
                                 "cost.tx.beva", "cost.idfs.txnoint", "cost.idfs",
                                 "cost.mbc.progression.mbc", "cost.mbc.pps", "cost.2ndline",
                                 "cost.ae"),
                        value = c(40000, 5000, 3000, 10000, 30000, 10000, 20000, 30000, 20000,
                                  1000))
  df_cost$se <- df_cost$value / 5
  # input_block() keeps its arguments as expressions, which run_sim()
  # evaluates where it cannot see this function's variables.
  common_all_inputs <- eval(bquote(
    input_block(base = .(df_util$value),
                psa = MASS::mvrnorm(1, .(df_util$value), diag(.(df_util$se)^2)),
                sens = NULL, names_out = .(df_util$name),
                sens_indicators = rep(0L, .(nrow(df_util))), indicator_sens_binary = TRUE) |>
      input_block(base = .(df_cost$value), psa = rgamma_mse(1, .(df_cost$value), .(df_cost$se)),
                  sens = NULL, names_out = .(df_cost$name),
                  sens_indicators = rep(0L, .(nrow(df_cost))), indicator_sens_binary = TRUE) |>
      add_item(
        coef11_psa = ifelse(psa_bool, rnorm(1, 2, 0.1), 2),
        coef12_psa = ifelse(psa_bool, rnorm(1, 3, 0.1), 3),
        coef13_psa = ifelse(psa_bool, rnorm(1, 0.8, 0.05), 0.8),
        coef14_psa = ifelse(psa_bool, rnorm(1, 0.5, 0.05), 0.5),
        coef15_psa = ifelse(psa_bool, rnorm(1, 2.3, 0.1), 2.3),
        coef16_psa = ifelse(psa_bool, log(rnorm(1, 0.08, 0.005)), log(0.08)),
        coef2_psa = ifelse(psa_bool, log(rnorm(1, 0.2, 0.01)), log(0.2)),
        hr_psa = ifelse(psa_bool, exp(rnorm(1, log(1.2), 0.05)), 1.2))))
  common_pt_inputs <- add_item(input = {
    sex_pt <- ifelse(rbinom(1, 1, p = 0.01), "male", "female")
    nat.os.s <- rcond_gompertz(1, shape = if (sex_pt == "male") {0.102} else {0.115},
                               rate = if (sex_pt == "male") {0.000016} else {0.0000041},
                               lower_bound = 50)
    fl.remission <- rbinom(1, 1, 0.8)
  })
  unique_pt_inputs <- add_item(input = {
    fl.idfs.ontx <- 1
    fl.idfs <- 1
    fl.mbcs.ontx <- 1
    fl.mbcs.progression.mbc <- 1
    fl.tx.beva <- 1
    fl.mbcs <- 0
    fl.mbcs_2ndline <- 0
    fl.recurrence <- 0
    q_default <- if (fl.idfs == 1) {
      util.idfs.ontx * fl.idfs.ontx + (1 - fl.idfs.ontx) * (1 - fl.idfs.ontx)
    } else if (fl.idfs == 0 & fl.mbcs == 0) {
      util.remission * fl.remission + fl.recurrence * util.recurrence
    } else if (fl.mbcs == 1) {
      util.mbc.progression.mbc * fl.mbcs.progression.mbc +
        (1 - fl.mbcs.progression.mbc) * util.mbc.pps
    }
    c_default <- if (arm == "noint") {
      cost.idfs.txnoint * fl.idfs.ontx + cost.idfs
    } else {
      (cost.idfs.tx) * fl.idfs.ontx + cost.tx.beva * fl.tx.beva + cost.idfs
    }
    c_ae <- 0
    rnd_stream_ae <- random_stream(100)
    rnd_stream_mbc <- random_stream(100)
  })
  init_event_list <- add_tte(
    arm = "int", evts = c("start", "ttot", "ttot.beva", "progression.mbc", "os", "idfs",
                          "ttot.early", "remission", "recurrence", "start.early.mbc", "ae",
                          "2ndline_mbc"),
    other_inp = c("os.early", "os.mbc"), input = {
      start <- 0
      idfs <- draw_tte(1, 'lnorm', coef1 = coef11_psa, coef2 = coef2_psa)
      ttot.early <- min(draw_tte(1, 'lnorm', coef1 = coef11_psa, coef2 = coef2_psa), idfs)
      ttot.beva <- draw_tte(1, 'lnorm', coef1 = coef11_psa, coef2 = coef2_psa)
      os.early <- draw_tte(1, 'lnorm', coef1 = coef12_psa, coef2 = coef2_psa)
      if (fl.remission) {
        recurrence <- idfs + draw_tte(1, 'lnorm', coef1 = coef11_psa, coef2 = coef2_psa)
        remission <- idfs
        if (min(os.early, nat.os.s) > recurrence) {
          os.mbc <- draw_tte(1, 'lnorm', coef1 = coef13_psa, coef2 = coef2_psa) + idfs + recurrence
          progression.mbc <- draw_tte(1, 'lnorm', coef1 = coef14_psa, coef2 = coef2_psa) + idfs +
            recurrence
          ttot <- draw_tte(1, 'lnorm', coef1 = coef14_psa, coef2 = coef2_psa) + idfs + recurrence
        }
      } else {
        start.early.mbc <- draw_tte(1, 'lnorm', coef1 = coef15_psa, coef2 = coef2_psa)
        idfs <- ifelse(start.early.mbc < idfs, start.early.mbc, idfs)
        ttot.early <- min(ifelse(start.early.mbc < idfs, start.early.mbc, idfs), ttot.early)
        os.mbc <- draw_tte(1, 'lnorm', coef1 = coef13_psa, coef2 = coef2_psa) + start.early.mbc
        progression.mbc <- draw_tte(1, 'lnorm', coef1 = coef14_psa, coef2 = coef2_psa) +
          start.early.mbc
        ttot <- draw_tte(1, 'lnorm', coef1 = coef14_psa, coef2 = coef2_psa) + start.early.mbc
      }
      os <- min(os.mbc, os.early, nat.os.s)
    }) |>
    add_tte(arm = "noint", evts = c("start", "ttot", "ttot.beva", "progression.mbc", "os",
                                    "idfs", "ttot.early", "remission", "recurrence",
                                    "start.early.mbc"),
            other_inp = c("os.early", "os.mbc"), input = {
      start <- 0
      idfs <- draw_tte(1, 'lnorm', coef1 = coef11_psa, coef2 = coef2_psa, beta_tx = hr_psa)
      ttot.early <- min(draw_tte(1, 'lnorm', coef1 = coef11_psa, coef2 = coef2_psa,
                                 beta_tx = hr_psa), idfs)
      os.early <- draw_tte(1, 'lnorm', coef1 = coef12_psa, coef2 = coef2_psa, beta_tx = hr_psa)
      if (fl.remission) {
        recurrence <- idfs + draw_tte(1, 'lnorm', coef1 = coef11_psa, coef2 = coef2_psa)
        remission <- idfs
        if (min(os.early, nat.os.s) > recurrence) {
          os.mbc <- draw_tte(1, 'lnorm', coef1 = coef13_psa, coef2 = coef2_psa) + idfs + recurrence
          progression.mbc <- draw_tte(1, 'lnorm', coef1 = coef14_psa, coef2 = coef2_psa) + idfs +
            recurrence
          ttot <- draw_tte(1, 'lnorm', coef1 = coef14_psa, coef2 = coef2_psa) + idfs + recurrence
        }
      } else {
        start.early.mbc <- draw_tte(1, 'lnorm', coef1 = coef15_psa, coef2 = coef2_psa)
        idfs <- ifelse(start.early.mbc < idfs, start.early.mbc, idfs)
        ttot.early <- min(ifelse(start.early.mbc < idfs, start.early.mbc, idfs), ttot.early)
        os.mbc <- draw_tte(1, 'lnorm', coef1 = coef13_psa, coef2 = coef2_psa) + start.early.mbc
        progression.mbc <- draw_tte(1, 'lnorm', coef1 = coef14_psa, coef2 = coef2_psa) +
          start.early.mbc
        ttot <- draw_tte(1, 'lnorm', coef1 = coef14_psa, coef2 = coef2_psa) + start.early.mbc
      }
      os <- min(os.mbc, os.early, nat.os.s)
    })
  q_formula <- quote(if (fl.idfs == 1) {
    util.idfs.ontx * fl.idfs.ontx + (1 - fl.idfs.ontx) * (1 - fl.idfs.ontx)
  } else if (fl.idfs == 0 & fl.mbcs == 0) {
    util.remission * fl.remission + fl.recurrence * util.recurrence
  } else if (fl.mbcs == 1) {
    util.mbc.progression.mbc * fl.mbcs.progression.mbc +
      (1 - fl.mbcs.progression.mbc) * util.mbc.pps
  })
  c_mbc <- quote(cost.mbc.tx * fl.mbcs.ontx + cost.mbc.progression.mbc * fl.mbcs.progression.mbc +
                   cost.mbc.pps * (1 - fl.mbcs.progression.mbc) + cost.2ndline * fl.mbcs_2ndline)
  c_idfs <- quote(if (arm == "noint") {
    cost.idfs.txnoint * fl.idfs.ontx + cost.idfs
  } else {
    (cost.idfs.tx) * fl.idfs.ontx + cost.tx.beva * fl.tx.beva + cost.idfs
  })
  # The reactions as the article writes them, with its repeated formulas
  # written into each reaction.
  evt_react_list <- eval(bquote(
    add_reactevt(name_evt = "start", input = {}) |>
      add_reactevt(name_evt = "ttot", input = {
        q_default <- .(q_formula)
        c_default <- .(c_mbc)
        fl.mbcs.ontx <- 0
      }) |>
      add_reactevt(name_evt = "ttot.beva", input = {
        q_default <- .(q_formula)
        c_default <- .(c_mbc)
        fl.tx.beva <- 0
      }) |>
      add_reactevt(name_evt = "progression.mbc", input = {
        q_default <- .(q_formula)
        c_default <- .(c_mbc)
        fl.mbcs.progression.mbc <- 0
        fl.mbcs_2ndline <- 1
        new_event(c("2ndline_mbc" = curtime + qexp(rnd_stream_mbc$draw_n(), 0.08) / 12))
      }) |>
      add_reactevt(name_evt = "idfs", input = {
        q_default = .(q_formula)
        c_default <- .(c_idfs)
        fl.idfs <- 0
      }) |>
      add_reactevt(name_evt = "ttot.early", input = {
        q_default <- .(q_formula)
        c_default <- .(c_idfs)
        fl.idfs.ontx <- 0
        fl.tx.beva <- 0
        n_ae <- qpois(rnd_stream_ae$draw_n(), lambda = 0.25 * (curtime - prevtime))
        if (n_ae > 0) {
          new_event(c("ae" = curtime + 0.0001))
          n_ae <- n_ae - 1
        }
      }) |>
      add_reactevt(name_evt = "remission", input = {
        q_default <- .(q_formula)
        c_default <- cost.recurrence * fl.recurrence
        fl.remission <- 1
      }) |>
      add_reactevt(name_evt = "recurrence", input = {
        q_default <- .(q_formula)
        c_default <- cost.recurrence * fl.recurrence
        fl.recurrence <- 1
        fl.remission <- 0
        fl.mbcs <- 1
        fl.mbcs.progression.mbc <- 1
      }) |>
      add_reactevt(name_evt = "start.early.mbc", input = {
        q_default <- .(q_formula)
        c_default <- cost.recurrence * fl.recurrence
        fl.mbcs <- 1
        fl.mbcs.progression.mbc <- 1
      }) |>
      add_reactevt(name_evt = "2ndline_mbc", input = {
        q_default <- .(q_formula)
        c_default <- .(c_mbc)
        fl.mbcs_2ndline <- 0
        n_ae <- qpois(rnd_stream_ae$draw_n(), lambda = 0.25 * (curtime - prevtime))
        if (n_ae > 0) {
          new_event(c("ae" = curtime + 0.0001))
          n_ae <- n_ae - 1
        }
      }) |>
      add_reactevt(name_evt = "ae", input = {
        if (n_ae > 0) {
          new_event(c("ae" = curtime))
          n_ae <- n_ae - 1
        }
        q_default = .(q_formula)
        c_default <- .(c_mbc)
        c_ae <- cost.ae
        modify_event(c("os" = max(get_event("os") - 0.125, curtime + 0.0001)))
      }) |>
      add_reactevt(name_evt = "os", input = {
        q_default <- .(q_formula)
        c_default <- .(c_mbc)
        fl.tx.beva <- 0
        fl.mbcs.ontx <- 0
        fl.idfs <- 0
        fl.mbcs <- 0
        curtime <- Inf
      })))
  res <- NULL
  utils::capture.output(res <- suppressMessages(run_sim(
    npats = n_patients, n_sim = n_runs, psa_bool = draw_inputs, arm_list = c("int", "noint"),
    common_all_inputs = common_all_inputs, common_pt_inputs = common_pt_inputs,
    unique_pt_inputs = unique_pt_inputs, init_event_list = init_event_list,
    evt_react_list = evt_react_list, util_ongoing_list = "q_default",
    cost_ongoing_list = "c_default", cost_instant_list = "c_ae", ipd = FALSE)),
    type = "message")
  res
}


# WARDEN's article on the colon cancer model of Degeling et al. (2025)
# (example_colon_degeling) as its code writes it, run by WARDEN: the "one to
# one conversion" (`reworked = FALSE`) or the model rethought with costs
# counted per cycle (`reworked = TRUE`), whose inputs are drawn in each of
# `n_runs` simulations when `draw_inputs` (the article's probabilistic case,
# which runs the reworked model). The survival models' values and the
# article's functions are written into the code, as run_sim() evaluates its
# inputs where it cannot see this function's variables. Returns run_sim()'s
# results.
pex_colon_vignette <- function(n_patients = 5000L, reworked = FALSE, n_runs = 1L,
                               draw_inputs = FALSE) {
  qllogiscure <- function(q1 = 0.5, q2 = 0.5, cure, shape, scale) {
    ifelse(q1 < cure, Inf, flexsurv::qllogis(q2, shape = shape, scale = scale))
  }
  thetaToProb <- function(x) unname(exp(x) / (1 + exp(x)))
  fit_ttr <- c(theta = -0.0472608287028634, shape = 0.576484788040251,
               scale = 0.324136683094238, `rxLev+5FU` = 0.694601105199585,
               node4 = -1.24890939590147, `scale(rxLev+5FU)` = 0.136581185984944,
               `scale(node4)` = -0.560501256173105)
  cov_ttr <- matrix(c(
    0.0196583147504792, 0.00156218752250396, -0.00257474768797604, -0.016302156542927,
    -0.0100195566305646, 0.00134971798565362, 0.00170701620954217, 0.00156218752250396,
    0.00365083117648361, -0.00128500487043069, -0.000244113496363589, 2.02965101911069e-05,
    -0.000143663350415706, 0.000680998903126475, -0.00257474768797604, -0.00128500487043069,
    0.0092867442776243, 0.00151695259640943, 0.00133526552969664, -0.00625680296067579,
    -0.00661478811857714, -0.016302156542927, -0.000244113496363589, 0.00151695259640943,
    0.0338463064763289, -0.0025154671522777, -0.00322763710020272, -9.12647224737586e-05,
    -0.0100195566305646, 2.02965101911069e-05, 0.00133526552969664, -0.0025154671522777,
    0.0454732545912484, 0.00012107663391756, -0.00307943086438432, 0.00134971798565362,
    -0.000143663350415706, -0.00625680296067579, -0.00322763710020272, 0.00012107663391756,
    0.0148872736561986, 0.000478467611046574, 0.00170701620954217, 0.000680998903126475,
    -0.00661478811857714, -9.12647224737586e-05, -0.00307943086438432, 0.000478467611046574,
    0.0149353581264385), 7L, dimnames = list(names(fit_ttr), names(fit_ttr)))
  fit_ttd <- c(shape = 0.395445104521237, scale = 0.00930823299238263,
               `rxLev+5FU` = -0.218814899889124, `shape(rxLev+5FU)` = -0.0250598251068813)
  cov_ttd <- matrix(c(
    0.00464605840970939, -0.000117142438483793, 0.000117142438483891, -0.00464605840970939,
    -0.000117142438483793, 0.00796369089713632, -0.00796369089713637, 0.000117142438483782,
    0.000117142438483891, -0.00796369089713637, 0.0198528324519912, 0.000147891836828856,
    -0.00464605840970939, 0.000117142438483782, 0.000147891836828856, 0.0112399289334457),
    4L, dimnames = list(names(fit_ttd), names(fit_ttd)))
  fixed <- quote({
    drc <- 0.04
    drq <- 0.015
    p_highrisk <- 0.6
    d_BS_shape <- 0.100559042221505
    d_BS_rate <- 0.00665743407339234
    c_adjuvant_cycle_1 <- 5000
    c_adjuvant_cycle_2 <- 15000
    t_adjuvant_cycle <- 3/52
    n_max_adjuvant_cycles <- 10
    c_monitor <- 1000
    t_monitor_cycle <- 1
    n_max_monitor_cycles <- 5
  })
  if (draw_inputs) {
    common_all_inputs <- eval(bquote(
      add_item(input = .(fixed)) |>
        input_block(
          base = .(list(fit_ttr, 0.7, 0.2, 0.4, 2000, 0.1, 0.8, fit_ttd, 40000, 0.6)),
          psa = pick_psa(
            .(list("mvrnorm", "rlnorm", "rbeta", "rbeta", "rgamma", "rlnorm", "rlnorm",
                   "mvrnorm", "rgamma", "rlnorm")),
            .(as.list(rep(1, 10))),
            .(list(fit_ttr, -0.35738872, 0.1 * 500, 0.2 * 500, 10000, -2.30756026,
                   -0.2237682, fit_ttd, 200000, -0.51165826)),
            .(list(cov_ttr, 0.03778296, (1 - 0.1) * 500, (1 - 0.2) * 500, 5, 0.09975135,
                   0.0353443, cov_ttd, 5, 0.04080783))),
          sens = NULL,
          names_out = .(list("m_TTR", "u_adjuvant", "p_tox_1", "p_tox_2", "c_tox", "u_dis_tox",
                             "u_diseasefree", "m_TTD", "c_advanced", "u_advanced")),
          sens_indicators = rep(1, 10), psa_indicators = .(as.list(rep(1, 10))),
          indicator_sens_binary = TRUE) |>
        add_item(input = {
          d_TTR_cure_1_low <- .(thetaToProb)(m_TTR["theta"])
          d_TTR_cure_1_high <- .(thetaToProb)(m_TTR["theta"] + m_TTR["node4"])
          d_TTR_cure_2_low <- .(thetaToProb)(m_TTR["theta"] + m_TTR["rxLev+5FU"])
          d_TTR_cure_2_high <- .(thetaToProb)(m_TTR["theta"] + m_TTR["rxLev+5FU"] +
                                                m_TTR["node4"])
          d_TTR_shape_1_low <- exp(m_TTR["shape"])
          d_TTR_shape_1_high <- exp(m_TTR["shape"])
          d_TTR_shape_2_low <- exp(m_TTR["shape"])
          d_TTR_shape_2_high <- exp(m_TTR["shape"])
          d_TTR_scale_1_low <- exp(m_TTR["scale"])
          d_TTR_scale_1_high <- exp(m_TTR["scale"] + m_TTR["scale(node4)"])
          d_TTR_scale_2_low <- exp(m_TTR["scale"] + m_TTR["scale(rxLev+5FU)"])
          d_TTR_scale_2_high <- exp(m_TTR["scale"] + m_TTR["scale(rxLev+5FU)"] +
                                      m_TTR["scale(node4)"])
          d_TTD_shape_1 <- exp(m_TTD["shape"])
          d_TTD_shape_2 <- exp(m_TTD["shape"] + m_TTD["shape(rxLev+5FU)"])
          d_TTD_scale_1 <- exp(m_TTD["scale"])
          d_TTD_scale_2 <- exp(m_TTD["scale"] + m_TTD["rxLev+5FU"])
        })))
  } else {
    common_all_inputs <- eval(bquote(add_item(input = .(fixed)) |> add_item(input = {
      d_TTR_cure_1_low <- 0.488186991523229
      d_TTR_cure_1_high <- 0.214810267441731
      d_TTR_cure_2_low <- 0.65641085001312
      d_TTR_cure_2_high <- 0.353984786085761
      d_TTR_shape_1_low <- 1.77977114896326
      d_TTR_shape_1_high <- 1.77977114896326
      d_TTR_shape_2_low <- 1.77977114896326
      d_TTR_shape_2_high <- 1.77977114896326
      d_TTR_scale_1_low <- 1.38283630454774
      d_TTR_scale_1_high <- 0.789492793640768
      d_TTR_scale_2_low <- 1.58521155099032
      d_TTR_scale_2_high <- 0.905033438728147
      u_adjuvant <- 0.70
      p_tox_1 <- 0.20
      p_tox_2 <- 0.40
      c_tox <- 2000
      u_dis_tox <- 0.10
      u_diseasefree <- 0.80
      d_TTD_shape_1 <- 1.485045044099
      d_TTD_shape_2 <- 1.44829250447263
      d_TTD_scale_1 <- 1.00935168932233
      d_TTD_scale_2 <- 0.810984232666931
      c_advanced <- 40000
      u_advanced <- 0.60
    })))
  }
  common_pt_inputs <- add_item(input = {
    HighRisk <- as.integer(runif(1) < p_highrisk)
    random_adv <- runif(1)
    random_tox <- runif(10)
    random_cure1 <- runif(1)
    random_cure2 <- runif(1)
  })
  ttr <- bquote(
    if (arm == "one" & HighRisk == 0) {
      advanced <- .(qllogiscure)(q1 = random_cure1, q2 = random_cure2,
                                 cure = d_TTR_cure_1_low, shape = d_TTR_shape_1_low,
                                 scale = d_TTR_scale_1_low)
    } else if (arm == "one" & HighRisk == 1) {
      advanced <- .(qllogiscure)(q1 = random_cure1, q2 = random_cure2,
                                 cure = d_TTR_cure_1_high, shape = d_TTR_shape_1_high,
                                 scale = d_TTR_scale_1_high)
    } else if (arm == "two" & HighRisk == 0) {
      advanced <- .(qllogiscure)(q1 = random_cure1, q2 = random_cure2,
                                 cure = d_TTR_cure_2_low, shape = d_TTR_shape_2_low,
                                 scale = d_TTR_scale_2_low)
    } else if (arm == "two" & HighRisk == 1) {
      advanced <- .(qllogiscure)(q1 = random_cure1, q2 = random_cure2,
                                 cure = d_TTR_cure_2_high, shape = d_TTR_shape_2_high,
                                 scale = d_TTR_scale_2_high)
    })
  ttd <- quote({
    if (arm == "one") {
      TTD <- flexsurv::qllogis(random_adv, shape = d_TTD_shape_1, scale = d_TTD_scale_1)
    } else if (arm == "two") {
      TTD <- flexsurv::qllogis(random_adv, shape = d_TTD_shape_2, scale = d_TTD_scale_2)
    }
    final_TTD <- TTD + curtime
    if (get_event("death") > final_TTD) {
      modify_event(c(death = final_TTD))
    }
  })
  if (!reworked) {
    unique_pt_inputs <- add_item(input = {
      AdjuvantCycles <- 0
      MonitorCycles <- 0
      Toxicities <- 0
      n_tox <- 0
      q_total <- u_adjuvant
      p_toxicity <- if (arm == "one") {p_tox_1} else {p_tox_2}
      c_adjuvant_cycle <- if (arm == "one") {c_adjuvant_cycle_1} else {c_adjuvant_cycle_2}
    })
    init_event_list <- eval(bquote(
      add_tte(arm = c("one", "two"), evts = c("trt_cycle", "monitor_cycle", "advanced", "death"),
              other_inp = "fl_adv", input = {
        trt_cycle <- 0
        monitor_cycle <- t_monitor_cycle
        death <- rgompertz(n = 1, shape = d_BS_shape, rate = d_BS_rate)
        .(ttr)
      })))
    evt_react_list <- eval(bquote(
      add_reactevt(name_evt = "trt_cycle", input = {
        AdjuvantCycles <- AdjuvantCycles + 1
        Toxicities <- if (random_tox[AdjuvantCycles] < p_toxicity) {1} else {0}
        n_tox <- n_tox + Toxicities
        cost_adj <- c_adjuvant_cycle + Toxicities * c_tox
        q_total <- u_adjuvant - Toxicities * u_dis_tox
        if (AdjuvantCycles < n_max_adjuvant_cycles) {
          new_event(c(trt_cycle = t_adjuvant_cycle + curtime))
        } else {
          modify_event(c(monitor_cycle = t_adjuvant_cycle + curtime))
        }
      }) |>
        add_reactevt(name_evt = "monitor_cycle", input = {
          MonitorCycles <- MonitorCycles + 1
          cost_monitor <- c_monitor
          q_total <- u_diseasefree
          if (MonitorCycles < n_max_monitor_cycles) {
            new_event(c(monitor_cycle = curtime + t_monitor_cycle))
          }
        }) |>
        add_reactevt(name_evt = "advanced", input = {
          modify_event(c(trt_cycle = Inf, monitor_cycle = Inf))
          .(ttd)
          q_total <- u_advanced
          cost_advanced <- c_advanced
        }) |>
        add_reactevt(name_evt = "death", input = {
          curtime <- Inf
        })))
    cost_instant <- c("cost_adj", "cost_monitor", "cost_advanced")
    cost_cycle <- NULL
  } else {
    unique_pt_inputs <- add_item(input = {
      n_tox <- 0
      q_total <- u_adjuvant
      p_toxicity <- if (arm == "one") {p_tox_1} else {p_tox_2}
      cost_tox <- 0
      cost_monitor <- 0
      cost_adj <- 0
      cost_tox_cycle_l <- t_adjuvant_cycle
      cost_tox_cycle_starttime <- 0
      cost_tox_max_cycles <- n_max_adjuvant_cycles
      cost_adj_cycle_l <- t_adjuvant_cycle
      cost_adj_cycle_starttime <- 0
      cost_adj_max_cycles <- n_max_adjuvant_cycles
      cost_monitor_cycle_l <- t_monitor_cycle
      cost_monitor_cycle_starttime <- t_monitor_cycle
      cost_monitor_max_cycles <- n_max_monitor_cycles
      c_adjuvant_cycle <- if (arm == "one") {c_adjuvant_cycle_1} else {c_adjuvant_cycle_2}
    })
    init_event_list <- eval(bquote(
      add_tte(arm = c("one", "two"), evts = c("start", "monitoring", "advanced", "death"),
              input = {
        start <- 0
        death <- rgompertz(n = 1, shape = d_BS_shape, rate = d_BS_rate)
        .(ttr)
        monitoring <- if (t_adjuvant_cycle * (n_max_adjuvant_cycles + 1) > min(death, advanced)) {
          Inf
        } else {
          t_adjuvant_cycle * (n_max_adjuvant_cycles + 1)
        }
      })))
    evt_react_list <- eval(bquote(
      add_reactevt(name_evt = "start", input = {
        n_cycles_tobedone <- min(10, next_event()$event_time %/% t_adjuvant_cycle)
        n_tox <- ifelse(n_cycles_tobedone == 0, 0,
                        sum(random_tox[1:n_cycles_tobedone] < p_toxicity))
        prop_tox <- n_tox / (n_cycles_tobedone)
        prop_tox <- if (is.na(prop_tox)) {0} else {prop_tox}
        cost_tox <- prop_tox * c_tox
        cost_adj <- c_adjuvant_cycle
        q_total <- u_adjuvant - prop_tox * u_dis_tox
      }) |>
        add_reactevt(name_evt = "monitoring", input = {
          cost_adj <- 0
          cost_tox <- 0
          cost_monitor <- c_monitor
          cost_monitor_cycle_starttime <- curtime
          q_total <- u_diseasefree
        }) |>
        add_reactevt(name_evt = "advanced", input = {
          cost_adj <- 0
          cost_tox <- 0
          cost_monitor <- 0
          .(ttd)
          cost_advanced <- c_advanced
          q_total <- u_advanced
        }) |>
        add_reactevt(name_evt = "death", input = {
          curtime <- Inf
        })))
    cost_instant <- "cost_advanced"
    cost_cycle <- c("cost_tox", "cost_adj", "cost_monitor")
  }
  res <- NULL
  utils::capture.output(res <- suppressMessages(run_sim(
    npats = n_patients, n_sim = n_runs, psa_bool = draw_inputs, arm_list = c("one", "two"),
    common_all_inputs = common_all_inputs, common_pt_inputs = common_pt_inputs,
    unique_pt_inputs = unique_pt_inputs, init_event_list = init_event_list,
    evt_react_list = evt_react_list, util_ongoing_list = "q_total",
    cost_instant_list = cost_instant, cost_cycle_list = cost_cycle, ipd = 2,
    input_out = "n_tox")), type = "message")
  res
}

# WARDEN's article "Example for a Resource Constrained Sick-Sicker-Dead
# model" (example_ssd_constrained) as its code writes it, run by WARDEN: the
# base case with `beds` beds, constrained or not; with `one_way = TRUE` its
# one-way analysis (input_block(), the seeds sample(1:1000, 1000), 1,000
# beds and no discount rates of its own); with `n_runs` runs its repeated
# runs ("simple PSA", psa_bool = TRUE with fixed inputs). The values are
# written into the code, which run_sim() evaluates where this function's
# variables cannot be seen. Returns WARDEN's results.
pex_constrained_vignette <- function(n_patients = 1000L, beds = 650L, constrained = TRUE,
                                     one_way = FALSE, n_runs = 1L) {
  outputs <- c("beds_free", "beds_util", "beds_n_using", "had_to_queue", "time_in_queue",
               "value_accum")
  if (one_way) {
    list_par <- list(
      parameter_name = list("util.sick", "util.sicker", "cost.sick", "cost.sicker", "cost.int",
                            "coef_noint", "HR_int"),
      base_value = list(0.8, 0.5, 3000, 7000, 1000, log(0.2), 0.8),
      DSA_min = list(0.6, 0.3, 1000, 5000, 800, log(0.1), 0.5),
      DSA_max = list(0.9, 0.7, 5000, 9000, 2000, log(0.4), 0.9),
      PSA_dist = list("rnorm", "rbeta_mse", "rgamma_mse", "rgamma_mse", "rgamma_mse", "rnorm",
                      "rlnorm"),
      a = list(0.8, 0.5, 3000, 7000, 1000, log(0.2), log(0.8)),
      b = lapply(list(0.8, 0.5, 3000, 7000, 1000, log(0.2), log(0.8)), function(x) abs(x / 5)),
      scenario_1 = list(0.6, 0.3, 1000, 5000, 800, log(0.1), 0.5),
      scenario_2 = list(0.9, 0.7, 5000, 9000, 2000, log(0.4), 0.9))
    common_all_inputs <- eval(bquote(
      input_block(base = .(list_par[["base_value"]]),
                  psa = pick_psa(.(list_par[["PSA_dist"]]), .(rep(1, 7)), .(list_par[["a"]]),
                                 .(list_par[["b"]])),
                  sens = .(list_par), names_out = .(list_par[["parameter_name"]]),
                  dsa_names = c("DSA_min", "DSA_max")) |>
        add_item(input = {
          random_seed_sicker_i = sample(1:1000, 1000, replace = FALSE)
          beds <- resource_discrete(.(beds))
          beds_free <- beds$n_free()
          shared_accumulator <- shared_input(0)
          value_accum <- shared_accumulator$value()
        })))
    outputs <- unlist(list_par[["parameter_name"]])
  } else {
    common_all_inputs <- eval(bquote(add_item(input = {
      util.sick <- 0.8
      util.sicker <- 0.5
      cost.sick <- 3000
      cost.sicker <- 7000
      cost.int <- 1000
      coef_noint <- log(0.2)
      HR_int <- 0.8
      drc <- 0.035
      drq <- 0.035
      random_seed_sicker_i <- sample.int(100000, npats, replace = FALSE)
      beds <- resource_discrete(.(beds))
      beds_free <- beds$n_free()
      shared_accumulator <- shared_input(0)
      value_accum <- shared_accumulator$value()
    })))
  }
  common_pt_inputs <- add_item(death = max(0.0000001, rnorm(n = 1, mean = 12, sd = 3)))
  unique_pt_inputs <- add_item(fl.sick = 1, q_default = util.sick,
                               c_default = cost.sick + if (arm == "int") {cost.int} else {0},
                               had_to_queue = 0, time_in_queue = NA, beds_util = 0,
                               beds_n_using = 0L)
  init_event_list <- add_tte(arm = c("noint", "int"), evts = c("sick", "sicker", "death"),
                             input = {
    sick <- 0
    sicker <- draw_tte(1, dist = "exp", coef1 = coef_noint,
                       beta_tx = ifelse(arm == "int", HR_int, 1),
                       seed = random_seed_sicker_i[i])
  })
  evt_react_list <- add_reactevt(name_evt = "sick", input = {
    value_accum <- shared_incr(shared_accumulator, 1)
    beds_free <- beds$n_free()
    beds_util <- beds$utilization()
    beds_n_using <- beds$n_using()
  }) |>
    add_reactevt(name_evt = "sicker", input = {
      acquired <- seize(beds)
      beds_free <- beds$n_free()
      beds_util <- beds$utilization()
      beds_n_using <- beds$n_using()
      if (!acquired) {
        modify_event(c(death = max(curtime, get_event("death") * 0.8)))
      }
      had_to_queue <- beds$had_to_queue()
      q_default <- util.sicker
      c_default <- cost.sicker + if (arm == "int") {cost.int} else {0}
      fl.sick <- 0
    }) |>
    add_reactevt(name_evt = "death", input = {
      time_in_queue <- beds$queue_wait_time_current()
      release(beds, resume_event = "sicker")
      beds_free <- beds$n_free()
      beds_util <- beds$utilization()
      beds_n_using <- beds$n_using()
      q_default <- 0
      c_default <- 0
      curtime <- Inf
    })
  res <- NULL
  utils::capture.output(res <- suppressMessages(run_sim(
    npats = n_patients, n_sim = n_runs, psa_bool = n_runs > 1L, arm_list = c("int", "noint"),
    common_all_inputs = common_all_inputs, common_pt_inputs = common_pt_inputs,
    unique_pt_inputs = unique_pt_inputs, init_event_list = init_event_list,
    evt_react_list = evt_react_list, util_ongoing_list = "q_default",
    cost_ongoing_list = "c_default", sensitivity_bool = one_way, constrained = constrained,
    ipd = 1, input_out = outputs)), type = "message")
  res
}

# WARDEN's article on the Scottish cardiovascular disease model of Lin and
# Briggs (example_ScotCVD_LinBriggs) as its code writes it, run by WARDEN
# with `n_patients` patients and the seed `seed` (the article sets none). The
# sheets of the workbook data/CVDparameters.xlsx that the base case uses,
# which the article reads with readxl, are written in as data frames; its
# PSA's covariance matrices (the PSA is not run) and the time-spline table
# coef_c2 (whose only use, a value nothing reads, is left out) are not. The
# values and the article's functions are written into the code, as run_sim()
# evaluates its inputs where it cannot see this function's variables, and
# flexsurv's qgompertz() is called as flexsurv::qgompertz(), as the article
# attaches flexsurv. Returns run_sim()'s results.
pex_scotcvd_vignette <- function(n_patients = 300L, seed = 1L) {
  list_age <- list(mean = 60, sd = 0, dist = "rnorm")
  list_SIMD <- list(mean = 60.8, sd = 15, min = 0, max = 100, dist = "rbeta")
  list_Diabetes <- list(prop = 0, label = c("yes", "no"))
  list_FH <- list(prop = 0, label = c("yes", "no"))
  list_CPD <- list(mean = 20, sd = 0, dist = "rgamma")
  list_SBP <- list(mean = 160, sd = 0, dist = "rnorm")
  list_TC <- list(mean = 7, sd = 0, dist = "rnorm")
  list_HDL <- list(mean = 1, sd = 0, dist = "rnorm")
  list_sex <- list(prop = 0.5, label = c("male", "female"))
  tm <- 100
  disc <- 0.035
  list_coef <- list(
    first_event_coef_m = data.frame(
      covariate = c("age", "SIMD", "Diabetes", "FH", "CPD", "SBP", "TC", "HDL", "constant",
        "gamma"),
      first_event_nonfatal_CHD = c(0.044742, 0.00399, 0.653359, 0.408217, 0.017607, 0.007829,
        0.255312, -0.760256, -9.53868, 0.056994),
      first_event_nonfatal_CBVD = c(0.065784, 0.009411, 1.16814, -0.020986, 0.023883, 0.011723,
        0.082813, -0.124689, -12.5053, 0.090781),
      first_event_CVD_death = c(0.09289, 0.006496, 0.863361, 0.164557, 0.031373, 0.015237, 0.119761,
        -0.142656, -14.1282, 0.079236),
      first_event_nonCVD_death = c(0.093736, 0.009401, 0.335162, -0.014703, 0.030549, -0.001413,
        -0.051293, 0.383977, -11.2172, 0.080958)
    ),
    first_event_coef_f = data.frame(
      covariate = c("age", "SIMD", "Diabetes", "FH", "CPD", "SBP", "TC", "HDL", "constant",
        "gamma"),
      first_event_nonfatal_CHD = c(0.057795, 0.008739, 0.725301, 0.516025, 0.020681, 0.006176,
        0.188186, -0.746083, -10.5161, 0.082805),
      first_event_nonfatal_CBVD = c(0.079798, 0.013088, 1.10054, 0.355871, 0.026831, 0.013759,
        -0.051146, -0.346173, -13.0099, 0.095782),
      first_event_CVD_death = c(0.101529, 0.004272, 1.14408, 0.239017, 0.047972, 0.01752, 0.056701,
        -0.173661, -15.4235, 0.098986),
      first_event_nonCVD_death = c(0.090707, 0.007325, -0.037059, -0.017616, 0.038126, 0.002758,
        -0.07641, -0.045429, -11.2565, 0.088635)
    ),
    post_event_coef_m = data.frame(
      covariate = c("age", "SIMD", "FH", "constant", "gamma"),
      post_CHD = c(0.0772945, 0.0131197, -0.0354109, -8.597251, 0.0380706),
      post_CBVD = c(0.0674115, 0.008953, 0.0611215, -7.447388, 0.0235963)
    ),
    post_event_coef_f = data.frame(
      covariate = c("age", "SIMD", "FH", "constant", "gamma"),
      post_CHD = c(0.074116, 0.0073312, -0.2847609, -8.359882, 0.040757),
      post_CBVD = c(0.0704732, 0.0001858, 0.1808279, -7.667851, 0.0362838)
    ),
    coef_c1_m = data.frame(
      covariate = c("C_ti1", "C_ti2", "age", "SIMD", "FH", "constant"),
      C_preCHD = c(18.627406, 115.0468, 22.693796, 5.2320951, 93.835955, -1120.6956),
      C_preCBVD = c(5.5068126, 156.61397, 17.32356, 6.5976234, -161.86878, -832.7672),
      C_postCHD = c(-552.64119, 654.93561, 84.629444, 14.198271, 239.79585, -1024.1191),
      C_postCBVD = c(-679.96711, 787.70715, 112.58168, 6.7996035, -102.17473, -1835.7659),
      C_fatalCVD = c(26.116219, 114.64262, 27.693136, 3.8250675, 67.394143, -1345.1637),
      C_fatalnoncvd = c(42.113903, 237.23667, 24.739604, 4.7231943, 116.93254, -1029.3893)
    ),
    coef_c1_f = data.frame(
      covariate = c("C_ti1", "C_ti2", "age", "SIMD", "FH", "constant"),
      C_preCHD = c(-7.3, 172.2, 0.5, 10.6, 337.8, -214.2),
      C_preCBVD = c(14.2, 121.8, 26.3, 8.4, 22.7, -1462),
      C_postCHD = c(-584.6, 745.4, 90.7, 13.6, -227.9, -1321),
      C_postCBVD = c(-542.3, 595.6, 97.1, 7.7, -93.9, -1251),
      C_fatalCVD = c(23.9, 144.7, 33.7, 5.5, 105.5, -1727),
      C_fatalnoncvd = c(59, 202.6, 16, 11.9, 47.7, -832)
    ),
    second_event_coef_m = data.frame(
      eqn = c("SecondaryCHD_CHD", "SecondaryCHD_CBVD", "SecondaryCBVD_CHD", "SecondaryCBVD_CBVD",
        "SecondaryHF_CHD", "SecondaryHF_CBVD", "SecondaryPAD_CHD", "SecondaryPAD_CBVD",
        "Secondaryotherheart_CHD", "Secondaryotherheart_CBVD"),
      dcat1 = c(-0.01928032, -0.06896297, -0.10121101, -0.03523927, -0.15234665, -0.12892097,
        -0.04916153, 0.01974419, -0.05955556, -0.0702725),
      dcat2 = c(0.07121139, 0.06267396, 0.09812906, 0.046435, 0.1604879, 0.15918962, 0.03377859,
        -0.10779994, 0.05005847, 0.07740001),
      age_firstev = c(0.01036036, -0.00336661, 0.00092959, 0.01009622, 0.01362383, 0.03939649,
        -0.00081472, 0.00143626, 0.00543584, 0.00401464),
      simd04 = c(0.0028496, -0.0023064, 0.00331921, 0.00300028, 0.00199, -0.0100198, 0.00182022,
        0.00722266, 0.00330901, 0.00222534),
      famhis = c(0.10600277, 0.14388551, -0.01146211, 0.01851453, 0.04431488, 0.35328144,
        -0.1362426, 0.02449751, 0.17390395, 0.05288455),
      X_cons = c(-2.012422, -1.505564, -2.08513, -2.109103, -2.626415, -4.696649, -2.137007,
        -2.744199, -2.186771, -1.923382)
    ),
    second_event_coef_f = data.frame(
      eqn = c("SecondaryCHD_CHD", "SecondaryCHD_CBVD", "SecondaryCBVD_CHD", "SecondaryCBVD_CBVD",
        "SecondaryHF_CHD", "SecondaryHF_CBVD", "SecondaryPAD_CHD", "SecondaryPAD_CBVD",
        "Secondaryotherheart_CHD", "Secondaryotherheart_CBVD"),
      dcat1 = c(-0.00061147, 0.20200927, -0.20246241, -0.04295445, -0.31336599, -0.53918103,
        -0.21311319, 0.03323371, -0.1048957, -0.13495518),
      dcat2 = c(0.10014915, -0.22786565, 0.07530524, 0.10490433, 0.35067831, 0.6511144, 0.28751846,
        -0.21160069, 0.05621586, 0.09522689),
      age_firstev = c(0.01891882, -0.00070906, 0.0193417, 0.04316034, 0.03958846, -0.00590291,
        0.04475639, -0.0314409, 0.02759997, 0.01381237),
      simd04 = c(0.00287538, 0.00906864, 0.01278973, 0.00202461, 0.00989296, 0.00212588, 0.00396874,
        8.204e-05, 0.00217964, -0.00175809),
      famhis = c(0.11246264, 0.16456469, -0.01972367, -0.07230394, -0.08957042, 0.10234901,
        -0.36714253, -0.89908341, -0.32366313, 0.65435277),
      X_cons = c(-3.900909, -5.143716, -5.485114, -5.181857, -5.994555, -3.170096, -7.263003,
        -2.861787, -4.674373, -4.169328)
    ),
    coef_u_m = data.frame(
      covariate = c("CHD", "stroke", "other", "PAD", "other"),
      Utility_decrement = c(0.0403, 0.0938, 0.0336, 0.0199, 0.0336)
    ),
    coef_u_f = data.frame(
      covariate = c("CHD", "stroke", "other", "PAD", "other"),
      Utility_decrement = c(0.0403, 0.0938, 0.0336, 0.0199, 0.0336)
    )
  )
  calib <- list(f1 = 0.96, multi_m = 0.99, multi_f = 1.05)
  j <- which(list_coef$first_event_coef_m$covariate == "constant")
  list_coef$first_event_coef_m[j, -1] <- list_coef$first_event_coef_m[j, -1] * calib$multi_m
  list_coef$first_event_coef_f[j, -1] <- list_coef$first_event_coef_f[j, -1] * calib$multi_f
  j <- which(list_coef$first_event_coef_m$covariate %in% c("TC", "HDL"))
  list_coef$first_event_coef_m[j, "first_event_nonCVD_death"] <- 0
  j <- which(list_coef$first_event_coef_m$covariate %in% "TC")
  list_coef$first_event_coef_f[j, c("first_event_nonfatal_CBVD", "first_event_nonCVD_death")] <- 0
  list_coef <- lapply(list_coef, function(x) x |> purrr::keep(is.numeric) |> as.matrix())
  list_u_norms <-
    list(
      u_norms_m = data.frame(
        age = c("<25", "25-34", "35-44", "45-54", "55-64", "65-74", ">74"),
        age_min = c(0, 25, 35, 45, 55, 65, 75),
        age_max = c(25, 35, 45, 55, 65, 75, Inf),
        Index = c(0, seq(
          from = 25, to = 75, by = 10
        )),
        utility = c(0.831, 0.823, 0.820, 0.806, 0.801, 0.788, 0.774)
      ),
      u_norms_f = data.frame(
        age = c("<25", "25-34", "35-44", "45-54", "55-64", "65-74", ">74"),
        age_min = c(0, 25, 35, 45, 55, 65, 75),
        age_max = c(25, 35, 45, 55, 65, 75, Inf),
        Index = c(0, seq(
          from = 25, to = 75, by = 10
        )),
        utility = c(0.809, 0.811, 0.802, 0.785, 0.787, 0.777, 0.721)
      )
    )
  list_coef <- append(list_coef, list_u_norms)
  nl_RCS <- list(
    nl_RCS_pre = list(
      male = list(
        knots = c(2, 7, 17),
        coef_a_1j = c(
          `(Intercept)` = -0.0355554000000008,
          C_ti1 = 0.0533331869047627,
          x2 = -0.0266666285714288,
          x3 = 0.00444444166666668
        ),
        coef_a_2j = c(
          `(Intercept)` = 2.25111027435915,
          C_ti1 = -0.926666325718771,
          x2 = 0.113333293706297,
          x3 = -0.002222220901321
        ),
        coef_a_3j = c(`(Intercept)` = -8.66666405454546,
                      C_ti1 = 0.999999754545455),
        r2_check = c(0.999999999999985, 0.999999999999987,
                     0.999999999999926)
      ),
      female = list(
        knots = c(2, 8, 17),
        coef_a_1j = c(
          `(Intercept)` = -0.0355553999999988,
          C_ti1 = 0.0533331869047611,
          x2 = -0.0266666285714284,
          x3 = 0.00444444166666666
        ),
        coef_a_2j = c(
          `(Intercept)` = 3.75704726107239,
          C_ti1 = -1.3688915683761,
          x2 = 0.151111334498837,
          x3 = -0.00296296891996898
        ),
        coef_a_3j = c(`(Intercept)` = -10.8,
                      C_ti1 = 1.2),
        r2_check = c(0.999999999999995, 0.999999999999996,
                     1)
      )
    ),
    nl_RCS_postCHD = list(
      male = list(
        knots = c(1, 6, 14),
        coef_a_1j = c(
          `(Intercept)` = -0.00591723333333363,
          C_ti1 = 0.0177515847883601,
          x2 = -0.0177515103174604,
          x3 = 0.00591716203703705
        ),
        coef_a_2j = c(
          `(Intercept)` = 2.07101078181822,
          C_ti1 = -1.02071181916788,
          x2 = 0.155325643795095,
          x3 = -0.00369823198653204
        ),
        coef_a_3j = c(`(Intercept)` = -8.07693209999999, C_ti1 = 1.15384662727273),
        r2_check = c(0.999999999999999, 0.999999999999992, 0.999999999999465)
      ),
      female = list(
        knots = c(1, 5, 12),
        coef_a_1j = c(
          `(Intercept)` = -0.00826453999999968,
          C_ti1 = 0.0247935047619046,
          x2 = -0.0247934285714285,
          x3 = 0.00826446666666666
        ),
        coef_a_2j = c(
          `(Intercept)` = 1.61511016623365,
          C_ti1 = -0.949231624530986,
          x2 = 0.170011662337658,
          x3 = -0.00472254343434329
        ),
        coef_a_3j = c(`(Intercept)` = -6.54546038181818,
                      C_ti1 = 1.09090950909091),
        r2_check = c(0.999999999999997, 0.999999999999993,
                     0.999999999999926)
      )
    ),
    nl_RCS_postCBVD = list(
      male = list(
        knots = c(1,
                  5, 12),
        coef_a_1j = c(
          `(Intercept)` = -0.00826453999999968,
          C_ti1 = 0.0247935047619046,
          x2 = -0.0247934285714285,
          x3 = 0.00826446666666666
        ),
        coef_a_2j = c(
          `(Intercept)` = 1.61511016623365,
          C_ti1 = -0.949231624530986,
          x2 = 0.170011662337658,
          x3 = -0.00472254343434329
        ),
        coef_a_3j = c(`(Intercept)` = -6.54546038181818, C_ti1 = 1.09090950909091),
        r2_check = c(0.999999999999997, 0.999999999999993, 0.999999999999926)
      ),
      female = list(
        knots = c(1, 5, 12),
        coef_a_1j = c(
          `(Intercept)` = -0.00826453999999968,
          C_ti1 = 0.0247935047619046,
          x2 = -0.0247934285714285,
          x3 = 0.00826446666666666
        ),
        coef_a_2j = c(
          `(Intercept)` = 1.61511016623365,
          C_ti1 = -0.949231624530986,
          x2 = 0.170011662337658,
          x3 = -0.00472254343434329
        ),
        coef_a_3j = c(`(Intercept)` = -6.54546038181818,
                      C_ti1 = 1.09090950909091),
        r2_check = c(0.999999999999997, 0.999999999999993,
                     0.999999999999926)
      )
    )
  )
  rcs_du_v <-  function(du_all, du, t2, b5, b6, a0, a1, a2, a3){
    l_t <- length(t2)
    l_du <- length(du)

    # Polynomial term per time (length T)
    poly_t <- a3 * t2^3 + a2 * t2^2 + a1 * t2 + a0

    # Linear predictor matrix T × M
    # Each row t: du + b5*t + b6*poly(t)
    lp <- outer(t2, b5, "*") +            # B5 term: T×M
          outer(poly_t, b6, "*") +         # B6 * poly term: T×M
          matrix(du, l_t, l_du, byrow = TRUE)   # add du

    # Apply pnorm elementwise
    p <- pnorm(lp)

    # Weighted sum over DU_ALL (matrix multiply)
    drop(p %*% du_all)
  }

  disu_sec_vec <- function(time, DU_ALL, DU, B5, B6, nl_RCS_ch) {

    seg <- cut(
      time,
      breaks = c(-Inf, nl_RCS_ch$knots, Inf),
      labels = FALSE,
      right = FALSE
    )

    n <- length(time)
    a0 <- numeric(n); a1 <- a0; a2 <- a0; a3 <- a0

    s2 <- seg == 2
    if (any(s2)) {
      a0[s2] <- nl_RCS_ch[[2]][1]; a1[s2] <- nl_RCS_ch[[2]][2]
      a2[s2] <- nl_RCS_ch[[2]][3]; a3[s2] <- nl_RCS_ch[[2]][4]
    }

    s3 <- seg == 3
    if (any(s3)) {
      a0[s3] <- nl_RCS_ch[[3]][1]; a1[s3] <- nl_RCS_ch[[3]][2]
      a2[s3] <- nl_RCS_ch[[3]][3]; a3[s3] <- nl_RCS_ch[[3]][4]
    }

    rcs_du_v(
      t2    = time,
      du_all = DU_ALL,
      du    = DU,
      b5    = B5,
      b6    = B6,
      a0    = a0,
      a1    = a1,
      a2    = a2,
      a3    = a3
    )
  }

  rcs_cost_f <- function(time, nl_RCS_ch) {

    out <- numeric(length(time))
    knots <- nl_RCS_ch$knots

    i2 <- time >= knots[1] & time < knots[2]
    i3 <- time >= knots[2] & time < knots[3]
    i4 <- time >= knots[3]

    if (any(i2)) {
      t <- time[i2]; a <- nl_RCS_ch[[2]]
      out[i2] <- a[1] + t*(a[2] + t*(a[3] + t*a[4]))
    }

    if (any(i3)) {
      t <- time[i3]; a <- nl_RCS_ch[[3]]
      out[i3] <- a[1] + t*(a[2] + t*(a[3] + t*a[4]))
    }

    if (any(i4)) {
      t <- time[i4]; a <- nl_RCS_ch[[4]]
      out[i4] <- a[1] + a[2]*t
    }
    out
  }
  l_CVD_inputs <- list(parameter_name = list(
                                        "first_event_nonfatal_CHD_m",
                                        "first_event_nonfatal_CBVD_m",
                                        "first_event_CVD_death_m", 
                                        "first_event_nonCVD_death_m",
                                        "post_CHD_m",
                                        "post_CBVD_m",
                                        "first_event_nonfatal_CHD_f",
                                        "first_event_nonfatal_CBVD_f",
                                        "first_event_CVD_death_f", 
                                        "first_event_nonCVD_death_f",
                                        "post_CHD_f",
                                        "post_CBVD_f"
                                        ),
                   base_value = list(
                      list_coef$first_event_coef_m[,1],
                      list_coef$first_event_coef_m[,2],
                      list_coef$first_event_coef_m[,3],
                      list_coef$first_event_coef_m[,4],
                      list_coef$post_event_coef_m[,1],
                      list_coef$post_event_coef_m[,2],
                      list_coef$first_event_coef_f[,1],
                      list_coef$first_event_coef_f[,2],
                      list_coef$first_event_coef_f[,3],
                      list_coef$first_event_coef_f[,4],
                      list_coef$post_event_coef_f[,1],
                      list_coef$post_event_coef_f[,2]
                     ),
                   PSA_dist = list("mvrnorm",
                                   "mvrnorm",
                                   "mvrnorm",
                                   "mvrnorm",
                                   "mvrnorm",
                                   "mvrnorm",
                                   "mvrnorm",
                                   "mvrnorm",
                                   "mvrnorm",
                                   "mvrnorm",
                                   "mvrnorm",
                                   "mvrnorm"
                                  ),
                   a=list(
                      list_coef$first_event_coef_m[,1],
                      list_coef$first_event_coef_m[,2],
                      list_coef$first_event_coef_m[,3],
                      list_coef$first_event_coef_m[,4],
                      list_coef$post_event_coef_m[,1],
                      list_coef$post_event_coef_m[,2],
                      list_coef$first_event_coef_f[,1],
                      list_coef$first_event_coef_f[,2],
                      list_coef$first_event_coef_f[,3],
                      list_coef$first_event_coef_f[,4],
                      list_coef$post_event_coef_m[,1],
                      list_coef$post_event_coef_m[,2]
                     ),
                   b=list(
                      list_coef$cov_firstE_CHD_m,
                      list_coef$cov_firstE_CBVD_m,
                      list_coef$cov_fatal_CVD_m,
                      list_coef$cov_fatal_nonCVD_m,
                      list_coef$cov_surv_postCHD_m,
                      list_coef$cov_surv_postCBVD_m,
                      list_coef$cov_firstE_CHD_f,
                      list_coef$cov_firstE_CBVD_f,
                      list_coef$cov_fatal_CVD_f,
                      list_coef$cov_fatal_nonCVD_f,
                      list_coef$cov_surv_postCHD_f,
                      list_coef$cov_surv_postCBVD_f
                     ),
                   n=list(1,1,1,1,1,1,1,1,1,1,1,1),
                   psa_indicators = list(1,1,1,1,1,1,1,1,1,1,1,1)
                   )
  common_all_inputs <- eval(bquote(
    add_item(input = {
      drc <- .(disc)
      drq <- .(disc)
      ldleffect <- 0.26
      hdleffect <- 1.04
      cost_tx <- 13
      cost <- 0
      disu <- 0.001
      f1 <- 0.96
      multi_m <- 0.99
      multi_f <- 1.05
      time_horizon <- .(tm)
      age_v <- rnorm(npats, .(list_age$mean), .(list_age$sd))
      SIMD_v <- rbeta_mse(npats, .(list_SIMD$mean) / 100, .(list_SIMD$sd) / 100)
      Diabetes_v <- rbinom(npats, 1, .(list_Diabetes$prop))
      FH_v <- rbinom(npats, 1, .(list_FH$prop))
      CPD_v <- rgamma_mse(npats, .(list_CPD$mean), .(list_CPD$sd))
      SBP_v <- rnorm(npats, .(list_SBP$mean), .(list_SBP$sd))
      TC_v <- rnorm(npats, .(list_TC$mean), .(list_TC$sd))
      HDL_v <- rnorm(npats, .(list_HDL$mean), .(list_HDL$sd))
      sex_v <- rbinom(npats, 1, .(list_sex$prop))
      status_v <- rep(0, npats)
    }) |>
      input_block(base = .(l_CVD_inputs[["base_value"]]),
                  psa = pick_psa(.(l_CVD_inputs[["PSA_dist"]]), .(l_CVD_inputs[["n"]]),
                                 .(l_CVD_inputs[["a"]]), .(l_CVD_inputs[["b"]])),
                  sens = NULL,
                  names_out = .(l_CVD_inputs[["parameter_name"]]),
                  psa_indicators = .(l_CVD_inputs[["psa_indicators"]]),
                  sens_indicators = rep(0L, 12),
                  indicator_sens_binary = TRUE) |>
      add_item(input = {
        odd_seq <- seq(1, 10, 2)
        even_seq <- seq(2, 10, 2)
        q_total <- 0
      })))
  common_pt_inputs <- eval(bquote(add_item(input = {
    sex <- sex_v[i]
    bs_age <- age_v[i]
    age <- bs_age
    SIMD <- SIMD_v[i] * 100
    Diabetes <- Diabetes_v[i]
    FH <- FH_v[i]
    CPD <- CPD_v[i]
    SBP <- SBP_v[i]
    status <- status_v[i]
    u_norms <- if (sex == 1) .(list_coef$u_norms_m) else .(list_coef$u_norms_f)
    v_du <- if (sex == 1) .(list_coef$coef_u_m) else .(list_coef$coef_u_f)
    v_du <- c(v_du, 0)
    second_event_du_coef <- if (sex == 1) .(list_coef$second_event_coef_m) else
      .(list_coef$second_event_coef_f)
    coef_c1 <- if (sex == 1) .(list_coef$coef_c1_m) else .(list_coef$coef_c1_f)
    coef_c1_pre <- coef_c1[, c(1, 2, 5, 6)]
    coef_c1_post <- coef_c1[, c(3, 4)]
    post_CHD <- if (sex == 1) post_CHD_m else post_CHD_f
    post_CBVD <- if (sex == 1) post_CBVD_m else post_CBVD_f
    rnd_v_1 <- runif(4)
    rnd_v_2 <- runif(2)
  })))
  unique_pt_inputs <- eval(bquote(add_item(input = {
    treatment <- as.numeric(arm == "int")
    TC <- TC_v[i] - (TC_v[i] - HDL_v[i]) * treatment * ldleffect
    HDL <- HDL_v[i] * hdleffect^treatment
    m_pat_ch <- matrix(c(age, SIMD, Diabetes, FH, CPD, SBP, TC, HDL, 1), ncol = 9)
    first_event_nonfatal_CHD <- if (sex == 1) first_event_nonfatal_CHD_m else
      first_event_nonfatal_CHD_f
    lp_first_event_nonfatal_CHD <- m_pat_ch %*% first_event_nonfatal_CHD[1:9] * f1
    first_event_nonfatal_CBVD <- if (sex == 1) first_event_nonfatal_CBVD_m else
      first_event_nonfatal_CBVD_f
    lp_first_event_nonfatal_CBVD <- m_pat_ch %*% first_event_nonfatal_CBVD[1:9] * f1
    first_event_CVD_death <- if (sex == 1) first_event_CVD_death_m else first_event_CVD_death_f
    lp_first_event_CVD_death <- m_pat_ch %*% first_event_CVD_death[1:9] * f1
    first_event_nonCVD_death <- if (sex == 1) first_event_nonCVD_death_m else
      first_event_nonCVD_death_f
    lp_first_event_nonCVD_death <- m_pat_ch %*% first_event_nonCVD_death[1:9] * f1
    t_firstE_nonfatal_CHD <- flexsurv::qgompertz(
      rnd_v_1[1], rate = exp(lp_first_event_nonfatal_CHD),
      shape = first_event_nonfatal_CHD[10], lower.tail = FALSE)
    t_firstE_nonfatal_CBVD <- flexsurv::qgompertz(
      rnd_v_1[2], rate = exp(lp_first_event_nonfatal_CBVD),
      shape = first_event_nonfatal_CBVD[10], lower.tail = FALSE)
    t_firstE_CVD_death <- flexsurv::qgompertz(
      rnd_v_1[3], rate = exp(lp_first_event_CVD_death), shape = first_event_CVD_death[10],
      lower.tail = FALSE)
    t_firstE_nonCVD_death <- flexsurv::qgompertz(
      rnd_v_1[4], rate = exp(lp_first_event_nonCVD_death),
      shape = first_event_nonCVD_death[10], lower.tail = FALSE)
    v_first_times <- c(t_firstE_nonfatal_CHD, t_firstE_nonfatal_CBVD, t_firstE_CVD_death,
                       t_firstE_nonCVD_death, time_horizon)
    status_1 <- which.min(v_first_times)
    tte_first <- v_first_times[status_1]
    seq_ch <- if (status_1 == 1) odd_seq else if (status_1 == 2) even_seq else NA
    b5 <- second_event_du_coef[seq_ch, 1]
    b6 <- second_event_du_coef[seq_ch, 2]
    nl_RCS_pre_sex <- .(nl_RCS)[["nl_RCS_pre"]][[2 - sex]]
    nl_RCS_post_sex <- if (status_1 <= 2) .(nl_RCS)[[status_1 + 1]][[2 - sex]] else NULL
  })))
  init_event_list <- add_tte(arm = c("int", "comp"), evts = c("start", "event_1", "event_2"),
                             input = {
                               start <- 0
                               event_1 <- tte_first
                               event_2 <- Inf
                             })
  evt_react_list <- eval(bquote(
    add_reactevt(name_evt = "start", input = {
      linpred_cost <- c(age, SIMD, FH, 1) %*% coef_c1_pre[3:6, ]
      linpred_cost <- ifelse(status_1 > 4, 0, linpred_cost[status_1])
      coef_cost_1 <- ifelse(status_1 > 4, 0, coef_c1_pre[1, status_1])
      coef_cost_2 <- ifelse(status_1 > 4, 0, coef_c1_pre[2, status_1])
      cost_2 <- adj_val(
        curtime, next_event()$time, by = 1/12,
        (.time - curtime) * coef_cost_1 +
          coef_cost_2 * .(rcs_cost_f)((.time - curtime), nl_RCS_pre_sex),
        discount = drc, vectorized_f = TRUE)
      cost <- linpred_cost + cost_2 + cost_tx * treatment
      adj_factor <- adj_val(
        curtime, next_event()$time, by = 1/12,
        {
          cutoff <- .time + bs_age
          pos <- findInterval(cutoff, u_norms$age_max) + 1
          pos[pos > length(u_norms$utility)] <- NA
          u_norms$utility[pos]
        },
        discount = drq, vectorized_f = TRUE)
      q_total <- adj_factor - disu * treatment
    }) |>
      add_reactevt(name_evt = "event_1", input = {
        if (status_1 > 2) {
          curtime <- Inf
        } else {
          age <- age + curtime
          m_pat_ch_2 <- matrix(c(age, SIMD, FH, 1), ncol = 4)
          lp_post_CHD <- m_pat_ch_2 %*% post_CHD[1:4]
          lp_post_CBVD <- m_pat_ch_2 %*% post_CBVD[1:4]
          t_postSurv_CHD <- flexsurv::qgompertz(rnd_v_2[1], rate = exp(lp_post_CHD),
                                                shape = post_CHD[5], lower.tail = FALSE)
          t_postSurv_CBVD <- flexsurv::qgompertz(rnd_v_2[2], rate = exp(lp_post_CBVD),
                                                 shape = post_CBVD[5], lower.tail = FALSE)
          t_second <- ifelse(status_1 == 1, t_postSurv_CHD, t_postSurv_CBVD)
          v_second_times <- c(t_second, time_horizon - curtime)
          status_2 <- which.min(v_second_times)
          tte_second <- v_second_times[status_2]
          status_2 <- ifelse(is.infinite(tte_second), 0, status_2)
          modify_event(c(event_2 = tte_second + curtime))
          linpred_cost <- c(age, SIMD, FH, 1) %*% coef_c1_post[3:6, ]
          linpred_cost <- ifelse(status_1 > 4, 0, linpred_cost[status_1])
          coef_cost_1 <- ifelse(status_1 > 4, 0, coef_c1_post[1, status_1])
          coef_cost_2 <- ifelse(status_1 > 4, 0, coef_c1_post[2, status_1])
          cost_2 <- adj_val(
            curtime, next_event()$time, by = 1/12,
            (.time - curtime) * coef_cost_1 +
              coef_cost_2 * .(rcs_cost_f)((.time - curtime), nl_RCS_post_sex),
            discount = drc, vectorized_f = TRUE)
          cost <- linpred_cost + cost_2
          lp_disusecond <- matrix(c(age, SIMD, FH, 1), ncol = 4) %*%
            t(second_event_du_coef[, 3:6])
          lp_disusecond <- lp_disusecond[seq_ch]
          adj_factor <- adj_val(
            curtime, next_event()$time, by = 1/12,
            {
              cutoff <- .time + bs_age
              pos <- findInterval(cutoff, u_norms$age_max) + 1
              pos[pos > length(u_norms$utility)] <- NA
              out <- u_norms$utility[pos] -
                .(disu_sec_vec)(.time - curtime, v_du[-6], lp_disusecond, b5, b6,
                                nl_RCS_post_sex)
              out
            },
            discount = drq, vectorized_f = TRUE)
          q_total <- adj_factor - v_du[status_1]
        }
      }) |>
      add_reactevt(name_evt = "event_2", input = {
        curtime <- Inf
      })))
  res <- NULL
  utils::capture.output(res <- suppressMessages(run_sim(
    npats = n_patients, n_sim = 1, psa_bool = FALSE, arm_list = c("int", "comp"),
    common_all_inputs = common_all_inputs, common_pt_inputs = common_pt_inputs,
    unique_pt_inputs = unique_pt_inputs, init_event_list = init_event_list,
    evt_react_list = evt_react_list, util_ongoing_list = "q_total",
    cost_ongoing_list = "cost", ipd = 2, seed = seed)), type = "message")
  res
}

# A simulation whose draws can be read back (D103): each run draws `w`, each
# patient twelve uniforms `u1` to `u12`, each strategy `v`, the events `d1`
# and the reaction to `mid` `d2`. Returns run_sim()'s results with the
# patients' events (ipd = 1), or run_sim_parallel()'s with `cores`.
stream_model <- function(arms = c("a", "b"), n_pat = 4L, n_run = 2L, constrained = FALSE,
                         seed = NULL, cores = NULL, use_plan = FALSE) {
  common_all <- add_item(w = runif(1))
  common_pt <- add_item(input = {
    u <- runif(12)
    for (j in 1:12) assign(paste0("u", j), u[j])
  })
  unique_pt <- add_item(v = runif(1), d2 = -1, q_default = 1, c_default = 0)
  init <- add_tte(arm = arms, evts = c("start", "mid", "end"), input = {
    start <- 0
    d1 <- runif(1)
    mid <- d1
    end <- 2
  })
  react <- add_reactevt(name_evt = "start", input = {}) |>
    add_reactevt(name_evt = "mid", input = {
      d2 <- runif(1)
      c_default <- d2
    }) |>
    add_reactevt(name_evt = "end", input = {
      curtime <- Inf
    })
  args <- list(arm_list = arms, common_all_inputs = common_all, common_pt_inputs = common_pt,
               unique_pt_inputs = unique_pt, init_event_list = init, evt_react_list = react,
               util_ongoing_list = "q_default", cost_ongoing_list = "c_default",
               npats = n_pat, n_sim = n_run, psa_bool = FALSE, ipd = 1L,
               input_out = c("w", paste0("u", 1:12), "v", "d1", "d2"),
               constrained = constrained, seed = seed)
  run <- if (is.null(cores)) {
    run_sim
  } else {
    args$ncores <- cores
    args$use_plan <- use_plan
    run_sim_parallel
  }
  utils::capture.output(res <- suppressMessages(do.call(run, args, quote = TRUE)),
                        type = "message")
  res
}

# The draws of stream_model() at its last event, one row per run, patient and
# strategy, in that order.
stream_draws <- function(res) {
  d <- do.call(rbind, lapply(res[[1L]], \(s) as.data.frame(s$merged_df)))
  d <- d[d$evtname == "end", c("simulation", "pat_id", "arm", "w", paste0("u", 1:12), "v",
                               "d1", "d2")]
  d$arm <- as.character(d$arm)
  d <- d[order(d$simulation, d$pat_id, d$arm), ]
  rownames(d) <- NULL
  d
}

# The same draws replayed from base R's parallel streams: from set.seed(seed)
# under L'Ecuyer-CMRG, run k draws from the k-th substream; patient i of run k
# takes the ((k - 1) * n_pat + i)-th stream, its inputs from the stream's
# start, its events from its first substream and its inputs in the a-th
# strategy from substream 1 + a. The session's generator is left as it was.
replay_streams <- function(arms, n_pat, n_run, seed = 1L) {
  kind <- RNGkind()
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old <- if (had) get(".Random.seed", envir = globalenv(), inherits = FALSE)
  on.exit({
    do.call(RNGkind, as.list(kind))
    if (had) {
      assign(".Random.seed", old, envir = globalenv())
    } else {
      rm(".Random.seed", envir = globalenv())
    }
  })
  draw <- function(state, n) {
    assign(".Random.seed", state, envir = globalenv())
    runif(n)
  }
  RNGkind("L'Ecuyer-CMRG")
  set.seed(seed)
  start <- get(".Random.seed", envir = globalenv())
  run_state <- start
  pat_state <- start
  rows <- list()
  for (k in seq_len(n_run)) {
    run_state <- parallel::nextRNGSubStream(run_state)
    w <- draw(run_state, 1)
    for (i in seq_len(n_pat)) {
      pat_state <- parallel::nextRNGStream(pat_state)
      u <- draw(pat_state, 12)
      events <- parallel::nextRNGSubStream(pat_state)
      d <- draw(events, 2)
      arm_state <- events
      for (a in seq_along(arms)) {
        arm_state <- parallel::nextRNGSubStream(arm_state)
        rows[[length(rows) + 1L]] <- data.frame(
          simulation = k, pat_id = i, arm = arms[a], w = w,
          as.list(setNames(u, paste0("u", 1:12))), v = draw(arm_state, 1), d1 = d[1], d2 = d[2])
      }
    }
  }
  d <- do.call(rbind, rows)
  d <- d[order(d$simulation, d$pat_id, d$arm), ]
  rownames(d) <- NULL
  d
}

# A simulation with a decision at progression, to keep on or to switch (survey F08),
# switching costing more for older patients.
pex_test_switch_sim <- function(multiplier = "20") {
  pex_model(
    type = "des", name = "switch", strategies = c("A", "B"),
    settings = pex_settings(patients = 200, simulation_seed = 4, wtp = 20000),
    parameters = data.frame(name = c("c_switch", "r_prog", "r_death"),
                            value = c(3000, 0.3, 0.1)),
    items = data.frame(name = c("old", "sw", "cost", "q"),
                       level = c("patient", "patient_strategy", "patient_strategy",
                                 "patient_strategy"),
                       expression = c("ifelse(runif(1) < 0.5, 1, 0)", "1", "0", "0.8"),
                       output = c(TRUE, TRUE, FALSE, FALSE)),
    events = data.frame(name = c("start", "prog", "death")),
    outcomes = data.frame(variable = c("cost", "q"), kind = c("cost", "qaly"),
                          accrual = c("instant", "ongoing")),
    reactions = data.frame(
      event = c("", "", "", "prog", "prog", "prog", "death"),
      action = c("schedule", "schedule", "schedule", "set", "set", "change_time", "end"),
      target = c("start", "prog", "death", "sw", "cost", "death", ""),
      expression = c("0", "rexp(1, r_prog)", "rexp(1, r_death)", "decide(1 + old, 2)",
                     paste0("cost + ifelse(sw == 2, c_switch * (1 + ", multiplier, " * old), 0)"),
                     "ifelse(sw == 2, time + (get_event('death') - time) * 1.5, get_event('death'))",
                     "")))
}
