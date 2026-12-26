test_that("pex_mcmc_diagnostics gives R-hat near 1 and the draws' size for independent chains", {
  set.seed(1)
  draws <- array(rnorm(8000), c(2000, 2, 2), dimnames = list(NULL, NULL, c("a", "b")))
  d <- pex_mcmc_diagnostics(draws)
  expect_named(d, c("parameter", "mean", "sd", "rhat", "ess"))
  expect_equal(d$rhat, c(1, 1), tolerance = 0.01)
  expect_equal(d$ess / 4000, c(1, 1), tolerance = 0.15)
  stuck <- draws
  stuck[, 2, 1] <- stuck[, 2, 1] + 3
  expect_gt(pex_mcmc_diagnostics(stuck)$rhat[1], 1.5)
  expect_error(pex_mcmc_diagnostics(1:3), "chains")
})
