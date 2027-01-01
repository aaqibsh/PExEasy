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

test_that("the EVPPI by binning and linear regression is near the regression's (item 171)", {
  psa <- pex_run_psa(pex_example("hiv"), n_sim = 2000, seed = 1)
  pars <- c("rr_comb", "c_med_A", "c_med_C")
  reg <- pex_evppi(psa, wtp = 6300, parameters = pars)
  bin <- pex_evppi(psa, wtp = 6300, parameters = pars, method = "binning")
  lin <- pex_evppi(psa, wtp = 6300, parameters = pars, method = "linear")
  expect_equal(bin$evppi[match(reg$parameter, bin$parameter)], reg$evppi, tolerance = 0.1)
  expect_equal(lin$evppi[match(reg$parameter, lin$parameter)], reg$evppi, tolerance = 0.1)
  expect_error(pex_evppi(psa, parameters = list(c("rr_comb", "c_med_A")), method = "binning"),
               "single parameters")
  expect_error(pex_evppi(psa, method = "linear", se = TRUE), "regression method only")
})

test_that("calculations that do not change over the cycles are EVPPI inputs (item 173)", {
  psa <- pex_run_psa(pex_example("hiv"), n_sim = 1000, seed = 1)
  ev <- pex_evppi(psa, wtp = 6300, parameters = list("p_AB", Mix = c("p_AB", "rr_comb")))
  expect_true(all(ev$evppi >= 0))
  expect_error(pex_evppi(psa, wtp = 6300, parameters = "rr"), "changes over the cycles")
  dr <- pex_psa_drivers(psa, calculations = "p_AB")
  expect_true("p_AB" %in% dr$parameter)
})

test_that("PSA subsets, output values, variance VOI and metamodels (items 172, 174, 178)", {
  psa <- pex_run_psa(pex_example("hiv"), n_sim = 1000, seed = 1)
  keep <- psa$params[, "rr_comb"] > 0.55
  sub <- pex_psa_subset(psa, keep)
  expect_equal(nrow(sub$cost), sum(keep))
  expect_equal(sub$params, psa$params[keep, , drop = FALSE])
  expect_error(pex_psa_subset(psa, 1), "two samples")
  v <- pex_psa_values(psa, "cost", "Combination", "Monotherapy")
  expect_equal(v, unname(psa$cost[, 2] - psa$cost[, 1]))
  vv <- pex_evppi_variance(psa, "inc_cost", parameters = c("rr_comb", "c_med_A", "c_med_C"))
  expect_true(all(vv$share >= 0 & vv$share <= 1))
  expect_equal(vv$parameter[1L], "c_med_A")
  mm <- pex_metamodel(psa, "rr_comb", wtp = 6300)
  expect_s3_class(mm, "pex_metamodel")
  expect_true(all(mm$best %in% psa$strategies))
  mm2 <- pex_metamodel(psa, c("rr_comb", "c_med_A"))
  pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_silent(plot(mm2))
})

test_that("a study on a PSA's subset draws past every random number the PSA drew (D417)", {
  psa <- pex_run_psa(pex_example("hiv"), 200, seed = 1)
  sub <- pex_psa_subset(psa, 1:100)
  expect_identical(.pex_psa_draws(sub, sub$model), .pex_psa_draws(psa, psa$model))
  expect_identical(pex_psa_subset(sub, 1:50)$drawn, 200L)
})

test_that("the binning EVPPI of a parameter that does not vary is 0 (D417)", {
  psa <- pex_run_psa(pex_example("hiv"), 200, seed = 1)
  expect_identical(pex_evppi(psa, 20000, "c_zido", method = "binning")$evppi, 0)
})
