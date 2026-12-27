test_that("MARS, BART and INLA-SPDE give EVPPIs close to the regression's (item 148)", {
  psa <- pex_run_psa(pex_example("hiv"), n_sim = 1000, seed = 1)
  grp <- list(g = c("rr_comb", "c_med_A", "c_med_C"))
  ref <- pex_evppi(psa, wtp = 10000, parameters = grp)$evppi
  evpi <- pex_evpi(psa, 10000)$evpi
  for (m in c("mars", "bart", "inla")) {
    e <- pex_evppi(psa, wtp = 10000, parameters = grp, method = m)$evppi
    expect_equal(e, ref, tolerance = 0.05)
    expect_lte(e, 1.05 * evpi)
  }
})

test_that("MARS finds a hinge, the SPDE a smooth surface, BART repeats with its seed", {
  set.seed(2)
  x <- runif(400)
  z <- runif(400)
  y <- pmax(x - 0.5, 0) * 10
  expect_gt(cor(.pex_mars_fit(cbind(x, z), y)[, 1], y), 0.999)
  smooth <- sin(3 * x) + cos(2 * z)
  expect_gt(cor(.pex_spde_fit(cbind(x, z), smooth + rnorm(400, 0, 0.05))[, 1], smooth), 0.98)
  set.seed(5)
  a <- .pex_bart_fit(cbind(x, z), y, burn = 50L, draws = 50L)
  set.seed(5)
  b <- .pex_bart_fit(cbind(x, z), y, burn = 50L, draws = 50L)
  expect_identical(a, b)
})
