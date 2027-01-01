test_that("pex_run_psa(draws =) runs the user's function on the samples first (survey H37)", {
  m <- pex_example("hiv")
  plain <- pex_run_psa(m, n_sim = 30, seed = 7)
  seen <- NULL
  psa <- pex_run_psa(m, n_sim = 30, seed = 7, draws = function(x) {
    seen <<- x
    x[, "c_zido"] <- 3000
    x
  })
  expect_identical(dim(seen), c(30L, nrow(m$parameters)))
  expect_true(all(psa$params[, "c_zido"] == 3000))
  expect_identical(psa$params[, "rr_comb"], plain$params[, "rr_comb"])
  expect_false(isTRUE(all.equal(psa$cost, plain$cost)))
  expect_identical(pex_run_psa(m, n_sim = 30, seed = 7, draws = identity)$cost, plain$cost)
  expect_error(pex_run_psa(m, n_sim = 5, draws = "x"), "'draws' must be a function")
  expect_error(pex_run_psa(m, n_sim = 5, draws = function(x) x[, -1L]), "same 15 columns")
  expect_error(pex_run_psa(m, n_sim = 5, draws = function(x) x * NA), "finite numbers")
})

test_that("a structural PSA mixes only the parts every structure keeps (D417)", {
  x <- unclass(pex_example("hiv"))
  x$scenarios <- rbind(x$scenarios, data.frame(scenario = "Short", input = "time_horizon",
                                               value = "2"))
  all <- pex_run_psa_scenarios(.pex_as_model(x), scenarios = "Short", n_sim = 30, seed = 1)
  a <- pex_structural_psa(all)
  b <- pex_structural_psa(all, c(Short = 1, "Base case" = 1))
  expect_null(a$costs_by_year)
  expect_null(b$costs_by_year)
  expect_identical(dim(a$cost), dim(b$cost))
})

test_that("a PSA with its own generator and no seed draws new samples each time (D417)", {
  m <- pex_example("hiv")
  m$settings$psa_rng <- "L'Ecuyer-CMRG"
  set.seed(5)
  a <- pex_sample_parameters(m, 5)
  b <- pex_sample_parameters(m, 5)
  expect_false(identical(a, b))
  expect_identical(RNGkind()[1L], "Mersenne-Twister")
  set.seed(5)
  expect_identical(pex_sample_parameters(m, 5), a)
})

test_that("antithetic samples' Monte Carlo error is that of their pairs' means (D417)", {
  m <- pex_example("hiv")
  p <- pex_run_psa(m, 200, seed = 7, sampling = "antithetic")
  nmb <- m$settings$wtp * p$qaly - p$cost
  pairs <- .pex_pair_means(nmb[, 2] - nmb[, 1])
  expect_length(pairs, 100L)
  expect_equal(.pex_psa_inmb_se(p), stats::sd(pairs) / 10)
  cv <- pex_convergence(p)
  expect_equal((cv$upper[200] - cv$inmb[200]) / stats::qnorm(0.975), stats::sd(pairs) / 10)
  expect_true(all(is.na(cv$lower[1:3])))
})
