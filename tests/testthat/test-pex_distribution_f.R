test_that("pex_distribution makes a parameter's distribution from what is reported (D256)", {
  d <- pex_distribution("beta", events = 12, n = 100)
  expect_equal(c(d$value, d$se), c(0.12, sqrt(0.12 * 0.88 / 101)))
  expect_equal(unname(d$quantiles[c(1L, 5L)]), qbeta(c(0.025, 0.975), 12, 88))
  ln <- pex_distribution("lognormal", value = 0.402, lower = 0.186, upper = 0.868)
  expect_equal(ln$se, (log(0.868) - log(0.186)) / (2 * qnorm(0.975)))
  m <- pex_distribution("lognormal", mean = 1000, sd = 500)
  expect_equal(c(m$mean, m$sd), c(1000, 500))
  expect_match(m$note, "median")
  g <- pex_distribution("gamma", events = 30, time = 120)
  expect_equal(unname(g$quantiles[3L]), qgamma(0.5, 30, 120))
  expect_equal(pex_distribution("pert", min = 1, value = 2, max = 6)$mean, 2.5)
  q <- pex_distribution("gamma", median = 1200, q1 = 900, q3 = 1700)
  expect_equal(unname(q$quantiles[c(2L, 4L)]), c(900, 1700), tolerance = 0.05)
  expect_error(pex_distribution("beta", value = 0.5, se = 0.6), "standard error below")
  expect_error(pex_distribution("beta", value = 0.3, lower = 0.2), "give 'value'")
  hiv <- pex_set_distribution(pex_example("hiv"), "rr_comb", ln)
  row <- hiv$parameters[hiv$parameters$name == "rr_comb", ]
  expect_identical(row$dist, "lognormal")
  expect_equal(c(row$value, row$se), c(0.402, ln$se))
  expect_error(pex_set_distribution(pex_example("hiv"), "nope", ln), "no parameter")
  pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  expect_invisible(plot(d))
})

test_that("a beta or gamma prior is updated with new data (D259)", {
  b <- pex_distribution("beta", value = 0.2, se = sqrt(2 * 8 / (100 * 11)))
  post <- pex_distribution("beta", prior = b, events = 3, n = 10)
  expect_equal(c(post$value, post$se), c(0.25, sqrt(5 * 15 / (400 * 21))))
  g <- pex_distribution("gamma", value = 0.2, se = sqrt(4) / 20)
  gp <- pex_distribution("gamma", prior = g, events = 6, time = 30)
  expect_equal(c(gp$value, gp$se), c(10 / 50, sqrt(10) / 50))
  expect_error(pex_distribution("gamma", prior = b, events = 1, time = 2), "only beta and gamma")
})

test_that("pex_elicit fits each expert and pools them (D260)", {
  j <- data.frame(expert = rep(c("A", "B"), each = 3), probability = rep(c(0.05, 0.5, 0.95), 2),
                  value = c(0.10, 0.20, 0.35, 0.15, 0.30, 0.45))
  e <- pex_elicit(j, "beta")
  expect_s3_class(e$pooled, "pex_distribution")
  cdf <- function(v, s, x) {
    k <- v * (1 - v) / s^2 - 1
    pbeta(x, v * k, (1 - v) * k)
  }
  q50 <- e$quantiles[["50%"]]
  expect_equal(mean(cdf(e$experts$value, e$experts$se, q50)), 0.5, tolerance = 1e-6)
  n <- pex_elicit(data.frame(expert = "A", probability = c(0.25, 0.5, 0.75),
                             value = c(10 - 0.6745, 10, 10 + 0.6745)), "normal")
  expect_equal(c(n$pooled$value, n$pooled$se), c(10, 1), tolerance = 1e-3)
  chips <- data.frame(expert = "A", upper = c(0.1, 0.2, 0.3, 0.4), chips = c(2, 5, 2, 1))
  expect_equal(pex_elicit(chips, "beta")$judgments$probability, c(0.2, 0.7, 0.9))
  expect_error(pex_elicit(j[1, ], "beta"), "two or more")
})

test_that("distributions are fitted to data by maximum likelihood (item 121)", {
  set.seed(1)
  costs <- rgamma(200, 2, 0.001)
  f <- pex_fit_distribution(costs)
  a <- f$args$gamma[[1L]]
  expect_equal(log(a) - digamma(a), log(mean(costs)) - mean(log(costs)), tolerance = 1e-8)
  expect_identical(f$best, "gamma")
  expect_match(f$table$note[f$table$distribution == "beta"], "between 0 and 1")
  d <- pex_distribution("gamma", data = costs)
  expect_equal(c(d$value, d$se), c(mean(costs), sd(costs) / sqrt(200)))
  expect_error(pex_distribution("gamma", data = costs, value = 1), "without")
})

test_that("several series are fitted and their rank correlations kept (item 168)", {
  set.seed(2)
  d <- data.frame(cost = rgamma(200, 2, 0.001))
  d$util <- stats::plogis(stats::qlogis(0.7) - 0.0003 * (d$cost - 2000) + rnorm(200, 0, 0.3))
  fs <- pex_fit_distribution(d)
  expect_s3_class(fs, "pex_distribution_fit_set")
  expect_equal(fs$table$best, c("gamma", "beta"))
  expect_equal(fs$correlation[1, 2], stats::cor(d$cost, d$util, method = "spearman"))
  m <- pex_example("sick_sicker")
  dd <- data.frame(c_S1 = rgamma(50, 4, 0.001))
  dd$c_S2 <- dd$c_S1 * 2 + rgamma(50, 4, 0.002)
  m2 <- pex_set_rank_correlations(m, dd)
  row <- m2$correlations[m2$correlations$parameter_1 == "c_S1", ]
  expect_equal(row$kind, "rank")
  expect_equal(row$correlation, stats::cor(dd$c_S1, dd$c_S2, method = "spearman"))
  expect_error(pex_set_rank_correlations(m, dd["c_S1"]), "two or more")
})
