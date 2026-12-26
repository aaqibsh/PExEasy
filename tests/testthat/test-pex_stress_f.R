test_that("pex_stress_test brackets the base case's net benefit (item 175)", {
  st <- pex_stress_test(pex_example("hiv"), wtp = 6300)
  inmb <- st$cases$inmb
  expect_lte(inmb[2L], inmb[1L])
  expect_gte(inmb[3L], inmb[1L])
  expect_true(all(st$parameters$inmb_worst <= st$parameters$inmb_best))
  expect_error(pex_stress_test(pex_example("hiv"), percentile = 0.6), "between 0 and 0.5")
  expect_error(pex_stress_test(pex_example("hiv"), parameters = "c_zido"), "distribution")
})

test_that("pex_nearest_correlation makes a valid matrix near the one given (item 176)", {
  r <- matrix(c(1, 0.9, 0.7, 0.9, 1, -0.3, 0.7, -0.3, 1), 3)
  f <- pex_nearest_correlation(r)
  expect_equal(unname(diag(f)), rep(1, 3))
  expect_gt(min(eigen(f, only.values = TRUE)$values), 0)
  expect_lt(attr(f, "changed"), 0.3)
  ok <- matrix(c(1, 0.3, 0.3, 1), 2)
  expect_equal(unclass(pex_nearest_correlation(ok))[1, 2], 0.3, tolerance = 1e-8)
  expect_error(pex_nearest_correlation(matrix(c(2, 0, 0, 1), 2)), "1 on its diagonal")
})

test_that("pex_best_strategy keeps to a budget and a minimum effect (item 182)", {
  res <- pex_run(pex_example("hiv"))
  b <- pex_best_strategy(res, wtp = 20000, max_cost = 50000)
  expect_equal(b$strategy[b$best], "Monotherapy")
  expect_equal(pex_best_strategy(res, wtp = 20000)$strategy[pex_best_strategy(res, 20000)$best],
               "Combination")
  psa <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1)
  p <- pex_best_strategy(psa, wtp = 20000, min_qaly = 9)
  expect_equal(sum(p$share_best) + attr(p, "none"), 1)
})
