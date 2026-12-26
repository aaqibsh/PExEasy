test_that("an adverse event adds its costs and QALYs at the start", {
  m <- pex_example("hiv")
  m1 <- pex_add_adverse_event(m, "anaemia", c(Monotherapy = 0.05, Combination = 0.08),
                              cost = 400, utility_drop = 0.1, weeks = 4)
  s <- pex_run(m1)$start_values
  expect_equal(s$amount[s$value == "adverse_events"], c(20, 32))
  expect_equal(s$amount[s$value == "qaly"], -c(0.05, 0.08) * 0.1 * 4 * 7 / 365.25)
  m2 <- pex_add_adverse_event(m1, "rash", 0.1, cost = 10)
  s2 <- pex_run(m2)$start_values
  expect_equal(s2$amount[s2$value == "adverse_events"], c(21, 33))
  expect_error(pex_add_adverse_event(m1, "anaemia", 0.1), "already has")
  expect_error(pex_add_adverse_event(pex_example("diet_tree"), "x", 0.1), "Markov")
})

test_that("a waning ratio replaces the ratio, and death from other causes sets the floor", {
  m <- pex_example("hiv")
  w <- pex_add_waning(m, "rr_comb", start = 0, years = 1)
  expect_match(w$calculations$expression[w$calculations$name == "rr"], "rr_comb_waned")
  expect_false(identical(pex_run(w)$summary$qaly, pex_run(m)$summary$qaly))
  expect_error(pex_add_waning(pex_example("cancer_psm"), "pfs_shape", 1, 2), "cycle by cycle")
  d <- pex_add_background_mortality(m, "GBR", start_age = 90)
  expect_identical(d$settings$mortality_table, "life_table")
  expect_true(all(pex_run(d)$summary$qaly < pex_run(m)$summary$qaly))
})

test_that("a screening programme sets the starting shares and the test costs", {
  m <- pex_add_screening(pex_example("sick_sicker"), "AB", healthy = "Healthy",
                         missed = "Sicker", detected = "Sick", prevalence = 0.2,
                         sensitivity = 0.8, specificity = 0.9, cost_test = 50,
                         cost_false_positive = 300)
  ab <- m$initial_shares[m$initial_shares$strategy == "AB", ]
  expect_setequal(ab$state, c("Healthy", "Sick", "Sicker"))
  soc <- m$initial_shares[m$initial_shares$strategy == "SoC", ]
  expect_setequal(soc$state, c("Healthy", "Sicker"))
  sv <- m$start_values[m$start_values$value == "screening", ]
  expect_true(all(sv$strategy == "AB"))
  expect_match(sv$expression[sv$state == "Healthy"], "c_fp_screening")
  r <- pex_run(m)
  expect_true(all(is.finite(r$summary$cost)))
  expect_error(pex_add_screening(m, "AB", "Healthy", "Healthy", "Sick", 0.2, 0.8),
               "three different states")
  expect_error(pex_add_screening(pex_example("cancer_psm"), "x", "a", "b", "c", 0.1, 0.9),
               "Markov models")
})

test_that("a stopping rule multiplies the strategy's costs by the share still treated", {
  m <- pex_example("hiv")
  s <- pex_add_stopping_rule(m, "Combination", at = 2, continue = 0.5, categories = "drug",
                             hr = "rr")
  expect_true(all(c("on_combination", "rr_on_combination") %in% s$calculations$name))
  hit <- s$state_values$strategy == "Combination" & s$state_values$value == "drug"
  expect_true(all(grepl("on_combination", s$state_values$expression[hit])))
  expect_lt(pex_run(s)$summary$cost[2], pex_run(m)$summary$cost[2])
  expect_error(pex_add_stopping_rule(m, "Combination", at = 2), "categories that stop")
  expect_error(pex_add_stopping_rule(pex_example("cancer_psm"),
                                     pex_example("cancer_psm")$strategies$name[1], 2,
                                     hr = pex_example("cancer_psm")$parameters$name[1]),
               "cycle by cycle")
})

test_that("a tunnel moves everyone left after the cycles given", {
  m <- pex_add_tunnel(pex_example("sick_sicker"), "Sick", cycles = 3, to = "Sicker")
  expect_equal(m$states$max_cycle_in_state[m$states$name == "Sick"], 3)
  tr <- m$transitions[m$transitions$strategy == "SoC" & m$transitions$from == "Sick", ]
  expect_match(tr$expression[tr$to == "Sicker"], "cycle_in_state >= 3")
  expect_identical(tr$expression[tr$to == "Sick"], "C")
  r <- pex_run(m)
  expect_lt(r$summary$qaly[1], pex_run(pex_example("sick_sicker"))$summary$qaly[1])
  expect_error(pex_add_tunnel(m, "Sick", 0, "Sicker"), "whole number")
  expect_error(pex_add_tunnel(m, "Sick", 2, "Sick"), "another state")
})
