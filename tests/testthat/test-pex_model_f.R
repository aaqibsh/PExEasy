# Tests for R/pex_model_f.R

has_check <- function(model, pattern, severity = "error") {
  chk <- pex_validate(model)
  any(chk$severity == severity &
        grepl(pattern, chk$message, ignore.case = TRUE))
}

test_that("pex_settings stores defaults and rejects bad types", {
  s <- pex_settings()
  expect_equal(s$cycle_length, 1)
  expect_equal(s$discount_costs, 0.035)
  expect_equal(s$correction, "trapezoid")
  expect_equal(s$discount_timing, "start")
  expect_error(pex_settings(correction = "simpson"), "correction")
  expect_error(pex_settings(discount_timing = "mid"), "discount_timing")
  expect_error(pex_settings(n_cycles = "ten"), "n_cycles")
})

test_that("pex_model normalizes inputs and expands rows for all strategies", {
  m <- pex_test_two_state()
  expect_s3_class(m, "pex_model")
  expect_equal(m$spec_version, 1L)
  expect_equal(m$type, "markov")
  expect_equal(nrow(m$transitions), 3)
  expect_true(all(m$transitions$strategy == "Base"))
  expect_equal(m$cost_categories$name, "cost")

  m3 <- pex_test_three_state()
  expect_equal(sum(m3$transitions$strategy == "Old"), 7)
  expect_equal(sum(m3$transitions$strategy == "New"), 7)
  expect_equal(
    m3$state_values$expression[m3$state_values$strategy == "New" &
                                 m3$state_values$state == "Sick" &
                                 m3$state_values$value == "cost"],
    "1000 + c_new")
  expect_equal(m3$parameters$dist, c("gamma", "lognormal", "beta", "fixed",
                                      "beta", "beta"))
  expect_equal(m3$parameters$min, rep(NA_real_, 6))

  m4 <- pex_model(states = c("A", "B"), strategies = c("x", "y"))
  expect_equal(m4$states$initial, c(1, 0))
  expect_equal(m4$states$dead, c(FALSE, FALSE))
  expect_equal(nrow(m4$transitions), 0)
})

test_that("built-in examples validate without errors", {
  for (ex in c("hiv", "thr", "sick_sicker")) {
    chk <- pex_validate(pex_example(ex))
    expect_s3_class(chk, "pex_checks")
    expect_false(any(chk$severity == "error"), info = ex)
  }
})

test_that("pex_validate flags settings errors", {
  m <- pex_test_two_state()
  m$settings$cycle_length <- 0
  expect_true(has_check(m, "Cycle length"))
  m <- pex_test_two_state()
  m$settings$n_cycles <- 0
  expect_true(has_check(m, "number of cycles"))
  m <- pex_test_two_state()
  m$settings$discount_costs <- -0.01
  expect_true(has_check(m, "discount rate"))
  m <- pex_test_two_state()
  m$settings$comparator <- "Nope"
  expect_true(has_check(m, "Comparator"))
})

test_that("pex_validate flags state and strategy errors", {
  m <- pex_test_two_state()
  m$states$initial <- c(0.5, 0.4)
  expect_true(has_check(m, "sum to 1"))
  m <- pex_test_two_state()
  m$states$name[2] <- "Alive"
  expect_true(has_check(m, "unique"))
  m <- pex_test_two_state()
  m$states$dead <- c(FALSE, FALSE)
  expect_true(has_check(m, "dead", "warning"))
  m <- pex_test_two_state()
  m$strategies <- m$strategies[0, ]
  expect_true(has_check(m, "strategy"))
})

test_that("pex_validate flags parameter and name errors", {
  m <- pex_test_three_state()
  m$parameters$name[1] <- "cycle"
  expect_true(has_check(m, "reserved"))
  m <- pex_test_three_state()
  m$parameters$name[2] <- "base_rate"
  expect_true(has_check(m, "unique"))
  m <- pex_test_three_state()
  m$parameters$name[1] <- "1bad"
  expect_true(has_check(m, "valid name"))
  m <- pex_test_three_state()
  m$parameters$value[3] <- 1.2
  expect_true(has_check(m, "beta"))
  m <- pex_test_three_state()
  m$parameters$se[1] <- NA
  expect_true(has_check(m, "standard error"))
  m <- pex_test_three_state()
  m$parameters$value[1] <- NA
  expect_true(has_check(m, "value"))
  m <- pex_test_three_state()
  m$parameters$dsa_high[1] <- NA
  expect_true(has_check(m, "DSA", "warning"))
  m <- pex_test_three_state()
  m$parameters$dist[1] <- "weibull"
  expect_true(has_check(m, "distribution"))
})

