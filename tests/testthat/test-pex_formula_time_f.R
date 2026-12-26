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

test_that("a formula's PSA interval and the curves' come from the samples (item 118)", {
  m <- pex_example("cancer_psm")
  psa <- pex_run_psa(m, n_sim = 40, seed = 3)
  f <- pex_formula_over_time(m, "surv_weibull(time, os_shape, os_scale)", psa = psa)
  expect_true(all(f$lower <= f$upper))
  cv <- pex_psa_curves(psa)
  alive <- cv[cv$strategy == "Standard care" & cv$curve == "Alive", ]
  expect_equal(alive$base[-1L][seq_len(nrow(f))], f$value, tolerance = 1e-10)
  expect_equal(alive$lower[1L], 1)
  expect_error(pex_psa_curves(list()), "pex_run_psa")
  expect_error(pex_plot_psa_curves(cv, "Nowhere"), "'which'")
})
