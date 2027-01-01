visits_test <- function() {
  data.frame(id = rep(1:4, each = 3), year = rep(0:2, 4),
             state = c("Healthy", "Healthy", "Sick", "Healthy", "Sick", "Dead",
                       "Healthy", "Healthy", "Healthy", "Sick", "Sick", "Dead"))
}

test_that("pex_transition_counts() counts moves between visits (item 192)", {
  tc <- pex_transition_counts(visits_test(), "id", "year", "state")
  expect_equal(unname(tc$counts["Healthy", ]), c(3, 2, 0))
  expect_equal(unname(tc$counts["Sick", ]), c(0, 1, 2))
  expect_equal(unname(tc$n), c(5, 3, 0))
  expect_equal(tc$interval, 1)
  expect_error(pex_transition_counts(visits_test(), "id", "year", "nope"), "no column")
})

test_that("pex_add_transition_counts() writes Dirichlet probabilities (item 192)", {
  tc <- pex_transition_counts(visits_test(), "id", "year", "state")
  m <- pex_model(states = data.frame(name = c("Healthy", "Sick", "Dead"),
                                     dead = c(FALSE, FALSE, TRUE)),
                 strategies = c("A", "B"),
                 state_values = data.frame(strategy = "", state = c("Healthy", "Sick"),
                                           value = "utility", expression = c("1", "0.6")))
  m1 <- pex_add_transition_counts(m, tc, prior = 1)
  expect_equal(m1$parameters$value[m1$parameters$name == "p_Healthy_Sick"], 3 / 8)
  expect_setequal(m1$dirichlet$group, c("from_Healthy", "from_Sick"))
  expect_true(any(m1$transitions$from == "Dead" & m1$transitions$expression == "1"))
  expect_false(any(pex_validate(m1)$severity == "error"))
  m0 <- pex_add_transition_counts(m, tc, strategies = "A")
  expect_false(any(m0$transitions$strategy == "B" & m0$transitions$from == "Healthy"))
  expect_false("p_Healthy_Dead" %in% m0$parameters$name)
})

test_that("pex_fit_mlogit() recovers a multinomial logit (item 194)", {
  set.seed(1)
  n <- 4000
  d <- data.frame(from = "Well", age = stats::runif(n, 40, 80))
  e1 <- -4 + 0.05 * d$age
  e2 <- -5 + 0.04 * d$age
  p1 <- exp(e1) / (1 + exp(e1) + exp(e2))
  p2 <- exp(e2) / (1 + exp(e1) + exp(e2))
  u <- stats::runif(n)
  d$to <- ifelse(u < p1, "Sick", ifelse(u < p1 + p2, "Dead", "Well"))
  fit <- pex_fit_mlogit(d, "from", "to", "age")
  b <- fit$fits$Well$coefficients
  expect_equal(unname(b["Sick", "age"]), 0.05, tolerance = 0.3)
  expect_identical(fit$fits$Well$reference, "Well")
  expect_equal(dim(fit$fits$Well$vcov), c(4L, 4L))
  m <- pex_model(states = data.frame(name = c("Well", "Sick", "Dead"),
                                     dead = c(FALSE, FALSE, TRUE)),
                 strategies = "Care",
                 transitions = data.frame(strategy = "Care", from = "Sick",
                                          to = c("Sick", "Dead"), expression = c("C", "0.1")),
                 state_values = data.frame(strategy = "", state = c("Well", "Sick"),
                                           value = "utility", expression = c("1", "0.6")))
  m <- pex_add_mlogit(m, fit, profile = c(age = 60))
  expect_true(all(c("b_Well_Sick_int", "x_age", "eta_Well_Dead") %in%
                    c(m$parameters$name, m$calculations$name)))
  expect_false(any(pex_validate(m)$severity == "error"))
  p_sick <- exp(sum(b["Sick", ] * c(1, 60))) /
    (1 + sum(exp(b %*% c(1, 60))))
  tr <- pex_run(m)$trace$Care
  expect_equal(unname(tr[2L, "Sick"]), p_sick, tolerance = 1e-6)
  expect_error(pex_add_mlogit(m, fit), "profile")
})

test_that("pex_forecast() projects past years (item 193)", {
  f <- pex_forecast(2019:2024, 1000 + 50 * (0:5), 2025:2026)
  expect_equal(f$forecast, c(1300, 1350))
  g <- pex_forecast(2020:2024, 100 * 1.1^(0:4), 2025, "growth")
  expect_equal(g$forecast, 100 * 1.1^5)
  s <- pex_forecast(2020:2024, c(0.05, 0.09, 0.16, 0.24, 0.33), 2025:2030, "logistic")
  expect_true(all(s$forecast < 1) && all(diff(s$forecast) > 0))
  expect_error(pex_forecast(2020:2024, c(0, 0.1, 0.2, 0.3, 0.4), 2025, "logistic"), "shares")
})

test_that("pex_forecast() smooths and fits ARIMA models (item 229)", {
  y <- c(980, 1010, 1070, 1100, 1180, 1210, 1290, 1330, 1390, 1450)
  s <- pex_forecast(2015:2024, y, 2025:2027, "smoothing")
  expect_true(all(diff(s$forecast) > 0) && all(s$lower < s$forecast & s$upper > s$forecast))
  a <- pex_forecast(2015:2024, y, c(2025, 2027), "arima")
  expect_equal(nrow(a), 2L)
  sh <- pex_forecast(2017:2024, c(0.05, 0.07, 0.1, 0.13, 0.17, 0.21, 0.26, 0.3), 2025,
                     "smoothing", scale = "logit")
  expect_true(sh$upper < 1)
  expect_error(pex_forecast(2015:2024, y, 2025.5, "arima"), "spacing")
})