test_that("pex_validate flags formula and dependency errors", {
  m <- pex_test_three_state()
  m$calculations$expression[1] <- "rate_to_prob(base_rate * hr_neww)"
  expect_true(has_check(m, "hr_neww"))
  m <- pex_test_three_state()
  m$calculations$expression[2] <- 'system("ls")'
  expect_true(has_check(m, "system"))
  m <- pex_test_three_state()
  m$calculations$expression[2] <- "p_HS_new"
  m$calculations$expression[1] <- "p_HS"
  expect_true(has_check(m, "circular"))
  m <- pex_test_three_state()
  m$calculations$expression[3] <- ""
  expect_true(has_check(m, "empty"))
})

test_that("pex_validate flags transition structure errors", {
  m <- pex_test_three_state()
  m$transitions$to[m$transitions$to == "Dead"][1] <- "Gone"
  expect_true(has_check(m, "Gone"))
  m <- pex_test_three_state()
  m$transitions$expression[m$transitions$from == "Healthy" &
                             m$transitions$to == "Dead"] <- "C"
  expect_true(has_check(m, "complement"))
  m <- pex_test_three_state()
  m$transitions <- m$transitions[!(m$transitions$from == "Dead"), ]
  expect_true(has_check(m, "no outgoing"))
  m <- pex_test_three_state()
  m$transitions <- rbind(m$transitions, m$transitions[1, ])
  expect_true(has_check(m, "duplicate"))
})

test_that("a partitioned survival model keeps its type and both kinds of formulas", {
  m <- pex_test_psm()
  expect_equal(m$type, "psm")
  expect_equal(nrow(m$curves), 4L)
  expect_equal(m$curves$strategy, c("A", "A", "B", "B"))
  expect_equal(m$curves$state, c("PF", "PD", "PF", "PD"))
  expect_false(any(pex_validate(m)$severity == "error"))
  m$transitions <- data.frame(strategy = "A", from = "PF", to = "Nowhere", expression = "x")
  m$states$initial <- c(0.3, 0, 0)
  m <- .pex_as_model(m)
  expect_equal(nrow(m$transitions), 1L)
  expect_false(any(pex_validate(m)$severity == "error"))
  mk <- pex_test_three_state()
  mk$curves <- data.frame(strategy = "Old", state = "Nowhere", expression = "x")
  mk <- .pex_as_model(mk)
  expect_equal(mk$type, "markov")
  expect_equal(nrow(mk$curves), 1L)
  expect_false(any(pex_validate(mk)$severity == "error"))
  expect_error(pex_model(type = "tree"), "type")
})

test_that("pex_validate flags partitioned survival structure errors", {
  m <- pex_test_psm()
  m$states$dead <- FALSE
  expect_true(has_check(m, "one dead state"))
  m <- pex_test_psm()
  m$states <- rbind(m$states, m$states[3, ])
  m$states$name[4] <- "Dead 2"
  expect_true(has_check(m, "one dead state"))
  m <- pex_test_psm()
  m$curves <- m$curves[!(m$curves$strategy == "B" & m$curves$state == "PD"), ]
  expect_true(has_check(m, "'PD' has no curve in strategy 'B'"))
  m <- pex_test_psm()
  m$curves <- rbind(m$curves, data.frame(strategy = "A", state = "Dead", expression = "0.5"))
  expect_true(has_check(m, "dead state 'Dead' has no curve"))
  m <- pex_test_psm()
  m$curves$state[1] <- "Gone"
  expect_true(has_check(m, "Gone"))
  m <- pex_test_psm()
  m$entry_values <- rbind(m$entry_values,
                          data.frame(strategy = "A", state = "PD", value = "cost",
                                     expression = "100"))
  expect_true(has_check(m, "only for the dead state"))
  m <- pex_test_psm()
  m$state_values$expression[1] <- "0.8 - 0.01 * time_in_state"
  expect_true(has_check(m, "time_in_state"))
  m <- pex_test_psm()
  m$curves$expression[1] <- "surv_exponential(time_in_state, r_os)"
  expect_true(has_check(m, "time_in_state"))
})

