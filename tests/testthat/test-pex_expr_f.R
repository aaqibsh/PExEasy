# Tests for R/pex_expr_f.R

test_that("rate and probability helpers compute the textbook formulas", {
  expect_equal(rate_to_prob(0.1), 1 - exp(-0.1))
  expect_equal(rate_to_prob(0.1, time = 0.5), 1 - exp(-0.05))
  expect_equal(prob_to_rate(rate_to_prob(c(0.01, 0.5, 2))), c(0.01, 0.5, 2))
  expect_equal(prob_to_rate(1), Inf)
  expect_equal(rescale_prob(0.2, from = 1, to = 1 / 12), 1 - 0.8^(1 / 12))
  expect_equal(rescale_prob(rescale_prob(0.3, 1, 0.25), 0.25, 1), 0.3)
  expect_equal(odds_to_prob(prob_to_odds(c(0, 0.1, 0.5, 0.9))),
               c(0, 0.1, 0.5, 0.9))
  expect_equal(odds_to_prob(Inf), 1)
  expect_equal(apply_hr(0.2, 0.5), 1 - 0.8^0.5)
  expect_equal(apply_rr(0.2, 0.5), 0.1)
  expect_equal(apply_or(0.5, 3), 0.75)
  expect_equal(apply_or(c(0, 1), 2), c(0, 1))
})

test_that("rate and probability helpers reject invalid inputs", {
  expect_error(rate_to_prob(-0.1), "rate")
  expect_error(rate_to_prob(0.1, time = -1), "time")
  expect_error(prob_to_rate(1.2), "prob")
  expect_error(rescale_prob(-0.1), "prob")
  expect_error(rescale_prob(0.1, from = 0), "from")
  expect_error(prob_to_odds(1), "prob")
  expect_error(odds_to_prob(-1), "odds")
  expect_error(apply_hr(0.2, -1), "hr")
  expect_error(apply_rr(0.2, -1), "rr")
  expect_error(apply_or(0.2, -1), "or")
  expect_error(rate_to_prob(NA_real_), "rate")
})

test_that("the helpers take a value a rounding step outside a limit as the limit", {
  above <- 0.34 + 0.56 + 0.1
  below <- 1 - 0.32 - 0.68
  neg <- 0.3 - 0.1 - 0.2
  expect_true(above > 1 && below < 0 && neg < 0)
  expect_identical(prob_to_rate(c(above, below)), c(Inf, 0))
  expect_identical(rescale_prob(c(a = above, b = below), 1, 0.5), c(a = 1, b = 0))
  expect_identical(rescale_prob(1 + 5e-10, 1, 2), 1)
  expect_identical(apply_hr(c(above, below), 0.7), c(1, 0))
  expect_identical(apply_rr(c(above, below), 0.5), c(0.5, 0))
  expect_identical(apply_or(c(above, below), 2), c(1, 0))
  expect_identical(prob_to_odds(matrix(c(below, 0.5), 1)), matrix(c(0, 1), 1))
  expect_identical(odds_to_prob(neg), 0)
  expect_identical(competing_prob(above, 0.2), 1)
  expect_identical(competing_prob(below, 0.2), 0)
  expect_identical(rescale_competing(above, 0, from = 1, to = 0.5), 1)
  expect_identical(rate_to_prob(neg), 0)
  expect_identical(apply_hr(0.2, neg), 0)
  expect_identical(.pex_waning_hr(neg, 0, 1, 2), 0)
  expect_identical(surv_weibull(neg, 1.5, 2), 1)
  expect_identical(tp_weibull(neg, 1, 1.5, 2), tp_weibull(0, 1, 1.5, 2))
})

test_that("the helpers refuse values further outside a limit, and show them in full", {
  expect_error(apply_hr(1 + 2e-9, 0.5),
               "apply_hr(): 'prob' must be in [0, 1], but 1.000000002 was given.", fixed = TRUE)
  expect_error(rate_to_prob(-2e-9),
               "rate_to_prob(): 'rate' must be in [0, Inf], but -2e-09 was given.", fixed = TRUE)
  expect_error(prob_to_odds(0.34 + 0.56 + 0.1),
               "prob_to_odds(): 'prob' must be in [0, 1), but 1 was given.", fixed = TRUE)
  expect_error(prob_to_rate(0.5, time = -1e-17),
               "prob_to_rate(): 'time' must be in (0, Inf], but -1e-17 was given.", fixed = TRUE)
  expect_error(surv_weibull(1, shape = -1e-17, scale = 2),
               "surv_weibull(): 'shape' must be in (0, Inf), but -1e-17 was given.", fixed = TRUE)
})

test_that("competing_prob() shares a cycle's probability of leaving by the ways' hazards", {
  h <- -log(1 - c(0.2, 0.1))
  leave <- 1 - 0.8 * 0.9
  expect_equal(competing_prob(0.2, 0.1), leave * h[1] / sum(h))
  expect_equal(competing_prob(0.2, 0.1) + competing_prob(0.1, 0.2), leave)
  p <- c(0.3, 0.05, 0.12)
  h <- -log(1 - p)
  ways <- c(competing_prob(p[1], p[2], p[3]), competing_prob(p[2], p[1], p[3]),
            competing_prob(p[3], p[2], p[1]))
  expect_equal(ways, (1 - prod(1 - p)) * h / sum(h))
  expect_identical(competing_prob(prob = 0.3, 0.05, 0.12), competing_prob(0.3, 0.12, 0.05))
  r <- c(0.3, 0.1, 0.05)
  expect_equal(competing_prob(rate_to_prob(r[1], 0.5), rate_to_prob(r[2], 0.5),
                              rate_to_prob(r[3], 0.5)),
               r[1] / sum(r) * (1 - exp(-sum(r) * 0.5)))
  expect_equal(competing_prob(1e-12, 3e-12), 1e-12, tolerance = 1e-10)
})

test_that("competing_prob() takes its limits where probabilities are 0 or 1", {
  expect_identical(competing_prob(0, 0), 0)
  expect_identical(competing_prob(0, 0.3), 0)
  expect_equal(competing_prob(0.3, 0), 0.3)
  expect_identical(competing_prob(1, 0.3), 1)
  expect_identical(competing_prob(0.3, 1), 0)
  expect_identical(competing_prob(1, 1), 0.5)
  expect_identical(c(competing_prob(1, 1, 0.2), competing_prob(0.2, 1, 1)), c(0.5, 0))
  expect_identical(competing_prob(1, 1, 1), 1 / 3)
})

test_that("competing_prob() recycles its probabilities and refuses what it cannot share", {
  p1 <- c(0.1, 0.2, 0.3, 0.4)
  expect_equal(competing_prob(p1, 0.2), vapply(p1, \(x) competing_prob(x, 0.2), 0))
  expect_equal(competing_prob(c(0.1, 0.2), c(0.3, 0.4, 0.5, 0.6)),
               c(competing_prob(0.1, 0.3), competing_prob(0.2, 0.4), competing_prob(0.1, 0.5),
                 competing_prob(0.2, 0.6)))
  expect_identical(competing_prob(numeric(0), 0.2), numeric(0))
  expect_error(competing_prob(c(0.1, 0.2, 0.3), c(0.1, 0.2)),
               "competing_prob(): the probabilities have incompatible lengths.", fixed = TRUE)
  expect_error(competing_prob(0.2), paste("competing_prob() needs the probabilities of two or",
                                          "more ways out: the way's own first, then the others'."),
               fixed = TRUE)
  expect_error(competing_prob(0.2, 1.2),
               "competing_prob(): 'probability 2' must be in [0, 1], but 1.2 was given.",
               fixed = TRUE)
  expect_error(competing_prob(-0.1, 0.2), "'probability 1' must be in [0, 1]", fixed = TRUE)
  expect_error(competing_prob(0.2, NA), "competing_prob(): 'probability 2' must be a number.",
               fixed = TRUE)
  expect_error(competing_prob(0.2, 0.1, "0.3"), "'probability 3' must be a number.", fixed = TRUE)
})

