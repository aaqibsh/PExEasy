test_that("predictions from a fitted curve match its formula, with intervals around them", {
  set.seed(1)
  d <- data.frame(years = rexp(120, rep(c(0.3, 0.2), each = 60)), died = rbinom(120, 1, 0.8),
                  arm = rep(c("Standard", "New"), each = 60))
  fits <- pex_fit_survival(d, "years", "died", "os", group = "arm",
                           distributions = c("weibull", "exponential"))
  w <- fits$weibull
  p <- pex_survival_predict(fits, times = c(0, 1, 5), n_sim = 200, distribution = "weibull")
  expect_s3_class(p, "pex_survival_predict")
  expect_equal(nrow(p), 6)
  v <- stats::setNames(w$parameters$value, w$parameters$name)
  first <- p[p$time == 1, ][1, ]
  expect_equal(first$estimate,
               stats::pweibull(1, v[["os_shape"]], v[["os_scale"]], lower.tail = FALSE))
  expect_true(all(p$lower <= p$estimate & p$estimate <= p$upper))
  expect_equal(p$estimate[p$time == 0], c(1, 1))
  h <- pex_survival_predict(w, times = 2, type = "hazard", n_sim = 0)
  rate <- v[["os_shape"]] / v[["os_scale"]] * (2 / v[["os_scale"]])^(v[["os_shape"]] - 1)
  expect_equal(h$estimate[1], rate, tolerance = 1e-6)
  expect_true(all(is.na(h$lower)))
  ch <- pex_survival_predict(w, times = 3, type = "cumhaz", n_sim = 0)
  expect_equal(ch$estimate[1], (3 / v[["os_scale"]])^v[["os_shape"]])
  expect_output(print(p), "intervals from 200 draws")
  expect_s3_class(pex_plot_survival_predict(p), "pex_survival_predict")
  expect_error(pex_survival_predict(fits, times = -1), "at least 0")
  expect_error(pex_survival_predict(fits, 1, distribution = "gamma"), "one of the fitted curves")
})

test_that("the hazard ratio divides two profiles' hazards draw by draw (item 119)", {
  set.seed(2)
  d <- data.frame(years = rexp(160, rep(c(0.3, 0.2), each = 80)), died = 1,
                  arm = rep(c("Old", "New"), each = 80))
  fits <- pex_fit_survival(d, "years", "died", "os", group = "arm",
                           distributions = c("weibull", "lognormal"))
  hr <- pex_survival_predict(fits, c(1, 4), type = "hazard_ratio", distribution = "weibull",
                             n_sim = 200)
  expect_equal(hr$estimate[1], hr$estimate[2])
  expect_true(all(hr$lower < hr$estimate & hr$estimate < hr$upper))
  h <- pex_survival_predict(fits, 2, type = "hazard", distribution = "lognormal", n_sim = 0)
  r <- pex_survival_predict(fits, 2, type = "hazard_ratio", distribution = "lognormal",
                            n_sim = 0, reference = "Old")
  expect_equal(r$estimate, h$estimate[h$arm == "New"] / h$estimate[h$arm == "Old"])
  expect_error(pex_survival_predict(fits, 0, type = "hazard_ratio"), "above 0")
  expect_error(pex_survival_predict(fits, 1, type = "hazard_ratio", reference = "Neither"),
               "'reference'")
})

test_that("predictions give contrasts, restricted means and quantiles (items 163, 170)", {
  curve <- pex_survival_curve("os", "weibull", shape = 1, scale = 2)
  rmst <- pex_survival_predict(curve, c(1, 4), type = "rmst", n_sim = 0)
  expect_equal(rmst$estimate, 2 * (1 - exp(-c(1, 4) / 2)), tolerance = 1e-6)
  q <- pex_survival_predict(curve, type = "quantile", probs = 0.5, n_sim = 0)
  expect_equal(q$estimate, 2 * log(2), tolerance = 1e-4)
  expect_true("probability" %in% names(q))
  cured <- pex_survival_curve("os", "weibull", shape = 1, scale = 2, cure = "mixture",
                              theta = 0.4)
  expect_true(is.na(pex_survival_predict(cured, type = "quantile", probs = 0.7,
                                         n_sim = 0)$estimate))
  set.seed(1)
  d <- data.frame(years = rexp(200, rep(c(0.3, 0.2), each = 100)), died = 1,
                  arm = rep(c("A", "B"), each = 100))
  fits <- pex_fit_survival(d, "years", "died", "os", group = "arm", distributions = "weibull")
  s <- pex_survival_predict(fits, c(1, 3), n_sim = 0)
  diff <- pex_survival_predict(fits, c(1, 3), type = "difference", n_sim = 50)
  expect_equal(diff$estimate, s$estimate[s$arm == "B"] - s$estimate[s$arm == "A"])
  expect_equal(attr(diff, "reference"), "A")
  expect_error(pex_survival_predict(curve, 1, type = "ratio"), "two profiles")
  expect_error(pex_plot_survival_predict(q), "not drawn over time")
})