test_that("pex_validate flags invalid probabilities at run time", {
  m <- pex_test_two_state(p = "1.2")
  expect_true(has_check(m, "between 0 and 1"))
  m <- pex_test_two_state(p = "-0.1")
  expect_true(has_check(m, "between 0 and 1"))
  m <- pex_test_two_state()
  m$transitions$expression[1] <- "0.95"
  expect_true(has_check(m, "sum to 1"))
  m <- pex_test_two_state(p = "ifelse(cycle == 3, 1.5, 0.1)")
  expect_true(has_check(m, "cycle 3"))
  m <- pex_test_two_state(p = "0.1 + 0 / (cycle - 3)")
  expect_true(has_check(m, "cycle 3"))
})

test_that("errors in a state that tracks time name the cycle in the state", {
  m <- pex_test_two_state(p = "ifelse(cycle_in_state == 3, 1.5, 0.1)")
  expect_true(has_check(m, "between 0 and 1.*cycle 3 in 'Alive'"))
  m <- pex_test_two_state(cost = "100 / (cycle_in_state - 3)")
  expect_true(has_check(m, "not a finite number.*cycle 3 in 'Alive'"))
})

test_that("pex_validate checks the time in a state", {
  m <- pex_example("sick_sicker_time")
  expect_false(any(pex_validate(m)$severity == "error"))
  expect_output(print(m), "Time in state: tracked for 'Sick' \\(75 cycles\\)")
  m2 <- m
  sick_cost <- m2$entry_values$state == "Sick" & m2$entry_values$value == "cost"
  m2$entry_values$expression[sick_cost] <- "ic_HS1 * (1 + time_in_state)"
  expect_true(has_check(m2, "cycle_in_state or time_in_state"))
  m3 <- m
  m3$calculations <- rbind(m3$calculations, data.frame(
    name = "late", description = "", expression = "cycle_in_state > 2"))
  dead_cost <- m3$entry_values$state == "Dead"
  m3$entry_values$expression[dead_cost] <- "ic_D * (1 + late)"
  expect_true(has_check(m3, "cycle_in_state or time_in_state"))
  for (bad in c(0, 2.5)) {
    m4 <- m
    m4$states$max_cycle_in_state[2] <- bad
    expect_true(has_check(m4, "whole number"), info = bad)
  }
  m5 <- m
  m5$states$max_cycle_in_state[1] <- 10
  expect_true(has_check(m5, "no effect", "warning"))
  m6 <- pex_test_three_state()
  m6$parameters$name[1] <- "cycle_in_state"
  expect_true(has_check(m6, "reserved"))
})

test_that("pex_validate flags value errors and suspicious values", {
  m <- pex_test_two_state(utility = "1.3")
  expect_true(has_check(m, "utility", "warning"))
  m <- pex_test_two_state(cost = "-5")
  expect_true(has_check(m, "negative", "warning"))
  m <- pex_test_two_state()
  m$state_values$value[1] <- "qaly"
  expect_true(has_check(m, "qaly"))
  m <- pex_test_two_state(n_cycles = 2)
  expect_true(has_check(m, "still alive", "warning"))
})

test_that("pex_validate flags table errors", {
  m <- pex_example("thr")
  m$tables$x[m$tables$name == "mr_female"][2] <- 30
  expect_true(has_check(m, "increasing"))
  m <- pex_example("thr")
  m$calculations$expression[m$calculations$name == "mr"] <-
    "lookup(mr_unknown, age)"
  expect_true(has_check(m, "mr_unknown"))
})

test_that("pex_model stores scenarios as exact text and drops blank rows", {
  m <- pex_add_scenarios(pex_test_three_state(), data.frame(
    scenario = c("Cheap", "", "Cheap"), input = c("c_new", "", "discount_costs"),
    value = c(0.1 + 0.2, NA, 0)))
  expect_equal(m$scenarios$scenario, c("Cheap", "Cheap"))
  expect_equal(m$scenarios$value, c("0.30000000000000004", "0"))
  expect_equal(nrow(pex_test_three_state()$scenarios), 0)
  expect_output(print(m), "Scenarios: +Cheap")
})

