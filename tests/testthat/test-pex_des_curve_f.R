# Tests for R/pex_des_curve_f.R

curve_pars <- list(exponential = c(0.3, 1), weibull = c(1.4, 6), weibull_ph = c(0.7, 0.2),
                   gompertz = c(0.08, 0.05), loglogistic = c(0.6, 3), lognormal = c(1.2, 0.8))

test_that("qcurve() is each curve's quantile and hcurve() its cumulative hazard", {
  u <- c(0, 0.001, 0.2, 0.5, 0.9, 0.999999)
  t <- c(0, 0.5, 2, 7.5)
  qgomp <- \(u, shape, rate) log1p(-shape / rate * log1p(-u)) / shape
  expect_equal(qcurve(u, "exponential", 0.3), qexp(u, 0.3), tolerance = 1e-13)
  expect_equal(qcurve(u, "weibull", 1.4, 6), qweibull(u, 1.4, 6), tolerance = 1e-13)
  expect_equal(qcurve(u, "weibull_ph", 1.4, 0.05), qweibull(u, 1.4, 0.05^(-1 / 1.4)),
               tolerance = 1e-13)
  expect_equal(qcurve(u, "gompertz", 0.08, 0.01), qgomp(u, 0.08, 0.01), tolerance = 1e-13)
  expect_equal(qcurve(u, "loglogistic", 2, 5), 5 * sqrt(u / (1 - u)), tolerance = 1e-13)
  expect_equal(qcurve(u, "lognormal", 1.2, 0.8), qlnorm(u, 1.2, 0.8), tolerance = 1e-13)
  expect_equal(hcurve(0, t, "weibull", 1.4, 6), -log(surv_weibull(t, 1.4, 6)))
  expect_equal(hcurve(0, t, "gompertz", -0.05, 0.1), -log(surv_gompertz(t, -0.05, 0.1)))
  expect_equal(hcurve(0, t, "lognormal", 1.2, 0.8), -log(surv_lognormal(t, 1.2, 0.8)))
  # From a time already passed, the time that uses up the number from there.
  expect_equal(hcurve(1.5, 1.5 + qcurve(0.3, "loglogistic", 2, 5, from = 1.5), "loglogistic",
                      2, 5), -log(0.7))
  # A Gompertz curve of negative shape stops at rate / -shape.
  expect_equal(qcurve(c(0.2, 0.5), "gompertz", -0.5, 0.2), c(qgomp(0.2, -0.5, 0.2), Inf))
  expect_identical(qcurve(0.5, "weibull", 1.4, 6, hr = 0), Inf)
  expect_identical(qcurve(hazard = 0, dist = "weibull", a = 1.4, b = 6), 0)
})

test_that("qcurve() with a ratio that lasts and fades away is exact, and hcurve() its inverse", {
  # The cumulative hazard by parts with integrate(), and its root by uniroot().
  by_hand <- function(dist, a, b, from, hr, keep, fade, need) {
    H <- \(t) -log(do.call(paste0("surv_", dist), c(list(t), as.list(c(a, b)[seq_len(
      if (dist == "exponential") 1L else 2L)]))))
    s1 <- from + keep
    used <- function(y) {
      p1 <- hr * (H(from + min(y, keep)) - H(from))
      p2 <- 0
      if (y > keep) {
        y2 <- min(y, keep + fade)
        d <- \(z) H(from + z) - H(s1)
        m <- hr + (1 - hr) * (y2 - keep) / fade
        p2 <- m * d(y2) - (1 - hr) / fade * stats::integrate(d, keep, y2, rel.tol = 1e-12)$value
      }
      p3 <- if (y > keep + fade) H(from + y) - H(s1 + fade) else 0
      v <- p1 + p2 + p3
      if (is.finite(v)) v else 1e10
    }
    stats::uniroot(\(y) used(y) - need, c(0, 300), tol = 1e-13)$root
  }
  for (dist in names(curve_pars)) {
    a <- curve_pars[[dist]][1L]
    b <- curve_pars[[dist]][2L]
    for (set in list(c(1.5, 0.6, 2, 3), c(0, 1.8, 0, 4))) {
      for (need in c(0.05, 0.4, 1.5)) {
        t <- qcurve(dist = dist, a = a, b = b, from = set[1L], hr = set[2L], keep = set[3L],
                    fade = set[4L], hazard = need)
        expect_equal(t, by_hand(dist, a, b, set[1L], set[2L], set[3L], set[4L], need),
                     tolerance = 1e-9, label = paste(dist, need))
        expect_equal(hcurve(set[1L], set[1L] + t, dist, a, b, set[2L], set[3L], set[4L]), need,
                     tolerance = 1e-12)
      }
    }
  }
  # Vectors, and u for the hazard.
  u <- c(0.1, 0.5, 0.9)
  expect_equal(qcurve(u, "weibull", 1.4, 6, hr = 0.6, keep = 2, fade = 3),
               qcurve(dist = "weibull", a = 1.4, b = 6, hr = 0.6, keep = 2, fade = 3,
                      hazard = -log1p(-u)))
})

