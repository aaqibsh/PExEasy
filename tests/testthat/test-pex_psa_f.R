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
