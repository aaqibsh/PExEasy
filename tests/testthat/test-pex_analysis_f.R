# Tests for R/pex_analysis_f.R

test_that("pex_icer finds the frontier with strong and extended dominance", {
  x <- pex_icer(cost = c(0, 10000, 30000, 25000, 35000),
                effect = c(0, 1, 1.5, 1.2, 1.4),
                strategy = c("A", "B", "C", "D", "E"))
  expect_equal(x$strategy, c("A", "B", "D", "C", "E"))
  expect_equal(x$status, c("reference", "frontier", "extendedly dominated",
                           "frontier", "dominated"))
  expect_equal(x$icer[x$strategy == "B"], 10000)
  expect_equal(x$icer[x$strategy == "C"], 40000)
  expect_equal(x$compared_to[x$strategy == "C"], "B")
  expect_true(is.na(x$icer[x$strategy == "D"]))
  expect_match(x$note[x$strategy == "E"], "C")
})

test_that("pex_icer handles dominance, ties and single strategies", {
  x <- pex_icer(c(100, 50), c(1, 2), c("old", "new"))
  expect_equal(x$status[x$strategy == "old"], "dominated")
  expect_equal(x$status[x$strategy == "new"], "reference")
  x <- pex_icer(c(100, 100, 200), c(1, 1, 2), c("a", "b", "c"))
  expect_equal(x$status, c("reference", "identical", "frontier"))
  expect_equal(x$icer[3], 100)
  x <- pex_icer(c(100, 100), c(1, 2), c("a", "b"))
  expect_equal(x$status[x$strategy == "a"], "dominated")
  x <- pex_icer(5, 1, "only")
  expect_equal(x$status, "reference")
  expect_error(pex_icer(c(1, NA), c(1, 2), c("a", "b")), "finite")
})

test_that("pex_compare labels every quadrant of the CE plane", {
  x <- pex_compare(cost = c(100, 200, 50, 300, 20),
                   effect = c(1, 2, 2, 0.5, 0.5),
                   strategy = c("ref", "ne", "se", "nw", "sw"),
                   comparator = "ref", wtp = 50)
  expect_equal(x$strategy, c("ne", "se", "nw", "sw"))
  expect_equal(x$inc_cost, c(100, -50, 200, -80))
  expect_equal(x$inc_effect, c(1, 1, -0.5, -0.5))
  expect_equal(x$icer, c(100, NA, NA, 160))
  expect_equal(x$inmb, 50 * x$inc_effect - x$inc_cost)
  expect_true(all(mapply(grepl, c("more costly, more effective", "dominant",
                                  "dominated", "less costly, less effective"),
                         x$quadrant)))
  expect_equal(x$cost_effective, c(FALSE, TRUE, FALSE, TRUE))
  expect_error(pex_compare(1, 1, "a", "zzz", 1), "comparator")
})

test_that("parameter sampling is reproducible and recovers the moments", {
  m <- pex_test_three_state()
  s1 <- pex_sample_parameters(m, n_sim = 5, seed = 42)
  s2 <- pex_sample_parameters(m, n_sim = 5, seed = 42)
  s3 <- pex_sample_parameters(m, n_sim = 5, seed = 43)
  expect_identical(s1, s2)
  expect_false(identical(s1, s3))
  expect_equal(colnames(s1), m$parameters$name)
  expect_equal(unname(s1[, "c_new"]), rep(500, 5))

  par <- data.frame(
    name = c("b", "g", "n", "l", "u", "t"),
    value = c(0.3, 50, 2, 0.7, 5, 4),
    dist = c("beta", "gamma", "normal", "lognormal", "uniform", "triangular"),
    se = c(0.05, 10, 0.5, 0.2, NA, NA),
    min = c(NA, NA, NA, NA, 2, 1), max = c(NA, NA, NA, NA, 8, 10))
  m2 <- pex_model(states = c("A", "B"), strategies = "s", parameters = par)
  s <- pex_sample_parameters(m2, n_sim = 40000, seed = 1)
  expect_equal(mean(s[, "b"]), 0.3, tolerance = 0.01)
  expect_equal(sd(s[, "b"]), 0.05, tolerance = 0.03)
  expect_equal(mean(s[, "g"]), 50, tolerance = 0.01)
  expect_equal(sd(s[, "g"]), 10, tolerance = 0.03)
  expect_equal(mean(s[, "n"]), 2, tolerance = 0.01)
  expect_equal(median(s[, "l"]), 0.7, tolerance = 0.01)
  expect_equal(sd(log(s[, "l"])), 0.2, tolerance = 0.03)
  expect_true(all(s[, "u"] >= 2 & s[, "u"] <= 8))
  expect_equal(mean(s[, "t"]), (1 + 4 + 10) / 3, tolerance = 0.01)
  expect_true(all(s[, "t"] >= 1 & s[, "t"] <= 10))
})