test_that("qcurve() takes every other fitted curve and cure fractions (L48)", {
  u <- c(0, 0.001, 0.2, 0.5, 0.9, 0.999999)
  g <- c(-1.8, 1.3, 0.05, -0.02)
  k <- c(-2.4, 0.8, 1.4, 2.1)
  curves <- list(
    gamma = list(\(t) surv_gamma(t, 1.6, 0.3), list(a = 1.6, b = 0.3)),
    gengamma = list(\(t) surv_gengamma(t, 1.5, 0.8, 0.6), list(a = 1.5, b = 0.8, c = 0.6)),
    gengamma = list(\(t) surv_gengamma(t, 1.5, 0.8, -0.6), list(a = 1.5, b = 0.8, c = -0.6)),
    gengamma = list(\(t) surv_gengamma(t, 1.5, 0.8, 0), list(a = 1.5, b = 0.8, c = 0)),
    genf = list(\(t) surv_genf(t, 1.5, 0.8, 0.4, 1.2), list(a = 1.5, b = 0.8, c = 0.4, d = 1.2)),
    polyweibull = list(\(t) surv_polyweibull(t, 0.7, 8, 2.5, 12),
                       list(a = 0.7, b = 8, c = 2.5, d = 12)),
    spline = list(\(t) surv_spline(t, g, k), list(a = g, b = k)),
    spline_odds = list(\(t) surv_spline_odds(t, g, k), list(a = g, b = k)),
    spline_normal = list(\(t) surv_spline_normal(t, g, k), list(a = g, b = k)))
  for (i in seq_along(curves)) {
    dist <- names(curves)[i]
    s_of <- curves[[i]][[1L]]
    args <- curves[[i]][[2L]]
    t <- do.call(qcurve, c(list(u, dist), args))
    expect_equal(s_of(t), 1 - u, tolerance = 1e-12, label = dist)
    for (cure in c(0, 0.2)) {
      h <- do.call(qcurve, c(list(dist = dist, from = 1.5, hr = 0.6, keep = 2, fade = 3,
                                  hazard = 0.4, cure = cure), args))
      expect_equal(do.call(hcurve, c(list(1.5, 1.5 + h, dist, hr = 0.6, keep = 2, fade = 3,
                                          cure = cure), args)), 0.4, tolerance = 1e-12,
                   label = paste(dist, cure))
    }
  }
  # A cure fraction: a mixture's survival is cure + (1 - cure) S0, a
  # non-mixture's cure^(1 - S0), and the cured never have the event.
  t <- qcurve(c(0.2, 0.5, 0.8), "weibull", 1.3, 6, cure = 0.25)
  expect_equal(0.25 + 0.75 * surv_weibull(t[1:2], 1.3, 6), c(0.8, 0.5), tolerance = 1e-12)
  expect_identical(t[3L], Inf)
  t <- qcurve(c(0.2, 0.5, 0.9), "lognormal", 1, 0.8, cure = 0.25, mixture = FALSE)
  expect_equal(0.25^(1 - surv_lognormal(t[1:2], 1, 0.8)), c(0.8, 0.5), tolerance = 1e-12)
  expect_identical(t[3L], Inf)
  # Each person's own spline: a row of gammas each.
  rows <- rbind(g, g + c(0.5, 0, 0, 0))
  expect_equal(qcurve(c(0.3, 0.3), "spline", rows, k),
               c(qcurve(0.3, "spline", rows[1L, ], k), qcurve(0.3, "spline", rows[2L, ], k)))
})

test_that("qcurve() and hcurve() refuse what is not a curve", {
  expect_error(qcurve(0.5, "beta", 1, 2), "'dist' must be one of")
  expect_error(qcurve(0.5, "weibull", -1, 2), "shape 'a' must be a finite number above 0")
  expect_error(qcurve(0.5, "lognormal", 1, 0), "sdlog 'b' must be a finite number above 0")
  expect_error(qcurve(0.5, "weibull", 1, 2, keep = -1), "'keep' must be a number of 0 or more")
  expect_error(qcurve(0.5, "weibull", 1, 2, hazard = 1), "give 'u' or 'hazard', not both")
  expect_error(qcurve(1.5, "weibull", 1, 2), "'u' must be a number from 0 to 1")
  expect_error(hcurve(2, 1, "weibull", 1, 2), "'to' must be at or after 'from'")
  expect_error(qcurve(0.5, "genf", 1, 1, c = 0.5, d = 0), "generalised F curve's P 'd'")
  expect_error(qcurve(0.5, "spline", c(-1, 1), c(2, 1)), "knots 'b' must increase")
  expect_error(qcurve(0.5, "spline", c(-1, -1), c(1, 2)), "gamma1, the second of 'a'")
  expect_error(qcurve(0.5, "weibull", 1, 2, cure = 1), "'cure' must be a cure fraction")
})

test_that("a simulation draws each person's time from their own curve with qcurve()", {
  m <- pex_model(
    type = "des", name = "Own curves",
    settings = pex_settings(discount_costs = 0, discount_effects = 0, patients = 30L),
    strategies = "S1",
    items = data.frame(name = c("age", "luck", "t_death"), level = "patient",
                       expression = c("rnorm(1, 60, 8)", "qexp(runif(1))", "0"),
                       output = c(TRUE, TRUE, TRUE)),
    events = data.frame(name = c("start", "death")),
    reactions = data.frame(
      event = c("", "", "death", "death"), action = c("schedule", "schedule", "set", "end"),
      target = c("start", "death", "t_death", ""),
      expression = c("0", paste("qcurve(dist = \"lognormal\", a = 1.8 - 0.03 * (age - 60),",
                                "b = 0.9, hr = 0.7, keep = 2, fade = 3, hazard = luck)"),
                     "time", "")),
    outcomes = data.frame(variable = "t_death", kind = "other", accrual = "instant"))
  p <- pex_run(m)$patients
  expect_equal(p$t_death, qcurve(dist = "lognormal", a = 1.8 - 0.03 * (p$age - 60), b = 0.9,
                                 hr = 0.7, keep = 2, fade = 3, hazard = p$luck))
})
