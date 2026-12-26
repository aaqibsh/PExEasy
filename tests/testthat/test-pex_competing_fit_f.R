test_that("pex_fit_competing recovers a mixture's shares and distributions (item 226)", {
  set.seed(4)
  n <- 3000
  relapse <- runif(n) < 0.6
  t <- ifelse(relapse, rweibull(n, 1.5, 3), rweibull(n, 0.8, 8))
  end <- runif(n, 1, 10)
  d <- data.frame(years = pmin(t, end),
                  cause = ifelse(t <= end, ifelse(relapse, "relapse", "death"), "0"))
  fit <- pex_fit_competing(d, "years", "cause", "cr")
  expect_equal(fit$shares$share, c(0.4, 0.6), tolerance = 0.05)
  expect_equal(fit$parameters$value[-1], c(0.8, 8, 1.5, 3), tolerance = 0.05)
  env <- new.env(parent = PExEasy:::.pex_sandbox())
  p <- fit$parameters
  for (j in seq_len(nrow(p))) assign(p$name[j], p$value[j], envir = env)
  env$cycle_length <- 1
  env$time <- 2
  pr <- vapply(fit$formulas$probability, \(f) eval(str2lang(f), env), 0)
  s0 <- eval(str2lang(fit$formulas$survival[1]), env)
  env$time <- 3
  s1 <- eval(str2lang(fit$formulas$survival[1]), env)
  expect_equal(sum(pr), 1 - s1 / s0)
  m <- pex_add_survival_fit(pex_example("hiv"), fit)
  expect_true(all(p$name %in% m$parameters$name))
  expect_silent(plot(fit))
  expect_error(pex_fit_competing(transform(d, cause = ifelse(cause == "0", "0", "x")), "years",
                                 "cause", "cr"), "two causes")
  expect_error(pex_fit_competing(d, "years", "cause", "cr", distributions = "spline_1"),
               "not a distribution")
})