test_that("PSA results equal deterministic runs at the sampled values", {
  m <- pex_test_three_state()
  psa <- pex_run_psa(m, n_sim = 4, seed = 7)
  expect_s3_class(psa, "pex_psa")
  expect_equal(dim(psa$cost), c(4, 2))
  for (i in 1:4) {
    m_i <- m
    m_i$parameters$value <- unname(psa$params[i, m$parameters$name])
    det <- pex_run(m_i)$summary
    expect_equal(unname(psa$cost[i, ]), det$cost)
    expect_equal(unname(psa$qaly[i, ]), det$qaly)
    expect_equal(unname(psa$ly[i, ]), det$ly)
  }
  expect_identical(pex_run_psa(m, n_sim = 4, seed = 7)$cost, psa$cost)
})

test_that("PSA in chunks gives the same answer as one batch", {
  m <- pex_test_three_state()
  a <- pex_run_psa(m, n_sim = 25, seed = 3)
  b <- pex_run_psa(m, n_sim = 25, seed = 3, chunk_size = 7)
  expect_equal(a$cost, b$cost)
  expect_equal(a$qaly, b$qaly)
  expect_error(pex_run_psa(m, n_sim = 0), "between 1 and 1,000,000")
  expect_error(pex_run_psa(m, n_sim = 5, chunk_size = 2.5), "of at least 1")
})

test_that("PSA summary reports means and intervals", {
  psa <- pex_run_psa(pex_test_three_state(), n_sim = 50, seed = 1)
  sm <- summary(psa, wtp = 20000)
  expect_equal(sm$results$strategy, c("Old", "New"))
  expect_equal(sm$results$cost_mean, unname(colMeans(psa$cost)))
  expect_true(all(sm$results$cost_lower <= sm$results$cost_upper))
  expect_equal(sum(sm$prob_cost_effective$prob), 1)
  expect_output(print(sm), "New")
})

test_that("CEAC probabilities sum to one and EVPI is non-negative", {
  psa <- pex_run_psa(pex_test_three_state(), n_sim = 200, seed = 11)
  wtp <- c(0, 5000, 20000, 50000)
  ceac <- pex_ceac(psa, wtp)
  expect_equal(nrow(ceac), 8)
  expect_equal(unname(tapply(ceac$prob, ceac$wtp, sum)), rep(1, 4))
  expect_equal(unname(tapply(ceac$optimal, ceac$wtp, sum)), rep(1, 4))
  evpi <- pex_evpi(psa, wtp)
  expect_true(all(evpi$evpi >= 0))
  nmb <- 20000 * psa$qaly - psa$cost
  expect_equal(evpi$evpi[evpi$wtp == 20000],
               mean(apply(nmb, 1, max)) - max(colMeans(nmb)))
})

test_that("EVPI is zero and CEAC is 0/1 without uncertainty", {
  m <- pex_test_three_state()
  m$parameters$dist <- "fixed"
  psa <- pex_run_psa(m, n_sim = 10, seed = 1)
  expect_equal(pex_evpi(psa, c(0, 1e5))$evpi, c(0, 0))
  ceac <- pex_ceac(psa, 1e5)
  expect_setequal(ceac$prob, c(0, 1))
})

