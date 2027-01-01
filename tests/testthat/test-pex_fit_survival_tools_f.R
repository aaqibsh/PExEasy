
test_that("an average of fitted curves has its formulas and can follow a Kaplan-Meier curve (D415)", {
  set.seed(1)
  n <- 300
  tt <- stats::rweibull(n, 1.5, 4)
  cc <- stats::runif(n, 1, 8)
  d <- data.frame(time = pmin(tt, cc), event = as.numeric(tt <= cc),
                  arm = rep(c("a", "b"), length.out = n))
  fits <- pex_fit_survival(d, "time", "event", "os",
                           distributions = c("weibull", "lognormal", "gompertz"))
  avg <- pex_average_curves(fits)
  expect_identical(nrow(avg$formulas), 1L)
  by_arm <- pex_average_curves(pex_fit_survival(d, "time", "event", "os", group = "arm",
                                                distributions = c("weibull", "lognormal")))
  expect_identical(by_arm$formulas$arm, c("a", "b"))
  j <- pex_km_tail(fits, at = 3, distribution = "average")
  km <- .pex_kaplan_meier(d$time, d$event)
  s_km <- function(t) c(1, km$survival)[findInterval(t, c(0, km$time))]
  times <- c(0.5, 1.7, 2.9, 3, 5, 8)
  got <- .pex_fit_survival_values(j, 1L, times)
  s_avg <- .pex_fit_survival_values(avg, 1L, times)
  expect_equal(got[1:3], s_km(times[1:3]))
  expect_equal(got[4:6], s_km(3) * s_avg[4:6] / s_avg[4])
  expect_match(pex_km_tail(fits, 3, "average", fit = "after")$curve$label, "fitted to the data")
  expect_error(pex_km_tail(fits, 3, "logistic"), "or \"average\"")
})
