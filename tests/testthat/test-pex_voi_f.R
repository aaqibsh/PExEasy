test_that("the nested EVPPI is close to the regression's (item 127)", {
  m <- pex_example("hiv")
  ne <- pex_evppi_nested(m, "rr_comb", n_outer = 200, n_inner = 300, wtp = 8000, seed = 7)
  psa <- pex_run_psa(m, n_sim = 3000, seed = 1)
  reg <- pex_evppi(psa, 8000, parameters = "rr_comb")$evppi
  expect_lt(abs(ne$evppi - reg), 4 * ne$se + 20)
  expect_error(pex_evppi_nested(m, "c_zido"), "no distribution")
})

test_that("pex_voi_check() gives the regression's fitted values and residuals (item 127)", {
  psa <- pex_run_psa(pex_example("hiv"), n_sim = 500, seed = 1)
  chk <- pex_voi_check(psa, "rr_comb")
  expect_s3_class(chk, "pex_voi_check")
  inb <- psa$model$settings$wtp * (psa$qaly[, 2] - psa$qaly[, 1]) - (psa$cost[, 2] - psa$cost[, 1])
  expect_equal(unname(drop(chk$fitted + chk$residuals)), unname(inb))
  expect_true(chk$r2 > 0 && chk$r2 < 1)
})

test_that("pex_evic() values each subgroup's best strategy (item 127)", {
  m <- pex_set_subgroups(pex_example("thr"), data.frame(age_init = c(40, 85), sex = c(0, 1)),
                         names = c("Women 40", "Men 85"), weights = c(2, 1))
  e <- pex_evic(pex_run_subgroups(m), wtp = 2200)
  expect_s3_class(e, "pex_evic")
  expect_gt(e$evic, 0)
  expect_identical(e$subgroups$best, c("NP1", "Standard"))
  expect_equal(e$evic, sum(e$subgroups$weight * (e$subgroups$nb_best - e$subgroups$nb_for_all)))
})
