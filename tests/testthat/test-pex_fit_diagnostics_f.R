fits_two <- function() {
  set.seed(4)
  d <- data.frame(years = rweibull(240, 1.4, rep(c(4, 6), each = 120)),
                  died = rbinom(240, 1, 0.85), arm = rep(c("Old", "New"), each = 120))
  pex_fit_survival(d, "years", "died", "os", group = "arm",
                   distributions = c("weibull", "lognormal"))
}

test_that("pex_fit_estimates gives each parameter with an interval on its scale (item 119)", {
  f <- fits_two()
  est <- pex_fit_estimates(f)
  w <- est[est$distribution == "Weibull" & est$parameter == "os_shape", ]
  p <- f$weibull$parameters
  se <- p$se[p$name == "os_shape"]
  expect_equal(w$lower, w$estimate * exp(-qnorm(0.975) * se))
  expect_equal(w$upper, w$estimate * exp(qnorm(0.975) * se))
  coef <- est[est$scale == "natural", ][1L, ]
  expect_equal(coef$upper - coef$estimate, coef$estimate - coef$lower)
  expect_equal(nrow(pex_fit_estimates(f$weibull)), nrow(p))
  expect_error(pex_fit_estimates(f, level = 1), "'level'")
})

test_that("Cox-Snell residuals are each person's cumulative hazard at their time (item 119)", {
  f <- fits_two()
  r <- pex_fit_residuals(f, "weibull")
  dat <- attr(f, "data")
  i <- which(dat$group == 2L)[1L]
  expect_equal(r$residual[i], -log(.pex_fit_survival_values(f$weibull, 2L, dat$time[i])))
  na <- .pex_nelson_aalen(c(1, 2, 2, 3), c(1, 1, 0, 1))
  expect_equal(na$cumhaz, c(1 / 4, 1 / 4 + 1 / 3, 1 / 4 + 1 / 3 + 1))
  expect_silent(plot(f, type = "residuals"))
  expect_silent(plot(f, type = "hazard_ratio"))
})

test_that("residuals and the hazard ratio plot refuse what they cannot draw", {
  set.seed(5)
  d <- data.frame(years = rexp(80, 0.3), died = 1, age = runif(80, 50, 70))
  one <- pex_fit_survival(d, "years", "died", "os", distributions = "weibull")
  expect_error(plot(one, type = "hazard_ratio"), "two groups or more")
  cov <- pex_fit_survival(d, "years", "died", "os", distributions = "weibull",
                          covariates = "age")
  expect_error(pex_fit_residuals(cov), "covariates")
})
