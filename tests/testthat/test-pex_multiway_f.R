test_that("a multi-way analysis runs every combination and finds the optimal strategy", {
  m <- pex_example("hiv")
  mw <- pex_multiway(m, c("rr_comb", "c_lami", "c_med_A"),
                     ranges = list(c_lami = c(0, 10000)), n = c(3, 2, 2))
  expect_s3_class(mw, "pex_multiway")
  expect_equal(nrow(mw$grid), 12)
  expect_equal(mw$values$c_lami, c(0, 10000))
  one <- m
  one$parameters$value[one$parameters$name == "rr_comb"] <- mw$grid$rr_comb[5]
  one$parameters$value[one$parameters$name == "c_lami"] <- mw$grid$c_lami[5]
  one$parameters$value[one$parameters$name == "c_med_A"] <- mw$grid$c_med_A[5]
  expect_equal(unname(mw$cost[5, ]), pex_run(one)$summary$cost)
  nmb <- m$settings$wtp * mw$qaly - mw$cost
  expect_identical(mw$grid$optimal, colnames(nmb)[max.col(nmb, ties.method = "first")])
  expect_output(print(mw), "Optimal strategy at")
  expect_s3_class(pex_plot_multiway(mw), "pex_multiway")
  expect_error(pex_multiway(m, "rr_comb"), "two or more different parameters")
  expect_error(pex_multiway(m, c("rr_comb", "nope")), "'nope' is not a parameter")
  expect_error(pex_multiway(m, c("rr_comb", "c_lami"), n = 1), "from 2 to 21")
  expect_error(pex_multiway(m, m$parameters$name[1:5], n = 11), "more than 100,000")
})