test_that("pex_model keeps correlations and drops blank rows", {
  m <- pex_add_correlations(pex_test_three_state(), data.frame(
    parameter_1 = c("u_H", "", "base_rate"), parameter_2 = c("u_S", "", "hr_new"),
    correlation = c(0.5, NA, -0.3)))
  expect_equal(m$correlations, data.frame(parameter_1 = c("u_H", "base_rate"),
                                          parameter_2 = c("u_S", "hr_new"),
                                          correlation = c(0.5, -0.3)))
  expect_false(any(pex_validate(m)$severity == "error"))
  expect_output(print(m), "Correlations: 2 pairs of parameters")
  expect_equal(nrow(pex_test_three_state()$correlations), 0)
  expect_equal(pex_model(correlations = m$correlations)$correlations, m$correlations)
})

test_that("pex_validate flags correlations that cannot be used", {
  correlation_errors <- function(p1, p2, r) {
    m <- pex_add_correlations(pex_test_three_state(), data.frame(
      parameter_1 = p1, parameter_2 = p2, correlation = r))
    chk <- pex_validate(m)
    chk$message[chk$severity == "error" & chk$section == "Parameters"]
  }
  expect_match(correlation_errors("u_H", "u_X", 0.5), "'u_X' is not a parameter")
  expect_match(correlation_errors("", "u_S", 0.5), "choose two parameters")
  expect_match(correlation_errors("u_H", "u_H", 0.5), "two different parameters")
  expect_match(correlation_errors("u_H", "c_new", 0.5), "'c_new' has no PSA distribution")
  expect_match(correlation_errors("u_H", "u_S", 1), "between -1 and 1")
  expect_match(correlation_errors("u_H", "u_S", NA), "between -1 and 1")
  expect_match(correlation_errors(c("u_H", "u_S"), c("u_S", "u_H"), c(0.5, 0.4)),
               "more than once")
  expect_length(correlation_errors("u_H", "u_S", -0.99), 0)

  msg <- correlation_errors(c("u_H", "u_S", "u_H", "base_rate"),
                            c("u_S", "p_SD", "p_SD", "hr_new"), c(0.9, 0.9, -0.9, 0.5))
  expect_length(msg, 1)
  expect_match(msg, "'p_SD', 'u_H' and 'u_S' are not consistent", fixed = TRUE)
  expect_false(grepl("base_rate", msg))
})

test_that("pex_set_covariance sets standard errors and correlations from a matrix", {
  m <- pex_add_correlations(pex_test_three_state(), data.frame(
    parameter_1 = c("u_H", "base_rate"), parameter_2 = c("u_S", "hr_new"),
    correlation = c(0.5, -0.3)))
  V <- matrix(c(0.04, -0.006, -0.006, 0.01), 2, 2,
              dimnames = rep(list(c("hr_new", "base_rate")), 2))
  m2 <- pex_set_covariance(m, V)
  expect_equal(pex_set_covariance(m, as.data.frame(V)), m2)
  se <- stats::setNames(m2$parameters$se, m2$parameters$name)
  expect_equal(unname(se[c("hr_new", "base_rate", "u_H")]), c(0.2, 0.1, 0.03))
  expect_equal(m2$correlations, data.frame(parameter_1 = c("u_H", "hr_new"),
                                           parameter_2 = c("u_S", "base_rate"),
                                           correlation = c(0.5, -0.3)))
  m3 <- pex_set_covariance(m, matrix(c(1, 0.2, 0.2, 1), 2, 2), parameters = c("u_H", "u_S"),
                           type = "correlation")
  expect_equal(m3$parameters, m$parameters)
  expect_equal(m3$correlations$correlation, c(-0.3, 0.2))
  m4 <- pex_set_covariance(m, diag(c(0.01, 0.0009)), parameters = c("u_H", "u_S"))
  expect_equal(m4$correlations, m$correlations[2, ], ignore_attr = TRUE)
  expect_equal(m4$parameters$se[m4$parameters$name %in% c("u_H", "u_S")], c(0.1, 0.03))
  thr <- pex_example("thr")
  V <- pex_thr_vcov()
  expect_equal(pex_set_covariance(thr, V)$correlations, thr$correlations)
  expect_equal(pex_set_covariance(thr, V)$parameters, thr$parameters)
})

