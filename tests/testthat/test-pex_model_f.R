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

test_that("print methods run", {
  expect_output(print(pex_test_three_state()), "Three-state")
  expect_output(print(pex_validate(pex_test_three_state())), "No problems|error|warning")
})
