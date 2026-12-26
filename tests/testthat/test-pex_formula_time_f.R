test_that("a formula's value over time follows the time variables and calculations", {
  m <- pex_example("sick_sicker_time")
  d <- pex_formula_over_time(m, "r_S1S2_cycle")
  expect_identical(nrow(d), as.integer(m$settings$n_cycles))
  expect_equal(d$time, (d$cycle - 1) * m$settings$cycle_length)
  expect_true(all(diff(d$value) > 0))
  hiv <- pex_example("hiv")
  expect_equal(pex_formula_over_time(hiv, "p_AB * 2 + time", 1:3)$value,
               pex_formula_over_time(hiv, "p_AB", 1)$value * 2 + 0:2)
  expect_error(pex_formula_over_time(pex_example("diet_tree"), "1"), "only Markov")
  expect_error(pex_formula_over_time(hiv, "p_AB +"), "the formula")
  expect_error(pex_formula_over_time(hiv, "nothing_here"), "unknown name")
})
