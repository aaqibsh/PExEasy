test_that("pex_qaly_auc takes the area under each patient's utilities (D313)", {
  d <- data.frame(id = rep(1:4, each = 3), time = rep(c(0, 0.5, 1), 4),
                  utility = c(0.6, 0.7, 0.8, 0.5, 0.5, 0.6, 0.7, 0.8, 0.9, 0.4, 0.6, 0.7),
                  arm = rep(c("A", "B"), each = 6))
  q <- pex_qaly_auc(d, group = "arm")
  expect_equal(q$qaly, c(0.7, 0.525, 0.8, 0.575))
  s <- attr(q, "summary")
  fit <- lm(qaly ~ group + baseline, data = q)
  expect_equal(s$difference[2], 0.075)
  expect_equal(s$adjusted_difference[2], unname(coef(fit)["groupB"]))
  expect_equal(s$adjusted_se[2], unname(summary(fit)$coefficients["groupB", 2]))
  expect_error(pex_qaly_auc(d[-1, ], time = "when"), "no column")
})

test_that("pex_trial_cea bootstraps within arms and gives a PSA (D314)", {
  set.seed(2)
  d <- data.frame(arm = rep(c("Usual", "New"), each = 80),
                  cost = c(rgamma(80, 4, 0.004), rgamma(80, 4, 0.0033)),
                  baseline = runif(160, 0.5, 0.8))
  d$qaly <- 0.3 + 0.8 * d$baseline + ifelse(d$arm == "New", 0.04, 0) + rnorm(160, 0, 0.05)
  x <- pex_trial_cea(d, "arm", "cost", "qaly", baseline = "baseline", n_boot = 200)
  fit <- lm(qaly ~ factor(arm, levels = c("Usual", "New")) + baseline, data = d)
  expect_equal(x$estimate$inc_qaly[2], unname(coef(fit)[2]))
  expect_equal(x$estimate$inc_cost[2],
               mean(d$cost[d$arm == "New"]) - mean(d$cost[d$arm == "Usual"]))
  e <- x$estimate
  expect_true(e$inc_qaly_low[2] < e$inc_qaly[2] && e$inc_qaly[2] < e$inc_qaly_high[2])
  expect_equal(nrow(pex_ceac(x$psa, wtp = c(0, 20000))), 4L)
})
