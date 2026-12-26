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