test_that("pex_set_covariance explains matrices it cannot use", {
  m <- pex_test_three_state()
  V <- matrix(c(0.04, 0.01, 0.01, 0.01), 2, 2, dimnames = rep(list(c("hr_new", "base_rate")), 2))
  expect_error(pex_set_covariance(m, "a"), "square numeric matrix")
  expect_error(pex_set_covariance(m, V[, 1, drop = FALSE]), "square numeric matrix")
  W <- V
  W[1, 1] <- NA
  expect_error(pex_set_covariance(m, W), "square numeric matrix")
  expect_error(pex_set_covariance(m, unname(V)), "parameter names")
  expect_error(pex_set_covariance(m, V, parameters = "hr_new"), "one per row")
  expect_error(pex_set_covariance(m, V, parameters = c("hr_new", "hr_new")), "more than once")
  expect_error(pex_set_covariance(m, V, parameters = c("hr_new", "nope")),
               "'nope' is not a parameter")
  expect_error(pex_set_covariance(m, V, parameters = c("hr_new", "c_new")),
               "'c_new' has no PSA distribution")
  u <- m
  u$parameters$dist[2] <- "uniform"
  expect_error(pex_set_covariance(u, V), "'hr_new' has a uniform distribution")
  W <- V
  W[1, 2] <- 0.02
  expect_error(pex_set_covariance(m, W), "not symmetric")
  W <- V
  W[2, 2] <- 0
  expect_error(pex_set_covariance(m, W), "variance of 'base_rate'")
  expect_error(pex_set_covariance(m, V, type = "correlation"), "diagonal")
  expect_error(pex_set_covariance(m, matrix(1, 2, 2, dimnames = dimnames(V)), type = "correlation"),
               "between -1 and 1")
  R3 <- matrix(c(1, 0.9, -0.9, 0.9, 1, 0.9, -0.9, 0.9, 1), 3, 3,
               dimnames = rep(list(c("base_rate", "hr_new", "p_SD")), 2))
  expect_error(pex_set_covariance(m, R3, type = "correlation"), "positive definite")
  expect_error(pex_set_covariance(list(), V), "pex_model")
})

test_that("pex_validate reports scenario rows that cannot be used as warnings", {
  scenario_warnings <- function(model) {
    chk <- pex_validate(model)
    expect_false(any(chk$severity == "error"))
    chk$message[chk$section == "Scenarios" & chk$severity == "warning"]
  }
  m <- pex_test_three_state()
  bad <- list(c("", "hr_new", "0.5", "name"),
              c("Base case", "hr_new", "0.5", "Base case"),
              c("S", "", "0.5", "choose"),
              c("S", "nothing", "0.5", "nothing"),
              c("S", "hr_new", "", "value"),
              c("S", "hr_new", "half", "number"),
              c("S", "discount_costs", "1.5", "0.015"),
              c("S", "time_horizon", "0.2", "horizon"),
              c("S", "correction", "simpson", "simpson"),
              c("S", "p_HS", "rate_to_prob(base_ratee)", "base_ratee"),
              c("S", "p_HS", "system('ls')", "system"))
  for (b in bad) {
    ms <- pex_add_scenarios(m, data.frame(scenario = b[1], input = b[2], value = b[3]))
    expect_match(scenario_warnings(ms), b[4], all = FALSE, info = b[4])
  }
  twice <- pex_add_scenarios(m, data.frame(scenario = "S", input = "hr_new",
                                           value = c("0.5", "0.7")))
  expect_match(scenario_warnings(twice), "more than once", all = FALSE)
  both <- m
  both$calculations <- rbind(both$calculations,
                             data.frame(name = "correction", description = "", expression = "1"))
  both <- pex_add_scenarios(both, data.frame(scenario = "S", input = "correction",
                                             value = "start"))
  expect_match(scenario_warnings(both), "both", all = FALSE)
  ok <- pex_add_scenarios(m, data.frame(
    scenario = "S", input = c("hr_new", "time_horizon", "correction", "p_HS"),
    value = c("0.5", "10", "start", "rate_to_prob(base_rate * 2)")))
  expect_length(scenario_warnings(ok), 0)
  no_cycle <- unclass(ok)
  no_cycle$settings$cycle_length <- NA_real_
  chk <- pex_validate(.pex_as_model(no_cycle))
  expect_match(chk$message[chk$section == "Scenarios"], "cycle length", all = FALSE)
})

test_that("print methods run", {
  expect_output(print(pex_test_three_state()), "Three-state")
  expect_output(print(pex_validate(pex_test_three_state())), "No problems|error|warning")
})