test_that("rescale_competing() turns a period's shares into cycles with the ways competing", {
  q <- c(92, 23) / 124
  year <- c(rescale_competing(q[1], q[2], from = 3, to = 1),
            rescale_competing(q[2], q[1], from = 3, to = 1))
  stay <- 1 - sum(year)
  expect_equal(stay, (9 / 124)^(1 / 3))
  expect_equal(year, (1 - stay) * q / sum(q))
  expect_equal(year * (1 + stay + stay^2), q)
  expect_equal(rescale_competing(q[1], q[2], from = 3, to = 3), q[1])
  s <- (9 / 124)^(1 / 36)
  expect_equal(rescale_competing(q[1], q[2], from = 3, to = 1 / 12) * (1 - s^36) / (1 - s), q[1])
  alone <- c(rescale_competing(q[1], q[2], from = 3, to = 1, alone = TRUE),
             rescale_competing(q[2], q[1], from = 3, to = 1, alone = TRUE))
  expect_equal(alone, 1 - (9 / 124)^(q / sum(q) / 3))
  expect_equal(c(competing_prob(alone[1], alone[2]), competing_prob(alone[2], alone[1])), year)
  expect_equal(rescale_competing(c(0.1, 0.2), 0.3, from = 2, to = c(1, 0.5, 0.25, 0.125)),
               c(rescale_competing(0.1, 0.3, from = 2, to = 1),
                 rescale_competing(0.2, 0.3, from = 2, to = 0.5),
                 rescale_competing(0.1, 0.3, from = 2, to = 0.25),
                 rescale_competing(0.2, 0.3, from = 2, to = 0.125)))
})

test_that("rescale_competing() takes its limits and refuses shares it cannot turn into cycles", {
  expect_identical(rescale_competing(0, 0, from = 1, to = 0.5), 0)
  expect_identical(rescale_competing(0, 0, from = 1, to = 0.5, alone = TRUE), 0)
  expect_identical(rescale_competing(0.3, 0.2, from = 1, to = 0), 0)
  expect_identical(rescale_competing(0.3, 0.2, from = 1, to = 0, alone = TRUE), 0)
  expect_equal(rescale_competing(0.75, 0.25, from = 1, to = 0.5), 0.75)
  expect_identical(rescale_competing(0, 1, from = 1, to = 0.5, alone = TRUE), 0)
  expect_identical(rescale_competing(1, 0, from = 2, to = 0.5, alone = TRUE), 1)
  expect_equal(rescale_competing(0.7, 0.3 + 1e-10, from = 1, to = 1), 0.7)
  expect_error(rescale_competing(0.74, from = 3, to = 1),
               paste("rescale_competing() needs the shares of two or more ways out: the way's own",
                     "first, then the others' (for one way, use rescale_prob())."), fixed = TRUE)
  periods <- paste("rescale_competing(): give the periods by name, as in",
                   "rescale_competing(0.74, 0.19, from = 3, to = 1).")
  expect_error(rescale_competing(0.74, 0.19, 3, 1), periods, fixed = TRUE)
  expect_error(rescale_competing(0.74, 0.19, from = 3), periods, fixed = TRUE)
  expect_error(rescale_competing(0.74, 0.19, to = 1), periods, fixed = TRUE)
  expect_error(rescale_competing(0.74, 0.3, from = 3, to = 1),
               "rescale_competing(): the shares add up to more than 1 (1.04).", fixed = TRUE)
  expect_error(rescale_competing(0.74, 0.19, from = 0, to = 1),
               "rescale_competing(): 'from' must be in (0, Inf], but 0 was given.", fixed = TRUE)
  expect_error(rescale_competing(0.74, 0.19, from = 3, to = -1), "'to' must be in [0, Inf]",
               fixed = TRUE)
  expect_error(rescale_competing(0.74, 1.19, from = 3, to = 1),
               "rescale_competing(): 'probability 2' must be in [0, 1], but 1.19 was given.",
               fixed = TRUE)
  for (alone in list(NA, c(TRUE, FALSE), 1, "TRUE")) {
    expect_error(rescale_competing(0.74, 0.19, from = 3, to = 1, alone = alone),
                 "rescale_competing(): 'alone' must be TRUE or FALSE.", fixed = TRUE)
  }
})

test_that("competing_prob() and rescale_competing() keep names and dimensions, and show the sum", {
  expect_identical(names(competing_prob(c(young = 0.2, old = 0.3), 0.1)), c("young", "old"))
  expect_identical(names(competing_prob(0.1, c(young = 0.2, old = 0.3))), c("young", "old"))
  expect_identical(dim(competing_prob(matrix(0.1, 2, 3), 0.2)), c(2L, 3L))
  expect_identical(names(rescale_competing(c(a = 0.2, b = 0.3), 0.1, from = 3, to = 1)),
                   c("a", "b"))
  expect_identical(dim(rescale_competing(matrix(0.1, 2, 3), 0.2, from = 3, to = 1, alone = TRUE)),
                   c(2L, 3L))
  expect_equal(competing_prob(matrix(0.1, 2, 3), 0.2), matrix(competing_prob(0.1, 0.2), 2, 3))
  expect_error(rescale_competing(0.6, 0.4 + 2e-9, from = 3, to = 1),
               "rescale_competing(): the shares add up to more than 1 (1.000000002).", fixed = TRUE)
})