test_that("CEAC and EVPI agree with dampack and BCEA", {
  # Reference values from dampack 1.0.2.1000 (ceac(), calc_evpi()) and BCEA
  # 2.4.83 (multi.ce()), which give the same numbers for these samples.
  set.seed(2026)
  n <- 400
  cost <- cbind(rnorm(n, 10000, 2000), rnorm(n, 15000, 3000), rnorm(n, 22000, 4000))
  qaly <- cbind(rnorm(n, 5, 0.5), rnorm(n, 5.3, 0.6), rnorm(n, 5.45, 0.7))
  psa <- structure(list(strategies = c("A", "B", "C"), cost = cost, qaly = qaly),
                   class = "pex_psa")
  wtp <- c(0, 20000, 50000)
  ceac <- pex_ceac(psa, wtp)
  expect_equal(ceac$prob, c(0.93, 0.07, 0, 0.325, 0.375, 0.3, 0.2225, 0.35, 0.4275))
  expect_equal(ceac$strategy[ceac$optimal], c("A", "B", "C"))
  expect_equal(pex_evpi(psa, wtp)$evpi,
               c(109.91338986, 8629.76448985, 21384.84093475))
})

test_that("DSA runs equal manual runs at each bound", {
  m <- pex_test_three_state()
  dsa <- pex_run_dsa(m)
  expect_s3_class(dsa, "pex_dsa")
  varied <- m$parameters$name[!is.na(m$parameters$dsa_low)]
  expect_setequal(unique(dsa$runs$parameter), varied)
  row <- dsa$runs[dsa$runs$parameter == "hr_new" & dsa$runs$bound == "low" &
                    dsa$runs$strategy == "New", ]
  m_low <- m
  m_low$parameters$value[m$parameters$name == "hr_new"] <- 0.4
  det <- pex_run(m_low)$summary
  expect_equal(row$value, 0.4)
  expect_equal(row$cost, det$cost[det$strategy == "New"])
  expect_equal(row$qaly, det$qaly[det$strategy == "New"])
  expect_equal(dsa$base$cost, pex_run(m)$summary$cost)
})

test_that("pex_tornado sorts by the width of the effect", {
  dsa <- pex_run_dsa(pex_test_three_state())
  tor <- pex_tornado(dsa, intervention = "New", outcome = "inmb", wtp = 20000)
  expect_equal(tor$range, sort(tor$range, decreasing = TRUE))
  expect_equal(tor$range, abs(tor$high_result - tor$low_result))
  base <- pex_run(pex_test_three_state())$summary
  expect_equal(tor$base_result[1],
               20000 * (base$qaly[2] - base$qaly[1]) - (base$cost[2] - base$cost[1]))
  tor_icer <- pex_tornado(dsa, intervention = "New", outcome = "icer")
  expect_equal(nrow(tor_icer), nrow(tor))
  expect_error(pex_tornado(dsa, intervention = "Old"), "comparator")
})

test_that("pex_dsa_fill_ranges fills blanks from the distributions", {
  m <- pex_test_three_state()
  m$parameters$dsa_low[1] <- NA
  m$parameters$dsa_high[1] <- NA
  filled <- pex_dsa_fill_ranges(m)
  expect_equal(filled$parameters$dsa_low[1], qgamma_mse(0.025, 0.2, 0.04))
  expect_equal(filled$parameters$dsa_high[1], qgamma_mse(0.975, 0.2, 0.04))
  expect_equal(filled$parameters$dsa_low[2], 0.4)
  expect_true(is.na(filled$parameters$dsa_low[4]))
  over <- pex_dsa_fill_ranges(m, overwrite = TRUE)
  expect_equal(over$parameters$dsa_low[2], qlnorm(0.025, log(0.6), 0.1))
})
