test_that("pex_price_curve prices a strategy from its PSA (D264)", {
  m <- pex_example("hiv")
  psa <- pex_run_psa(m, n_sim = 100, seed = 2)
  x <- pex_price_curve(psa, "c_lami", prices = c(0, 2086.5, 6000), wtp = 30000)
  nmb <- 30000 * psa$qaly - psa$cost
  expect_equal(x$curve$probability[2], mean(nmb[, 2] >= nmb[, 1]))
  m2 <- m
  m2$parameters$value[m2$parameters$name == "c_lami"] <- 2 * 2086.5
  psa2 <- pex_run_psa(m2, n_sim = 100, seed = 2)
  b <- mean((psa2$cost[, 2] - psa2$cost[, 1]) - (psa$cost[, 2] - psa$cost[, 1])) / 2086.5
  expect_equal(x$vbp$value_based_price, 2086.5 + mean(nmb[, 2] - nmb[, 1]) / b)
  expect_identical(x$strategy, "Combination")
  expect_error(pex_price_curve(psa, "rr_comb"), "QALYs change")
})