test_that("waning_hr() in formulas gives WARDEN's waning_hr() for each run and cycle", {
  env <- new.env(parent = .pex_sandbox())
  times <- c(-1, 0, 1.5, 2, 2.25, 3.5, 4.999, 5, 6, 40)
  n <- 3L * length(times)
  env$time <- rep(times, each = 3)
  env$hr <- c(0.6, 1.4, 0.25)
  env$s <- c(1, 2, 3)
  hr_all <- rep(env$hr, length(times))
  s_all <- rep(env$s, length(times))
  ev <- function(f) .pex_eval(.pex_parse(f, "t"), env, n, "t", n_runs = 3L)
  for (type in c("linear", "exponential", "instant")) {
    for (duration in c(3, 0)) {
      f <- sprintf('waning_hr(hr, time, 2, %s, "%s")', duration, type)
      want <- vapply(seq_len(n), \(i) waning_hr(hr_all[i], env$time[i], 2, duration, type), 0)
      expect_identical(ev(f), want, info = f)
    }
  }
  expect_identical(ev("waning_hr(hr, time, 2, 3)"), ev('waning_hr(hr, time, 2, 3, "linear")'))
  want <- vapply(seq_len(n), function(i) {
    waning_hr(hr_all[i], env$time[i], s_all[i], s_all[i] / 2, "exponential")
  }, 0)
  expect_identical(ev("waning_hr(start = s, duration = s / 2, time_on_tx = time,
                                  base_hr = hr, type = 'exponential')"), want)
})

test_that("waning_hr() in formulas refuses values it cannot wane", {
  env <- new.env(parent = .pex_sandbox())
  env$hr <- c(0.5, -0.1)
  env$zero <- c(0.5, 0)
  env$time <- 1
  ev <- function(f) .pex_eval(.pex_parse(f, "t"), env, 2L, "t")
  expect_error(ev("waning_hr(hr, time, 0, 2)"),
               "t: waning_hr(): 'base_hr' must be in [0, Inf], but -0.1 was given.", fixed = TRUE)
  expect_identical(ev("waning_hr(zero, time, 0, 2)"), c(0.75, 0.5))
  expect_error(ev('waning_hr(zero, time, 0, 2, "exponential")'),
               "waning_hr(): 'base_hr' must be in (0, Inf], but 0 was given.", fixed = TRUE)
  expect_error(ev("waning_hr(0.5, time, 0, -1)"),
               "waning_hr(): 'duration' must be in [0, Inf], but -1 was given.", fixed = TRUE)
  expect_error(ev("waning_hr(0.5, log(-1), 0, 2)"),
               "waning_hr(): 'time_on_tx' must be a number.", fixed = TRUE)
  expect_error(ev("waning_hr(0.5, time, 0 / 0, 2)"), "waning_hr(): 'start' must be a number.",
               fixed = TRUE)
  expect_error(ev('waning_hr(0.5, time, 0, 2, "step")'),
               't: waning_hr(): type must be "linear", "exponential" or "instant".', fixed = TRUE)
})

test_that("survival helpers give 1 - S(t + h) / S(t) of stats and flexsurv", {
  t <- c(0, 0.5, 1, 7.25, 30, 60)
  for (h in c(1, 1 / 12)) {
    tp_ref <- function(S) 1 - S(t + h) / S(t)
    expect_equal(tp_exponential(t, h, 0.15),
                 tp_ref(function(x) stats::pexp(x, 0.15, lower.tail = FALSE)), tolerance = 1e-12)
    expect_equal(tp_weibull(t, h, 1.4, 12),
                 tp_ref(function(x) stats::pweibull(x, 1.4, 12, lower.tail = FALSE)),
                 tolerance = 1e-12)
    expect_equal(tp_weibull_ph(t, h, 1.3, 0.03),
                 tp_ref(function(x) flexsurv::pweibullPH(x, 1.3, 0.03, lower.tail = FALSE)),
                 tolerance = 1e-12)
    expect_equal(tp_gompertz(t, h, 0.08, 0.02),
                 tp_ref(function(x) flexsurv::pgompertz(x, 0.08, 0.02, lower.tail = FALSE)),
                 tolerance = 1e-12)
    expect_equal(tp_gompertz(t, h, -0.1, 0.2),
                 tp_ref(function(x) flexsurv::pgompertz(x, -0.1, 0.2, lower.tail = FALSE)),
                 tolerance = 1e-12)
    expect_equal(tp_loglogistic(t, h, 1.8, 9),
                 tp_ref(function(x) flexsurv::pllogis(x, 1.8, 9, lower.tail = FALSE)),
                 tolerance = 1e-12)
    expect_equal(tp_lognormal(t, h, 2, 0.9),
                 tp_ref(function(x) stats::plnorm(x, 2, 0.9, lower.tail = FALSE)),
                 tolerance = 1e-12)
    expect_equal(tp_gamma(t, h, 2.2, 0.25),
                 tp_ref(function(x) stats::pgamma(x, 2.2, 0.25, lower.tail = FALSE)),
                 tolerance = 1e-12)
    for (Q in c(0.6, -0.4)) {
      expect_equal(tp_gengamma(t, h, 2.2, 0.7, Q),
                   tp_ref(function(x) flexsurv::pgengamma(x, 2.2, 0.7, Q, lower.tail = FALSE)),
                   tolerance = 1e-12, info = paste("Q =", Q))
    }
  }
  shape <- c(0.8, 1, 1.5)
  scale <- c(5, 10, 20)
  expect_equal(tp_weibull(2, 1, shape, scale),
               vapply(1:3, function(i) tp_weibull(2, 1, shape[i], scale[i]), 0))
  expect_equal(tp_gengamma(1, 1, 2, 0.7, c(-0.5, 0, 0.5)),
               c(tp_gengamma(1, 1, 2, 0.7, -0.5), tp_lognormal(1, 1, 2, 0.7),
                 tp_gengamma(1, 1, 2, 0.7, 0.5)))
})

test_that("survival functions give S(t) of stats and flexsurv and match the tp_ helpers", {
  t <- c(0, 0.5, 1, 7.25, 30, 60)
  expect_equal(surv_exponential(t, 0.15), stats::pexp(t, 0.15, lower.tail = FALSE))
  expect_equal(surv_weibull(t, 1.4, 12), stats::pweibull(t, 1.4, 12, lower.tail = FALSE))
  expect_equal(surv_weibull_ph(t, 1.3, 0.03),
               flexsurv::pweibullPH(t, 1.3, 0.03, lower.tail = FALSE))
  for (shape in c(0.08, -0.1)) {
    expect_equal(surv_gompertz(t, shape, 0.02),
                 flexsurv::pgompertz(t, shape, 0.02, lower.tail = FALSE))
  }
  expect_equal(surv_gompertz(t, 0, 0.1), surv_exponential(t, 0.1))
  expect_equal(surv_loglogistic(t, 1.8, 9), flexsurv::pllogis(t, 1.8, 9, lower.tail = FALSE))
  expect_equal(surv_lognormal(t, 2, 0.9), stats::plnorm(t, 2, 0.9, lower.tail = FALSE))
  expect_equal(surv_gamma(t, 2.2, 0.25), stats::pgamma(t, 2.2, 0.25, lower.tail = FALSE))
  for (Q in c(0.6, -0.4)) {
    expect_equal(surv_gengamma(t, 2.2, 0.7, Q),
                 flexsurv::pgengamma(t, 2.2, 0.7, Q, lower.tail = FALSE), info = paste("Q =", Q))
  }
  expect_equal(surv_gengamma(t, 2.2, 0.7, 0), surv_lognormal(t, 2.2, 0.7))
  h <- 0.25
  grid <- seq(0, 10, by = h)
  expect_equal(surv_gompertz(grid, 0.08, 0.02),
               c(1, cumprod(1 - tp_gompertz(utils::head(grid, -1), h, 0.08, 0.02))))
  expect_equal(surv_gengamma(grid, 1, 0.8, -0.3),
               c(1, cumprod(1 - tp_gengamma(utils::head(grid, -1), h, 1, 0.8, -0.3))))
  expect_equal(surv_weibull(2, c(0.8, 1.5), c(5, 20)),
               c(surv_weibull(2, 0.8, 5), surv_weibull(2, 1.5, 20)))
  expect_error(surv_weibull(-1, 1.2, 10), "'time'")
  expect_error(surv_lognormal(1, 1, 0), "'sdlog'")
  expect_true("surv_weibull" %in% .pex_reserved_names())
})

test_that("survival helpers handle their limits and far tails", {
  t <- c(0, 2, 10, 40)
  expect_equal(tp_gompertz(t, 1, shape = 0, rate = 0.1), tp_exponential(t, 1, 0.1))
  expect_equal(tp_gengamma(t, 1, mu = 2, sigma = 0.8, Q = 0), tp_lognormal(t, 1, 2, 0.8))
  expect_equal(tp_exponential(c(0, 5), 1, 0), c(0, 0))
  # A negative Gompertz shape levels off: the risk falls towards 0.
  late <- tp_gompertz(c(50, 100, 200), 1, shape = -0.2, rate = 0.1)
  expect_true(all(diff(late) < 0) && late[3] < 1e-15)
  # Where the survival itself underflows, the probability is still computed.
  tails <- c(tp_lognormal(5000, 1, meanlog = 0, sdlog = 0.2),
             tp_gompertz(150, 1, shape = 0.1, rate = 0.05),
             tp_weibull(500, 1, shape = 3, scale = 2),
             tp_gamma(800, 1, shape = 2, rate = 1),
             tp_loglogistic(1e6, 1, shape = 2, scale = 1),
             tp_gengamma(300, 1, mu = 0, sigma = 0.3, Q = 0.5))
  expect_true(all(is.finite(tails) & tails >= 0 & tails <= 1))
  expect_equal(tp_gamma(800, 1, shape = 1, rate = 1), 1 - exp(-1))
})

test_that("survival helpers reject invalid inputs", {
  expect_error(tp_weibull(-1, 1, 1.2, 10), "'time'")
  expect_error(tp_weibull(Inf, 1, 1.2, 10), "'time'")
  expect_error(tp_weibull(1, 0, 1.2, 10), "'cycle_length'")
  expect_error(tp_weibull(1, 1, 0, 10), "'shape'")
  expect_error(tp_weibull(1, 1, 1.2, -10), "'scale'")
  expect_error(tp_weibull_ph(1, 1, 1.2, 0), "'scale'")
  expect_error(tp_exponential(1, 1, -0.1), "'rate'")
  expect_error(tp_gompertz(1, 1, NA_real_, 0.1), "'shape'")
  expect_error(tp_gompertz(1, 1, 0.1, 0), "'rate'")
  expect_error(tp_loglogistic(1, 1, 2, 0), "'scale'")
  expect_error(tp_lognormal(1, 1, Inf, 1), "'meanlog'")
  expect_error(tp_lognormal(1, 1, 1, 0), "'sdlog'")
  expect_error(tp_gamma(1, 1, 2, 0), "'rate'")
  expect_error(tp_gengamma(1, 1, 1, 0, 0.5), "'sigma'")
  expect_error(tp_gengamma(1, 1, 1, 0.5, Inf), "'Q'")
})

test_that("survival helpers work in formulas over runs and cycles", {
  env <- new.env(parent = .pex_sandbox())
  env$shape <- c(1.1, 1.3, 1.5)
  env$time <- rep(0:1, each = 3)
  env$cycle_length <- 1
  got <- .pex_eval(.pex_parse("tp_weibull(time, cycle_length, shape, 12)", "t"), env, 6L,
                   "t", n_runs = 3L)
  expect_equal(got, tp_weibull(rep(0:1, each = 3), 1, rep(c(1.1, 1.3, 1.5), 2), 12))
  syms <- c("time_in_state", "cycle_length", "log_rate", "hr")
  f <- "apply_hr(tp_gompertz(time_in_state, cycle_length, shape = 0.1, rate = exp(log_rate)), hr)"
  expect_silent(.pex_check_ast(.pex_parse(f, "t"), syms, character(), "t"))
  expect_true("tp_lognormal" %in% .pex_reserved_names())
})

test_that("spline curves give S(t) and 1 - S(t + h) / S(t) of flexsurv's psurvspline", {
  # flexsurvspline() fits to endpoint 3 of hesim's psm4_exdata with 0, 1 and 3
  # internal knots; flexsurv's own ratio is accurate up to 12 years.
  t <- c(0, 0.001, 0.2, 1, 3.5, 12)
  knots <- list(c(-4.143, 2.616), c(-4.143, 0.761, 2.616),
                c(-4.143, 0.122, 0.761, 1.293, 2.616))
  fits <- list(
    hazard = list(c(-1.634, 1.38), c(-1.829, 1.184, -0.009945),
                  c(-1.813, 1.184, 0.04006, -0.1443, 0.1145)),
    odds = list(c(-1.606, 1.859), c(-3.059, 0.6275, -0.07079),
                c(-2.13, 1.06, 0.008254, 0.8804, -1.293)),
    normal = list(c(-0.7833, 0.9885), c(-1.932, 0.2088, -0.04993),
                  c(-1.56, 0.3522, 0.06625, 0.09501, -0.3043)))
  surv <- list(hazard = surv_spline, odds = surv_spline_odds, normal = surv_spline_normal)
  tp <- list(hazard = tp_spline, odds = tp_spline_odds, normal = tp_spline_normal)
  for (scale in names(fits)) {
    for (i in 1:3) {
      g <- fits[[scale]][[i]]
      S <- function(x) {
        flexsurv::psurvspline(x, gamma = g, knots = knots[[i]], scale = scale,
                              lower.tail = FALSE)
      }
      info <- paste(scale, "scale,", c(0, 1, 3)[i], "internal knots")
      expect_equal(surv[[scale]](t, g, knots[[i]]), S(t), tolerance = 1e-12, info = info)
      for (h in c(1, 1 / 12)) {
        expect_equal(tp[[scale]](t, h, g, knots[[i]]), 1 - S(t + h) / S(t),
                     tolerance = 1e-10, info = info)
      }
    }
  }
})

test_that("spline curves without internal knots are Weibull, log-logistic and lognormal", {
  t <- c(0, 0.5, 2, 9)
  g <- c(-2.1, 1.4)
  k <- c(-1, 3)
  expect_equal(surv_spline(t, g, k), surv_weibull_ph(t, shape = 1.4, scale = exp(-2.1)))
  expect_equal(surv_spline_odds(t, g, k), surv_loglogistic(t, shape = 1.4, scale = exp(1.5)))
  expect_equal(surv_spline_normal(t, g, k), surv_lognormal(t, meanlog = 1.5, sdlog = 1 / 1.4))
  expect_equal(tp_spline(t, 1, g, k), tp_weibull_ph(t, 1, shape = 1.4, scale = exp(-2.1)))
  # A hazard ratio on the hazard scale shifts gamma0 by its logarithm.
  g3 <- c(0.12, 1.06, 0.03)
  k3 <- c(-6.68, -0.24, 2.28)
  expect_equal(surv_spline(t, g3 + c(log(0.7), 0, 0), k3), surv_spline(t, g3, k3)^0.7)
})

test_that("spline curves take one row of coefficients per value and stay accurate in tails", {
  G <- rbind(c(0.12, 1.06, 0.03), c(0.3, 1.2, -0.01))
  k <- c(-6.68, -0.24, 2.28)
  expect_equal(surv_spline(c(1, 1, 4, 4), G, k),
               c(surv_spline(1, G[1, ], k), surv_spline(1, G[2, ], k),
                 surv_spline(4, G[1, ], k), surv_spline(4, G[2, ], k)))
  K <- rbind(k, k + c(0, 0.5, 0))
  expect_equal(tp_spline_odds(2, 1, G, K),
               c(tp_spline_odds(2, 1, G[1, ], K[1, ]), tp_spline_odds(2, 1, G[2, ], K[2, ])))
  expect_error(surv_spline(1:3, G, k), "do not match")
  expect_identical(surv_spline(numeric(0), G, k), numeric(0))
  expect_identical(tp_spline_normal(numeric(0), 1, c(0.1, 1), c(-1, 1)), numeric(0))
  # Where the survival itself underflows, the probability is still computed.
  expect_equal(tp_spline(30, 0.001, c(0, 2), c(-1, 1)), -expm1(-(30.001^2 - 900)))
  expect_equal(tp_spline_odds(2000, 1, c(0, 100), c(-1, 1)), 1 - (2000 / 2001)^100)
  expect_equal(tp_spline_normal(1e6, 1, c(-2, 3), c(-1, 1)),
               tp_lognormal(1e6, 1, meanlog = 2 / 3, sdlog = 1 / 3))
  expect_true(tp_spline_normal(1e6, 1, c(-2, 3), c(-1, 1)) > 0)
})

test_that("spline curves reject invalid coefficients and knots", {
  k <- c(-1, 0.5, 2)
  expect_error(surv_spline(1, c(0.1, 1.1), k), "same number")
  expect_error(surv_spline(1, 0.5, 1), "at least two")
  expect_error(surv_spline(1, c(0.1, 1.1, 0), c(-1, 2, 0.5)), "'knots' must increase")
  expect_error(surv_spline(1, c(0.1, 0, 0.2), k), "gamma1")
  expect_error(surv_spline_odds(1, c(0.1, NA, 0.2), k), "'gamma'")
  expect_error(surv_spline_normal(1, c(0.1, 1, 0.2), c(-1, 0.5, Inf)), "'knots'")
  expect_error(surv_spline(-1, c(0.1, 1, 0.2), k), "'time'")
  expect_error(tp_spline(1, 0, c(0.1, 1, 0.2), k), "'cycle_length'")
  expect_error(tp_spline_normal(1:3, 1, rbind(c(0.1, 1), c(0.2, 1)), c(-1, 1)), "do not match")
})

test_that("spline curves work in formulas, with c() only for their coefficients and knots", {
  env <- new.env(parent = .pex_sandbox())
  env$g0 <- c(0.1, 0.2, 0.3)
  env$g1 <- 1.2
  env$time <- rep(c(0, 1.5), each = 3)
  env$cycle_length <- 0.5
  syms <- c("g0", "g1", "time", "cycle_length")
  f <- "surv_spline_odds(time, gamma = c(g0, g1, 0.02), knots = c(-2, 0.4, 2.3))"
  expect_silent(.pex_check_ast(.pex_parse(f, "t"), syms, character(), "t"))
  got <- .pex_eval(.pex_parse(f, "t"), env, 6L, "t", n_runs = 3L)
  want <- vapply(1:6, function(i) {
    surv_spline_odds(env$time[i], c(env$g0[(i - 1) %% 3 + 1], 1.2, 0.02), c(-2, 0.4, 2.3))
  }, 0)
  expect_equal(got, want)
  f_tp <- "tp_spline(time, cycle_length, c(g0, g1), c(-1, 2))"
  expect_silent(.pex_check_ast(.pex_parse(f_tp, "t"), syms, character(), "t"))
  expect_equal(.pex_eval(.pex_parse(f_tp, "t"), env, 6L, "t", n_runs = 3L),
               tp_weibull_ph(env$time, 0.5, 1.2, exp(rep(env$g0, 2))))
  refused <- c("c(g0, g1)" = "'c' is not allowed",
               "g0 + c(1, 2)" = "'c' is not allowed",
               "surv_spline(time, c(g0, c(g1, 1)), c(-1, 2))" = "'c' is not allowed",
               "surv_spline(time, g0, c(-1, 2))" = "write 'gamma' as c\\(",
               "surv_spline(time, c(g0), c(-1))" = "write 'gamma' as c\\(",
               "surv_spline(time, c(g0, g1))" = "write 'knots' as c\\(",
               "surv_spline(time, c(g0, g1), c(-1, 0, 2))" = "the same number of values",
               "surv_spline(time, gama = c(g0, g1), knots = c(-1, 2))" = "unknown, extra or given twice",
               "surv_spline(time, c(g0, g1), c(-1, 2), g0)" = "unknown, extra or given twice",
               "surv_spline(time, c(g0, g1), c(-1, x))" = "unknown name 'x'")
  for (b in names(refused)) {
    expect_error(.pex_check_ast(.pex_parse(b, "t"), syms, character(), "t"), refused[[b]],
                 info = b)
  }
  expect_true(all(.pex_spline_funs %in% .pex_reserved_names()))
  expect_false("c" %in% .pex_reserved_names())
})

test_that("formula checker accepts safe formulas", {
  syms <- c("p", "hr", "cycle", "lt")
  ok <- c("1 - exp(-p * hr)", "ifelse(cycle <= 2, p * hr, p)", "min(p, 0.5)",
          "max(p, hr, 0)", "-p + (hr / 2)^2", "rate_to_prob(p, time = 0.5)",
          "lookup(lt, 40 + cycle)", "p >= 0.1 & !(hr > 1) | cycle == 1",
          "pmin(p, 1)", "round(p, 2) + floor(hr) + sqrt(abs(-hr))",
          "TRUE", "3", "1e-3 * p", "apply_hr(p, hr) + log(1 + p)")
  for (f in ok) {
    expect_silent(.pex_check_ast(.pex_parse(f, "test"), syms, "lt", "test"))
  }
})

test_that("formula checker rejects unsafe and scalar-only code", {
  syms <- c("p", "hr", "cycle", "lt")
  bad <- c('system("ls")', "base::exp(1)", "p <- 1", "p = 1", "function(x) x",
           "p$a", "p[1]", "p[[1]]", '"a"', "if (p > 0) 1 else 0", "p && hr",
           "p || hr", "sum(p)", "c(p, hr)", "q + 1", "NA", "NULL", "Inf",
           "1e999", 'get("p")', "eval(p)", "(function() 1)()", "{p}", "T",
           "lookup(p, 1)", "lookup(lt)", "lt * 2", "exp", "Sys.time()",
           "p %in% hr", "`+`(p, 1)()")
  for (f in bad) {
    expect_error(.pex_check_ast(.pex_parse(f, "where"), syms, "lt", "where"),
                 "where", info = f)
  }
})

test_that("parser requires exactly one formula and reports where", {
  expect_error(.pex_parse("p; hr", "Transitions"), "Transitions")
  expect_error(.pex_parse("", "Calc x"), "Calc x")
  expect_error(.pex_parse("p +", "Calc y"), "Calc y")
})

test_that("sandbox cannot reach functions outside the whitelist", {
  env <- new.env(parent = .pex_sandbox())
  expect_error(eval(quote(system("echo hi")), env), "could not find function")
  expect_error(eval(quote(library(stats)), env), "could not find function")
})

test_that("no formula can pass a function of its own choosing (D417)", {
  # No function of the formulas takes a function but outer() and kronecker(),
  # whose function simulation formulas cannot give.
  funs <- unique(c(.pex_operators, .pex_math_funs, .pex_special_funs, .pex_stats_funs,
                   .pex_he_funs, .pex_des_funs))
  takes_fun <- vapply(funs, function(f) {
    g <- get0(f, envir = asNamespace("PExEasy"), mode = "function")
    !is.null(g) && !is.primitive(g) &&
      any(names(formals(g)) %in% c("FUN", "f", "fun", "FUNC", "what", "expr", "envir"))
  }, logical(1))
  expect_setequal(funs[takes_fun], c("outer", "kronecker"))
  m <- pex_example("ssd_sim")
  m$settings$patients <- 3L
  m$items <- rbind(m$items, .pex_df(data.frame(name = "zz", level = "patient",
                                               expression = 'outer("a", 1, "paste")'), "items"))
  expect_error(pex_run(m), "outer() takes two arguments here", fixed = TRUE)
  m$items$expression[m$items$name == "zz"] <- 'kronecker(1, 2, FUN = "paste")'
  expect_error(pex_run(m), "kronecker() takes two arguments here", fixed = TRUE)
  m$items$expression[m$items$name == "zz"] <- "outer(c(1, 2), c(3, 4))[2, 2]"
  expect_no_error(pex_run(m))
})

test_that("sandbox ifelse and min/max are vectorised over runs", {
  env <- new.env(parent = .pex_sandbox())
  env$p <- c(0.1, 0.2, 0.3)
  env$cycle <- 1
  ev <- function(f) .pex_eval(.pex_parse(f, "t"), env, 3L, "t")
  expect_equal(ev("ifelse(cycle <= 2, p * 2, p)"), c(0.2, 0.4, 0.6))
  expect_equal(ev("ifelse(p > 0.15, 1, 0)"), c(0, 1, 1))
  expect_equal(ev("min(p, 0.15)"), c(0.1, 0.15, 0.15))
  expect_equal(ev("max(p, 0.15)"), c(0.15, 0.2, 0.3))
  expect_equal(ev("0.5"), c(0.5, 0.5, 0.5))
  expect_equal(ev("cycle <= 2"), c(1, 1, 1))
})

test_that("plogis() and pnorm() give probabilities from logits and probits", {
  env <- new.env(parent = .pex_sandbox())
  env$b <- c(-1.5, 0, 2.25)
  ev <- function(f) .pex_eval(.pex_parse(f, "t"), env, 3L, "t")
  expect_equal(ev("plogis(b)"), stats::plogis(c(-1.5, 0, 2.25)))
  expect_equal(ev("pnorm(0.5 * b - 1)"), stats::pnorm(c(-1.75, -1, 0.125)))
  expect_equal(ev("plogis(800) - pnorm(-40)"), c(1, 1, 1))
  syms <- c("b0", "b1")
  expect_silent(.pex_check_ast(.pex_parse("plogis(b0 + b1 * 2) * pnorm(-b1)", "t"), syms,
                               character(), "t"))
  for (f in c("plogis(b0, 2)", "plogis(q = b0)", "pnorm(b0, lower.tail = FALSE)",
              "pnorm(b0, 0, 2)", "qlogis(b0)", "dnorm(b0)")) {
    expect_silent(.pex_check_ast(.pex_parse(f, "t"), syms, character(), "t"))
  }
  refused <- c("plogis()" = "plogis\\(\\) needs its argument 'q'",
               "pnorm(x)" = "unknown name 'x'",
               "rnorm(b0)" = "'rnorm' is not allowed")
  for (f in names(refused)) {
    expect_error(.pex_check_ast(.pex_parse(f, "t"), syms, character(), "t"), refused[[f]],
                 info = f)
  }
  expect_true(all(c("plogis", "pnorm") %in% .pex_reserved_names()))
})

test_that("formulas take the gamma, beta and trigonometric functions, whose names stay free", {
  env <- new.env(parent = .pex_sandbox())
  env$shape <- c(1, 2, 0.5)
  env$beta <- 3
  ev <- function(f) .pex_eval(.pex_parse(f, "t"), env, 3L, "t")
  expect_equal(ev("gamma(1 + 1 / shape)"), gamma(1 + 1 / c(1, 2, 0.5)))
  expect_equal(ev("beta(shape, beta) + choose(5, 2)"), beta(c(1, 2, 0.5), 3) + 10)
  expect_equal(ev("sin(shape)^2 + cos(shape)^2"), c(1, 1, 1))
  expect_silent(.pex_check_ast(.pex_parse("lgamma(beta) * atan(gamma)", "t"),
                               c("beta", "gamma"), character(), "t"))
  expect_false(any(c("gamma", "beta", "sin") %in% .pex_reserved_names()))
})

test_that("the formula checker allows waning_hr() with its four values and a type in quotes", {
  syms <- c("hr", "time", "cycle_length", "t0")
  ok <- c("waning_hr(hr, time, 3, 2)",
          'waning_hr(hr, time + cycle_length / 2, t0, 2, "exponential")',
          "waning_hr(hr, time, 3, 0, type = 'instant')",
          "waning_hr(start = t0, duration = 1, base_hr = hr, time_on_tx = time)",
          'apply_hr(0.1, waning_hr(hr, time, 3, 2, "linear"))')
  for (f in ok) {
    expect_silent(.pex_check_ast(.pex_parse(f, "t"), syms, character(), "t"))
  }
  types <- 'waning_hr\\(\\): type must be "linear", "exponential" or "instant", in quotes'
  refused <- c('waning_hr(hr, time, 3, 2, "step")' = types,
               'waning_hr(hr, time, 3, 2, "Linear")' = types,
               "waning_hr(hr, time, 3, 2, linear)" = types,
               "waning_hr(hr, time, 3, 2, t0)" = types,
               'waning_hr(hr, time, 3, 2, c("linear"))' = types,
               "waning_hr(hr, time, 3)" = "waning_hr\\(\\) needs its argument 'duration'",
               "waning_hr(hr, time, duration = 2)" = "waning_hr\\(\\) needs its argument 'start'",
               "waning_hr(time_on_tx = time, start = 3, duration = 2)" =
                 "waning_hr\\(\\) needs its argument 'base_hr'",
               'waning_hr(hr, time, 3, 2, "linear", 1)' =
                 "waning_hr\\(\\): an argument is unknown, extra or given twice",
               'waning_hr(hr, time, 3, 2, kind = "linear")' = "unknown, extra or given twice",
               "waning_hr(hr, time, start = 3, start = 2)" = "unknown, extra or given twice",
               'waning_hr(hr, "time", 3, 2)' = "text values and other constants are not allowed",
               "waning_hr(x, time, 3, 2)" = "unknown name 'x'",
               'hr + "linear"' = "text values and other constants are not allowed")
  for (f in names(refused)) {
    expect_error(.pex_check_ast(.pex_parse(f, "t"), syms, character(), "t"), refused[[f]],
                 info = f)
  }
})

test_that("competing_prob() and rescale_competing() work in formulas over runs", {
  env <- new.env(parent = .pex_sandbox())
  env$p1 <- c(0.1, 0.4)
  env$p2 <- 0.2
  env$cycle_length <- 1 / 12
  ev <- function(f) .pex_eval(.pex_parse(f, "t"), env, 2L, "t")
  expect_identical(ev("competing_prob(p1, p2)"), competing_prob(c(0.1, 0.4), 0.2))
  expect_identical(ev("rescale_competing(p2, p1, from = 3, to = cycle_length)"),
                   rescale_competing(0.2, c(0.1, 0.4), from = 3, to = 1 / 12))
  alone <- function(a, b) {
    sprintf("rescale_competing(%s, %s, from = 3, to = cycle_length, alone = TRUE)", a, b)
  }
  expect_identical(ev(sprintf("competing_prob(apply_hr(%s, 0.7), %s)", alone("p1", "p2"),
                              alone("p2", "p1"))),
                   competing_prob(apply_hr(rescale_competing(c(0.1, 0.4), 0.2, from = 3,
                                                             to = 1 / 12, alone = TRUE), 0.7),
                                  rescale_competing(0.2, c(0.1, 0.4), from = 3, to = 1 / 12,
                                                    alone = TRUE)))
  expect_error(ev("competing_prob(p1, p2 * 6)"),
               "t: competing_prob(): 'probability 2' must be in [0, 1], but 1.2 was given.",
               fixed = TRUE)
  expect_true(all(c("competing_prob", "rescale_competing") %in% .pex_reserved_names()))
})

test_that("the formula checker allows the helpers of two or more ways out as they are meant", {
  syms <- c("p1", "p2", "p3", "q1", "q2", "cycle_length", "t_obs")
  ok <- c("competing_prob(p1, p2)", "competing_prob(p1, p2, p3)", "competing_prob(prob = p1, p2)",
          "competing_prob(apply_hr(p1, 0.7), p2)",
          "rescale_competing(q1, q2, from = 3, to = cycle_length)",
          "rescale_competing(from = t_obs, to = cycle_length, q1, q2)",
          "rescale_competing(q1, q2, from = 3, to = cycle_length, alone = TRUE)",
          "rescale_competing(q1, q2, from = 3, to = cycle_length, alone = FALSE)")
  for (f in ok) {
    expect_silent(.pex_check_ast(.pex_parse(f, "t"), syms, character(), "t"))
  }
  periods <- paste0("rescale_competing\\(\\): give the periods by name, as in ",
                    "rescale_competing\\(0.74, 0.19, from = 3, to = 1\\)")
  alone <- "rescale_competing\\(\\): 'alone' must be TRUE or FALSE, written as such"
  twice <- "an argument is unknown, extra or given twice"
  refused <- c(
    "competing_prob(p1)" = "competing_prob\\(\\) needs the probabilities of two or more ways out",
    "rescale_competing(q1, from = 3, to = 1)" =
      "rescale_competing\\(\\) needs the shares of two or more ways out",
    "rescale_competing(q1, q2, 3, cycle_length)" = periods,
    "rescale_competing(q1, q2, from = 3)" = periods,
    "rescale_competing(q1, q2, from = 3, to = 1, alone = 1)" = alone,
    "rescale_competing(q1, q2, from = 3, to = 1, alone = p1 > 0.5)" = alone,
    "rescale_competing(q1, q2, from = 3, to = 1, from = 2)" = paste0("rescale_competing\\(\\): ",
                                                                     twice),
    "rescale_competing(q1, q2, from = 3, to = 1, alnoe = TRUE)" = twice,
    "competing_prob(prob = p1, prob = p2)" = paste0("competing_prob\\(\\): ", twice),
    "competing_prob(p1, death = p2)" = twice,
    "competing_prob(p1, p2, from = 3, to = 1)" =
      "competing_prob\\(\\) takes probabilities only; for the shares of a period, use",
    "competing_prob(p1, p2, alone = TRUE)" = "competing_prob\\(\\) takes probabilities only",
    "competing_prob(p1, x)" = "unknown name 'x'",
    "rescale_competing(q1, q2, from = 3, to = x)" = "unknown name 'x'")
  for (f in names(refused)) {
    expect_error(.pex_check_ast(.pex_parse(f, "t"), syms, character(), "t"), refused[[f]],
                 info = f)
  }
})

test_that("surv_from_tp() is allowed only in curves, around one probability", {
  syms <- c("time", "cycle_length", "a", "b", "p_gp", "hr")
  ok <- c("surv_from_tp(tp_weibull(time, cycle_length, a, b))",
          "surv_from_tp(p = max(tp_weibull(time, cycle_length, a, b), p_gp))",
          "surv_weibull(time, a, b) * surv_from_tp(p_gp)",
          "min(surv_weibull(time, a, b), surv_from_tp(p_gp))",
          paste0("surv_from_tp(apply_hr(tp_weibull(time, cycle_length, a, b), ",
                 "waning_hr(hr, time + cycle_length / 2, 3, 2)))"))
  only <- paste("t: surv_from_tp() builds a survival curve cycle by cycle, so it can only be",
                "used in the survival curves of a partitioned survival model.")
  for (f in ok) {
    expect_silent(.pex_check_ast(.pex_parse(f, "t"), syms, character(), "t", curve = TRUE))
    expect_error(.pex_check_ast(.pex_parse(f, "t"), syms, character(), "t"), only,
                 fixed = TRUE)
  }
  one <- paste0("surv_from_tp\\(\\) takes one value, the probability of leaving the curve ",
                "in a cycle, such as surv_from_tp\\(tp_weibull\\(time, cycle_length, shape, ",
                "scale\\)\\)")
  refused <- c("surv_from_tp()" = one,
               "surv_from_tp(p_gp, 0.1)" = one,
               "surv_from_tp(q = p_gp)" = one,
               "surv_from_tp(surv_from_tp(p_gp))" =
                 "surv_from_tp\\(\\) cannot hold another surv_from_tp\\(\\)",
               "surv_from_tp(max(p_gp, 1 - surv_from_tp(p_gp)))" = "cannot hold another",
               "surv_from_tp(x)" = "unknown name 'x'",
               'surv_from_tp("p_gp")' = "text values and other constants are not allowed")
  for (f in names(refused)) {
    expect_error(.pex_check_ast(.pex_parse(f, "t"), syms, character(), "t", curve = TRUE),
                 refused[[f]], info = f)
  }
  env <- new.env(parent = .pex_sandbox())
  env$p <- 0.1
  expect_error(.pex_eval(.pex_parse("surv_from_tp(p)", "t"), env, 1L, "t"),
               only, fixed = TRUE)
  expect_true(all(c("waning_hr", "surv_from_tp") %in% .pex_reserved_names()))
})

test_that(".pex_eval rejects non-finite and wrongly sized results", {
  env <- new.env(parent = .pex_sandbox())
  env$p <- c(0.1, 0, 0.3)
  expect_error(.pex_eval(.pex_parse("1 / p", "t"), env, 3L, "Cell X"),
               "Cell X.*run 2")
  expect_error(.pex_eval(.pex_parse("log(0.25 - p)", "t"), env, 3L, "Cell Y",
                         run_labels = c("a", "b", "PSA sample 3")),
               "Cell Y.*PSA sample 3")
  env$q <- c(1, 2)
  expect_error(.pex_eval(.pex_parse("q", "t"), env, 3L, "Cell Z"), "length")
})

test_that("formulas take the d, p and q functions of distributions and read tables linearly", {
  syms <- c("p", "a", "b")
  for (f in c("qgamma(0.975, shape = a, rate = b)", "dnorm(p, mean = a)",
              "pbeta(p, a, b, lower.tail = FALSE)", "qlnorm(p, log.p = FALSE)", "dpois(2, a)")) {
    expect_silent(.pex_check_ast(.pex_parse(f, "t"), syms, character(), "t"))
  }
  expect_error(.pex_check_ast(.pex_parse("pnorm(p, lower.tail = a > 1)", "t"), syms,
                              character(), "t"), "TRUE or FALSE")
  expect_error(.pex_check_ast(.pex_parse("qgamma(p, sheep = 2)", "t"), syms, character(), "t"),
               "unknown")
  expect_error(.pex_check_ast(.pex_parse("rgamma(1, 2)", "t"), syms, character(), "t"),
               "not allowed")
  expect_identical(.pex_sandbox()$qgamma, stats::qgamma)
  tbl <- .pex_table(x = c(40, 50, 60), y = c(0.9, 0.8, 0.6))
  expect_equal(.pex_lookup_linear(tbl, c(40, 45, 55, 70)), c(0.9, 0.85, 0.7, 0.6))
  expect_error(.pex_lookup_linear(tbl, 30), "below")
  expect_silent(.pex_check_ast(.pex_parse("lookup_linear(lt, 45 + p)", "t"), "p", "lt", "t"))
})

test_that("lookup uses the largest key at or below the value", {
  tbl <- .pex_table(x = c(35, 45, 55), y = c(0.001, 0.002, 0.004))
  expect_equal(.pex_lookup(tbl, c(35, 44.9, 45, 60, 100)),
               c(0.001, 0.001, 0.002, 0.004, 0.004))
  expect_error(.pex_lookup(tbl, 30), "below")
  expect_error(.pex_table(x = c(2, 1), y = c(1, 2)), "increasing")
  expect_error(.pex_table(x = c(1, 2), y = c(1, NA)), "finite")
})

test_that("a table with a second key is read by both keys (item 195)", {
  tbl <- .pex_table(x = c(0, 50, 0, 50), y = c(1, 2, 10, 20), name = "lt", by = c(0, 0, 1, 1))
  expect_equal(.pex_lookup(tbl, c(10, 60, 60), c(0, 0, 1)), c(1, 2, 20))
  expect_equal(.pex_lookup_linear(tbl, 25, 1), 15)
  expect_error(.pex_lookup(tbl, 10), "second key")
  expect_error(.pex_lookup(tbl, 10, 2), "no value 2")
  expect_error(.pex_lookup(.pex_table(1:2, 1:2), 1, 0), "one key")
  expect_error(.pex_table(c(0, 1), c(1, 2), "t", by = c(0, NA)), "every row")
  m <- pex_example("hiv")
  m$tables <- data.frame(name = "lt", x = c(0, 50, 0, 50), y = c(0.01, 0.02, 0.015, 0.03),
                         by = c(0, 0, 1, 1))
  m$calculations <- rbind(m$calculations,
                          data.frame(name = "q_bg", description = "",
                                     expression = "lookup(lt, 60, 1)"))
  expect_equal(get("q_bg", .pex_base_env(.pex_as_model(unclass(m)))), 0.03)
})

test_that("renaming symbols changes whole names and keeps the layout", {
  f <- c("p_HS * (1 - p_HS)", "p_HS_new + p_HS", "ifelse(x > 1,  p_HS ,0)",
         "rescale_prob(p, to = to)", "lookup(tab, age)", "a + b",
         "ifelse(x > 1, 'p_HS', 0)", "p_HS +", "", NA)
  map <- c(p_HS = "p_sick", to = "t_end", tab = "life_table", a = "b", b = "a")
  expect_equal(.pex_rename_symbols(f, map),
               c("p_sick * (1 - p_sick)", "p_HS_new + p_sick",
                 "ifelse(x > 1,  p_sick ,0)", "rescale_prob(p, to = t_end)",
                 "lookup(life_table, age)", "b + a",
                 "ifelse(x > 1, 'p_HS', 0)", "p_HS +", "", NA))
  expect_equal(.pex_rename_symbols("x +\n  p_HS", map), "x +\n  p_sick")
  expect_equal(.pex_rename_symbols(character(0), map), character(0))
})

test_that("renaming an event also renames it inside get_event() and has_event()", {
  f <- c("get_event(\"death\") - time", "has_event('death', exclude_inf = TRUE)",
         "get_event(event_name = \"death\") + death", "c(\"death\", 'death')",
         "get_event(\"death_2\") + has_event(\"other\")", "get_event(\n  \"death\")")
  map <- c(death = "dead")
  expect_equal(.pex_rename_symbols(f, map, event_calls = TRUE),
               c("get_event(\"dead\") - time", "has_event('dead', exclude_inf = TRUE)",
                 "get_event(event_name = \"dead\") + dead", "c(\"death\", 'death')",
                 "get_event(\"death_2\") + has_event(\"other\")", "get_event(\n  \"dead\")"))
  expect_equal(.pex_rename_symbols(f[1:3], map),
               c("get_event(\"death\") - time", "has_event('death', exclude_inf = TRUE)",
                 "get_event(event_name = \"death\") + dead"))
})

test_that("renaming a strategy renames the texts compared with strategy", {
  f <- c("if (strategy == \"int\") cost.int else 0", "ifelse('int' != strategy, 1, HR)",
         "strategy %in% c(\"int\", \"noint\")", "draw_tte(1, dist = \"int\")",
         "x == \"int\"", "strategy == \"intx\"", "strategy %in% 'int'", "", NA)
  expect_equal(.pex_rename_strategy_strings(f, c(int = "New drug")),
               c("if (strategy == \"New drug\") cost.int else 0",
                 "ifelse('New drug' != strategy, 1, HR)",
                 "strategy %in% c(\"New drug\", \"noint\")", "draw_tte(1, dist = \"int\")",
                 "x == \"int\"", "strategy == \"intx\"", "strategy %in% 'New drug'", "", NA))
  expect_equal(.pex_rename_strategy_strings("strategy == 'a'", c(a = "Dr 'B' \\ C")),
               "strategy == 'Dr \\'B\\' \\\\ C'")
  expect_equal(eval(parse(text = .pex_rename_strategy_strings("\"x\" == strategy",
                                                               c(x = "say \"hi\""))),
                    list(strategy = "say \"hi\"")), TRUE)
})

test_that("median_to_rate gives the exponential rate with that median (D258)", {
  expect_equal(median_to_rate(4), log(2) / 4)
  expect_equal(rate_to_prob(median_to_rate(4), 4), 0.5)
  expect_error(median_to_rate(0), "median")
  m <- pex_example("hiv")
  m$calculations <- rbind(m$calculations, data.frame(name = "r_med", description = "",
                                                     expression = "median_to_rate(4)"))
  expect_false(any(pex_validate(m)$severity == "error"))
})

test_that(".pex_formula_probe checks a formula and shows its value (D308)", {
  m <- pex_example("hiv")
  ok <- .pex_formula_probe(m, "n_AB * 2 + cycle")
  expect_true(ok$ok)
  expect_identical(ok$value, "= 701 (in the first cycle, with the base values)")
  expect_identical(.pex_formula_probe(m, "tot_A")$value,
                   "= 1,734 (in the first cycle, with the base values)")
  bad <- .pex_formula_probe(m, "p_nothing + 1")
  expect_false(bad$ok)
  expect_match(bad$message, "p_nothing")
  expect_false(.pex_formula_probe(m, "1 +")$ok)
  expect_identical(.pex_formula_probe(m, "C")$value, "")
})

test_that("test_positive(), ppv() and npv() revise a probability by a test (item 106)", {
  expect_equal(test_positive(0.1, 0.9, 0.8), 0.09 + 0.18)
  expect_equal(ppv(0.1, 0.9, 0.8), 0.09 / 0.27)
  expect_equal(npv(0.1, 0.9, 0.8), 0.72 / 0.73)
  expect_equal(ppv(0, 0.9, 1), 0)
  expect_equal(.pex_eval(.pex_parse("ppv(p, 0.9, 0.8)", "f"), list2env(list(p = c(0.1, 0.2)),
                                                                       parent = .pex_sandbox()),
                         2L, "f"), c(0.09 / 0.27, 0.18 / 0.34))
  expect_error(ppv(1.2, 0.9, 0.8), "prevalence")
})

test_that("surv_polyweibull() and tp_polyweibull() add two Weibull hazards (item 209)", {
  t <- c(0.5, 2, 7)
  expect_equal(surv_polyweibull(t, 0.5, 30, 4, 6),
               surv_weibull(t, 0.5, 30) * surv_weibull(t, 4, 6))
  expect_equal(tp_polyweibull(2, 1, 0.5, 30, 4, 6),
               1 - surv_polyweibull(3, 0.5, 30, 4, 6) / surv_polyweibull(2, 0.5, 30, 4, 6))
  expect_error(surv_polyweibull(1, 0.5, 30, -4, 6), "shape2")
})

test_that("surv_genf() and tp_genf() are flexsurv's generalised F (item 141)", {
  skip_if_not_installed("flexsurv")
  t <- c(0.3, 1, 2.5, 6, 20)
  expect_equal(surv_genf(t, 1.2, 0.6, 0.4, 1.5),
               flexsurv::pgenf(t, 1.2, 0.6, 0.4, 1.5, lower.tail = FALSE), tolerance = 1e-12)
  expect_equal(surv_genf(t, 0.3, 0.8, -1.2, 1e-4),
               flexsurv::pgenf(t, 0.3, 0.8, -1.2, 1e-4, lower.tail = FALSE), tolerance = 1e-10)
  expect_equal(surv_genf(t, 0.3, 0.8, 0, 1), surv_loglogistic(t, sqrt(2) / 0.8, exp(0.3)))
  expect_equal(tp_genf(1, 0.5, 1.2, 0.6, 0.4, 1.5),
               1 - surv_genf(1.5, 1.2, 0.6, 0.4, 1.5) / surv_genf(1, 1.2, 0.6, 0.4, 1.5))
  expect_error(surv_genf(1, 1, 1, 0.5, 0), "P")
  set.seed(3)
  a <- PExEasy:::rgenf(5, 1.2, 0.6, 0.4, 1.5)
  set.seed(3)
  expect_equal(a, flexsurv::rgenf(5, 1.2, 0.6, 0.4, 1.5))
  expect_equal(PExEasy:::qgenf(c(0.1, 0.5, 0.9), 1.2, 0.6, 0.4, 1.5),
               flexsurv::qgenf(c(0.1, 0.5, 0.9), 1.2, 0.6, 0.4, 1.5))
})

test_that("pick_value() reads by position; tp_weibull_prob() keeps a probability (items 212, 224)", {
  expect_equal(pick_value(c(1, 2, 3, 5), c(10, 11, 12, 13), 20, 30), c(10, 20, 30, 30))
  expect_error(pick_value(1.5, 1, 2), "whole number")
  expect_error(pick_value(1), "one or more values")
  expect_equal(tp_weibull_prob(0, 5, 0.3, 5, 1.4), 0.3)
  expect_equal(surv_weibull_prob(c(0, 5), 0.3, 5, 2), c(1, 0.7))
  expect_equal(tp_weibull_prob(2, 1, 0.3, 5, 1), 1 - 0.7^(1 / 5))
  expect_equal(PExEasy:::.pex_mat_pow(matrix(c(0.9, 0, 0.1, 1), 2), 3),
               matrix(c(0.729, 0, 0.271, 1), 2))
})

test_that("combine_prob() combines independent probabilities of one event", {
  expect_equal(combine_prob(0.1, 0.2), 1 - 0.9 * 0.8)
  expect_equal(combine_prob(c(0.1, 0.5), 0.2, 0), 1 - c(0.9, 0.5) * 0.8)
  expect_equal(combine_prob(0, 0), 0)
  expect_equal(combine_prob(1, 0.3), 1)
  expect_error(combine_prob(0.1), "two or more")
  expect_error(combine_prob(0.1, 1.2), "combine_prob")
  m <- pex_example("hiv")
  expect_equal(pex_formula_over_time(m, "combine_prob(p_AB, p_AC)", cycles = 1)$value,
               combine_prob(.pex_base_env(m)$p_AB, .pex_base_env(m)$p_AC))
})

test_that("fractional polynomial curves sum their hazard by steps (item 159)", {
  # p1 = 0 and b2 = 0 is a Weibull-type hazard exp(b0) t^b1, H = exp(b0) t^(b1 + 1) / (b1 + 1).
  expect_equal(surv_fp(10, -3, 0.5, 0, 0, step = 0.001), exp(-exp(-3) * 10^1.5 / 1.5),
               tolerance = 1e-6)
  s <- surv_fp(0:5, -2, -0.3, 0.1, 1, 1)
  tp <- tp_fp(0:4, 1, -2, -0.3, 0.1, 1, 1)
  expect_equal(tp, 1 - s[-1] / s[-6], tolerance = 1e-12)
  expect_equal(tp_fp(2, 1, c(-2, -1), 0.5, 0, 0), c(tp_fp(2, 1, -2, 0.5, 0, 0),
                                                    tp_fp(2, 1, -1, 0.5, 0, 0)))
  expect_error(tp_fp(1, 1, -2, 0.5, 0, c(0, 1)), "single numbers")
  m <- pex_test_two_state("tp_fp(time, cycle_length, -2, -0.5, 0, 0)", n_cycles = 5)
  expect_s3_class(pex_run(m), "pex_results")
})

test_that("apply_or_surv applies an odds ratio to the odds of the event (item 165)", {
  s <- c(1, 0.8, 0.4, 0)
  expect_equal(apply_or_surv(s, 2), 1 - apply_or(1 - s, 2))
  expect_equal(apply_or_surv(0.6, 1), 0.6)
})

test_that("a formula nested too deeply is refused in plain words (D417)", {
  expect_error(.pex_parse(paste(rep("p", 800), collapse = " + "), "Calculation 'x'"),
               "more than 200 operations inside one another")
  expect_identical(.pex_expr_depth(quote(a + b * (c - d))), 5L)
  m <- pex_example("hiv")
  m$functions <- .pex_df(data.frame(name = "f1", arguments = "x",
                                    expression = paste(rep("x", 30), collapse = " + ")),
                         "functions")
  m$calculations <- rbind(m$calculations, data.frame(name = "zz", description = "",
                                                     expression = "0 * f1(f1(f1(1)))"))
  expect_match(paste(format(pex_validate(m)), collapse = " "), "more than 20,000 parts")
})
