test_that("the PSA, net benefit and spider plots draw and return their data", {
  m <- pex_example("hiv")
  psa <- pex_run_psa(m, n_sim = 60L, seed = 1L)
  wtp <- m$settings$wtp
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  inmb <- wtp * (psa$qaly[, "Combination"] - psa$qaly[, "Monotherapy"]) -
    (psa$cost[, "Combination"] - psa$cost[, "Monotherapy"])
  expect_equal(pex_plot_psa_distribution(psa)$value, unname(inmb))
  expect_equal(nrow(pex_plot_psa_distribution(psa, "cost")), 120L)
  s <- pex_plot_psa_scatter(psa, "rr_comb")
  expect_equal(s$inmb, unname(inmb))
  expect_true(is.finite(attr(s, "spearman")))
  nb <- pex_plot_net_benefit(psa)
  expect_equal(as.vector(tapply(nb$optimal, nb$wtp, sum)), rep(1L, 201L))
  expect_equal(nb$nmb[nb$wtp == 0], -unname(colMeans(psa$cost)))
  expect_silent(pex_plot_net_benefit(pex_run(m), wtp = 10000))
  ow <- pex_oneway(m, parameters = c("rr_comb", "c_med_A"), n = 5L)
  sp <- pex_plot_spider(ow)
  expect_equal(nrow(sp), 10L)
  expect_equal(sp$change[sp$parameter == "rr_comb"],
               (ow$parameters$low[1L] + (0:4) * diff(unlist(ow$parameters[1L, 2:3])) / 4 -
                  0.509) / 0.509)
  expect_error(pex_plot_psa_scatter(psa, "nope"), "sampled inputs")
  expect_error(pex_plot_psa_distribution(psa, intervention = "Monotherapy"), "differ")
})

test_that("pex_psa_extremes() compares the extreme samples' inputs (item 124)", {
  psa <- pex_run_psa(pex_example("hiv"), n_sim = 200, seed = 1)
  ex <- pex_psa_extremes(psa, share = 0.1)
  expect_s3_class(ex, "pex_psa_extremes")
  expect_identical(attr(ex, "n_extreme"), 20)
  expect_true(all(diff(abs(ex$difference)) <= 0))
  expect_error(pex_psa_extremes(psa, share = 0.9), "at most 0.5")
})
