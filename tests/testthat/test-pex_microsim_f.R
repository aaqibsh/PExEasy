test_that("pex_microsim agrees with the cohort within Monte Carlo error (D292)", {
  m <- pex_example("hiv")
  ms <- pex_microsim(m, n = 20000, seed = 3)
  r <- pex_run(m)$summary
  expect_true(all(abs(ms$summary$qaly - r$qaly) < 4 * ms$summary$qaly_se))
  expect_true(all(abs(ms$summary$cost - r$cost) < 4 * ms$summary$cost_se))
  expect_identical(pex_microsim(m, n = 50, seed = 3)$summary,
                   pex_microsim(m, n = 50, seed = 3)$summary)
})
